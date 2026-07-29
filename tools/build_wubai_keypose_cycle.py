#!/usr/bin/env python3
"""Normalize approved full-body Wubai walk key poses for visual review."""

from __future__ import annotations

import argparse
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image


CANVAS = (720, 614)
FEET_BASELINE_Y = 593
REFERENCE_TARGET_WIDTH = 636
MAX_DIMENSION_DRIFT = 0.03
MIN_SIGNIFICANT_COMPONENT_PIXELS = 80


def significant_component_count(mask: np.ndarray) -> int:
    height, width = mask.shape
    visited = np.zeros_like(mask, dtype=bool)
    count = 0
    for start_y, start_x in zip(*np.nonzero(mask & ~visited)):
        if visited[start_y, start_x]:
            continue
        queue = deque(((start_y, start_x),))
        visited[start_y, start_x] = True
        area = 0
        while queue:
            y, x = queue.popleft()
            area += 1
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
        if area >= MIN_SIGNIFICANT_COMPONENT_PIXELS:
            count += 1
    return count


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("poses", nargs="+", type=Path)
    args = parser.parse_args()

    if len(args.poses) < 2:
        raise ValueError("Expected at least two key poses")

    sources: list[tuple[Path, Image.Image, tuple[int, int, int, int]]] = []
    for path in args.poses:
        image = Image.open(path).convert("RGBA")
        bounds = image.getchannel("A").getbbox()
        if bounds is None:
            raise ValueError(f"{path}: empty alpha")
        sources.append((path, image, bounds))

    reference_width = sources[0][2][2] - sources[0][2][0]
    reference_height = sources[0][2][3] - sources[0][2][1]
    scale = REFERENCE_TARGET_WIDTH / reference_width
    args.output.mkdir(parents=True, exist_ok=True)

    metrics: list[dict[str, object]] = []
    alpha_areas: list[float] = []
    for index, (path, image, bounds) in enumerate(sources):
        width = bounds[2] - bounds[0]
        height = bounds[3] - bounds[1]
        width_drift = abs(width - reference_width) / reference_width
        height_drift = abs(height - reference_height) / reference_height
        if width_drift > MAX_DIMENSION_DRIFT:
            raise ValueError(f"{path.name}: width drift {width_drift:.2%}")
        if height_drift > MAX_DIMENSION_DRIFT:
            raise ValueError(f"{path.name}: height drift {height_drift:.2%}")

        crop = image.crop(bounds)
        resized = crop.resize(
            (round(width * scale), round(height * scale)),
            Image.Resampling.LANCZOS,
        )
        x = (CANVAS[0] - resized.width) // 2
        y = FEET_BASELINE_Y - resized.height
        if x <= 0 or y <= 0 or x + resized.width >= CANVAS[0]:
            raise ValueError(f"{path.name}: normalized art does not fit canvas")

        frame = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        frame.alpha_composite(resized, (x, y))
        frame_path = args.output / f"walk_{index:02d}.png"
        frame.save(frame_path, optimize=True)

        alpha = np.asarray(frame.getchannel("A"), dtype=np.uint8)
        normalized_bounds = frame.getchannel("A").getbbox()
        components = significant_component_count(alpha >= 8)
        if components != 1:
            raise ValueError(
                f"{frame_path.name}: {components} significant components"
            )
        if normalized_bounds is None or normalized_bounds[3] != FEET_BASELINE_Y:
            raise ValueError(
                f"{frame_path.name}: baseline drifted to {normalized_bounds}"
            )
        alpha_area = float(alpha.sum()) / 255.0
        alpha_areas.append(alpha_area)
        metrics.append(
            {
                "frame": frame_path.name,
                "source": path.name,
                "sourceVisible": [width, height],
                "widthDrift": width_drift,
                "heightDrift": height_drift,
                "normalizedBounds": list(normalized_bounds),
                "significantComponents": components,
                "alphaArea": alpha_area,
            }
        )

    area_variation = (
        max(alpha_areas) - min(alpha_areas)
    ) / (sum(alpha_areas) / len(alpha_areas))
    report = {
        "frameCount": len(metrics),
        "canvas": list(CANVAS),
        "feetBaselineY": FEET_BASELINE_Y,
        "scale": scale,
        "alphaAreaVariation": area_variation,
        "frames": metrics,
    }
    (args.output.parent / "keypose-metrics.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        "key-pose normalization passed: "
        f"frames={len(metrics)}, canvas={CANVAS[0]}x{CANVAS[1]}, "
        f"baseline={FEET_BASELINE_Y}, "
        f"dimension-drift<={MAX_DIMENSION_DRIFT:.0%}, "
        f"alpha-area-variation={area_variation:.2%}"
    )


if __name__ == "__main__":
    main()
