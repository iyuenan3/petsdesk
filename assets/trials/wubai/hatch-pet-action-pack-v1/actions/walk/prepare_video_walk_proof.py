#!/usr/bin/env python3
"""Normalize real-video foreground cutouts into a desktop-pet walk proof."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image, ImageFilter


CANVAS_SIZE = (192, 208)
TARGET_HEIGHT = 146
TARGET_BASELINE = 198


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--edge-contract", type=int, default=2)
    return parser.parse_args()


def refine_alpha(alpha: Image.Image, edge_contract: int) -> Image.Image:
    if edge_contract > 0:
        alpha = alpha.filter(ImageFilter.MinFilter(edge_contract * 2 + 1))
    return alpha.point(
        lambda value: (
            0
            if value <= 24
            else 255
            if value >= 232
            else round((value - 24) * 255 / 208)
        )
    )


def main() -> None:
    args = parse_args()
    paths = sorted(
        path
        for path in args.input.glob("*.png")
        if path.stem.isdigit()
    )
    if not paths:
        raise ValueError(f"no PNG frames in {args.input}")

    args.output.mkdir(parents=True, exist_ok=True)
    for old_frame in args.output.glob("*.png"):
        old_frame.unlink()

    prepared: list[tuple[Path, Image.Image, tuple[int, int, int, int]]] = []
    for path in paths:
        with Image.open(path) as opened:
            source = opened.convert("RGBA")
        source.putalpha(
            refine_alpha(source.getchannel("A"), args.edge_contract)
        )
        bounds = source.getchannel("A").getbbox()
        if bounds is None:
            raise ValueError(f"empty foreground in {path}")
        prepared.append((path, source, bounds))

    shared_scale = min(
        (CANVAS_SIZE[0] - 8)
        / max(bounds[2] - bounds[0] for _path, _source, bounds in prepared),
        TARGET_HEIGHT
        / max(bounds[3] - bounds[1] for _path, _source, bounds in prepared),
    )

    records: list[dict[str, object]] = []
    for index, (path, source, bounds) in enumerate(prepared):
        crop = source.crop(bounds)
        target_size = (
            max(1, round(crop.width * shared_scale)),
            max(1, round(crop.height * shared_scale)),
        )
        resized = crop.resize(target_size, Image.Resampling.LANCZOS)

        left = round((CANVAS_SIZE[0] - resized.width) / 2)
        top = TARGET_BASELINE - resized.height
        frame = Image.new("RGBA", CANVAS_SIZE, (0, 0, 0, 0))
        frame.alpha_composite(resized, (left, top))
        output_path = args.output / f"{index:02d}.png"
        frame.save(output_path)
        records.append(
            {
                "index": index,
                "source": str(path),
                "sourceBounds": list(bounds),
                "targetSize": list(target_size),
                "targetPosition": [left, top],
            }
        )

    report = {
        "ok": True,
        "frameCount": len(records),
        "canvas": list(CANVAS_SIZE),
        "targetHeight": TARGET_HEIGHT,
        "targetBaseline": TARGET_BASELINE,
        "edgeContractPixelsAtSource": args.edge_contract,
        "sharedScale": round(shared_scale, 6),
        "frames": records,
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    main()
