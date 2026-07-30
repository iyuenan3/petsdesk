#!/usr/bin/env python3
"""Normalize Maxwell-approved Wubai sleep anchor for the preview household."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


TARGET_CANVAS = (720, 614)
TARGET_VISIBLE_WIDTH = 640
TARGET_VISIBLE_HEIGHT = 520
TARGET_BASELINE_Y = 593


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    source = Image.open(args.input).convert("RGBA")
    source_bounds = source.getchannel("A").getbbox()
    if source_bounds is None:
        raise ValueError(f"{args.input} has no visible pixels")

    cropped = source.crop(source_bounds)
    scale = min(
        TARGET_VISIBLE_WIDTH / cropped.width,
        TARGET_VISIBLE_HEIGHT / cropped.height,
    )
    scaled_size = (
        round(cropped.width * scale),
        round(cropped.height * scale),
    )
    scaled = cropped.resize(scaled_size, Image.Resampling.LANCZOS)

    left = round((TARGET_CANVAS[0] - scaled.width) / 2)
    top = TARGET_BASELINE_Y - scaled.height
    frame = Image.new("RGBA", TARGET_CANVAS, (0, 0, 0, 0))
    frame.alpha_composite(scaled, (left, top))

    target_bounds = frame.getchannel("A").getbbox()
    if target_bounds is None:
        raise ValueError("sleep anchor became empty after normalization")
    if (
        target_bounds[0] <= 0
        or target_bounds[1] <= 0
        or target_bounds[2] >= TARGET_CANVAS[0]
        or target_bounds[3] >= TARGET_CANVAS[1]
    ):
        raise ValueError(f"sleep anchor touches target canvas edge: {target_bounds}")
    if target_bounds[3] != TARGET_BASELINE_Y:
        raise ValueError(
            "sleep anchor baseline mismatch: "
            f"expected {TARGET_BASELINE_Y}, got {target_bounds[3]}"
        )

    args.output.parent.mkdir(parents=True, exist_ok=True)
    frame.save(args.output, optimize=True)
    print(
        "sleep normalization passed: "
        f"canvas={TARGET_CANVAS}, visible={target_bounds}, scale={scale:.6f}"
    )


if __name__ == "__main__":
    main()
