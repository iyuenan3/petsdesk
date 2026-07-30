#!/usr/bin/env python3
"""Extract six-pose families and assemble an 18-frame Wubai walk cycle."""

from __future__ import annotations

import argparse
import importlib.util
import json
from pathlib import Path
from statistics import median

from PIL import Image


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
FRAME_COUNT = 6
CELL_WIDTH = 192
CELL_HEIGHT = 208
TARGET_BASELINE = 198


def load_extractor():
    specification = importlib.util.spec_from_file_location(
        "petsdesk_walk_v4_extractor",
        EXTRACTOR,
    )
    if specification is None or specification.loader is None:
        raise RuntimeError(f"cannot load extractor: {EXTRACTOR}")
    module = importlib.util.module_from_spec(specification)
    specification.loader.exec_module(module)
    return module


def read_family(
    path: Path,
    extractor,
    expected_count: int = FRAME_COUNT,
) -> list[Image.Image]:
    with Image.open(path) as opened:
        source = extractor.remove_chroma(opened)

    components = extractor.connected_components(source)
    if len(components) < expected_count:
        raise ValueError(
            f"{path} contains only {len(components)} foreground components; "
            f"expected {expected_count}"
        )
    poses = sorted(
        components,
        key=lambda component: component["area"],
        reverse=True,
    )[:expected_count]
    smallest = min(component["area"] for component in poses)
    largest = max(component["area"] for component in poses)
    if smallest < largest * 0.45:
        raise ValueError(
            f"{path} does not contain six similarly sized complete poses"
        )

    pose_height = median(
        component["bbox"][3] - component["bbox"][1]
        for component in poses
    )
    y_sorted = sorted(poses, key=lambda component: component["center"][1])
    y_gaps = [
        y_sorted[index + 1]["center"][1] - y_sorted[index]["center"][1]
        for index in range(len(y_sorted) - 1)
    ]
    largest_gap = max(y_gaps, default=0)

    if largest_gap > pose_height * 0.35:
        split = y_gaps.index(largest_gap) + 1
        rows = [y_sorted[:split], y_sorted[split:]]
        if expected_count != FRAME_COUNT or sorted(
            len(row) for row in rows
        ) != [3, 3]:
            raise ValueError(
                f"{path} pose layout is neither one row nor a 2x3 grid"
            )
        ordered = [
            pose
            for row in rows
            for pose in sorted(row, key=lambda component: component["center"][0])
        ]
    else:
        ordered = sorted(poses, key=lambda component: component["center"][0])

    return [
        extractor.group_image(source, [component])[0]
        for component in ordered
    ]


def normalize_families(
    families: list[list[Image.Image]],
) -> tuple[list[list[Image.Image]], dict[str, object]]:
    key_median_height = median(image.height for image in families[0])
    family_scale_factors = [
        key_median_height / median(image.height for image in family)
        for family in families
    ]

    adjusted_sizes = [
        (
            image.width * family_scale_factors[family_index],
            image.height * family_scale_factors[family_index],
        )
        for family_index, family in enumerate(families)
        for image in family
    ]
    shared_scale = min(
        (CELL_WIDTH - 10) / max(width for width, _height in adjusted_sizes),
        (CELL_HEIGHT - 10) / max(height for _width, height in adjusted_sizes),
    )

    normalized: list[list[Image.Image]] = []
    placements: list[dict[str, object]] = []
    for family_index, family in enumerate(families):
        family_frames: list[Image.Image] = []
        family_scale = family_scale_factors[family_index] * shared_scale
        for pose_index, image in enumerate(family):
            size = (
                max(1, round(image.width * family_scale)),
                max(1, round(image.height * family_scale)),
            )
            resized = image.resize(size, Image.Resampling.LANCZOS)
            left = round((CELL_WIDTH - resized.width) / 2)
            top = TARGET_BASELINE - resized.height
            frame = Image.new(
                "RGBA",
                (CELL_WIDTH, CELL_HEIGHT),
                (0, 0, 0, 0),
            )
            frame.alpha_composite(resized, (left, top))
            family_frames.append(frame)
            placements.append(
                {
                    "family": family_index,
                    "pose": pose_index,
                    "sourceSize": list(image.size),
                    "targetSize": list(size),
                    "targetPosition": [left, top],
                }
            )
        normalized.append(family_frames)

    return normalized, {
        "familyScaleFactors": [
            round(value, 6) for value in family_scale_factors
        ],
        "sharedScale": round(shared_scale, 6),
        "placements": placements,
    }


