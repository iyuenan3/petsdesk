#!/usr/bin/env python3
"""Extract one generated 2x8 Wubai cycle into normalized PetsDesk frames."""

from __future__ import annotations

import json
import math
from pathlib import Path
from statistics import mean, median

from PIL import Image, ImageChops, ImageDraw, ImageStat


ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "generated" / "full-cycle-transparent.png"
FRAMES_DIR = ROOT / "frames"
QA_DIR = ROOT / "qa"
PREVIEW_DIR = ROOT / "previews"

FRAME_COUNT = 16
CELL_WIDTH = 192
CELL_HEIGHT = 208
KEY = (0, 255, 255)
KEY_THRESHOLD = 96.0
TICK_MS = 60


def color_distance(left: tuple[int, int, int], right: tuple[int, int, int]) -> float:
    return math.sqrt(sum((left[index] - right[index]) ** 2 for index in range(3)))


def remove_chroma(image: Image.Image) -> Image.Image:
    rgba = image.convert("RGBA")
    pixels = rgba.load()
    for y in range(rgba.height):
        for x in range(rgba.width):
            red, green, blue, alpha = pixels[x, y]
            if color_distance((red, green, blue), KEY) <= KEY_THRESHOLD:
                pixels[x, y] = (0, 0, 0, 0)
    return rgba


def connected_components(image: Image.Image) -> list[dict[str, object]]:
    alpha = image.getchannel("A")
    width, height = alpha.size
    data = alpha.tobytes()
    visited = bytearray(width * height)
    components: list[dict[str, object]] = []

    for start, value in enumerate(data):
        if value <= 16 or visited[start]:
            continue
        stack = [start]
        visited[start] = 1
        pixels: list[int] = []
        min_x = width
        min_y = height
        max_x = 0
        max_y = 0

        while stack:
            current = stack.pop()
            pixels.append(current)
            x = current % width
            y = current // width
            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)
            for neighbor in (
                current - 1 if x > 0 else None,
                current + 1 if x + 1 < width else None,
                current - width if y > 0 else None,
                current + width if y + 1 < height else None,
            ):
                if neighbor is not None and not visited[neighbor] and data[neighbor] > 16:
                    visited[neighbor] = 1
                    stack.append(neighbor)

        bbox = (min_x, min_y, max_x + 1, max_y + 1)
        components.append(
            {
                "pixels": pixels,
                "area": len(pixels),
                "bbox": bbox,
                "center": ((bbox[0] + bbox[2]) / 2, (bbox[1] + bbox[3]) / 2),
            }
        )
    return components


def largest_connected_pixel_set(pixels: list[int], width: int) -> list[int]:
    remaining = set(pixels)
    largest: list[int] = []
    while remaining:
        start = remaining.pop()
        component = [start]
        stack = [start]
        while stack:
            current = stack.pop()
            x = current % width
            for neighbor in (
                current - 1 if x > 0 else None,
                current + 1 if x + 1 < width else None,
                current - width,
                current + width,
            ):
                if neighbor is not None and neighbor in remaining:
                    remaining.remove(neighbor)
                    component.append(neighbor)
                    stack.append(neighbor)
        if len(component) > len(largest):
            largest = component
    return largest


