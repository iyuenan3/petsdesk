#!/usr/bin/env python3
"""Build GIF and contact-sheet QA for one variable-frame Hatch action master."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

from build_animation_review import (
    build_contact_sheet,
    build_full_size_gif,
    build_runtime_gif,
    union_bounds,
)


def rms_difference(first: Image.Image, second: Image.Image) -> float:
    difference = ImageChops.difference(first.convert("RGBA"), second.convert("RGBA"))
    statistics = ImageStat.Stat(difference)
    return sum(value * value for value in statistics.rms) ** 0.5


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--frames", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--name", required=True)
    parser.add_argument("--fps", type=float, required=True)
    parser.add_argument("--expected-frames", type=int, required=True)
    args = parser.parse_args()

    if args.fps <= 0:
        raise ValueError("--fps must be positive")

    frame_paths = sorted(args.frames.glob("*.png"))
    if len(frame_paths) != args.expected_frames:
        raise ValueError(
            f"expected {args.expected_frames} PNG frames, found {len(frame_paths)}"
        )

    frames = [Image.open(path).convert("RGBA") for path in frame_paths]
    sizes = {frame.size for frame in frames}
    if len(sizes) != 1:
        raise ValueError(f"frames do not share one canvas: {sorted(sizes)}")
    if any(frame.getchannel("A").getbbox() is None for frame in frames):
        raise ValueError("one or more frames are empty")

    args.output.mkdir(parents=True, exist_ok=True)
    duration_ms = round(1000 / args.fps)
    full_gif = args.output / f"{args.name}.gif"
    runtime_gif = args.output / f"{args.name}-120pt-retina.gif"
    contact_sheet = args.output / f"{args.name}-contact-sheet.png"
    build_full_size_gif(frames, full_gif, duration_ms)
    build_runtime_gif(frames, runtime_gif, duration_ms)
    build_contact_sheet(frames, contact_sheet)

    adjacent_differences = [
        rms_difference(frames[index], frames[(index + 1) % len(frames)])
        for index in range(len(frames))
    ]
    bounds = union_bounds(frames)
    report = {
        "ok": True,
        "name": args.name,
        "frameCount": len(frames),
        "fps": args.fps,
        "durationMs": duration_ms,
        "canvas": list(frames[0].size),
        "unionBounds": list(bounds),
        "adjacentRms": [round(value, 4) for value in adjacent_differences],
        "seamRms": round(adjacent_differences[-1], 4),
        "outputs": {
            "fullGif": str(full_gif.resolve()),
            "runtimeGif": str(runtime_gif.resolve()),
            "contactSheet": str(contact_sheet.resolve()),
        },
    }
    report_path = args.output / f"{args.name}-review.json"
    report_path.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
