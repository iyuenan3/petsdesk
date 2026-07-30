#!/usr/bin/env python3
"""Render synchronized v2/v4 running-cycle comparison."""

from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parent
V2_FRAMES = ROOT.parent / "petsdesk-run-16f-v2-full-cycle" / "frames-seam-fixed"
V4_FRAMES = ROOT / "frames"
OUTPUT = ROOT / "previews" / "running-right-v2-vs-motion-transfer-v4.gif"
TICK_MS = 60


def flatten(frame: Image.Image, scale: int = 2) -> Image.Image:
    background = Image.new("RGBA", frame.size, (31, 36, 43, 255))
    background.alpha_composite(frame)
    return background.resize(
        (frame.width * scale, frame.height * scale),
        Image.Resampling.LANCZOS,
    ).convert("RGB")


def main() -> None:
    frames: list[Image.Image] = []
    for index in range(16):
        v2 = flatten(Image.open(V2_FRAMES / f"{index:02d}.png").convert("RGBA"))
        v4 = flatten(Image.open(V4_FRAMES / f"{index:02d}.png").convert("RGBA"))
        canvas = Image.new("RGB", (v2.width + v4.width, v2.height), (31, 36, 43))
        canvas.paste(v2, (0, 0))
        canvas.paste(v4, (v2.width, 0))
        draw = ImageDraw.Draw(canvas)
        draw.text((10, 10), "V2 GENERATED POSES", fill=(255, 255, 255))
        draw.text(
            (v2.width + 10, 10),
            "V4 MOTION TEMPLATE",
            fill=(255, 255, 255),
        )
        frames.append(canvas)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    frames[0].save(
        OUTPUT,
        save_all=True,
        append_images=frames[1:],
        duration=TICK_MS,
        loop=0,
        optimize=False,
    )
    print(OUTPUT)


if __name__ == "__main__":
    main()
