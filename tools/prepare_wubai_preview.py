#!/usr/bin/env python3
"""Build the approved Wubai renderer preview frames without generating new art."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


CANVAS = (720, 614)
FEET_BASELINE_Y = 593
SOURCE_SCALE = 2 / 3


def normalized_frame(source_path: Path) -> Image.Image:
    source = Image.open(source_path).convert("RGBA")
    alpha_bounds = source.getchannel("A").getbbox()
    if alpha_bounds is None:
        raise ValueError(f"{source_path} has no visible pixels")

    cropped = source.crop(alpha_bounds)
    target_size = (
        round(cropped.width * SOURCE_SCALE),
        round(cropped.height * SOURCE_SCALE),
    )
    resized = cropped.resize(target_size, Image.Resampling.LANCZOS)

    x = (CANVAS[0] - resized.width) // 2
    y = FEET_BASELINE_Y - resized.height
    if x < 0 or y < 0 or x + resized.width > CANVAS[0]:
        raise ValueError(
            f"{source_path} does not fit {CANVAS} at scale {SOURCE_SCALE}"
        )

    frame = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    frame.alpha_composite(resized, (x, y))
    return frame


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--standing", type=Path, required=True)
    parser.add_argument("--sitting", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    args.output.mkdir(parents=True, exist_ok=True)
    standing = normalized_frame(args.standing)
    sitting = normalized_frame(args.sitting)

    standing.save(args.output / "idle_00.png", optimize=True)
    sitting.save(args.output / "sit_00.png", optimize=True)
    sitting.save(args.output.parent / "portrait.png", optimize=True)

    for name, frame in (("idle_00.png", standing), ("sit_00.png", sitting)):
        bounds = frame.getchannel("A").getbbox()
        if bounds is None or bounds[3] != FEET_BASELINE_Y:
            raise ValueError(f"{name} feet baseline drifted: {bounds}")
        print(f"{name}: canvas={frame.size} alpha={bounds}")


if __name__ == "__main__":
    main()
