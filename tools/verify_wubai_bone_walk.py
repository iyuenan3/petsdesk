#!/usr/bin/env python3
"""Verify the mechanical gates for Wubai's 12-phase walk-cycle.

This does not replace Maxwell's visual review. It catches repeatable failures
that should never reach that review: wrong canvas, baseline jumps, detached
limbs, paired legs that never pass one another, unstable silhouette area, and
a stride that cannot match the authored runtime speed.
"""

from __future__ import annotations

import argparse
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image


EXPECTED_FRAME_COUNT = 12
STRIDE_PIXELS = 130.0
STANCE_FRACTION = 0.64
MAX_BASELINE_DRIFT_PIXELS = 2
MAX_AREA_VARIATION = 0.08
MIN_SIGNIFICANT_COMPONENT_PIXELS = 80
MAX_SPEED_ERROR_RATIO = 0.03
MIN_CROSSING_EXCURSION_PIXELS = 20.0
EXPECTED_LATERAL_CONTACT_ORDER = (
    "near_hind",
    "near_fore",
    "far_hind",
    "far_fore",
)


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
    parser.add_argument("--frames", type=Path, required=True)
    parser.add_argument("--manifest", type=Path, required=True)
    args = parser.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    canvas = tuple(round(value) for value in manifest["art"]["canvas"])
    base_height = float(manifest["art"]["baseHeight"])
    feet_anchor_y = round(float(manifest["art"]["feetAnchor"][1]))
    walk = manifest["animations"]["walk"]
    fps = float(walk["fps"])
    declared_speed = float(walk["speed"])
    metrics_path = args.frames.parent / "gait-metrics.json"
    if not metrics_path.is_file():
        raise ValueError(f"Missing semantic gait metrics: {metrics_path}")
    metrics = json.loads(metrics_path.read_text(encoding="utf-8"))
    if int(metrics["frameCount"]) != EXPECTED_FRAME_COUNT:
        raise ValueError(
            "Gait metrics frame count does not match rendered cycle"
        )
    contact_order = tuple(
        item["limb"] for item in metrics["contactOrder"]
    )
    if contact_order != EXPECTED_LATERAL_CONTACT_ORDER:
        raise ValueError(
            "Walk is not a feline lateral-sequence gait: "
            f"{contact_order} != {EXPECTED_LATERAL_CONTACT_ORDER}"
        )
    crossing_ranges: dict[str, tuple[float, float]] = {}
    for pair_name in ("fore", "hind"):
        pair = metrics["pairedLegCrossings"][pair_name]
        differences = [float(value) for value in pair["xDifferences"]]
        lower = min(differences)
        upper = max(differences)
        crossing_ranges[pair_name] = (lower, upper)
        if (
            not pair["passesInFrontAndBehind"]
            or lower > -MIN_CROSSING_EXCURSION_PIXELS
            or upper < MIN_CROSSING_EXCURSION_PIXELS
        ):
            raise ValueError(
                f"{pair_name} legs do not visibly pass one another: "
                f"x difference {lower:.1f}..{upper:.1f}px"
            )

    frame_paths = sorted(args.frames.glob("walk_*.png"))
    if len(frame_paths) != EXPECTED_FRAME_COUNT:
        raise ValueError(
            f"Expected {EXPECTED_FRAME_COUNT} frames, got {len(frame_paths)}"
        )

    bottoms: list[int] = []
    alpha_areas: list[float] = []
    component_counts: list[int] = []
    for path in frame_paths:
        frame = Image.open(path).convert("RGBA")
        if frame.size != canvas:
            raise ValueError(f"{path.name}: {frame.size} != {canvas}")
        alpha = np.asarray(frame.getchannel("A"), dtype=np.uint8)
        bounds = frame.getchannel("A").getbbox()
        if bounds is None:
            raise ValueError(f"{path.name}: empty alpha")
        if bounds[0] <= 0 or bounds[1] <= 0:
            raise ValueError(f"{path.name}: artwork touches top/left canvas edge")
        if bounds[2] >= canvas[0] or bounds[3] > canvas[1]:
            raise ValueError(f"{path.name}: artwork leaves canvas")
        bottoms.append(bounds[3])
        alpha_areas.append(float(alpha.sum()) / 255.0)
        components = significant_component_count(alpha >= 8)
        component_counts.append(components)
        if components != 1:
            raise ValueError(
                f"{path.name}: {components} significant alpha components; "
                "a limb or tail may be detached"
            )

    baseline_drift = max(bottoms) - min(bottoms)
    if baseline_drift > MAX_BASELINE_DRIFT_PIXELS:
        raise ValueError(
            f"Baseline drift {baseline_drift}px exceeds "
            f"{MAX_BASELINE_DRIFT_PIXELS}px: {bottoms}"
        )
    if max(bottoms) != feet_anchor_y:
        raise ValueError(
            f"Lowest frame bottom {max(bottoms)} != feet anchor {feet_anchor_y}"
        )

    area_variation = (
        max(alpha_areas) - min(alpha_areas)
    ) / (sum(alpha_areas) / len(alpha_areas))
    if area_variation > MAX_AREA_VARIATION:
        raise ValueError(
            f"Alpha area variation {area_variation:.3%} exceeds "
            f"{MAX_AREA_VARIATION:.0%}"
        )

    cycle_seconds = EXPECTED_FRAME_COUNT / fps
    canvas_points_per_pixel = base_height / canvas[1]
    measured_speed = (
        STRIDE_PIXELS
        * canvas_points_per_pixel
        / (STANCE_FRACTION * cycle_seconds)
    )
    speed_error = abs(measured_speed - declared_speed) / declared_speed
    if speed_error > MAX_SPEED_ERROR_RATIO:
        raise ValueError(
            f"Stride implies {measured_speed:.2f}pt/s, "
            f"manifest declares {declared_speed:.2f}pt/s"
        )

    print(
        "walk verification passed: "
        f"frames={len(frame_paths)}, "
        f"canvas={canvas[0]}x{canvas[1]}, "
        f"baseline={min(bottoms)}..{max(bottoms)}, "
        f"components={component_counts}, "
        f"contact-order={contact_order}, "
        f"paired-crossings={crossing_ranges}, "
        f"area-variation={area_variation:.2%}, "
        f"authored-speed={measured_speed:.2f}pt/s"
    )


if __name__ == "__main__":
    main()
