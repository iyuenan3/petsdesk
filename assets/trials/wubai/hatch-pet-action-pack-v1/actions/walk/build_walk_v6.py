#!/usr/bin/env python3
"""Build the eye-level 13-frame Wubai walk cycle from whole-body renders."""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from statistics import mean

from PIL import Image, ImageChops, ImageDraw, ImageStat


CANVAS_SIZE = (192, 208)
TARGET_BASELINE = 198
TARGET_HEIGHT = 188
KEY = (0, 255, 255)
KEY_THRESHOLD = 96.0


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--frames", type=Path, required=True)
    parser.add_argument("--qa", type=Path, required=True)
    parser.add_argument("--fps", type=float, default=12.0)
    return parser.parse_args()


def color_distance(
    left: tuple[int, int, int],
    right: tuple[int, int, int],
) -> float:
    return math.sqrt(
        sum((left[index] - right[index]) ** 2 for index in range(3))
    )


def remove_chroma(image: Image.Image) -> Image.Image:
    rgba = image.convert("RGBA")
    pixels = rgba.load()
    for y in range(rgba.height):
        for x in range(rgba.width):
            red, green, blue, _alpha = pixels[x, y]
            if color_distance((red, green, blue), KEY) <= KEY_THRESHOLD:
                pixels[x, y] = (0, 0, 0, 0)
    return rgba


def normalize_frames(
    sources: list[tuple[Path, Image.Image]],
) -> tuple[list[Image.Image], dict[str, object]]:
    bounds: list[tuple[int, int, int, int]] = []
    for path, image in sources:
        bbox = image.getchannel("A").getbbox()
        if bbox is None:
            raise ValueError(f"no foreground after chroma removal: {path}")
        bounds.append(bbox)

    max_width = max(bbox[2] - bbox[0] for bbox in bounds)
    max_height = max(bbox[3] - bbox[1] for bbox in bounds)
    shared_scale = min(
        (CANVAS_SIZE[0] - 8) / max_width,
        TARGET_HEIGHT / max_height,
    )

    frames: list[Image.Image] = []
    placements: list[dict[str, object]] = []
    for index, ((path, image), bbox) in enumerate(zip(sources, bounds)):
        crop = image.crop(bbox)
        target_size = (
            max(1, round(crop.width * shared_scale)),
            max(1, round(crop.height * shared_scale)),
        )
        resized = crop.resize(target_size, Image.Resampling.LANCZOS)
        left = round((CANVAS_SIZE[0] - resized.width) / 2)
        top = TARGET_BASELINE - resized.height
        frame = Image.new("RGBA", CANVAS_SIZE, (0, 0, 0, 0))
        frame.alpha_composite(resized, (left, top))
        frames.append(frame)
        placements.append(
            {
                "index": index,
                "source": str(path),
                "sourceBounds": list(bbox),
                "targetSize": list(target_size),
                "targetPosition": [left, top],
            }
        )

    return frames, {
        "sharedScale": round(shared_scale, 6),
        "placements": placements,
    }


def continuity_metrics(frames: list[Image.Image]) -> dict[str, object]:
    differences: list[float] = []
    area_ratios: list[float] = []
    for index, frame in enumerate(frames):
        next_frame = frames[(index + 1) % len(frames)]
        difference = ImageChops.difference(frame, next_frame)
        differences.append(sum(ImageStat.Stat(difference).mean) / 4)
        area = sum(frame.getchannel("A").histogram()[1:])
        next_area = sum(next_frame.getchannel("A").histogram()[1:])
        area_ratios.append(
            max(area, next_area) / max(1, min(area, next_area))
        )
    return {
        "adjacentPixelDifferenceMean": round(mean(differences), 2),
        "adjacentPixelDifferenceMax": round(max(differences), 2),
        "adjacentPixelDifferences": [
            round(value, 2) for value in differences
        ],
        "loopSeamDifference": round(differences[-1], 2),
        "adjacentAreaRatioMean": round(mean(area_ratios), 3),
        "adjacentAreaRatioMax": round(max(area_ratios), 3),
    }


