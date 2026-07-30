#!/usr/bin/env python3
"""Stabilize the 15 -> 00 seam without duplicating or blending gait phases."""

from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

from extract_cycle import (
    CELL_HEIGHT,
    CELL_WIDTH,
    SOURCE,
    TICK_MS,
    continuity_metrics,
    group_grid_cells,
    group_image,
    remove_chroma,
)


ROOT = Path(__file__).resolve().parent
SOURCE_FRAMES_DIR = ROOT / "frames"
FIXED_FRAMES_DIR = ROOT / "frames-seam-fixed"
QA_DIR = ROOT / "qa"
PREVIEW_DIR = ROOT / "previews"
EXTRACTION_REPORT = QA_DIR / "extraction-report.json"
SEAM_REPORT = QA_DIR / "seam-correction-report.json"


def alpha_bbox(frame: Image.Image) -> tuple[int, int, int, int]:
    bbox = frame.getchannel("A").getbbox()
    if bbox is None:
        raise ValueError("empty frame")
    return bbox


def bbox_metrics(frame: Image.Image) -> dict[str, object]:
    left, top, right, bottom = alpha_bbox(frame)
    return {
        "bbox": [left, top, right, bottom],
        "size": [right - left, bottom - top],
        "center": [round((left + right) / 2, 2), round((top + bottom) / 2, 2)],
        "baseline": bottom,
    }


def touches_edge(frame: Image.Image) -> bool:
    alpha = frame.getchannel("A")
    width, height = alpha.size
    return any(
        crop.getbbox() is not None
        for crop in (
            alpha.crop((0, 0, width, 2)),
            alpha.crop((0, height - 2, width, height)),
            alpha.crop((0, 0, 2, height)),
            alpha.crop((width - 2, 0, width, height)),
        )
    )


def flatten(frame: Image.Image, scale: int = 2) -> Image.Image:
    background = Image.new("RGBA", frame.size, (31, 36, 43, 255))
    background.alpha_composite(frame)
    return background.resize(
        (frame.width * scale, frame.height * scale),
        Image.Resampling.LANCZOS,
    ).convert("RGB")


def render_source_pose(
    source: Image.Image,
    group: list[dict[str, object]],
    scale: float,
    center_x: float,
    baseline: int,
) -> Image.Image:
    pose, _ = group_image(source, group)
    resized = pose.resize(
        (
            max(1, round(pose.width * scale)),
            max(1, round(pose.height * scale)),
        ),
        Image.Resampling.LANCZOS,
    )
    left = round(center_x - resized.width / 2)
    top = baseline - resized.height
    output = Image.new("RGBA", (CELL_WIDTH, CELL_HEIGHT), (0, 0, 0, 0))
    output.alpha_composite(resized, (left, top))
    return output


def shifted(frame: Image.Image, dx: int, dy: int) -> Image.Image:
    output = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    output.alpha_composite(frame, (dx, dy))
    return output


def save_gif(frames: list[Image.Image], output: Path) -> None:
    flattened = [flatten(frame) for frame in frames]
    flattened[0].save(
        output,
        save_all=True,
        append_images=flattened[1:],
        duration=TICK_MS,
        loop=0,
        optimize=False,
    )


def save_comparison_gif(
    original: list[Image.Image], corrected: list[Image.Image], output: Path
) -> None:
    frames: list[Image.Image] = []
    for before, after in zip(original, corrected):
        left = flatten(before)
        right = flatten(after)
        canvas = Image.new("RGB", (left.width + right.width, left.height), (31, 36, 43))
        canvas.paste(left, (0, 0))
        canvas.paste(right, (left.width, 0))
        draw = ImageDraw.Draw(canvas)
        draw.text((10, 10), "BEFORE", fill=(255, 255, 255))
        draw.text((left.width + 10, 10), "AFTER", fill=(255, 255, 255))
        frames.append(canvas)
    frames[0].save(
        output,
        save_all=True,
        append_images=frames[1:],
        duration=TICK_MS,
        loop=0,
        optimize=False,
    )