def save_frames(frames: list[Image.Image], output: Path) -> None:
    output.mkdir(parents=True, exist_ok=True)
    for old_frame in output.glob("*.png"):
        old_frame.unlink()
    for index, frame in enumerate(frames):
        frame.save(output / f"{index:02d}.png")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--keys", type=Path, required=True)
    parser.add_argument("--thirds", type=Path)
    parser.add_argument("--two-thirds", type=Path)
    parser.add_argument("--two-thirds-overrides", type=Path)
    parser.add_argument(
        "--override-indices",
        default="0,1,3",
        help="Comma-separated B-pose indices replaced by the override sheet.",
    )
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()

    if (args.thirds is None) != (args.two_thirds is None):
        raise ValueError("--thirds and --two-thirds must be provided together")
    if args.two_thirds_overrides is not None and args.two_thirds is None:
        raise ValueError(
            "--two-thirds-overrides requires --thirds and --two-thirds"
        )

    extractor = load_extractor()
    source_paths = [args.keys]
    if args.thirds is not None and args.two_thirds is not None:
        source_paths.extend([args.thirds, args.two_thirds])
    families = [read_family(path, extractor) for path in source_paths]
    override_indices: list[int] = []
    if args.two_thirds_overrides is not None:
        override_indices = [
            int(value.strip())
            for value in args.override_indices.split(",")
            if value.strip()
        ]
        if (
            not override_indices
            or len(set(override_indices)) != len(override_indices)
            or any(index < 0 or index >= FRAME_COUNT for index in override_indices)
        ):
            raise ValueError(
                "--override-indices must contain unique values from 0 through 5"
            )
        source_paths.append(args.two_thirds_overrides)
        families.append(
            read_family(
                args.two_thirds_overrides,
                extractor,
                expected_count=len(override_indices),
            )
        )
    normalized, registration = normalize_families(families)

    if len(normalized) == 1:
        frames = normalized[0]
        order = [f"K{index}" for index in range(FRAME_COUNT)]
    else:
        frames = []
        order = []
        keys, thirds, two_thirds = normalized[:3]
        if len(normalized) == 4:
            overrides = normalized[3]
            for override, pose_index in zip(overrides, override_indices):
                two_thirds[pose_index] = override
        for index in range(FRAME_COUNT):
            frames.extend([keys[index], thirds[index], two_thirds[index]])
            order.extend([f"K{index}", f"A{index}", f"B{index}"])

    save_frames(frames, args.output)
    edge_frames = []
    for index, frame in enumerate(frames):
        alpha = frame.getchannel("A")
        if (
            alpha.crop((0, 0, CELL_WIDTH, 2)).getbbox()
            or alpha.crop((0, CELL_HEIGHT - 2, CELL_WIDTH, CELL_HEIGHT)).getbbox()
            or alpha.crop((0, 0, 2, CELL_HEIGHT)).getbbox()
            or alpha.crop((CELL_WIDTH - 2, 0, CELL_WIDTH, CELL_HEIGHT)).getbbox()
        ):
            edge_frames.append(index)

    report = {
        "ok": not edge_frames,
        "sources": [str(path) for path in source_paths],
        "families": len(families),
        "frameCount": len(frames),
        "order": order,
        "twoThirdsOverrideIndices": override_indices,
        "frameSize": [CELL_WIDTH, CELL_HEIGHT],
        "edgeFrames": edge_frames,
        "registration": registration,
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    main()
