#!/usr/bin/env python3
"""Normalize Maxwell-approved Wubai run frames for the preview household."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


FRAME_COUNT = 16
SOURCE_CANVAS = (192, 208)
TARGET_CANVAS = (720, 614)
SOURCE_CENTER_X = 96
TARGET_CENTER_X = 360
TARGET_BASELINE_Y = 593
SCALE = 3.5


def scaled_frame(source_path: Path) -> Image.Image:
    source = Image.open(source_path).convert("RGBA")
    if source.size != SOURCE_CANVAS:
        raise ValueError(
            f"{source_path} must be {SOURCE_CANVAS}, got {source.size}"
        )
    if source.getchannel("A").getbbox() is None:
        raise ValueError(f"{source_path} has no visible pixels")

    scaled_size = (
        round(SOURCE_CANVAS[0] * SCALE),
        round(SOURCE_CANVAS[1] * SCALE),
    )
    return source.resize(scaled_size, Image.Resampling.LANCZOS)


def normalize_frame(
    scaled: Image.Image,
    left: int,
    top: int,
) -> Image.Image:
    frame = Image.new("RGBA", TARGET_CANVAS, (0, 0, 0, 0))
    frame.alpha_composite(scaled, (left, top))
    return frame


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    source_paths = [args.input / f"{index:02d}.png" for index in range(FRAME_COUNT)]
    missing = [path for path in source_paths if not path.is_file()]
    if missing:
        raise FileNotFoundError(
            "missing selected run frames: "
            + ", ".join(str(path) for path in missing)
        )

    scaled_frames = [scaled_frame(path) for path in source_paths]
    reference_bounds = scaled_frames[0].getchannel("A").getbbox()
    if reference_bounds is None:
        raise ValueError("selected reference frame 00 has no visible pixels")
    left = round(TARGET_CENTER_X - SOURCE_CENTER_X * SCALE)
    top = TARGET_BASELINE_Y - reference_bounds[3]

    normalized_frames: list[Image.Image] = []
    bounds: list[tuple[int, int, int, int]] = []
    for source_path, scaled in zip(source_paths, scaled_frames):
        frame = normalize_frame(scaled, left, top)
        alpha_bounds = frame.getchannel("A").getbbox()
        if alpha_bounds is None:
            raise ValueError(f"{source_path} became empty after normalization")
        if (
            alpha_bounds[0] <= 0
            or alpha_bounds[1] <= 0
            or alpha_bounds[2] >= TARGET_CANVAS[0]
            or alpha_bounds[3] >= TARGET_CANVAS[1]
        ):
            raise ValueError(
                f"{source_path} touches the target canvas edge: {alpha_bounds}"
            )
        normalized_frames.append(frame)
        bounds.append(alpha_bounds)

    args.output.mkdir(parents=True, exist_ok=True)
    for index, frame in enumerate(normalized_frames):
        frame.save(args.output / f"run_{index:02d}.png", optimize=True)

    print(
        "run normalization passed: "
        f"frames={FRAME_COUNT}, canvas={TARGET_CANVAS}, "
        f"x={min(item[0] for item in bounds)}...{max(item[2] for item in bounds)}, "
        f"y={min(item[1] for item in bounds)}...{max(item[3] for item in bounds)}"
    )


if __name__ == "__main__":
    main()
