#!/usr/bin/env python3
"""Find the most even cyclic phase sampling available in the approved frames."""

from __future__ import annotations

import itertools
import json
import math
from pathlib import Path
from statistics import mean, pstdev

from PIL import Image, ImageChops, ImageStat


ROOT = Path(__file__).resolve().parent
FRAMES_DIR = ROOT / "frames-seam-fixed"
OUTPUT = ROOT / "qa" / "temporal-sampling-analysis.json"
SOURCE_FRAME_COUNT = 16
MAX_SOURCE_GAP = 3
MIN_FRAME_COUNT = 10


def visual_distance(left: Image.Image, right: Image.Image) -> float:
    difference = ImageChops.difference(left, right)
    return sum(ImageStat.Stat(difference).mean) / 4


def cyclic_distances(
    selection: tuple[int, ...], distance_matrix: list[list[float]]
) -> list[float]:
    return [
        distance_matrix[index][selection[(position + 1) % len(selection)]]
        for position, index in enumerate(selection)
    ]


def cyclic_gaps(selection: tuple[int, ...]) -> list[int]:
    return [
        (selection[(position + 1) % len(selection)] - index) % SOURCE_FRAME_COUNT
        for position, index in enumerate(selection)
    ]


def summarize(
    selection: tuple[int, ...], distance_matrix: list[list[float]]
) -> dict[str, object]:
    distances = cyclic_distances(selection, distance_matrix)
    average = mean(distances)
    deviation = pstdev(distances)
    return {
        "selection": list(selection),
        "source_gaps": cyclic_gaps(selection),
        "adjacent_distances": [round(value, 2) for value in distances],
        "mean": round(average, 2),
        "standard_deviation": round(deviation, 2),
        "coefficient_of_variation": round(deviation / average, 4),
        "minimum": round(min(distances), 2),
        "maximum": round(max(distances), 2),
        "max_to_min_ratio": round(max(distances) / min(distances), 3),
    }


def main() -> None:
    frames = [
        Image.open(FRAMES_DIR / f"{index:02d}.png").convert("RGBA")
        for index in range(SOURCE_FRAME_COUNT)
    ]
    distance_matrix = [
        [visual_distance(left, right) for right in frames]
        for left in frames
    ]
    full_selection = tuple(range(SOURCE_FRAME_COUNT))
    baseline = summarize(full_selection, distance_matrix)
    minimum_allowed_mean = float(baseline["mean"]) * 0.9

    best_by_count: dict[str, object] = {}
    for frame_count in range(MIN_FRAME_COUNT, SOURCE_FRAME_COUNT + 1):
        candidates: list[tuple[float, tuple[int, ...], dict[str, object]]] = []
        for tail in itertools.combinations(
            range(1, SOURCE_FRAME_COUNT), frame_count - 1
        ):
            selection = (0,) + tail
            gaps = cyclic_gaps(selection)
            if max(gaps) > MAX_SOURCE_GAP:
                continue
            summary = summarize(selection, distance_matrix)
            if float(summary["mean"]) < minimum_allowed_mean:
                continue
            range_penalty = (
                float(summary["max_to_min_ratio"]) - 1.0
            ) * 0.04
            score = float(summary["coefficient_of_variation"]) + range_penalty
            candidates.append((score, selection, summary))
        if not candidates:
            continue
        candidates.sort(key=lambda candidate: candidate[0])
        best = candidates[0][2]
        best["score"] = round(candidates[0][0], 4)
        best_by_count[str(frame_count)] = best

    result = {
        "metric": "mean per-channel RGBA absolute pixel difference",
        "constraints": {
            "frame_00_retained": True,
            "source_order_retained": True,
            "maximum_skipped_consecutive_source_frames": MAX_SOURCE_GAP - 1,
            "minimum_candidate_mean_ratio": 0.9,
            "no_generated_or_blended_frames": True,
        },
        "baseline_16": baseline,
        "best_by_frame_count": best_by_count,
    }
    OUTPUT.write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        json.dumps(
            {
                "baseline": baseline,
                "best_by_frame_count": best_by_count,
            }
        )
    )


if __name__ == "__main__":
    main()
