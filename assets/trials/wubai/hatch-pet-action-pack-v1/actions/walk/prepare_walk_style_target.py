#!/usr/bin/env python3
"""Place one real-motion alpha cutout on a clean style-transfer canvas."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--size", type=int, default=1024)
    parser.add_argument("--key", default="#00FFFF")
    args = parser.parse_args()

    with Image.open(args.input) as opened:
        source = opened.convert("RGBA")
    bounds = source.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError(f"no foreground in {args.input}")
    crop = source.crop(bounds)

    maximum = (round(args.size * 0.86), round(args.size * 0.72))
    scale = min(maximum[0] / crop.width, maximum[1] / crop.height)
    crop = crop.resize(
        (
            max(1, round(crop.width * scale)),
            max(1, round(crop.height * scale)),
        ),
        Image.Resampling.LANCZOS,
    )
    canvas = Image.new("RGBA", (args.size, args.size), args.key)
    left = round((args.size - crop.width) / 2)
    baseline = round(args.size * 0.86)
    top = baseline - crop.height
    canvas.alpha_composite(crop, (left, top))

    args.output.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(args.output)


if __name__ == "__main__":
    main()
