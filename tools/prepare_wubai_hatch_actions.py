#!/usr/bin/env python3
"""Install Wubai's approved Hatch actions into the renderer preview package."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image


SOURCE_CANVAS = (192, 208)
TARGET_CANVAS = (720, 614)
SOURCE_CENTER_X = 96
TARGET_CENTER_X = 360
TARGET_BASELINE_Y = 593
SCALE = 2.9

FRAME_ACTIONS = {
    "idle": "idle",
    "greet": "greet",
    "jump": "jump",
    "disappointed": "disappointed",
    "beg": "beg",
    "groom": "groom",
    "inspect": "inspect",
}


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def normalize_frames(
    source_paths: list[Path],
    output_directory: Path,
    output_prefix: str,
) -> list[tuple[int, int, int, int]]:
    source_frames = [Image.open(path).convert("RGBA") for path in source_paths]
    for path, frame in zip(source_paths, source_frames):
        if frame.size != SOURCE_CANVAS:
            raise ValueError(
                f"{path} must be {SOURCE_CANVAS}, got {frame.size}"
            )
        if frame.getchannel("A").getbbox() is None:
            raise ValueError(f"{path} has no visible pixels")

    scaled_size = (
        round(SOURCE_CANVAS[0] * SCALE),
        round(SOURCE_CANVAS[1] * SCALE),
    )
    scaled_frames = [
        frame.resize(scaled_size, Image.Resampling.LANCZOS)
        for frame in source_frames
    ]
    reference_bounds = scaled_frames[0].getchannel("A").getbbox()
    if reference_bounds is None:
        raise ValueError(f"{source_paths[0]} has no visible pixels")

    left = round(TARGET_CENTER_X - SOURCE_CENTER_X * SCALE)
    top = TARGET_BASELINE_Y - reference_bounds[3]
    output_directory.mkdir(parents=True, exist_ok=True)

    target_bounds: list[tuple[int, int, int, int]] = []
    for index, (source_path, scaled) in enumerate(
        zip(source_paths, scaled_frames)
    ):
        target = Image.new("RGBA", TARGET_CANVAS, (0, 0, 0, 0))
        target.alpha_composite(scaled, (left, top))
        bounds = target.getchannel("A").getbbox()
        if bounds is None:
            raise ValueError(f"{source_path} became empty after normalization")
        if (
            bounds[0] <= 0
            or bounds[1] <= 0
            or bounds[2] >= TARGET_CANVAS[0]
            or bounds[3] >= TARGET_CANVAS[1]
        ):
            raise ValueError(
                f"{source_path} touches the target canvas edge: {bounds}"
            )
        target.save(
            output_directory / f"{output_prefix}_{index:02d}.png",
            optimize=True,
        )
        target_bounds.append(bounds)
    return target_bounds


def action_source_paths(
    action_pack: Path,
    definition: dict,
) -> list[Path]:
    source = (action_pack / definition["masterSource"]).resolve()
    expected = definition["masterFrames"]
    paths = [source / f"{index:02d}.png" for index in range(expected)]
    missing = [path for path in paths if not path.is_file()]
    if missing:
        raise FileNotFoundError(
            "missing approved frames: " + ", ".join(str(path) for path in missing)
        )
    return paths


def look_at_source_paths(action_pack: Path) -> tuple[list[Image.Image], list[str]]:
    request_path = action_pack / "actions/look-at/action-request.json"
    request = load_json(request_path)
    atlas_path = (request_path.parent / request["source"]).resolve()
    metadata_path = atlas_path.with_name("spritesheet-extended.json")
    metadata = load_json(metadata_path)
    atlas = Image.open(atlas_path).convert("RGBA")
    layout = metadata["spritesheetLayout"]
    cell_width = layout["cellWidth"]
    cell_height = layout["cellHeight"]
    if (cell_width, cell_height) != SOURCE_CANVAS:
        raise ValueError(
            "look-at atlas cell mismatch: "
            f"expected {SOURCE_CANVAS}, got {(cell_width, cell_height)}"
        )

    frames: list[Image.Image] = []
    labels: list[str] = []
    for item in metadata["lookDirections"]:
        left = item["columnIndex"] * cell_width
        top = item["rowIndex"] * cell_height
        frames.append(
            atlas.crop(
                (left, top, left + cell_width, top + cell_height)
            )
        )
        labels.append(f"{item['degrees']:g}")
    if len(frames) != layout["lookDirectionCount"]:
        raise ValueError("look-at direction count does not match atlas metadata")
    return frames, labels


def install_look_at(
    action_pack: Path,
    output_directory: Path,
) -> list[tuple[int, int, int, int]]:
    source_frames, labels = look_at_source_paths(action_pack)
    temporary = output_directory / ".look-at-source"
    temporary.mkdir(parents=True, exist_ok=True)
    source_paths: list[Path] = []
    try:
        for index, frame in enumerate(source_frames):
            path = temporary / f"{index:02d}.png"
            frame.save(path)
            source_paths.append(path)
        bounds = normalize_frames(
            source_paths,
            output_directory,
            "look_at",
        )
    finally:
        for path in source_paths:
            path.unlink(missing_ok=True)
        temporary.rmdir()
    print("look-at directions: " + ", ".join(labels))
    return bounds


def report(
    action: str,
    bounds: list[tuple[int, int, int, int]],
) -> None:
    print(
        f"{action}: frames={len(bounds)}, canvas={TARGET_CANVAS}, "
        f"x={min(item[0] for item in bounds)}...{max(item[2] for item in bounds)}, "
        f"y={min(item[1] for item in bounds)}...{max(item[3] for item in bounds)}"
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--action-pack", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    action_map = load_json(args.action_pack / "action-map.json")
    definitions = {
        item["petsdeskAction"]: item for item in action_map["actions"]
    }
    unapproved = [
        name
        for name, definition in definitions.items()
        if definition["status"] != "approved-master"
    ]
    if unapproved:
        raise ValueError(
            "action pack contains unapproved masters: " + ", ".join(unapproved)
        )

    for action, prefix in FRAME_ACTIONS.items():
        definition = definitions[action]
        bounds = normalize_frames(
            action_source_paths(args.action_pack, definition),
            args.output,
            prefix,
        )
        report(action, bounds)

    report("look-at", install_look_at(args.action_pack, args.output))


if __name__ == "__main__":
    main()