def save_seam_sheet(
    original: list[Image.Image], corrected: list[Image.Image], output: Path
) -> None:
    indices = [14, 15, 0, 1]
    canvas = Image.new(
        "RGBA",
        (CELL_WIDTH * len(indices), CELL_HEIGHT * 2),
        (31, 36, 43, 255),
    )
    draw = ImageDraw.Draw(canvas)
    for column, index in enumerate(indices):
        x = column * CELL_WIDTH
        canvas.alpha_composite(original[index], (x, 0))
        canvas.alpha_composite(corrected[index], (x, CELL_HEIGHT))
        draw.text((x + 5, 5), f"before {index:02d}", fill=(255, 255, 255, 255))
        draw.text(
            (x + 5, CELL_HEIGHT + 5),
            f"after {index:02d}",
            fill=(255, 255, 255, 255),
        )
    canvas.convert("RGB").save(output, quality=94)


def main() -> None:
    FIXED_FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    QA_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

    original = [
        Image.open(SOURCE_FRAMES_DIR / f"{index:02d}.png").convert("RGBA")
        for index in range(16)
    ]
    extraction = json.loads(EXTRACTION_REPORT.read_text(encoding="utf-8"))
    shared_scale = float(extraction["registration"]["shared_scale"])

    metrics_00 = bbox_metrics(original[0])
    metrics_14 = bbox_metrics(original[14])
    metrics_15 = bbox_metrics(original[15])
    width_ratio = metrics_00["size"][0] / metrics_15["size"][0]
    height_ratio = metrics_00["size"][1] / metrics_15["size"][1]
    scale_15 = math.sqrt(width_ratio * height_ratio)
    scale_14 = 1.0 + (scale_15 - 1.0) * 0.5
    target_center_x = metrics_00["center"][0]
    target_baseline = metrics_00["baseline"]

    with Image.open(SOURCE) as opened:
        source = remove_chroma(opened)
    groups = group_grid_cells(source)

    corrected = [frame.copy() for frame in original]
    corrected[14] = render_source_pose(
        source,
        groups[14],
        shared_scale * scale_14,
        target_center_x,
        target_baseline,
    )
    corrected[15] = render_source_pose(
        source,
        groups[15],
        shared_scale * scale_15,
        target_center_x,
        target_baseline,
    )
    frame_01_shift = target_baseline - bbox_metrics(original[1])["baseline"]
    corrected[1] = shifted(original[1], 0, frame_01_shift)

    for index, frame in enumerate(corrected):
        frame.save(FIXED_FRAMES_DIR / f"{index:02d}.png")

    save_gif(
        original,
        PREVIEW_DIR / "running-right-16-full-cycle-original.gif",
    )
    save_gif(
        corrected,
        PREVIEW_DIR / "running-right-16-full-cycle-seam-fixed.gif",
    )
    save_comparison_gif(
        original,
        corrected,
        PREVIEW_DIR / "running-right-16-full-cycle-before-after.gif",
    )
    save_seam_sheet(original, corrected, QA_DIR / "seam-before-after.jpg")

    original_continuity = continuity_metrics(original)
    corrected_continuity = continuity_metrics(corrected)
    edge_frames = [
        index for index, frame in enumerate(corrected) if touches_edge(frame)
    ]
    report = {
        "ok": not edge_frames,
        "method": "distributed cyclic anchor correction without duplicated or blended phases",
        "edge_frames": edge_frames,
        "target_anchor": {
            "center_x": target_center_x,
            "baseline": target_baseline,
        },
        "corrections": {
            "14": {
                "scale_multiplier": round(scale_14, 5),
                "baseline": target_baseline,
            },
            "15": {
                "scale_multiplier": round(scale_15, 5),
                "baseline": target_baseline,
            },
            "01": {
                "translation": [0, frame_01_shift],
                "baseline": target_baseline,
            },
        },
        "before": {
            "frames": {
                str(index): bbox_metrics(original[index])
                for index in (14, 15, 0, 1)
            },
            "continuity": original_continuity,
        },
        "after": {
            "frames": {
                str(index): bbox_metrics(corrected[index])
                for index in (14, 15, 0, 1)
            },
            "continuity": corrected_continuity,
        },
    }
    SEAM_REPORT.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        json.dumps(
            {
                "ok": not edge_frames,
                "edge_frames": edge_frames,
                "before_baseline_delta": abs(
                    metrics_15["baseline"] - metrics_00["baseline"]
                ),
                "after_baseline_delta": abs(
                    bbox_metrics(corrected[15])["baseline"]
                    - bbox_metrics(corrected[0])["baseline"]
                ),
                "before_seam_difference": original_continuity[
                    "loop_seam_difference"
                ],
                "after_seam_difference": corrected_continuity[
                    "loop_seam_difference"
                ],
            }
        )
    )


if __name__ == "__main__":
    main()
