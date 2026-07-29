#!/usr/bin/env python3
"""Compose an immutable Wubai body with a generated near-shoulder layer."""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from prepare_wubai_bone_rig import remove_magenta_key
from prepare_wubai_foreleg_rig import (
    ALPHA_THRESHOLD,
    ConnectedComponent,
    connected_components,
    isolated_component_image,
)


EXPECTED_CANVAS = (1536, 1024)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--base", type=Path, required=True)
    parser.add_argument("--near-source", type=Path, required=True)
    parser.add_argument("--output-source", type=Path, required=True)
    parser.add_argument("--output-transparent", type=Path, required=True)
    return parser.parse_args()


def significant_components(image: Image.Image) -> list[ConnectedComponent]:
    alpha = np.asarray(image.getchannel("A"), dtype=np.uint8)
    components = connected_components(alpha >= ALPHA_THRESHOLD)
    if len(components) != 3:
        raise ValueError(
            f"expected exactly 3 significant components, got {len(components)}"
        )
    return sorted(components, key=lambda item: item.area, reverse=True)


def foreground_at(
    image: Image.Image,
    component: ConnectedComponent,
) -> Image.Image:
    return isolated_component_image(image, component)


def main() -> None:
    args = parse_args()
    base = remove_magenta_key(Image.open(args.base).convert("RGBA"))
    near_source = remove_magenta_key(
        Image.open(args.near_source).convert("RGBA")
    )
    if base.size != EXPECTED_CANVAS or near_source.size != EXPECTED_CANVAS:
        raise ValueError(f"both inputs must be {EXPECTED_CANVAS}")

    base_components = significant_components(base)
    generated_components = significant_components(near_source)
    base_body = base_components[0]
    base_legs = sorted(base_components[1:], key=lambda item: item.bounds[0])
    generated_legs = sorted(
        generated_components[1:],
        key=lambda item: item.bounds[0],
    )
    base_far = base_legs[1]
    generated_near = generated_legs[0]
    if generated_near.area <= base_legs[0].area * 1.35:
        raise ValueError("generated near leg does not contain enough shoulder")
    if generated_near.bounds[2] >= generated_legs[1].bounds[0]:
        raise ValueError("generated near and far legs are not separated")

    transparent = Image.new("RGBA", EXPECTED_CANVAS, (0, 0, 0, 0))
    for source, component in (
        (base, base_body),
        (base, base_far),
        (near_source, generated_near),
    ):
        transparent.alpha_composite(foreground_at(source, component))

    result_components = significant_components(transparent)
    if result_components[0].area != base_body.area:
        raise ValueError("immutable body area changed during composition")
    output_legs = sorted(
        result_components[1:],
        key=lambda item: item.bounds[0],
    )
    if output_legs[0].area != generated_near.area:
        raise ValueError("near shoulder layer changed during composition")
    if output_legs[1].area != base_far.area:
        raise ValueError("immutable far leg changed during composition")

    source = Image.new("RGBA", EXPECTED_CANVAS, (255, 0, 255, 255))
    source.alpha_composite(transparent)
    source = source.convert("RGB")
    args.output_source.parent.mkdir(parents=True, exist_ok=True)
    args.output_transparent.parent.mkdir(parents=True, exist_ok=True)
    source.save(args.output_source, optimize=True)
    transparent.save(args.output_transparent, optimize=True)
    print(
        "composed Wubai rig source: "
        f"body={base_body.area}px, "
        f"near={generated_near.area}px, "
        f"far={base_far.area}px"
    )
    print(f"source: {args.output_source}")
    print(f"transparent: {args.output_transparent}")


if __name__ == "__main__":
    main()
