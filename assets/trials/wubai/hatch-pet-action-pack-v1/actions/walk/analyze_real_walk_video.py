#!/usr/bin/env python3
"""Build a timestamped contact sheet from a real walk reference video."""

from __future__ import annotations

import argparse
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("video", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--start", type=float, default=0.8)
    parser.add_argument("--duration", type=float, default=2.8)
    parser.add_argument("--fps", type=float, default=15.0)
    parser.add_argument("--columns", type=int, default=7)
    parser.add_argument("--width", type=int, default=320)
    parser.add_argument("--crop-size", metavar="WIDTHxHEIGHT")
    parser.add_argument("--center-start", metavar="X,Y")
    parser.add_argument("--center-end", metavar="X,Y")
    return parser.parse_args()


def extract_frames(
    video: Path,
    directory: Path,
    start: float,
    duration: float,
    fps: float,
) -> list[Path]:
    pattern = directory / "frame-%03d.png"
    subprocess.run(
        [
            "ffmpeg",
            "-hide_banner",
            "-loglevel",
            "error",
            "-ss",
            f"{start:.6f}",
            "-i",
            str(video),
            "-t",
            f"{duration:.6f}",
            "-vf",
            f"fps={fps}",
            "-vsync",
            "0",
            str(pattern),
        ],
        check=True,
    )
    return sorted(directory.glob("frame-*.png"))


def make_sheet(
    frame_paths: list[Path],
    output: Path,
    start: float,
    fps: float,
    columns: int,
    width: int,
    crop_size: tuple[int, int] | None,
    center_start: tuple[float, float] | None,
    center_end: tuple[float, float] | None,
) -> None:
    if not frame_paths:
        raise RuntimeError("ffmpeg produced no frames")

    with Image.open(frame_paths[0]) as first:
        aspect_ratio = (
            crop_size[1] / crop_size[0]
            if crop_size is not None
            else first.height / first.width
        )
    image_height = round(width * aspect_ratio)
    label_height = 30
    cell_height = image_height + label_height
    rows = (len(frame_paths) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * width, rows * cell_height), "#17191c")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=18)

    for index, path in enumerate(frame_paths):
        with Image.open(path) as source:
            frame = source.convert("RGB")
            if crop_size is not None:
                if center_start is None or center_end is None:
                    raise ValueError(
                        "--crop-size requires --center-start and --center-end"
                    )
                progress = (
                    index / (len(frame_paths) - 1)
                    if len(frame_paths) > 1
                    else 0.0
                )
                center_x = center_start[0] + (
                    center_end[0] - center_start[0]
                ) * progress
                center_y = center_start[1] + (
                    center_end[1] - center_start[1]
                ) * progress
                crop_width, crop_height = crop_size
                frame = frame.crop(
                    (
                        round(center_x - crop_width / 2),
                        round(center_y - crop_height / 2),
                        round(center_x + crop_width / 2),
                        round(center_y + crop_height / 2),
                    )
                )
            frame.thumbnail((width, image_height), Image.Resampling.LANCZOS)
        column = index % columns
        row = index // columns
        left = column * width
        top = row * cell_height
        sheet.paste(frame, (left, top))
        timestamp = start + index / fps
        label = f"{index:02d}   {timestamp:.3f}s"
        draw.rectangle(
            (left, top + image_height, left + width, top + cell_height),
            fill="#17191c",
        )
        draw.text(
            (left + 8, top + image_height + 5),
            label,
            fill="#f4f4f4",
            font=font,
        )

    output.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(output, quality=95)


def main() -> None:
    args = parse_args()
    crop_size = (
        tuple(int(value) for value in args.crop_size.lower().split("x"))
        if args.crop_size
        else None
    )
    center_start = (
        tuple(float(value) for value in args.center_start.split(","))
        if args.center_start
        else None
    )
    center_end = (
        tuple(float(value) for value in args.center_end.split(","))
        if args.center_end
        else None
    )
    if crop_size is not None and len(crop_size) != 2:
        raise ValueError("--crop-size must be WIDTHxHEIGHT")
    if center_start is not None and len(center_start) != 2:
        raise ValueError("--center-start must be X,Y")
    if center_end is not None and len(center_end) != 2:
        raise ValueError("--center-end must be X,Y")
    with tempfile.TemporaryDirectory(prefix="petsdesk-walk-analysis-") as tmp:
        frame_paths = extract_frames(
            args.video,
            Path(tmp),
            args.start,
            args.duration,
            args.fps,
        )
        make_sheet(
            frame_paths,
            args.output,
            args.start,
            args.fps,
            args.columns,
            args.width,
            crop_size,
            center_start,
            center_end,
        )


if __name__ == "__main__":
    main()
