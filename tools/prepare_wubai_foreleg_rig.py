#!/usr/bin/env python3
"""Extract and validate Wubai's three-part foreleg rig source sheet."""

from __future__ import annotations

import argparse
import json
from collections import deque
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


EXPECTED_CANVAS = (1536, 1024)
ALPHA_THRESHOLD = 16
MIN_COMPONENT_PIXELS = 10_000
COMPONENT_PADDING = 8
COMPONENT_EDGE_BLEED = 6
# A near-side component may include a broader scapula/chest overlay because it
# renders in front of the body. Its total component height can therefore exceed
# the hidden far-side leg even when their distal limb lengths still match.
MAX_COMPONENT_HEIGHT_DRIFT = 0.15
CONTROL_FRACTIONS = (0.03, 0.15, 0.38, 0.72, 0.87, 0.98)
CONTROL_NAMES = ("root", "shoulder", "elbow", "wrist", "paw_base", "toe")


@dataclass(frozen=True)
class ConnectedComponent:
    area: int
    bounds: tuple[int, int, int, int]
    pixels: tuple[tuple[int, int], ...]


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    return parser.parse_args()


def connected_components(mask: np.ndarray) -> list[ConnectedComponent]:
    height, width = mask.shape
    visited = np.zeros_like(mask, dtype=bool)
    components: list[ConnectedComponent] = []
    for start_y, start_x in zip(*np.nonzero(mask)):
        if visited[start_y, start_x]:
            continue
        queue = deque(((int(start_y), int(start_x)),))
        visited[start_y, start_x] = True
        pixels: list[tuple[int, int]] = []
        min_x = max_x = int(start_x)
        min_y = max_y = int(start_y)
        while queue:
            y, x = queue.popleft()
            pixels.append((y, x))
            min_x = min(min_x, x)
            max_x = max(max_x, x)
            min_y = min(min_y, y)
            max_y = max(max_y, y)
            for next_y, next_x in (
                (y - 1, x),
                (y + 1, x),
                (y, x - 1),
                (y, x + 1),
            ):
                if (
                    0 <= next_y < height
                    and 0 <= next_x < width
                    and mask[next_y, next_x]
                    and not visited[next_y, next_x]
                ):
                    visited[next_y, next_x] = True
                    queue.append((next_y, next_x))
        if len(pixels) >= MIN_COMPONENT_PIXELS:
            components.append(
                ConnectedComponent(
                    area=len(pixels),
                    bounds=(min_x, min_y, max_x + 1, max_y + 1),
                    pixels=tuple(pixels),
                )
            )
    return components


def padded_bounds(
    bounds: tuple[int, int, int, int],
    canvas: tuple[int, int],
) -> tuple[int, int, int, int]:
    left, top, right, bottom = bounds
    return (
        max(0, left - COMPONENT_PADDING),
        max(0, top - COMPONENT_PADDING),
        min(canvas[0], right + COMPONENT_PADDING),
        min(canvas[1], bottom + COMPONENT_PADDING),
    )


def isolated_component_image(
    source: Image.Image,
    component: ConnectedComponent,
) -> Image.Image:
    rgba = np.asarray(source, dtype=np.uint8).copy()
    keep = np.zeros((source.height, source.width), dtype=bool)
    for y, x in component.pixels:
        keep[y, x] = True
    for _ in range(COMPONENT_EDGE_BLEED):
        expanded = keep.copy()
        expanded[1:, :] |= keep[:-1, :]
        expanded[:-1, :] |= keep[1:, :]
        expanded[:, 1:] |= keep[:, :-1]
        expanded[:, :-1] |= keep[:, 1:]
        keep = expanded
    rgba[~keep] = 0
    return Image.fromarray(rgba, "RGBA")


def control_points(
    alpha: np.ndarray,
    visible_bounds: tuple[int, int, int, int],
) -> list[dict[str, float | str]]:
    left, top, right, bottom = visible_bounds
    visible_height = bottom - top
    points: list[dict[str, float | str]] = []
    for name, fraction in zip(CONTROL_NAMES, CONTROL_FRACTIONS):
        y = top + fraction * max(1, visible_height - 1)
        band = max(2, round(visible_height * 0.015))
        row_top = max(top, round(y) - band)
        row_bottom = min(bottom, round(y) + band + 1)
        rows, columns = np.nonzero(
            alpha[row_top:row_bottom, left:right] >= ALPHA_THRESHOLD
        )
        if columns.size == 0:
            raise ValueError(f"No visible pixels around {name} control")
        x = left + float(np.median(columns))
        points.append({"name": name, "x": x, "y": float(y)})
    return points


