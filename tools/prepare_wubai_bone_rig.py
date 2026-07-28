#!/usr/bin/env python3
"""Extract the approved Wubai rig sheet into transparent sprite components.

The source image deliberately uses a flat chroma-key background because soft
fur does not survive a hard rectangular crop. This script removes the key,
decontaminates anti-aliased edge pixels, crops the seven expected components,
and records their geometry for the Blender walk-cycle experiment.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


# Regions are intentionally broad. They isolate connected artwork before the
# alpha bounds are tightened, so a few stray whisker pixels cannot merge two
# neighboring rig parts.
COMPONENT_REGIONS = {
    "head": (0, 150, 370, 540),
    "body": (370, 30, 1190, 560),
    "tail": (1190, 0, 1536, 560),
    "near_fore": (160, 540, 470, 1000),
    "far_fore": (440, 540, 710, 1000),
    "far_hind": (710, 540, 1055, 1000),
    "near_hind": (1030, 540, 1370, 1000),
}


def remove_magenta_key(source: Image.Image) -> Image.Image:
    rgba = np.asarray(source.convert("RGBA"), dtype=np.float32)
    rgb = rgba[..., :3]

    # Image generation keeps the backdrop visually flat but may introduce
    # several RGB values around nominal #FF00FF. Detect the magenta hue rather
    # than requiring one exact byte triplet.
    red = rgb[..., 0]
    green = rgb[..., 1]
    blue = rgb[..., 2]
    magenta_purity = (
        np.minimum(red, blue)
        - green
        - np.abs(red - blue) * 0.5
    )
    hard_alpha = (
        (magenta_purity < 85.0)
        & (rgba[..., 3] > 127.0)
    ).astype(np.uint8)

    def propagate(
        colors: np.ndarray,
        valid: np.ndarray,
        eligible: np.ndarray,
        iterations: int,
    ) -> tuple[np.ndarray, np.ndarray]:
        height, width = valid.shape
        output = colors.copy()
        current_valid = valid.copy()
        for _ in range(iterations):
            color_sum = np.zeros_like(output)
            neighbor_count = np.zeros((height, width), dtype=np.float32)
            for dy, dx in (
                (-1, -1),
                (-1, 0),
                (-1, 1),
                (0, -1),
                (0, 1),
                (1, -1),
                (1, 0),
                (1, 1),
            ):
                shifted_valid = np.roll(
                    current_valid,
                    (dy, dx),
                    axis=(0, 1),
                )
                shifted_color = np.roll(output, (dy, dx), axis=(0, 1))
                if dy < 0:
                    shifted_valid[dy:] = False
                elif dy > 0:
                    shifted_valid[:dy] = False
                if dx < 0:
                    shifted_valid[:, dx:] = False
                elif dx > 0:
                    shifted_valid[:, :dx] = False
                color_sum += shifted_color * shifted_valid[..., None]
                neighbor_count += shifted_valid
            newly_valid = (
                eligible
                & (~current_valid)
                & (neighbor_count > 0)
            )
            output[newly_valid] = (
                color_sum[newly_valid]
                / neighbor_count[newly_valid][:, None]
            )
            current_valid |= newly_valid
        return output, current_valid

    foreground = hard_alpha.astype(bool)
    uncontaminated = foreground & (magenta_purity < 24.0)
    filled_rgb, _ = propagate(
        rgb,
        uncontaminated,
        foreground,
        iterations=14,
    )

    # Bleed foreground colors a few pixels into the transparent area. Blender
    # then interpolates fur-colored pixels at the alpha edge instead of the
    # discarded magenta key.
    filled_rgb, _ = propagate(
        filled_rgb,
        foreground,
        np.ones_like(foreground, dtype=bool),
        iterations=8,
    )

    # A sub-pixel alpha feather is enough because the source is rendered much
    # larger than its eventual 120pt desktop size.
    alpha_image = Image.fromarray(hard_alpha * 255, "L").filter(
        ImageFilter.GaussianBlur(radius=0.55)
    )
    output = np.empty_like(rgba)
    output[..., :3] = np.clip(filled_rgb, 0.0, 255.0)
    output[..., 3] = np.asarray(alpha_image, dtype=np.float32)
    return Image.fromarray(np.rint(output).astype(np.uint8), "RGBA")


def crop_component(
    keyed: Image.Image,
    region: tuple[int, int, int, int],
    padding: int = 12,
) -> tuple[Image.Image, tuple[int, int, int, int]]:
    left, top, right, bottom = region
    regional = keyed.crop(region)
    bounds = regional.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError(f"No visible pixels in region {region}")

    bound_left, bound_top, bound_right, bound_bottom = bounds
    bound_left = max(0, bound_left - padding)
    bound_top = max(0, bound_top - padding)
    bound_right = min(regional.width, bound_right + padding)
    bound_bottom = min(regional.height, bound_bottom + padding)
    sheet_bounds = (
        left + bound_left,
        top + bound_top,
        left + bound_right,
        top + bound_bottom,
    )
    return regional.crop(
        (bound_left, bound_top, bound_right, bound_bottom)
    ), sheet_bounds


def apply_alpha_mask(
    source: Image.Image,
    mask: Image.Image,
) -> Image.Image:
    rgba = np.asarray(source.convert("RGBA"), dtype=np.uint8).copy()
    source_alpha = rgba[..., 3].astype(np.uint16)
    mask_alpha = np.asarray(mask, dtype=np.uint16)
    rgba[..., 3] = ((source_alpha * mask_alpha) // 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def build_c1_layers(source_path: Path) -> dict[str, Image.Image]:
    """Split the approved C1 pose into overlapping identity-first layers.

    v25 kept C1's torso but animated four limbs from a separately generated
    rig sheet. Even with furry cuffs, the material and silhouette changed at
    every attachment. These masks instead keep C1 pixels on every visible
    limb. Each limb overlaps well inside the torso, so the body can hide its
    moving root without exposing a straight or circular internal cut.
    """

    source = Image.open(source_path).convert("RGBA")
    masks: dict[str, Image.Image] = {}

    core = Image.new("L", source.size, 0)
    ImageDraw.Draw(core).polygon(
        (
            (175, 285),
            (480, 285),
            (590, 365),
            (790, 365),
            (965, 375),
            (1040, 410),
            (1105, 470),
            (1130, 570),
            (1120, 680),
            (1095, 750),
            (1060, 795),
            (1010, 810),
            (960, 790),
            (915, 765),
            (850, 750),
            (790, 755),
            (720, 755),
            (660, 758),
            (615, 775),
            (575, 805),
            (525, 815),
            (475, 800),
            (435, 770),
            (410, 730),
            (350, 700),
            (285, 655),
            (220, 580),
            (180, 480),
        ),
        fill=255,
    )
    masks["c1_core"] = core.filter(ImageFilter.GaussianBlur(radius=2.0))

    layer_polygons = {
        # Each polygon starts inside opaque torso fur and follows one visible
        # C1 limb below it. The intentional overlap is what removes the
        # sticker-like attachment seen in v22-v25.
        "c1_near_fore": (
            (400, 630),
            (590, 630),
            (615, 710),
            (575, 800),
            (515, 865),
            (465, 945),
            (340, 970),
            (315, 900),
            (385, 815),
            (410, 720),
        ),
        "c1_far_fore": (
            (535, 640),
            (700, 640),
            (710, 750),
            (685, 925),
            (570, 945),
            (535, 900),
            (555, 820),
            (550, 720),
        ),
        "c1_far_hind": (
            (755, 640),
            (965, 640),
            (985, 750),
            (935, 835),
            (850, 930),
            (735, 945),
            (705, 885),
            (775, 815),
            (795, 720),
        ),
        "c1_near_hind": (
            (950, 555),
            (1135, 555),
            (1155, 735),
            (1125, 935),
            (1000, 970),
            (965, 905),
            (995, 830),
            (985, 720),
        ),
        "c1_tail": (
            (965, 365),
            (1035, 435),
            (1080, 355),
            (1130, 250),
            (1150, 105),
            (1205, 65),
            (1245, 145),
            (1220, 280),
            (1170, 410),
            (1100, 510),
            (1010, 505),
        ),
    }
    for name, points in layer_polygons.items():
        mask = Image.new("L", source.size, 0)
        ImageDraw.Draw(mask).polygon(points, fill=255)
        masks[name] = mask.filter(ImageFilter.GaussianBlur(radius=2.0))

    return {
        name: apply_alpha_mask(source, mask)
        for name, mask in masks.items()
    }


def remove_generated_neck_cap(
    component: Image.Image,
    c1_source_path: Path,
) -> Image.Image:
    """Hide the generated torso's headless cut behind the continuous C1 neck."""

    mask = Image.new("L", component.size, 0)
    ImageDraw.Draw(mask).polygon(
        (
            (175, 0),
            (component.width, 0),
            (component.width, component.height),
            (0, component.height),
            (0, 335),
            (80, 275),
            (135, 155),
        ),
        fill=255,
    )
    mask = mask.filter(ImageFilter.GaussianBlur(radius=18))
    rgba = np.asarray(component, dtype=np.uint8).copy()
    component_alpha = rgba[..., 3].astype(np.uint16)
    mask_alpha = np.asarray(mask, dtype=np.uint16)
    rgba[..., 3] = ((component_alpha * mask_alpha) // 255).astype(np.uint8)

    # In the top-left overlap, the generated torso must never protrude beyond
    # the original C1 silhouette. Otherwise its reconstructed neck cap appears
    # as a pale triangle behind the real head.
    c1_alpha = Image.open(c1_source_path).convert("RGBA").getchannel("A")
    body_x, body_y = 375, 385
    rendered_width, rendered_height = 800, 390
    c1_crop = np.asarray(
        c1_alpha.crop(
            (
                body_x,
                body_y,
                body_x + rendered_width,
                body_y + rendered_height,
            )
        ).resize(component.size, Image.Resampling.LANCZOS),
        dtype=np.uint16,
    )
    yy, xx = np.indices((component.height, component.width))
    global_x = body_x + xx * rendered_width / component.width
    global_y = body_y + yy * rendered_height / component.height
    horizontal_influence = np.clip(
        (800.0 - global_x) / 100.0,
        0.0,
        1.0,
    )
    vertical_influence = np.clip(
        (560.0 - global_y) / 80.0,
        0.0,
        1.0,
    )
    influence = horizontal_influence * vertical_influence
    silhouette = c1_crop.astype(np.float32) / 255.0
    clip_factor = 1.0 - influence + influence * silhouette
    clipped_alpha = (
        rgba[..., 3].astype(np.float32) * clip_factor
    )
    rgba[..., 3] = np.rint(clipped_alpha).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--c1", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    args.output.mkdir(parents=True, exist_ok=True)
    source = Image.open(args.source)
    keyed = remove_magenta_key(source)
    # The generated sheet contains one isolated square beside the whiskers.
    # It is not part of Wubai and would otherwise travel with the head layer.
    ImageDraw.Draw(keyed).rectangle((64, 438, 88, 468), fill=(0, 0, 0, 0))
    keyed.save(args.output / "wubai-rig-source-transparent.png", optimize=True)
    c1_layers = build_c1_layers(args.c1)
    for name, layer in c1_layers.items():
        layer.save(args.output / f"{name}.png", optimize=True)
    # Retain the old file name for archived v25 reproduction. Current renders
    # use c1_core plus the four C1 limb layers instead.
    c1_layers["c1_core"].save(
        args.output / "c1-identity.png",
        optimize=True,
    )

    metadata: dict[str, object] = {
        "source": str(args.source),
        "c1_source": str(args.c1),
        "source_size": list(source.size),
        "components": {},
        "c1_layers": {
            name: {
                "size": list(layer.size),
                "file": f"{name}.png",
            }
            for name, layer in c1_layers.items()
        },
    }
    for name, region in COMPONENT_REGIONS.items():
        component, sheet_bounds = crop_component(keyed, region)
        if name == "body":
            component = remove_generated_neck_cap(component, args.c1)
        output_path = args.output / f"{name}.png"
        component.save(output_path, optimize=True)
        metadata["components"][name] = {
            "sheet_bounds": list(sheet_bounds),
            "size": list(component.size),
            "file": output_path.name,
        }
        print(f"{name}: sheet={sheet_bounds} size={component.size}")

    (args.output / "components.json").write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
