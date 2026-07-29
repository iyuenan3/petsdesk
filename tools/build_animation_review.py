#!/usr/bin/env python3
"""Build compact GIF and contact-sheet reviews from rendered RGBA frames."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


BACKGROUND = (31, 36, 43, 255)
CONTACT_COLUMNS = 4
RUNTIME_HEIGHT_2X = 240  # 120pt on a Retina display.


def composite(frame: Image.Image, size: tuple[int, int]) -> Image.Image:
    background = Image.new("RGBA", size, BACKGROUND)
    background.alpha_composite(frame)
    return background.convert("RGB")


def union_bounds(frames: list[Image.Image]) -> tuple[int, int, int, int]:
    bounds = [frame.getchannel("A").getbbox() for frame in frames]
    visible = [bound for bound in bounds if bound is not None]
    if not visible:
        raise ValueError("Animation has no visible pixels")
    return (
        min(bound[0] for bound in visible),
        min(bound[1] for bound in visible),
        max(bound[2] for bound in visible),
        max(bound[3] for bound in visible),
    )


def build_full_size_gif(
    frames: list[Image.Image],
    output: Path,
    duration_ms: int | list[int],
) -> None:
    composited = [composite(frame, frame.size) for frame in frames]
    composited[0].save(
        output,
        save_all=True,
        append_images=composited[1:],
        duration=duration_ms,
        loop=0,
        disposal=2,
        optimize=False,
    )


def build_runtime_gif(
    frames: list[Image.Image],
    output: Path,
    duration_ms: int | list[int],
) -> None:
    bounds = union_bounds(frames)
    content_width = bounds[2] - bounds[0]
    content_height = bounds[3] - bounds[1]
    scale = RUNTIME_HEIGHT_2X / content_height
    target_size = (
        round(content_width * scale),
        RUNTIME_HEIGHT_2X,
    )
    canvas_size = (720, 360)
    rendered = []
    for frame in frames:
        crop = frame.crop(bounds).resize(target_size, Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", canvas_size, BACKGROUND)
        position = (
            (canvas_size[0] - target_size[0]) // 2,
            canvas_size[1] - target_size[1] - 36,
        )
        canvas.alpha_composite(crop, position)
        rendered.append(canvas.convert("RGB"))
    rendered[0].save(
        output,
        save_all=True,
        append_images=rendered[1:],
        duration=duration_ms,
        loop=0,
        disposal=2,
        optimize=False,
    )


def build_contact_sheet(frames: list[Image.Image], output: Path) -> None:
    thumbnail_size = (360, 307)
    rows = (len(frames) + CONTACT_COLUMNS - 1) // CONTACT_COLUMNS
    sheet = Image.new(
        "RGB",
        (thumbnail_size[0] * CONTACT_COLUMNS, thumbnail_size[1] * rows),
        BACKGROUND[:3],
    )
    for index, frame in enumerate(frames):
        thumbnail = composite(frame, frame.size).resize(
            thumbnail_size,
            Image.Resampling.LANCZOS,
        )
        x = (index % CONTACT_COLUMNS) * thumbnail_size[0]
        y = (index // CONTACT_COLUMNS) * thumbnail_size[1]
        sheet.paste(thumbnail, (x, y))
    sheet.save(output, optimize=True)


def build_limb_closeup_gif(
    frames: list[Image.Image],
    output: Path,
    duration_ms: int | list[int],
) -> None:
    """Slow two-times crop for catching joint melting hidden at 120 pt."""
    crop_bounds = (70, 245, 680, 614)
    rendered = []
    for frame in frames:
        cropped = composite(frame, frame.size).crop(crop_bounds)
        rendered.append(
            cropped.resize(
                (cropped.width * 2, cropped.height * 2),
                Image.Resampling.LANCZOS,
            )
        )
    slow_duration = (
        [duration * 2 for duration in duration_ms]
        if isinstance(duration_ms, list)
        else duration_ms * 2
    )
    rendered[0].save(
        output,
        save_all=True,
        append_images=rendered[1:],
        duration=slow_duration,
        loop=0,
        disposal=2,
        optimize=False,
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--frames", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--name", required=True)
    timing = parser.add_mutually_exclusive_group()
    timing.add_argument("--duration-ms", type=int)
    timing.add_argument("--fps", type=float)
    args = parser.parse_args()

    args.output.mkdir(parents=True, exist_ok=True)
    frame_paths = sorted(args.frames.glob("walk_*.png"))
    if not frame_paths:
        raise FileNotFoundError(f"No walk frames in {args.frames}")
    frames = [Image.open(path).convert("RGBA") for path in frame_paths]
    if args.fps is not None:
        if args.fps <= 0:
            raise ValueError("--fps must be positive")
        total_centiseconds = round(len(frames) * 100.0 / args.fps)
        base, remainder = divmod(total_centiseconds, len(frames))
        if base <= 0:
            raise ValueError("GIF timing cannot represent the requested fps")
        duration_ms: int | list[int] = [
            (
                base
                + ((index + 1) * remainder // len(frames))
                - (index * remainder // len(frames))
            )
            * 10
            for index in range(len(frames))
        ]
    else:
        duration_ms = args.duration_ms or 83

    build_full_size_gif(
        frames,
        args.output / f"{args.name}.gif",
        duration_ms,
    )
    build_runtime_gif(
        frames,
        args.output / f"{args.name}-120pt-retina.gif",
        duration_ms,
    )
    build_contact_sheet(
        frames,
        args.output / f"{args.name}-contact-sheet.png",
    )
    build_limb_closeup_gif(
        frames,
        args.output / f"{args.name}-limbs-2x-slow.gif",
        duration_ms,
    )


if __name__ == "__main__":
    main()
