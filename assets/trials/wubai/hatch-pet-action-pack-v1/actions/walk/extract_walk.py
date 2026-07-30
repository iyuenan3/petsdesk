#!/usr/bin/env python3
"""Extract the generated 2x8 Wubai walk sheet with the proven cycle pipeline."""

from __future__ import annotations

import importlib.util
from pathlib import Path


ACTION_ROOT = Path(__file__).resolve().parent
REPOSITORY_ROOT = ACTION_ROOT.parents[5]
EXTRACTOR = (
    REPOSITORY_ROOT
    / "assets"
    / "trials"
    / "wubai"
    / "petsdesk-run-16f-v2-full-cycle"
    / "extract_cycle.py"
)


def load_extractor():
    specification = importlib.util.spec_from_file_location(
        "petsdesk_full_cycle_extractor",
        EXTRACTOR,
    )
    if specification is None or specification.loader is None:
        raise RuntimeError(f"cannot load extractor: {EXTRACTOR}")
    module = importlib.util.module_from_spec(specification)
    specification.loader.exec_module(module)
    return module


def main() -> None:
    extractor = load_extractor()

    def extract_complete_poses(image):
        components = extractor.connected_components(image)
        if len(components) != extractor.FRAME_COUNT:
            raise ValueError(
                "walk source must contain exactly sixteen separate complete poses; "
                f"found {len(components)} foreground components"
            )
        return extractor.group_components(
            components,
            image.width,
            image.height,
        )

    extractor.ROOT = ACTION_ROOT
    extractor.SOURCE = ACTION_ROOT / "generated" / "walk-master-v3-source.png"
    extractor.FRAMES_DIR = ACTION_ROOT / "frames" / "walk"
    extractor.QA_DIR = ACTION_ROOT / "qa" / "extraction"
    extractor.PREVIEW_DIR = ACTION_ROOT / "previews"
    extractor.TICK_MS = 125
    extractor.group_grid_cells = extract_complete_poses
    extractor.main()

    generated_preview = (
        extractor.PREVIEW_DIR / "running-right-16-full-cycle.gif"
    )
    walk_preview = extractor.PREVIEW_DIR / "walk-right-16-full-cycle.gif"
    if generated_preview.exists():
        generated_preview.replace(walk_preview)


if __name__ == "__main__":
    main()