def create_shoulder_overlay(body: Image.Image) -> Image.Image:
    """Duplicate only a small static chest patch that hides the near-leg root."""
    width, height = body.size
    mask = Image.new("L", body.size, 0)
    ImageDraw.Draw(mask).polygon(
        (
            (round(width * 0.17), round(height * 0.34)),
            (round(width * 0.37), round(height * 0.34)),
            (round(width * 0.38), round(height * 0.56)),
            (round(width * 0.35), round(height * 0.66)),
            (round(width * 0.29), round(height * 0.71)),
            (round(width * 0.22), round(height * 0.68)),
            (round(width * 0.18), round(height * 0.58)),
        ),
        fill=255,
    )
    mask = mask.filter(ImageFilter.GaussianBlur(radius=5.0))
    rgba = np.asarray(body.convert("RGBA"), dtype=np.uint8).copy()
    source_alpha = rgba[..., 3].astype(np.uint16)
    mask_alpha = np.asarray(mask, dtype=np.uint16)
    rgba[..., 3] = ((source_alpha * mask_alpha) // 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def main() -> None:
    args = parse_args()
    source = Image.open(args.input).convert("RGBA")
    if source.size != EXPECTED_CANVAS:
        raise ValueError(
            f"Expected {EXPECTED_CANVAS[0]}x{EXPECTED_CANVAS[1]}, "
            f"got {source.width}x{source.height}"
        )
    alpha = np.asarray(source.getchannel("A"), dtype=np.uint8)
    if any(
        int(alpha[y, x]) != 0
        for x, y in (
            (0, 0),
            (source.width - 1, 0),
            (0, source.height - 1),
            (source.width - 1, source.height - 1),
        )
    ):
        raise ValueError("Expected fully transparent sheet corners")

    components = connected_components(alpha >= ALPHA_THRESHOLD)
    if len(components) != 3:
        raise ValueError(
            f"Expected exactly 3 significant components, got {len(components)}"
        )
    components.sort(key=lambda item: item.area, reverse=True)
    body = components[0]
    legs = sorted(components[1:], key=lambda item: item.bounds[0])
    if body.area <= max(leg.area for leg in legs) * 4:
        raise ValueError("Body plate is not clearly larger than both forelegs")

    leg_heights = [leg.bounds[3] - leg.bounds[1] for leg in legs]
    height_drift = abs(leg_heights[0] - leg_heights[1]) / (
        sum(leg_heights) / 2.0
    )
    if height_drift > MAX_COMPONENT_HEIGHT_DRIFT:
        raise ValueError(
            f"Foreleg component height drift is {height_drift:.2%}"
        )

    named = (
        ("body_plate", body),
        ("near_foreleg", legs[0]),
        ("far_foreleg", legs[1]),
    )
    args.output.mkdir(parents=True, exist_ok=True)
    metadata: dict[str, object] = {
        "source": args.input.name,
        "canvas": list(source.size),
        "alphaThreshold": ALPHA_THRESHOLD,
        "componentPadding": COMPONENT_PADDING,
        "componentEdgeBleed": COMPONENT_EDGE_BLEED,
        "forelegHeightDrift": height_drift,
        "components": {},
    }
    component_metadata: dict[str, object] = {}
    for name, component in named:
        crop_bounds = padded_bounds(component.bounds, source.size)
        crop = isolated_component_image(source, component).crop(crop_bounds)
        output_path = args.output / f"{name}.png"
        crop.save(output_path, optimize=True)
        crop_alpha = np.asarray(crop.getchannel("A"), dtype=np.uint8)
        visible_bounds = crop.getchannel("A").getbbox()
        if visible_bounds is None:
            raise ValueError(f"{name} became empty after cropping")
        record: dict[str, object] = {
            "sheetBounds": list(component.bounds),
            "cropBounds": list(crop_bounds),
            "size": list(crop.size),
            "alphaArea": float(crop_alpha.sum()) / 255.0,
            "significantPixels": component.area,
            "visibleBounds": list(visible_bounds),
        }
        if name.endswith("foreleg"):
            record["controls"] = control_points(crop_alpha, visible_bounds)
        component_metadata[name] = record
        print(
            f"{name}: sheet={component.bounds}, crop={crop_bounds}, "
            f"size={crop.size}, area={component.area}"
        )

    body_path = args.output / "body_plate.png"
    shoulder = create_shoulder_overlay(
        Image.open(body_path).convert("RGBA")
    )
    shoulder_path = args.output / "near_shoulder_overlay.png"
    shoulder.save(shoulder_path, optimize=True)
    shoulder_alpha = np.asarray(
        shoulder.getchannel("A"),
        dtype=np.uint8,
    )
    shoulder_bounds = shoulder.getchannel("A").getbbox()
    if shoulder_bounds is None:
        raise ValueError("near shoulder overlay became empty")
    component_metadata["near_shoulder_overlay"] = {
        "derived": True,
        "sourceComponent": "body_plate",
        "size": list(shoulder.size),
        "alphaArea": float(shoulder_alpha.sum()) / 255.0,
        "visibleBounds": list(shoulder_bounds),
    }
    metadata["components"] = component_metadata
    (args.output / "components.json").write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        "foreleg rig source passed: "
        f"components=3, leg-height-drift={height_drift:.2%}"
    )


if __name__ == "__main__":
    main()
