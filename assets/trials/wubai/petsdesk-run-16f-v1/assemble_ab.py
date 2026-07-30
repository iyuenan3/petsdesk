#!/usr/bin/env python3
"""Assemble Wubai's 8-key/8-midpoint run A/B preview."""

from __future__ import annotations

import json
import shutil
from pathlib import Path
from statistics import mean

from PIL import Image, ImageChops, ImageDraw, ImageStat


ROOT = Path(__file__).resolve().parent
KEY_DIR = ROOT / "frames" / "keys"
MID_DIR = ROOT / "frames" / "midpoints-extracted" / "running-right"
CANDIDATE_DIR = ROOT / "frames" / "candidate-16"
PREVIEW_DIR = ROOT / "previews"
QA_DIR = ROOT / "qa"

CELL_SIZE = (192, 208)
TICK_MS = 66
BACKGROUND = (31, 36, 43, 255)


def load_frames(directory: Path, count: int) -> list[Image.Image]:
    frames: list[Image.Image] = []
    for index in range(count):
        path = directory / f"{index:02d}.png"
        image = Image.open(path).convert("RGBA")
        if image.size != CELL_SIZE:
            raise ValueError(f"{path} is {image.size}; expected {CELL_SIZE}")
        frames.append(image)
    return frames


def flatten(image: Image.Image, scale: int = 2) -> Image.Image:
    canvas = Image.new("RGBA", image.size, BACKGROUND)
    canvas.alpha_composite(image)
    if scale != 1:
        canvas = canvas.resize(
            (canvas.width * scale, canvas.height * scale),
            Image.Resampling.LANCZOS,
        )
    return canvas.convert("RGB")


def save_gif(frames: list[Image.Image], path: Path, duration: int) -> None:
    flattened = [flatten(frame) for frame in frames]
    flattened[0].save(
        path,
        save_all=True,
        append_images=flattened[1:],
        duration=duration,
        loop=0,
        optimize=False,
    )


def side_by_side_frames(
    keys: list[Image.Image], candidate: list[Image.Image]
) -> list[Image.Image]:
    output: list[Image.Image] = []
    for tick, candidate_frame in enumerate(candidate):
        key_frame = keys[tick // 2]
        left = flatten(key_frame)
        right = flatten(candidate_frame)
        canvas = Image.new("RGB", (left.width + right.width + 24, left.height + 48), (20, 24, 29))
        canvas.paste(left, (0, 48))
        canvas.paste(right, (left.width + 24, 48))
        draw = ImageDraw.Draw(canvas)
        draw.text((12, 14), "A  8 unique frames", fill=(235, 239, 244))
        draw.text((left.width + 36, 14), "B  16 unique frames", fill=(235, 239, 244))
        output.append(canvas)
    return output


def save_contact_sheet(candidate: list[Image.Image], path: Path) -> None:
    canvas = Image.new("RGBA", (CELL_SIZE[0] * 8, CELL_SIZE[1] * 2), BACKGROUND)
    draw = ImageDraw.Draw(canvas)
    for index, frame in enumerate(candidate):
        column = index % 8
        row = index // 8
        x = column * CELL_SIZE[0]
        y = row * CELL_SIZE[1]
        canvas.alpha_composite(frame, (x, y))
        draw.text((x + 5, y + 5), f"{index:02d}", fill=(255, 255, 255, 255))
    canvas.convert("RGB").save(path)


def frame_metrics(frame: Image.Image, index: int) -> dict[str, object]:
    alpha = frame.getchannel("A")
    bbox = alpha.getbbox()
    histogram = alpha.histogram()
    area = sum(histogram[1:])
    return {
        "index": index,
        "bbox": list(bbox) if bbox else None,
        "alpha_pixels": area,
    }


def continuity_metrics(frames: list[Image.Image]) -> dict[str, object]:
    differences: list[float] = []
    area_ratios: list[float] = []
    for index, frame in enumerate(frames):
        next_frame = frames[(index + 1) % len(frames)]
        difference = ImageChops.difference(frame, next_frame)
        differences.append(sum(ImageStat.Stat(difference).mean) / 4)
        frame_area = sum(frame.getchannel("A").histogram()[1:])
        next_area = sum(next_frame.getchannel("A").histogram()[1:])
        area_ratios.append(max(frame_area, next_area) / max(1, min(frame_area, next_area)))
    return {
        "adjacent_pixel_difference_mean": round(mean(differences), 2),
        "adjacent_pixel_difference_max": round(max(differences), 2),
        "adjacent_pixel_differences": [round(value, 2) for value in differences],
        "adjacent_area_ratio_mean": round(mean(area_ratios), 3),
        "adjacent_area_ratio_max": round(max(area_ratios), 3),
    }


def main() -> None:
    CANDIDATE_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    QA_DIR.mkdir(parents=True, exist_ok=True)

    keys = load_frames(KEY_DIR, 8)
    midpoints = load_frames(MID_DIR, 8)
    candidate: list[Image.Image] = []

    for index, (key, midpoint) in enumerate(zip(keys, midpoints)):
        key_path = CANDIDATE_DIR / f"{index * 2:02d}.png"
        midpoint_path = CANDIDATE_DIR / f"{index * 2 + 1:02d}.png"
        shutil.copy2(KEY_DIR / f"{index:02d}.png", key_path)
        shutil.copy2(MID_DIR / f"{index:02d}.png", midpoint_path)
        candidate.extend((key, midpoint))

    save_gif(keys, PREVIEW_DIR / "running-right-8-uniform.gif", TICK_MS * 2)
    save_gif(candidate, PREVIEW_DIR / "running-right-16-uniform.gif", TICK_MS)

    comparison = side_by_side_frames(keys, candidate)
    comparison[0].save(
        PREVIEW_DIR / "running-right-ab.gif",
        save_all=True,
        append_images=comparison[1:],
        duration=TICK_MS,
        loop=0,
        optimize=False,
    )
    save_contact_sheet(candidate, QA_DIR / "candidate-16-contact-sheet.jpg")

    report = {
        "ok": True,
        "key_frames": 8,
        "midpoint_frames": 8,
        "candidate_frames": 16,
        "cycle_duration_ms": TICK_MS * 16,
        "a_frame_duration_ms": TICK_MS * 2,
        "b_frame_duration_ms": TICK_MS,
        "derivation": "K0 M0 K1 M1 K2 M2 K3 M3 K4 M4 K5 M5 K6 M6 K7 M7",
        "optical_flow": False,
        "crossfade": False,
        "continuity": {
            "a_8_frames": continuity_metrics(keys),
            "b_16_frames": continuity_metrics(candidate),
        },
        "candidate_metrics": [
            frame_metrics(frame, index) for index, frame in enumerate(candidate)
        ],
    }
    (QA_DIR / "ab-report.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
