#!/usr/bin/env python3
"""Render constant-duration cyclic candidates from the measured phase subsets."""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parent
SOURCE_DIR = ROOT / "frames-seam-fixed"
ANALYSIS = ROOT / "qa" / "temporal-sampling-analysis.json"
QA_DIR = ROOT / "qa"
PREVIEW_DIR = ROOT / "previews"
CELL_WIDTH = 192
CELL_HEIGHT = 208

CANDIDATES = {
    10: 100,
    12: 80,
}


def flatten(frame: Image.Image, scale: int = 2) -> Image.Image:
    background = Image.new("RGBA", frame.size, (31, 36, 43, 255))
    background.alpha_composite(frame)
    return background.resize(
        (frame.width * scale, frame.height * scale),
        Image.Resampling.LANCZOS,
    ).convert("RGB")


def save_gif(frames: list[Image.Image], output: Path, duration_ms: int) -> None:
    flattened = [flatten(frame) for frame in frames]
    flattened[0].save(
        output,
        save_all=True,
        append_images=flattened[1:],
        duration=duration_ms,
        loop=0,
        optimize=False,
    )


def save_contact_sheet(
    frames: list[Image.Image],
    source_indices: list[int],
    output: Path,
) -> None:
    canvas = Image.new(
        "RGBA",
        (CELL_WIDTH * len(frames), CELL_HEIGHT),
        (31, 36, 43, 255),
    )
    draw = ImageDraw.Draw(canvas)
    for index, (frame, source_index) in enumerate(zip(frames, source_indices)):
        x = index * CELL_WIDTH
        canvas.alpha_composite(frame, (x, 0))
        draw.text(
            (x + 5, 5),
            f"{index:02d} <- src {source_index:02d}",
            fill=(255, 255, 255, 255),
        )
    canvas.convert("RGB").save(output, quality=94)


def save_original_vs_12(
    original: list[Image.Image],
    candidate: list[Image.Image],
    output: Path,
) -> None:
    """Compare equal 960ms cycles on a shared 20ms review clock."""

    frames: list[Image.Image] = []
    for tick in range(48):
        original_frame = flatten(original[tick // 3])
        candidate_frame = flatten(candidate[tick // 4])
        canvas = Image.new(
            "RGB",
            (original_frame.width + candidate_frame.width, original_frame.height),
            (31, 36, 43),
        )
        canvas.paste(original_frame, (0, 0))
        canvas.paste(candidate_frame, (original_frame.width, 0))
        draw = ImageDraw.Draw(canvas)
        draw.text((10, 10), "16F / 60MS", fill=(255, 255, 255))
        draw.text(
            (original_frame.width + 10, 10),
            "12F / 80MS",
            fill=(255, 255, 255),
        )
        frames.append(canvas)
    frames[0].save(
        output,
        save_all=True,
        append_images=frames[1:],
        duration=20,
        loop=0,
        optimize=False,
    )


def main() -> None:
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    QA_DIR.mkdir(parents=True, exist_ok=True)
    analysis = json.loads(ANALYSIS.read_text(encoding="utf-8"))
    original = [
        Image.open(SOURCE_DIR / f"{index:02d}.png").convert("RGBA")
        for index in range(16)
    ]
    result: dict[str, object] = {
        "source": str(SOURCE_DIR),
        "source_cycle_duration_ms": 960,
        "candidates": {},
    }
    rendered: dict[int, list[Image.Image]] = {}

    for frame_count, duration_ms in CANDIDATES.items():
        candidate_data = analysis["best_by_frame_count"][str(frame_count)]
        source_indices = candidate_data["selection"]
        frames = [original[index].copy() for index in source_indices]
        rendered[frame_count] = frames
        output_dir = ROOT / f"frames-temporal-{frame_count}"
        output_dir.mkdir(parents=True, exist_ok=True)
        for output_index, frame in enumerate(frames):
            frame.save(output_dir / f"{output_index:02d}.png")
        (output_dir / "source-map.json").write_text(
            json.dumps(
                {
                    "source_indices": source_indices,
                    "frame_duration_ms": duration_ms,
                    "cycle_duration_ms": frame_count * duration_ms,
                },
                ensure_ascii=False,
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )
        save_gif(
            frames,
            PREVIEW_DIR / f"running-right-temporal-{frame_count}f.gif",
            duration_ms,
        )
        save_contact_sheet(
            frames,
            source_indices,
            QA_DIR / f"temporal-{frame_count}f-contact-sheet.jpg",
        )
        result["candidates"][str(frame_count)] = {
            **candidate_data,
            "frame_duration_ms": duration_ms,
            "cycle_duration_ms": frame_count * duration_ms,
        }

    save_original_vs_12(
        original,
        rendered[12],
        PREVIEW_DIR / "running-right-temporal-16f-vs-12f.gif",
    )
    (QA_DIR / "temporal-resampling-report.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        json.dumps(
            {
                "ok": True,
                "primary": result["candidates"]["12"],
                "diagnostic": result["candidates"]["10"],
            }
        )
    )


if __name__ == "__main__":
    main()