def group_grid_cells(image: Image.Image) -> list[list[dict[str, object]]]:
    """Split the known 2x8 sheet at the emptiest columns near each grid boundary.

    Chroma-keyed anti-aliasing can leave two neighboring poses connected by a
    pixel or two, so global connected components are not a reliable pose count.
    The generation contract already guarantees a 2x8 layout; use that stronger
    invariant and place each cut in the nearest low-occupancy gap.
    """

    alpha = image.getchannel("A")
    width, height = alpha.size
    alpha_bytes = alpha.tobytes()
    row_bounds = (0, height // 2, height)
    groups: list[list[dict[str, object]]] = []

    for row in range(2):
        top = row_bounds[row]
        bottom = row_bounds[row + 1]
        occupancy = [
            sum(
                alpha_bytes[y * width + x] > 16
                for y in range(top, bottom)
            )
            for x in range(width)
        ]
        cuts = [0]
        search_radius = max(24, round(width / 20))
        for index in range(1, 8):
            expected = round(width * index / 8)
            start = max(cuts[-1] + 1, expected - search_radius)
            end = min(width - 1, expected + search_radius)
            cut = min(
                range(start, end + 1),
                key=lambda x: (occupancy[x], abs(x - expected)),
            )
            cuts.append(cut)
        cuts.append(width)

        for left, right in zip(cuts, cuts[1:]):
            pixels = [
                y * width + x
                for y in range(top, bottom)
                for x in range(left, right)
                if alpha_bytes[y * width + x] > 16
            ]
            if not pixels:
                raise ValueError(
                    f"empty pose cell at row={row}, column={len(groups) % 8}"
                )
            pixels = largest_connected_pixel_set(pixels, width)
            xs = [pixel % width for pixel in pixels]
            ys = [pixel // width for pixel in pixels]
            bbox = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
            groups.append(
                [
                    {
                        "pixels": pixels,
                        "area": len(pixels),
                        "bbox": bbox,
                        "center": (
                            (bbox[0] + bbox[2]) / 2,
                            (bbox[1] + bbox[3]) / 2,
                        ),
                    }
                ]
            )
    return groups


def group_components(
    components: list[dict[str, object]], width: int, height: int
) -> list[list[dict[str, object]]]:
    if len(components) < FRAME_COUNT:
        raise ValueError(f"found only {len(components)} foreground components")

    seeds = sorted(components, key=lambda component: component["area"], reverse=True)[:FRAME_COUNT]
    seed_ids = {id(seed) for seed in seeds}
    groups: list[list[dict[str, object]]] = [[seed] for seed in seeds]
    largest_area = max(seed["area"] for seed in seeds)

    for component in components:
        if id(component) in seed_ids or component["area"] < max(12, largest_area * 0.001):
            continue
        cx, cy = component["center"]
        nearest = min(
            range(FRAME_COUNT),
            key=lambda index: (
                (cx - seeds[index]["center"][0]) ** 2
                + (cy - seeds[index]["center"][1]) ** 2
            ),
        )
        groups[nearest].append(component)

    top_seed_ids = {
        id(seed)
        for seed in sorted(seeds, key=lambda seed: seed["center"][1])[: FRAME_COUNT // 2]
    }
    top = [
        group for group, seed in zip(groups, seeds) if id(seed) in top_seed_ids
    ]
    bottom = [
        group for group, seed in zip(groups, seeds) if id(seed) not in top_seed_ids
    ]
    top.sort(key=lambda group: group[0]["center"][0])
    bottom.sort(key=lambda group: group[0]["center"][0])
    if len(top) != 8 or len(bottom) != 8:
        raise ValueError(f"could not split poses into 8+8 rows: {len(top)}+{len(bottom)}")
    return top + bottom


def group_bbox(group: list[dict[str, object]]) -> tuple[int, int, int, int]:
    return (
        min(component["bbox"][0] for component in group),
        min(component["bbox"][1] for component in group),
        max(component["bbox"][2] for component in group),
        max(component["bbox"][3] for component in group),
    )


def group_image(
    source: Image.Image, group: list[dict[str, object]]
) -> tuple[Image.Image, tuple[int, int, int, int]]:
    bbox = group_bbox(group)
    output = Image.new("RGBA", (bbox[2] - bbox[0], bbox[3] - bbox[1]), (0, 0, 0, 0))
    source_pixels = source.load()
    output_pixels = output.load()
    for component in group:
        for pixel_index in component["pixels"]:
            x = pixel_index % source.width
            y = pixel_index // source.width
            output_pixels[x - bbox[0], y - bbox[1]] = source_pixels[x, y]
    return output, bbox


def normalize_groups(
    source: Image.Image, groups: list[list[dict[str, object]]]
) -> tuple[list[Image.Image], dict[str, object]]:
    extracted = [group_image(source, group) for group in groups]
    bboxes = [bbox for _, bbox in extracted]
    centers_y = [(bbox[1] + bbox[3]) / 2 for bbox in bboxes]
    top_median = median(centers_y[:8])
    bottom_median = median(centers_y[8:])
    offsets_y = [
        center - (top_median if index < 8 else bottom_median)
        for index, center in enumerate(centers_y)
    ]
    max_width = max(image.width for image, _ in extracted)
    max_height = max(image.height for image, _ in extracted)
    max_offset = max(abs(offset) for offset in offsets_y)
    scale = min(
        (CELL_WIDTH - 10) / max_width,
        (CELL_HEIGHT - 10) / max(1, max_height + max_offset * 2),
    )

    frames: list[Image.Image] = []
    placements: list[dict[str, object]] = []
    for index, ((image, bbox), offset_y) in enumerate(zip(extracted, offsets_y)):
        resized = image.resize(
            (
                max(1, round(image.width * scale)),
                max(1, round(image.height * scale)),
            ),
            Image.Resampling.LANCZOS,
        )
        left = round((CELL_WIDTH - resized.width) / 2)
        center_y = CELL_HEIGHT / 2 + offset_y * scale
        top = round(center_y - resized.height / 2)
        frame = Image.new("RGBA", (CELL_WIDTH, CELL_HEIGHT), (0, 0, 0, 0))
        frame.alpha_composite(resized, (left, top))
        frames.append(frame)
        placements.append(
            {
                "index": index,
                "source_bbox": list(bbox),
                "source_center_y_offset": round(offset_y, 2),
                "target_position": [left, top],
                "target_size": list(resized.size),
            }
        )
    return frames, {"shared_scale": scale, "placements": placements}


def continuity_metrics(frames: list[Image.Image]) -> dict[str, object]:
    differences: list[float] = []
    area_ratios: list[float] = []
    for index, frame in enumerate(frames):
        next_frame = frames[(index + 1) % len(frames)]
        difference = ImageChops.difference(frame, next_frame)
        differences.append(sum(ImageStat.Stat(difference).mean) / 4)
        area = sum(frame.getchannel("A").histogram()[1:])
        next_area = sum(next_frame.getchannel("A").histogram()[1:])
        area_ratios.append(max(area, next_area) / max(1, min(area, next_area)))
    return {
        "adjacent_pixel_difference_mean": round(mean(differences), 2),
        "adjacent_pixel_difference_max": round(max(differences), 2),
        "adjacent_pixel_differences": [round(value, 2) for value in differences],
        "loop_seam_difference": round(differences[-1], 2),
        "adjacent_area_ratio_mean": round(mean(area_ratios), 3),
        "adjacent_area_ratio_max": round(max(area_ratios), 3),
    }


def flatten(frame: Image.Image, scale: int = 2) -> Image.Image:
    background = Image.new("RGBA", frame.size, (31, 36, 43, 255))
    background.alpha_composite(frame)
    return background.resize(
        (frame.width * scale, frame.height * scale),
        Image.Resampling.LANCZOS,
    ).convert("RGB")


def save_contact_sheet(frames: list[Image.Image]) -> None:
    canvas = Image.new("RGBA", (CELL_WIDTH * 8, CELL_HEIGHT * 2), (31, 36, 43, 255))
    draw = ImageDraw.Draw(canvas)
    for index, frame in enumerate(frames):
        x = (index % 8) * CELL_WIDTH
        y = (index // 8) * CELL_HEIGHT
        canvas.alpha_composite(frame, (x, y))
        draw.text((x + 5, y + 5), f"{index:02d}", fill=(255, 255, 255, 255))
    canvas.convert("RGB").save(QA_DIR / "contact-sheet.jpg", quality=94)


def main() -> None:
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    QA_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

    with Image.open(SOURCE) as opened:
        source = remove_chroma(opened)
    components = connected_components(source)
    groups = group_grid_cells(source)
    frames, registration = normalize_groups(source, groups)

    edge_frames: list[int] = []
    for index, frame in enumerate(frames):
        frame.save(FRAMES_DIR / f"{index:02d}.png")
        alpha = frame.getchannel("A")
        edge_area = sum(alpha.crop((0, 0, CELL_WIDTH, 2)).histogram()[1:])
        edge_area += sum(alpha.crop((0, CELL_HEIGHT - 2, CELL_WIDTH, CELL_HEIGHT)).histogram()[1:])
        edge_area += sum(alpha.crop((0, 0, 2, CELL_HEIGHT)).histogram()[1:])
        edge_area += sum(alpha.crop((CELL_WIDTH - 2, 0, CELL_WIDTH, CELL_HEIGHT)).histogram()[1:])
        if edge_area:
            edge_frames.append(index)

    flattened = [flatten(frame) for frame in frames]
    flattened[0].save(
        PREVIEW_DIR / "running-right-16-full-cycle.gif",
        save_all=True,
        append_images=flattened[1:],
        duration=TICK_MS,
        loop=0,
        optimize=False,
    )
    save_contact_sheet(frames)

    result = {
        "ok": not edge_frames,
        "source": str(SOURCE),
        "source_size": list(source.size),
        "foreground_components": len(components),
        "extraction_method": "2x8 occupancy-valley grid",
        "pose_groups": len(groups),
        "frame_size": [CELL_WIDTH, CELL_HEIGHT],
        "frame_duration_ms": TICK_MS,
        "cycle_duration_ms": TICK_MS * FRAME_COUNT,
        "edge_frames": edge_frames,
        "registration": registration,
        "continuity": continuity_metrics(frames),
    }
    (QA_DIR / "extraction-report.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps({"ok": result["ok"], "pose_groups": len(groups), "edge_frames": edge_frames}))


if __name__ == "__main__":
    main()
