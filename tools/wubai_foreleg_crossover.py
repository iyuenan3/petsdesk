"""Render a 24 fps Wubai foreleg-crossover test from purpose-made layers.

Run with Blender:

  blender -b --python tools/wubai_foreleg_crossover.py -- \
    --components assets/trials/wubai/foreleg-rig-v1/components \
    --output assets/trials/wubai/foreleg-rig-v1/render-v1 \
    --debug-limbs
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


CANVAS_WIDTH = 720.0
CANVAS_HEIGHT = 614.0
WORLD_SCALE = 100.0
OUTPUT_WIDTH = 720
OUTPUT_HEIGHT = 614
FRAME_COUNT = 24
FPS = 24
FEET_BASELINE_Y = 593.0
BODY_VISIBLE_LEFT = 42.0
BODY_VISIBLE_HEIGHT = 471.0
STANCE_FRACTION = 0.64


@dataclass(frozen=True)
class BonePose:
    start: Vector
    end: Vector


@dataclass(frozen=True)
class LegRig:
    name: str
    rest_points: tuple[Vector, ...]
    phase_offset: float
    stride: float
    lift: float
    bend_sign: float
    depth: float


@dataclass
class SpriteMesh:
    object: bpy.types.Object
    name: str
    rest_points: list[Vector]
    rig: LegRig | None = None


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--components", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--debug-limbs", action="store_true")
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


def foot_displacement(rig: LegRig, phase: float) -> tuple[Vector, bool]:
    local_phase = (phase + rig.phase_offset) % 1.0
    if local_phase < STANCE_FRACTION:
        amount = local_phase / STANCE_FRACTION
        offset_x = -rig.stride / 2.0 + rig.stride * amount
        lift = 0.0
        planted = True
    else:
        amount = (local_phase - STANCE_FRACTION) / (
            1.0 - STANCE_FRACTION
        )
        eased = smoothstep(0.0, 1.0, amount)
        offset_x = rig.stride / 2.0 - rig.stride * eased
        lift = rig.lift * math.sin(math.pi * amount) ** 1.6
        planted = False
    return Vector((offset_x, -lift)), planted


def leg_pose(rig: LegRig, phase: float) -> tuple[Vector, ...]:
    rest = rig.rest_points
    local_phase = (phase + rig.phase_offset) % 1.0
    if local_phase < STANCE_FRACTION:
        swing = 0.0
    else:
        amount = (local_phase - STANCE_FRACTION) / (
            1.0 - STANCE_FRACTION
        )
        swing = math.sin(math.pi * amount) ** 1.5

    glide = Vector(
        (
            3.0 * math.sin(local_phase * math.tau),
            1.5 * math.cos(local_phase * math.tau * 2.0),
        )
    )
    root = rest[0] + glide
    shoulder = rest[1] + glide
    displacement, _ = foot_displacement(rig, phase)
    toe = rest[5] + displacement

    wrist_to_paw = rest[4] - rest[3]
    paw_to_toe = rest[5] - rest[4]
    wrist_angle = math.atan2(wrist_to_paw.y, wrist_to_paw.x)
    toe_angle = math.atan2(paw_to_toe.y, paw_to_toe.x)
    wrist_angle = lerp_angle(
        wrist_angle,
        math.pi / 2.0,
        0.30 * swing,
    )
    toe_goal = math.pi if paw_to_toe.x < 0.0 else 0.0
    toe_angle = lerp_angle(toe_angle, toe_goal, 0.16 * swing)
    current_toe_vector = Vector(
        (math.cos(toe_angle), math.sin(toe_angle))
    ) * paw_to_toe.length
    paw_base = toe - current_toe_vector
    current_wrist_vector = Vector(
        (math.cos(wrist_angle), math.sin(wrist_angle))
    ) * wrist_to_paw.length
    wrist = paw_base - current_wrist_vector

    upper_length = (rest[2] - rest[1]).length
    lower_length = (rest[3] - rest[2]).length
    shoulder_to_wrist = wrist - shoulder
    reach = shoulder_to_wrist.length
    minimum_reach = abs(upper_length - lower_length) + 0.01
    maximum_reach = upper_length + lower_length - 0.01
    if reach > 1e-9 and reach > maximum_reach:
        correction = shoulder_to_wrist.normalized() * (
            reach - maximum_reach
        )
        root += correction
        shoulder += correction
    elif reach > 1e-9 and reach < minimum_reach:
        correction = shoulder_to_wrist.normalized() * (
            minimum_reach - reach
        )
        root -= correction
        shoulder -= correction
    elbow = solve_two_bone_ik(
        shoulder,
        wrist,
        upper_length,
        lower_length,
        rig.bend_sign,
    )
    return (root, shoulder, elbow, wrist, paw_base, toe)


def deform_leg_point(
    point: Vector,
    rig: LegRig,
    phase: float,
) -> Vector:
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
    result = mapped[0]
    joint_bands = (8.0, 10.0, 8.0, 6.0)
    for index, (joint, band) in enumerate(
        zip(rig.rest_points[1:-1], joint_bands),
        start=1,
    ):
        weight = smoothstep(joint.y - band, joint.y + band, point.y)
        result = result.lerp(mapped[index], weight)
    return result


def reset_scene() -> bpy.types.Scene:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (
        bpy.data.meshes,
        bpy.data.materials,
        bpy.data.cameras,
        bpy.data.armatures,
    ):
        for block in list(collection):
            if block.users == 0:
                collection.remove(block)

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
    scene.render.image_settings.compression = 35
    scene.render.film_transparent = True
    scene.render.fps = FPS
    scene.render.fps_base = 1.0
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0
    return scene


def create_raster_material(
    source_path: Path,
    name: str,
) -> bpy.types.Material:
    material = bpy.data.materials.new(f"Wubai_{name}_Material")
    material.use_nodes = True
    material.surface_render_method = "BLENDED"
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    nodes.clear()

    output = nodes.new("ShaderNodeOutputMaterial")
    transparent = nodes.new("ShaderNodeBsdfTransparent")
    emission = nodes.new("ShaderNodeEmission")
    mix = nodes.new("ShaderNodeMixShader")
    image_node = nodes.new("ShaderNodeTexImage")
    image_node.image = bpy.data.images.load(
        str(source_path),
        check_existing=False,
    )
    image_node.interpolation = "Linear"
    image_node.image.alpha_mode = "STRAIGHT"
    links.new(image_node.outputs["Color"], emission.inputs["Color"])
    links.new(image_node.outputs["Alpha"], mix.inputs["Fac"])
    links.new(transparent.outputs["BSDF"], mix.inputs[1])
    links.new(emission.outputs["Emission"], mix.inputs[2])
    links.new(mix.outputs["Shader"], output.inputs["Surface"])
    return material


def create_grid_sprite(
    source_path: Path,
    name: str,
    position: Vector,
    render_size: Vector,
    depth: float,
    columns: int,
    rows: int,
    rig: LegRig | None = None,
) -> SpriteMesh:
    rest_points: list[Vector] = []
    vertices = []
    uvs = []
    for row in range(rows + 1):
        local_y = render_size.y * row / rows
        for column in range(columns + 1):
            local_x = render_size.x * column / columns
            point = position + Vector((local_x, local_y))
            rest_points.append(point)
            vertices.append(image_to_world(point, depth))
            uvs.append((column / columns, 1.0 - row / rows))

    faces = []
    row_width = columns + 1
    for row in range(rows):
        for column in range(columns):
            lower_left = row * row_width + column
            lower_right = lower_left + 1
            upper_left = lower_left + row_width
            upper_right = upper_left + 1
            faces.append(
                (lower_left, lower_right, upper_right, upper_left)
            )

    mesh = bpy.data.meshes.new(f"Wubai_{name}_Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for polygon in mesh.polygons:
        for loop_index in polygon.loop_indices:
            vertex_index = mesh.loops[loop_index].vertex_index
            uv_layer.data[loop_index].uv = uvs[vertex_index]

    mesh.materials.append(create_raster_material(source_path, name))
    object_ = bpy.data.objects.new(f"Wubai_{name}", mesh)
    bpy.context.collection.objects.link(object_)
    return SpriteMesh(object_, name, rest_points, rig)


def create_camera(scene: bpy.types.Scene) -> None:
    camera_data = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (0.0, 0.0, 10.0)
    camera.rotation_euler = (0.0, 0.0, 0.0)
    camera_data.type = "ORTHO"
    # Blender's orthographic scale describes the horizontal gate. Matching
    # it to the logical canvas width makes one image-space unit equal one
    # output pixel in both axes at the configured aspect ratio.
    camera_data.ortho_scale = CANVAS_WIDTH / WORLD_SCALE
    scene.camera = camera


def build_leg_rig(
    name: str,
    record: dict[str, object],
    scale: float,
    root_target: Vector,
    phase_offset: float,
    stride: float,
    lift: float,
    depth: float,
) -> tuple[LegRig, Vector, Vector]:
    controls = record["controls"]
    local_points = tuple(
        Vector((float(point["x"]), float(point["y"])))
        for point in controls
    )
    position = root_target - local_points[0] * scale
    rest_points = tuple(position + point * scale for point in local_points)
    toe_delta_y = FEET_BASELINE_Y - rest_points[-1].y
    position.y += toe_delta_y
    rest_points = tuple(
        Vector((point.x, point.y + toe_delta_y))
        for point in rest_points
    )
    rig = LegRig(
        name=name,
        rest_points=rest_points,
        phase_offset=phase_offset,
        stride=stride,
        lift=lift,
        bend_sign=-1.0,
        depth=depth,
    )
    render_size = Vector(
        (
            float(record["size"][0]) * scale,
            float(record["size"][1]) * scale,
        )
    )
    return rig, position, render_size


def create_sprites(
    components: Path,
) -> tuple[list[SpriteMesh], tuple[LegRig, ...], dict[str, object]]:
    metadata = json.loads(
        (components / "components.json").read_text(encoding="utf-8")
    )
    records = metadata["components"]
    body = records["body_plate"]
    body_visible = body["visibleBounds"]
    visible_height = float(body_visible[3] - body_visible[1])
    scale = BODY_VISIBLE_HEIGHT / visible_height
    body_position = Vector(
        (
            BODY_VISIBLE_LEFT - float(body_visible[0]) * scale,
            FEET_BASELINE_Y - float(body_visible[3]) * scale,
        )
    )
    body_size = Vector(
        (
            float(body["size"][0]) * scale,
            float(body["size"][1]) * scale,
        )
    )

    near, near_position, near_size = build_leg_rig(
        "near_foreleg",
        records["near_foreleg"],
        scale,
        Vector((216.0, 0.0)),
        0.0,
        64.0,
        26.0,
        0.060,
    )
    far, far_position, far_size = build_leg_rig(
        "far_foreleg",
        records["far_foreleg"],
        scale,
        Vector((226.0, 0.0)),
        0.5,
        60.0,
        24.0,
        0.010,
    )
    sprites = [
        create_grid_sprite(
            components / "far_foreleg.png",
            "far_foreleg",
            far_position,
            far_size,
            far.depth,
            36,
            72,
            far,
        ),
        create_grid_sprite(
            components / "near_foreleg.png",
            "near_foreleg",
            near_position,
            near_size,
            near.depth,
            48,
            72,
            near,
        ),
        create_grid_sprite(
            components / "body_plate.png",
            "body_plate",
            body_position,
            body_size,
            0.040,
            1,
            1,
        ),
        create_grid_sprite(
            components / "near_shoulder_overlay.png",
            "near_shoulder_overlay",
            body_position,
            body_size,
            0.070,
            1,
            1,
        ),
    ]
    layout = {
        "scale": scale,
        "bodyPosition": list(body_position),
        "bodyRenderSize": list(body_size),
        "nearPosition": list(near_position),
        "farPosition": list(far_position),
    }
    return sprites, (near, far), layout


def add_reference_armature(rigs: tuple[LegRig, ...]) -> None:
    armature = bpy.data.armatures.new("WubaiForelegCrossoverRig")
    object_ = bpy.data.objects.new("WubaiForelegCrossoverRig", armature)
    bpy.context.collection.objects.link(object_)
    bpy.context.view_layer.objects.active = object_
    object_.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for rig in rigs:
        parent = None
        labels = ("anchor", "upper", "lower", "pastern", "toe")
        for label, start, end in zip(
            labels,
            rig.rest_points,
            rig.rest_points[1:],
        ):
            bone = armature.edit_bones.new(f"{rig.name}_{label}")
            bone.head = image_to_world(start, 0.1)
            bone.tail = image_to_world(end, 0.1)
            bone.parent = parent
            parent = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    object_.hide_render = True
    object_.show_in_front = True
    object_.display_type = "WIRE"


def apply_frame(sprites: list[SpriteMesh], frame_index: int) -> None:
    phase = frame_index / FRAME_COUNT
    for sprite in sprites:
        if sprite.rig is None:
            continue
        for vertex, rest_point in zip(
            sprite.object.data.vertices,
            sprite.rest_points,
        ):
            deformed = deform_leg_point(rest_point, sprite.rig, phase)
            vertex.co = image_to_world(deformed, sprite.rig.depth)
        sprite.object.data.update()


def write_metrics(
    output: Path,
    rigs: tuple[LegRig, ...],
    layout: dict[str, object],
) -> None:
    tracks: dict[str, list[dict[str, float | bool | int]]] = {
        rig.name: [] for rig in rigs
    }
    max_segment_error = 0.0
    for frame_index in range(FRAME_COUNT):
        phase = frame_index / FRAME_COUNT
        for rig in rigs:
            current = leg_pose(rig, phase)
            _, planted = foot_displacement(rig, phase)
            for rest_start, rest_end, current_start, current_end in zip(
                rig.rest_points,
                rig.rest_points[1:],
                current,
                current[1:],
            ):
                rest_length = (rest_end - rest_start).length
                current_length = (current_end - current_start).length
                max_segment_error = max(
                    max_segment_error,
                    abs(current_length - rest_length),
                )
            tracks[rig.name].append(
                {
                    "frame": frame_index,
                    "x": round(current[-1].x, 4),
                    "y": round(current[-1].y, 4),
                    "planted": planted,
                }
            )
    differences = [
        near["x"] - far["x"]
        for near, far in zip(
            tracks["near_foreleg"],
            tracks["far_foreleg"],
        )
    ]
    planted_y = [
        point["y"]
        for track in tracks.values()
        for point in track
        if point["planted"]
    ]
    report = {
        "frameCount": FRAME_COUNT,
        "fps": FPS,
        "feetBaselineY": FEET_BASELINE_Y,
        "stanceFraction": STANCE_FRACTION,
        "layout": layout,
        "legSegmentCount": 5,
        "maxSegmentLengthError": max_segment_error,
        "plantedFootYRange": [min(planted_y), max(planted_y)],
        "xDifferences": differences,
        "passesInFrontAndBehind": min(differences) < 0 < max(differences),
        "tracks": tracks,
    }
    (output / "crossover-metrics.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def render(
    scene: bpy.types.Scene,
    sprites: list[SpriteMesh],
    output: Path,
    debug_limbs: bool,
) -> None:
    frames = output / "frames"
    frames.mkdir(parents=True, exist_ok=True)
    for frame_index in range(FRAME_COUNT):
        apply_frame(sprites, frame_index)
        scene.frame_set(frame_index + 1)
        scene.render.filepath = str(frames / f"walk_{frame_index:02d}.png")
        bpy.ops.render.render(write_still=True)

    if debug_limbs:
        for target in (sprite for sprite in sprites if sprite.rig is not None):
            debug_frames = output / "limb-debug" / target.name
            debug_frames.mkdir(parents=True, exist_ok=True)
            for sprite in sprites:
                sprite.object.hide_render = sprite is not target
            for frame_index in range(FRAME_COUNT):
                apply_frame(sprites, frame_index)
                scene.frame_set(frame_index + 1)
                scene.render.filepath = str(
                    debug_frames / f"walk_{frame_index:02d}.png"
                )
                bpy.ops.render.render(write_still=True)
        for sprite in sprites:
            sprite.object.hide_render = False


def main() -> None:
    args = parse_args()
    components = args.components.expanduser().resolve()
    output = args.output.expanduser().resolve()
    output.mkdir(parents=True, exist_ok=True)
    if not (components / "components.json").is_file():
        raise FileNotFoundError(components / "components.json")

    scene = reset_scene()
    create_camera(scene)
    sprites, rigs, layout = create_sprites(components)
    add_reference_armature(rigs)
    render(scene, sprites, output, args.debug_limbs)
    write_metrics(output, rigs, layout)
    apply_frame(sprites, 0)
    bpy.ops.wm.save_as_mainfile(
        filepath=str(output / "wubai-foreleg-crossover-rig.blend")
    )
    print(
        f"Rendered {FRAME_COUNT} frames at {FPS} fps to {output}",
        flush=True,
    )


if __name__ == "__main__":
    main()
