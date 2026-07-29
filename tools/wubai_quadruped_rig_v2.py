"""Render one expanded-joint Wubai walk experiment from the archived v25 rig.

The motion topology is informed by Mesh2Motion's CC0 fox/cat quadruped rig:

* five deforming segments per leg, including a torso-side shoulder/pelvis bone;
* separate elbow/knee, wrist/hock, paw and toe articulation;
* offset foot-controller phases rather than independent sine-wave leg swings;
* five tail segments and five torso reference segments.

This script deliberately reuses v25's complete limb textures.  It does not cut
new limb polygons from the approved C1 image, which was the source of v26's
triangular internal edges.  Run it by opening the archived v25 blend first:

  blender -b assets/trials/wubai/bone-walk-v25/wubai-layered-bone-rig.blend \
    --python tools/wubai_quadruped_rig_v2.py -- \
    --output assets/trials/wubai/bone-walk-v27
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from dataclasses import dataclass
from pathlib import Path

import bpy
from mathutils import Vector


CANVAS_WIDTH = 1448.0
CANVAS_HEIGHT = 1086.0
WORLD_SCALE = 100.0
FRAME_COUNT = 12
OUTPUT_WIDTH = 720
OUTPUT_HEIGHT = 614
FOOT_BASELINE_ADJUST_Y = 3.0


@dataclass(frozen=True)
class BonePose:
    start: Vector
    end: Vector


@dataclass
class Sprite:
    object: bpy.types.Object
    rest_points: list[Vector]


@dataclass(frozen=True)
class LegRig:
    name: str
    rest_points: tuple[Vector, ...]
    phase_offset: float
    stride: float
    lift: float
    bend_sign: float
    is_hind: bool


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    return parser.parse_args(argv)


def clamp(value: float, lower: float, upper: float) -> float:
    return max(lower, min(upper, value))


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    if edge0 == edge1:
        return float(value >= edge1)
    amount = clamp((value - edge0) / (edge1 - edge0), 0.0, 1.0)
    return amount * amount * (3.0 - 2.0 * amount)


def rotate(point: Vector, angle: float) -> Vector:
    cosine = math.cos(angle)
    sine = math.sin(angle)
    return Vector(
        (
            point.x * cosine - point.y * sine,
            point.x * sine + point.y * cosine,
        )
    )


def lerp_angle(start: float, end: float, amount: float) -> float:
    delta = (end - start + math.pi) % math.tau - math.pi
    return start + delta * amount


def image_to_world(
    point: Vector,
    depth: float = 0.0,
) -> tuple[float, float, float]:
    return (
        (point.x - CANVAS_WIDTH / 2.0) / WORLD_SCALE,
        (CANVAS_HEIGHT / 2.0 - point.y) / WORLD_SCALE,
        depth,
    )


def world_to_image(point: Vector) -> Vector:
    return Vector(
        (
            point.x * WORLD_SCALE + CANVAS_WIDTH / 2.0,
            CANVAS_HEIGHT / 2.0 - point.y * WORLD_SCALE,
        )
    )


def map_segment(
    point: Vector,
    rest: BonePose,
    current: BonePose,
) -> Vector:
    rest_vector = rest.end - rest.start
    current_vector = current.end - current.start
    if rest_vector.length <= 1e-9 or current_vector.length <= 1e-9:
        return point.copy()
    rest_angle = math.atan2(rest_vector.y, rest_vector.x)
    current_angle = math.atan2(current_vector.y, current_vector.x)
    return current.start + rotate(point - rest.start, current_angle - rest_angle)


def distance_to_segment(
    point: Vector,
    start: Vector,
    end: Vector,
) -> float:
    segment = end - start
    if segment.length_squared <= 1e-9:
        return (point - start).length
    amount = clamp(
        (point - start).dot(segment) / segment.length_squared,
        0.0,
        1.0,
    )
    return (point - (start + segment * amount)).length


def solve_two_bone_ik(
    root: Vector,
    target: Vector,
    upper_length: float,
    lower_length: float,
    bend_sign: float,
) -> Vector:
    direction = target - root
    distance = clamp(
        direction.length,
        abs(upper_length - lower_length) + 0.01,
        upper_length + lower_length - 0.01,
    )
    unit = (
        direction.normalized()
        if direction.length > 1e-9
        else Vector((0.0, 1.0))
    )
    along = (
        upper_length * upper_length
        - lower_length * lower_length
        + distance * distance
    ) / (2.0 * distance)
    height = math.sqrt(max(0.0, upper_length * upper_length - along * along))
    perpendicular = Vector((-unit.y, unit.x)) * bend_sign
    return root + unit * along + perpendicular * height


def body_motion(point: Vector, phase: float) -> Vector:
    """Five-anchor torso motion kept deliberately below identity-changing scale."""
    body_center = Vector((775.0, 600.0))
    translation = Vector(
        (
            1.2 * math.sin(phase * math.tau),
            0.8 * math.cos(phase * math.tau * 2.0),
        )
    )
    angle = math.radians(0.2) * math.sin(phase * math.tau)
    transformed = body_center + translation + rotate(point - body_center, angle)

    shoulder_phase = phase - 0.25
    pelvis_phase = phase
    shoulder_drop = 5.0 * math.cos(shoulder_phase * math.tau * 2.0)
    pelvis_drop = 5.0 * math.cos(pelvis_phase * math.tau * 2.0)
    shoulder_sway = 1.2 * math.sin(shoulder_phase * math.tau * 2.0)
    pelvis_sway = 1.2 * math.sin(pelvis_phase * math.tau * 2.0)
    pelvis_weight = smoothstep(595.0, 995.0, point.x)
    return transformed + Vector(
        (
            shoulder_sway * (1.0 - pelvis_weight)
            + pelvis_sway * pelvis_weight,
            shoulder_drop * (1.0 - pelvis_weight)
            + pelvis_drop * pelvis_weight,
        )
    )


def body_delta(point: Vector, phase: float) -> Vector:
    return point + body_motion(point, phase) - body_motion(point, 0.0)


def bone_image_pose(bone: bpy.types.Bone) -> BonePose:
    return BonePose(
        world_to_image(Vector((bone.head_local.x, bone.head_local.y))),
        world_to_image(Vector((bone.tail_local.x, bone.tail_local.y))),
    )


def split_legacy_leg(
    armature: bpy.types.Armature,
    name: str,
    phase_offset: float,
    bend_sign: float,
    is_hind: bool,
) -> LegRig:
    upper = bone_image_pose(armature.bones[f"{name}_upper"])
    middle = bone_image_pose(armature.bones[f"{name}_middle"])
    foot = bone_image_pose(armature.bones[f"{name}_foot"])

    torso_side = upper.start + Vector((0.0, -58.0))
    paw_base = middle.end.lerp(foot.end, 0.58)
    points = (
        torso_side,
        upper.start,
        upper.end,
        middle.end,
        paw_base,
        foot.end,
    )
    return LegRig(
        name=name,
        rest_points=points,
        phase_offset=phase_offset,
        stride=108.0 if "near" in name else 102.0,
        lift=(38.0 if is_hind else 40.0) if "near" in name else 32.0,
        bend_sign=bend_sign,
        is_hind=is_hind,
    )


def build_leg_rigs(armature: bpy.types.Armature) -> tuple[LegRig, ...]:
    return (
        split_legacy_leg(armature, "near_hind", 0.00, 1.0, True),
        split_legacy_leg(armature, "near_fore", 0.75, -1.0, False),
        split_legacy_leg(armature, "far_hind", 0.50, 1.0, True),
        split_legacy_leg(armature, "far_fore", 0.25, -1.0, False),
    )


def foot_displacement(rig: LegRig, phase: float) -> Vector:
    local_phase = (phase + rig.phase_offset) % 1.0
    stance_fraction = 0.64
    if local_phase < stance_fraction:
        amount = local_phase / stance_fraction
        offset_x = -rig.stride / 2.0 + rig.stride * amount
        lift = 0.0
    else:
        amount = (local_phase - stance_fraction) / (1.0 - stance_fraction)
        eased = smoothstep(0.0, 1.0, amount)
        offset_x = rig.stride / 2.0 - rig.stride * eased
        lift = rig.lift * math.sin(math.pi * amount) ** 1.6
    return Vector((offset_x, -lift))


def leg_pose(rig: LegRig, phase: float) -> tuple[Vector, ...]:
    rest = rig.rest_points
    local_phase = (phase + rig.phase_offset) % 1.0
    stance_fraction = 0.64
    if local_phase < stance_fraction:
        swing = 0.0
    else:
        amount = (local_phase - stance_fraction) / (1.0 - stance_fraction)
        swing = math.sin(math.pi * amount) ** 1.5

    # Shoulder blades glide under the skin; the pelvis has a smaller excursion.
    glide_scale = 5.0 if rig.is_hind else 9.0
    glide_wave = math.sin(local_phase * math.tau)
    base_wave = math.sin((rig.phase_offset % 1.0) * math.tau)
    glide = Vector(
        (
            glide_scale * (glide_wave - base_wave),
            2.0 * (
                math.cos(local_phase * math.tau)
                - math.cos((rig.phase_offset % 1.0) * math.tau)
            ),
        )
    )
    torso_side = body_delta(rest[0], phase)
    shoulder_or_hip = body_delta(rest[1], phase) + glide

    # Keep each controller's authored phase offset in the actual pose.  If the
    # phase-zero displacement is subtracted per leg, contralateral hind feet
    # stay in separate horizontal slots and never pass one another.
    toe = (
        rest[5]
        + foot_displacement(rig, phase)
        + Vector((0.0, FOOT_BASELINE_ADJUST_Y))
    )
    hock_to_paw_base = rest[4] - rest[3]
    paw_base_to_toe = rest[5] - rest[4]
    hock_angle = math.atan2(hock_to_paw_base.y, hock_to_paw_base.x)
    toe_angle = math.atan2(paw_base_to_toe.y, paw_base_to_toe.x)
    hock_angle = lerp_angle(hock_angle, math.pi / 2.0, 0.34 * swing)
    toe_goal = math.pi if paw_base_to_toe.x < 0.0 else 0.0
    toe_angle = lerp_angle(toe_angle, toe_goal, 0.18 * swing)
    current_toe_vector = Vector(
        (math.cos(toe_angle), math.sin(toe_angle))
    ) * paw_base_to_toe.length
    paw_base = toe - current_toe_vector
    current_hock_vector = Vector(
        (math.cos(hock_angle), math.sin(hock_angle))
    ) * hock_to_paw_base.length
    hock_or_wrist = paw_base - current_hock_vector

    upper_length = (rest[2] - rest[1]).length
    lower_length = (rest[3] - rest[2]).length
    elbow_or_knee = solve_two_bone_ik(
        shoulder_or_hip,
        hock_or_wrist,
        upper_length,
        lower_length,
        rig.bend_sign,
    )
    return (
        torso_side,
        shoulder_or_hip,
        elbow_or_knee,
        hock_or_wrist,
        paw_base,
        toe,
    )


def deform_leg_point(point: Vector, rig: LegRig, phase: float) -> Vector:
    current_points = leg_pose(rig, phase)
    rest_bones = tuple(
        BonePose(start, end)
        for start, end in zip(rig.rest_points, rig.rest_points[1:])
    )
    current_bones = tuple(
        BonePose(start, end)
        for start, end in zip(current_points, current_points[1:])
    )
    mapped = [
        map_segment(point, rest_bone, current_bone)
        for rest_bone, current_bone in zip(rest_bones, current_bones)
    ]

    # The v25 limb is a continuous grid. Narrow blends at real joints keep the
    # fur connected without making the entire limb behave like rubber.
    result = mapped[0]
    joint_bands = (22.0, 18.0, 15.0, 10.0)
    for index, (joint, band) in enumerate(
        zip(rig.rest_points[1:-1], joint_bands),
        start=1,
    ):
        weight = smoothstep(joint.y - band, joint.y + band, point.y)
        result = result.lerp(mapped[index], weight)
    return result


def sample_polyline(
    points: tuple[Vector, ...],
    segment_count: int,
) -> tuple[Vector, ...]:
    lengths = [
        (end - start).length
        for start, end in zip(points, points[1:])
    ]
    total = sum(lengths)
    samples: list[Vector] = []
    for sample_index in range(segment_count + 1):
        target = total * sample_index / segment_count
        walked = 0.0
        for index, length in enumerate(lengths):
            if walked + length >= target or index == len(lengths) - 1:
                amount = 0.0 if length <= 1e-9 else (target - walked) / length
                samples.append(points[index].lerp(points[index + 1], amount))
                break
            walked += length
    return tuple(samples)


def build_tail_points(armature: bpy.types.Armature) -> tuple[Vector, ...]:
    legacy = [
        bone_image_pose(armature.bones[f"tail_{index:02d}"])
        for index in range(1, 4)
    ]
    polyline = (legacy[0].start, *(bone.end for bone in legacy))
    return sample_polyline(polyline, 5)


def tail_pose(
    rest_points: tuple[Vector, ...],
    phase: float,
) -> tuple[Vector, ...]:
    current = [body_delta(rest_points[0], phase)]
    for index, (start, end) in enumerate(
        zip(rest_points, rest_points[1:]),
        start=1,
    ):
        rest_vector = end - start
        wave = math.radians(1.5 + index * 0.75) * (
            math.sin(phase * math.tau - index * 0.35)
            - math.sin(-index * 0.35)
        )
        current.append(current[-1] + rotate(rest_vector, wave))
    return tuple(current)


def deform_tail_point(
    point: Vector,
    rest_points: tuple[Vector, ...],
    phase: float,
) -> Vector:
    current_points = tail_pose(rest_points, phase)
    candidates = []
    for rest_start, rest_end, current_start, current_end in zip(
        rest_points,
        rest_points[1:],
        current_points,
        current_points[1:],
    ):
        distance = distance_to_segment(point, rest_start, rest_end)
        mapped = map_segment(
            point,
            BonePose(rest_start, rest_end),
            BonePose(current_start, current_end),
        )
        candidates.append((distance, mapped))
    candidates.sort(key=lambda item: item[0])
    if len(candidates) == 1:
        return candidates[0][1]
    total = candidates[0][0] + candidates[1][0]
    second_weight = candidates[0][0] / total if total > 1e-9 else 0.0
    return candidates[0][1].lerp(candidates[1][1], second_weight * 0.3)


def sprite_from_object(name: str) -> Sprite:
    object_ = bpy.data.objects[name]
    return Sprite(
        object=object_,
        rest_points=[
            world_to_image(Vector((vertex.co.x, vertex.co.y)))
            for vertex in object_.data.vertices
        ],
    )


def add_reference_armature(
    leg_rigs: tuple[LegRig, ...],
    tail_points: tuple[Vector, ...],
) -> None:
    old = bpy.data.objects.get("WubaiLayeredQuadrupedRig")
    if old is not None:
        bpy.data.objects.remove(old, do_unlink=True)

    armature = bpy.data.armatures.new("WubaiQuadrupedRigV2")
    object_ = bpy.data.objects.new("WubaiQuadrupedRigV2", armature)
    bpy.context.collection.objects.link(object_)
    bpy.context.view_layer.objects.active = object_
    object_.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def add_bone(
        name: str,
        start: Vector,
        end: Vector,
        parent: bpy.types.EditBone | None = None,
    ) -> bpy.types.EditBone:
        bone = armature.edit_bones.new(name)
        bone.head = image_to_world(start, 0.1)
        bone.tail = image_to_world(end, 0.1)
        bone.parent = parent
        return bone

    spine_points = tuple(
        Vector((455.0 + index * 125.0, 610.0))
        for index in range(6)
    )
    spine_parent = None
    spine_bones = []
    for index, (start, end) in enumerate(
        zip(spine_points, spine_points[1:]),
        start=1,
    ):
        spine_parent = add_bone(
            f"spine_{index:02d}",
            start,
            end,
            spine_parent,
        )
        spine_bones.append(spine_parent)

    tail_parent = spine_bones[-1]
    for index, (start, end) in enumerate(
        zip(tail_points, tail_points[1:]),
        start=1,
    ):
        tail_parent = add_bone(
            f"tail_{index:02d}",
            start,
            end,
            tail_parent,
        )

    for rig in leg_rigs:
        parent = spine_bones[-1] if rig.is_hind else spine_bones[0]
        labels = ("anchor", "upper", "lower", "pastern", "toe")
        for label, start, end in zip(
            labels,
            rig.rest_points,
            rig.rest_points[1:],
        ):
            parent = add_bone(
                f"{rig.name}_{label}",
                start,
                end,
                parent,
            )

    bpy.ops.object.mode_set(mode="OBJECT")
    object_.hide_render = True
    object_.show_in_front = True
    object_.display_type = "WIRE"


def configure_scene() -> bpy.types.Scene:
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = FRAME_COUNT
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = OUTPUT_WIDTH
    scene.render.resolution_y = OUTPUT_HEIGHT
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.film_transparent = True
    scene.render.image_settings.compression = 35
    scene.render.fps = 12
    scene.render.fps_base = 1.0
    return scene


def update_sprite(sprite: Sprite, points: list[Vector]) -> None:
    for vertex, point in zip(sprite.object.data.vertices, points):
        vertex.co = image_to_world(point, vertex.co.z)
    sprite.object.data.update()


def render(
    output: Path,
    leg_rigs: tuple[LegRig, ...],
    tail_points: tuple[Vector, ...],
) -> None:
    scene = configure_scene()
    body_sprites = (
        sprite_from_object("Wubai_body"),
        sprite_from_object("Wubai_c1_identity"),
    )
    limb_sprites = {
        rig.name: sprite_from_object(f"Wubai_{rig.name}")
        for rig in leg_rigs
    }
    tail_sprite = sprite_from_object("Wubai_tail")
    frames = output / "frames"
    frames.mkdir(parents=True, exist_ok=True)

    for frame_index in range(FRAME_COUNT):
        phase = frame_index / FRAME_COUNT
        for sprite in body_sprites:
            update_sprite(
                sprite,
                [body_delta(point, phase) for point in sprite.rest_points],
            )
        for rig in leg_rigs:
            sprite = limb_sprites[rig.name]
            update_sprite(
                sprite,
                [
                    deform_leg_point(point, rig, phase)
                    for point in sprite.rest_points
                ],
            )
        update_sprite(
            tail_sprite,
            [
                deform_tail_point(point, tail_points, phase)
                for point in tail_sprite.rest_points
            ],
        )
        scene.frame_set(frame_index + 1)
        scene.render.filepath = str(frames / f"walk_{frame_index:02d}.png")
        bpy.ops.render.render(write_still=True)


def write_metrics(output: Path, leg_rigs: tuple[LegRig, ...]) -> None:
    tracks = {}
    for rig in leg_rigs:
        tracks[rig.name] = []
        for frame_index in range(FRAME_COUNT):
            phase = frame_index / FRAME_COUNT
            toe = (
                rig.rest_points[-1]
                + foot_displacement(rig, phase)
                + Vector((0.0, FOOT_BASELINE_ADJUST_Y))
            )
            tracks[rig.name].append(
                {
                    "frame": frame_index,
                    "x": round(toe.x, 4),
                    "y": round(toe.y, 4),
                }
            )

    crossings = {}
    for pair_name, near_name, far_name in (
        ("fore", "near_fore", "far_fore"),
        ("hind", "near_hind", "far_hind"),
    ):
        differences = [
            near["x"] - far["x"]
            for near, far in zip(tracks[near_name], tracks[far_name])
        ]
        crossings[pair_name] = {
            "near": near_name,
            "far": far_name,
            "xDifferences": [round(value, 4) for value in differences],
            "passesInFrontAndBehind": min(differences) < 0.0 < max(differences),
        }

    data = {
        "frameCount": FRAME_COUNT,
        "sourceRig": "Mesh2Motion/mesh2motion-assets fox-cat + fox-walk",
        "sourceLicense": "CC0-1.0",
        "legSegmentCount": 5,
        "spineReferenceSegmentCount": 5,
        "tailSegmentCount": 5,
        "feet": tracks,
        "contactOrder": [
            {
                "limb": rig.name,
                "phase": round((-rig.phase_offset) % 1.0, 4),
            }
            for rig in leg_rigs
        ],
        "pairedLegCrossings": crossings,
    }
    serialized = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    for name in ("quadruped-rig-v2-metrics.json", "gait-metrics.json"):
        (output / name).write_text(serialized, encoding="utf-8")


def main() -> None:
    args = parse_args()
    output = args.output.expanduser().resolve()
    output.mkdir(parents=True, exist_ok=True)

    legacy_armature_object = bpy.data.objects.get("WubaiLayeredQuadrupedRig")
    if legacy_armature_object is None:
        raise RuntimeError(
            "Open the archived v25 wubai-layered-bone-rig.blend before running"
        )
    legacy_armature = legacy_armature_object.data
    leg_rigs = build_leg_rigs(legacy_armature)
    tail_points = build_tail_points(legacy_armature)
    add_reference_armature(leg_rigs, tail_points)
    render(output, leg_rigs, tail_points)
    write_metrics(output, leg_rigs)

    bpy.ops.file.make_paths_absolute()
    bpy.ops.wm.save_as_mainfile(
        filepath=str(output / "wubai-quadruped-rig-v2.blend")
    )
    print(f"Rendered {FRAME_COUNT} expanded-joint frames to {output}", flush=True)


if __name__ == "__main__":
    main()