def flatten(frame: Image.Image, scale: int = 2) -> Image.Image:
    background = Image.new("RGBA", frame.size, (31, 36, 43, 255))
    background.alpha_composite(frame)
    return background.resize(
        (frame.width * scale, frame.height * scale),
        Image.Resampling.LANCZOS,
    ).convert("RGB")


def save_contact_sheet(
    frames: list[Image.Image],
    output: Path,
) -> None:
    columns = 7
    rows = math.ceil(len(frames) / columns)
    canvas = Image.new(
        "RGBA",
        (CANVAS_SIZE[0] * columns, CANVAS_SIZE[1] * rows),
        (31, 36, 43, 255),
    )
    draw = ImageDraw.Draw(canvas)
    for index, frame in enumerate(frames):
        x = (index % columns) * CANVAS_SIZE[0]
        y = (index // columns) * CANVAS_SIZE[1]
        canvas.alpha_composite(frame, (x, y))
        draw.text((x + 5, y + 5), f"{index:02d}", fill=(255, 255, 255, 255))
    canvas.convert("RGB").save(output, quality=94)


def main() -> None:
    args = parse_args()
    if args.fps <= 0:
        raise ValueError("--fps must be positive")

    paths = sorted(
        path
        for path in args.input.glob("*.png")
        if path.stem.isdigit()
    )
    if len(paths) != 13:
        raise ValueError(f"expected 13 numbered PNG files, found {len(paths)}")

    sources: list[tuple[Path, Image.Image]] = []
    for path in paths:
        with Image.open(path) as opened:
            sources.append((path, remove_chroma(opened)))

    frames, registration = normalize_frames(sources)
    args.frames.mkdir(parents=True, exist_ok=True)
    args.qa.mkdir(parents=True, exist_ok=True)
    for old_frame in args.frames.glob("*.png"):
        old_frame.unlink()
    for index, frame in enumerate(frames):
        frame.save(args.frames / f"{index:02d}.png")

    duration_ms = round(1000 / args.fps)
    flattened = [flatten(frame) for frame in frames]
    preview_path = args.qa / "wubai-walk-v6-eye-level-13f-12fps.gif"
    flattened[0].save(
        preview_path,
        save_all=True,
        append_images=flattened[1:],
        duration=duration_ms,
        loop=0,
        optimize=False,
    )
    save_contact_sheet(
        frames,
        args.qa / "wubai-walk-v6-eye-level-13f-contact-sheet.jpg",
    )

    edge_frames: list[int] = []
    for index, frame in enumerate(frames):
        alpha = frame.getchannel("A")
        if (
            alpha.crop((0, 0, CANVAS_SIZE[0], 2)).getbbox()
            or alpha.crop(
                (0, CANVAS_SIZE[1] - 2, CANVAS_SIZE[0], CANVAS_SIZE[1])
            ).getbbox()
            or alpha.crop((0, 0, 2, CANVAS_SIZE[1])).getbbox()
            or alpha.crop(
                (CANVAS_SIZE[0] - 2, 0, CANVAS_SIZE[0], CANVAS_SIZE[1])
            ).getbbox()
        ):
            edge_frames.append(index)

    report = {
        "ok": not edge_frames,
        "frameCount": len(frames),
        "frameSize": list(CANVAS_SIZE),
        "fps": args.fps,
        "frameDurationMs": duration_ms,
        "cycleDurationMs": duration_ms * len(frames),
        "view": "eye-level right-facing side profile",
        "rendering": "whole-body Hatch Pet frame generation",
        "edgeFrames": edge_frames,
        "registration": registration,
        "continuity": continuity_metrics(frames),
        "preview": str(preview_path),
    }
    (args.qa / "review.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    main()
