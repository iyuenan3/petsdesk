#!/usr/bin/env python3
"""Verify the mechanical gates for Wubai's foreleg-crossover trial."""

from __future__ import annotations

import argparse
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image


EXPECTED_CANVAS = (720, 614)
EXPECTED_FRAME_COUNT = 24
EXPECTED_FPS = 24
ALPHA_THRESHOLD = 16
SIGNIFICANT_COMPONENT_PIXELS = 400
MAX_ALPHA_AREA_VARIATION = 0.06
MAX_SEGMENT_LENGTH_ERROR = 0.05
MIN_CANVAS_MARGIN = 8


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--render", type=Path, required=True)
    parser.add_argument("--output", type=Path)
    return parser.parse_args()


def component_areas(mask: np.ndarray) -> list[int]:
    height, width = mask.shape
    visited = np.zeros_like(mask, dtype=bool)
    areas: list[int] = []
    for start_y, start_x in zip(*np.nonzero(mask)):
        if visited[start_y, start_x]:
            continue
        queue = deque(((int(start_y), int(start_x)),))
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
        if area >= SIGNIFICANT_COMPONENT_PIXELS:
            areas.append(area)
    return sorted(areas, reverse=True)


def verify_frames(frames: list[Path]) -> dict[str, object]:
    alpha_areas: list[float] = []
    bounds: list[list[int]] = []
    component_counts: list[int] = []
    for frame in frames:
        image = Image.open(frame).convert("RGBA")
        if image.size != EXPECTED_CANVAS:
            raise ValueError(
                f"{frame.name}: expected {EXPECTED_CANVAS}, got {image.size}"
            )
        alpha = np.asarray(image.getchannel("A"), dtype=np.uint8)
        mask = alpha >= ALPHA_THRESHOLD
        ys, xs = np.nonzero(mask)
        if xs.size == 0:
            raise ValueError(f"{frame.name}: empty alpha")
        frame_bounds = [
            int(xs.min()),
            int(ys.min()),
            int(xs.max()) + 1,
            int(ys.max()) + 1,
        ]
        left, top, right, bottom = frame_bounds
        if (
            left < MIN_CANVAS_MARGIN
            or top < MIN_CANVAS_MARGIN
            or right > EXPECTED_CANVAS[0] - MIN_CANVAS_MARGIN
            or bottom > EXPECTED_CANVAS[1] - MIN_CANVAS_MARGIN
        ):
            raise ValueError(
                f"{frame.name}: alpha bounds too close to canvas edge "
                f"{frame_bounds}"
            )
        areas = component_areas(mask)
        if len(areas) != 1:
            raise ValueError(
                f"{frame.name}: expected 1 significant alpha component, "
                f"got {len(areas)}"
            )
        alpha_areas.append(float(alpha.sum()) / 255.0)
        bounds.append(frame_bounds)
        component_counts.append(len(areas))

    mean_area = float(np.mean(alpha_areas))
    area_variation = (max(alpha_areas) - min(alpha_areas)) / mean_area
    if area_variation > MAX_ALPHA_AREA_VARIATION:
        raise ValueError(
            f"alpha area variation {area_variation:.2%} exceeds "
            f"{MAX_ALPHA_AREA_VARIATION:.0%}"
        )
    return {
        "alphaAreaRange": [min(alpha_areas), max(alpha_areas)],
        "alphaAreaVariation": area_variation,
        "bounds": bounds,
        "significantComponentCounts": component_counts,
    }


def verify_metrics(metrics: dict[str, object]) -> dict[str, object]:
    if metrics.get("frameCount") != EXPECTED_FRAME_COUNT:
        raise ValueError("metrics frameCount is not 24")
    if metrics.get("fps") != EXPECTED_FPS:
        raise ValueError("metrics fps is not 24")
    if metrics.get("legSegmentCount") != 5:
        raise ValueError("each foreleg must contain 5 deforming segments")
    segment_error = float(metrics["maxSegmentLengthError"])
    if segment_error > MAX_SEGMENT_LENGTH_ERROR:
        raise ValueError(
            f"segment length error {segment_error:.4f}px exceeds "
            f"{MAX_SEGMENT_LENGTH_ERROR:.2f}px"
        )
    if not metrics.get("passesInFrontAndBehind"):
        raise ValueError("the two foreleg toe tracks never exchange x order")
    planted_range = [float(value) for value in metrics["plantedFootYRange"]]
    baseline = float(metrics["feetBaselineY"])
    if planted_range != [baseline, baseline]:
        raise ValueError(
            f"planted foot range {planted_range} does not stay on {baseline}"
        )
    differences = [float(value) for value in metrics["xDifferences"]]
    return {
        "maxSegmentLengthError": segment_error,
        "plantedFootYRange": planted_range,
        "projectedToeXDifferenceRange": [
            min(differences),
            max(differences),
        ],
        "passesInFrontAndBehind": True,
    }


def main() -> None:
    args = parse_args()
    render = args.render.expanduser().resolve()
    frames = sorted((render / "frames").glob("walk_*.png"))
    if len(frames) != EXPECTED_FRAME_COUNT:
        raise ValueError(
            f"expected {EXPECTED_FRAME_COUNT} frames, got {len(frames)}"
        )
    expected_names = [
        f"walk_{index:02d}.png" for index in range(EXPECTED_FRAME_COUNT)
    ]
    if [frame.name for frame in frames] != expected_names:
        raise ValueError("frame sequence is not contiguous walk_00...walk_23")

    metrics_path = render / "crossover-metrics.json"
    metrics = json.loads(metrics_path.read_text(encoding="utf-8"))
    report = {
        "status": "passed",
        "scope": "foreleg-crossover-mechanics-only",
        "frameCount": EXPECTED_FRAME_COUNT,
        "fps": EXPECTED_FPS,
        "frames": verify_frames(frames),
        "metrics": verify_metrics(metrics),
        "notValidated": [
            "complete walk cycle",
            "hind-leg gait",
            "body weight shift",
            "production alpha",
            "runtime performance",
        ],
    }
    output = (
        args.output.expanduser().resolve()
        if args.output
        else render / "verification.json"
    )
    output.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        "foreleg crossover passed: "
        f"frames={EXPECTED_FRAME_COUNT}, fps={EXPECTED_FPS}, "
        f"alpha-variation="
        f"{report['frames']['alphaAreaVariation']:.2%}, "
        f"segment-error="
        f"{report['metrics']['maxSegmentLengthError']:.6f}px"
    )
    print(f"report: {output}")


if __name__ == "__main__":
    main()
