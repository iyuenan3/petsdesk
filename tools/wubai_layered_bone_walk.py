"""Render Wubai's layered three-segment walk-cycle experiment in Blender.

Run after ``prepare_wubai_bone_rig.py``:

  blender --background --python tools/wubai_layered_bone_walk.py -- \
    --components assets/trials/wubai/bone-rig-source/components \
    --output assets/trials/wubai/bone-walk-v5

This is an offline asset-production experiment. The approved C1 pose supplies
the visible torso, tail, and every visible limb. Generated complete layers sit
behind it only where C1 lacks pixels. Each limb stays on one continuous
textured mesh and is deformed by a three-segment chain. The torso renders above
wide limb-root overlaps, hiding their attachment without replacing C1 fur.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import sys
from dataclasses import dataclass
from pathlib import Path

import bpy
from mathutils import Vector


CANVAS_WIDTH = 1448.0
CANVAS_HEIGHT = 1086.0
OUTPUT_WIDTH = 720
OUTPUT_HEIGHT = 614
FRAME_COUNT = 12
WORLD_SCALE = 100.0
GROUND_Y = 950.0


@dataclass(frozen=True)
class BonePose:
    start: Vector
    end: Vector


@dataclass(frozen=True)
class LimbSpec:
    name: str
    position: Vector
    root_local: Vector
    joint_local: Vector
    ankle_local: Vector
    paw_local: Vector
    phase_offset: float
    stride: float
    lift: float
    bend_sign: float
    depth: float

    @property
    def root(self) -> Vector:
        return self.position + self.root_local

    @property
    def joint(self) -> Vector:
        return self.position + self.joint_local

    @property
    def paw(self) -> Vector:
        return self.position + self.paw_local

    @property
    def ankle(self) -> Vector:
        return self.position + self.ankle_local

    @property
    def upper_length(self) -> float:
        return (self.joint - self.root).length

    @property
    def middle_length(self) -> float:
        return (self.ankle - self.joint).length

    @property
    def foot_length(self) -> float:
        return (self.paw - self.ankle).length


@dataclass
class SpriteMesh:
    object: bpy.types.Object
    name: str
    depth: float
    rest_points: list[Vector]
    limb: LimbSpec | None = None


BODY_POSITION = Vector((375.0, 385.0))
BODY_RENDER_SIZE = Vector((800.0, 390.0))
HEAD_POSITION = Vector((205.0, 350.0))
TAIL_POSITION = Vector((1010.0, 35.0))
BODY_CENTER = BODY_POSITION + BODY_RENDER_SIZE / 2.0
HEAD_PIVOT = HEAD_POSITION + Vector((282.0, 176.0))

LIMBS = (
    LimbSpec(
        name="near_hind",
        position=Vector((0.0, 0.0)),
        root_local=Vector((1040.0, 620.0)),
        joint_local=Vector((1090.0, 760.0)),
        ankle_local=Vector((1065.0, 875.0)),
        paw_local=Vector((1040.0, 930.0)),
        phase_offset=0.00,
        stride=130.0,
        lift=43.0,
        bend_sign=1.0,
        depth=0.030,
    ),
    LimbSpec(
        name="near_fore",
        position=Vector((0.0, 0.0)),
        root_local=Vector((520.0, 640.0)),
        joint_local=Vector((470.0, 790.0)),
        ankle_local=Vector((420.0, 890.0)),
        paw_local=Vector((390.0, 930.0)),
        # `leg_target` adds the offset, so a contact at global phase 0.25
        # requires an offset of 0.75. The resulting contact order is the
        # feline lateral sequence: near hind, near fore, far hind, far fore.
        phase_offset=0.75,
        stride=130.0,
        lift=45.0,
        bend_sign=-1.0,
        depth=0.031,
    ),
    LimbSpec(
        name="far_hind",
        # C1's far hind leg is shifted right under the same hip in the side
        # projection. The texture remains C1; only its layer origin changes.
        position=Vector((170.0, 0.0)),
        root_local=Vector((880.0, 640.0)),
        joint_local=Vector((900.0, 770.0)),
        ankle_local=Vector((825.0, 880.0)),
        paw_local=Vector((790.0, 920.0)),
        phase_offset=0.50,
        stride=130.0,
        lift=34.0,
        bend_sign=1.0,
        depth=0.010,
    ),
    LimbSpec(
        name="far_fore",
        # Likewise bring C1's far foreleg back under the shoulder so the two
        # projected feet can pass one another instead of staying in slots.
        position=Vector((-150.0, 0.0)),
        root_local=Vector((620.0, 640.0)),
        joint_local=Vector((635.0, 780.0)),
        ankle_local=Vector((625.0, 880.0)),
        paw_local=Vector((610.0, 920.0)),
        phase_offset=0.25,
        stride=130.0,
        lift=34.0,
        bend_sign=-1.0,
        depth=0.011,
    ),
)

TAIL_REST_BONES = (
    BonePose(
        TAIL_POSITION + Vector((22.0, 432.0)),
        TAIL_POSITION + Vector((88.0, 342.0)),
    ),
    BonePose(
        TAIL_POSITION + Vector((88.0, 342.0)),
        TAIL_POSITION + Vector((170.0, 212.0)),
    ),
    BonePose(
        TAIL_POSITION + Vector((170.0, 212.0)),
        TAIL_POSITION + Vector((225.0, 58.0)),
    ),
)


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--components", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument(
        "--debug-limbs",
        action="store_true",
        help="Also render each limb alone for deformation review.",
    )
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


def transform_about(
    point: Vector,
    center: Vector,
    translation: Vector,
    angle: float,
) -> Vector:
    return center + translation + rotate(point - center, angle)


def body_motion(phase: float) -> tuple[Vector, float]:
    # A slow cat walk is low-impact. This is only the shared translation;
    # shoulder and pelvis move separately in `body_transform`.
    vertical = 0.8 * math.cos(phase * math.tau * 2.0)
    horizontal = 1.2 * math.sin(phase * math.tau)
    pitch = math.radians(0.2) * math.sin(phase * math.tau)
    return Vector((horizontal, vertical)), pitch


def body_transform(point: Vector, phase: float) -> Vector:
    translation, angle = body_motion(phase)
    transformed = transform_about(point, BODY_CENTER, translation, angle)

    # A rigid plank above four moving legs reads as a mechanical toy. During
    # a feline lateral-sequence walk, pelvis and shoulder accept weight a
    # quarter cycle apart. Warp the torso continuously between those two
    # masses; the small amplitude survives at 120 pt without bending stripes
    # or opening the C1 neck seam.
    shoulder_phase = phase - 0.25
    pelvis_phase = phase
    shoulder_drop = 6.0 * math.cos(shoulder_phase * math.tau * 2.0)
    pelvis_drop = 6.0 * math.cos(pelvis_phase * math.tau * 2.0)
    shoulder_sway = 1.4 * math.sin(shoulder_phase * math.tau * 2.0)
    pelvis_sway = 1.4 * math.sin(pelvis_phase * math.tau * 2.0)
    pelvis_weight = smoothstep(
        BODY_POSITION.x + 220.0,
        BODY_POSITION.x + 620.0,
        point.x,
    )
    local_motion = Vector(
        (
            shoulder_sway * (1.0 - pelvis_weight)
            + pelvis_sway * pelvis_weight,
            shoulder_drop * (1.0 - pelvis_weight)
            + pelvis_drop * pelvis_weight,
        )
    )
    return transformed + local_motion


def head_transform(point: Vector, phase: float) -> Vector:
    body_position = body_transform(point, phase)
    current_pivot = body_transform(HEAD_PIVOT, phase)
    nod = math.radians(1.4) * math.sin(
        phase * math.tau + math.pi / 3.0
    )
    return current_pivot + rotate(body_position - current_pivot, nod)


def distance_to_segment(
    point: Vector,
    start: Vector,
    end: Vector,
) -> tuple[float, float]:
    segment = end - start
    denominator = segment.length_squared
    if denominator <= 1e-9:
        return (point - start).length, 0.0
    amount = clamp((point - start).dot(segment) / denominator, 0.0, 1.0)
    closest = start + segment * amount
    return (point - closest).length, amount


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
    height_squared = max(
        0.0,
        upper_length * upper_length - along * along,
    )
    perpendicular = Vector((-unit.y, unit.x)) * bend_sign
    return root + unit * along + perpendicular * math.sqrt(height_squared)


def leg_target(limb: LimbSpec, phase: float) -> Vector:
    local_phase = (phase + limb.phase_offset) % 1.0
    stance_fraction = 0.64
    if local_phase < stance_fraction:
        amount = local_phase / stance_fraction
        offset_x = -limb.stride / 2.0 + limb.stride * amount
        lift = 0.0
    else:
        amount = (local_phase - stance_fraction) / (1.0 - stance_fraction)
        eased = amount * amount * (3.0 - 2.0 * amount)
        offset_x = limb.stride / 2.0 - limb.stride * eased
        # Ease vertical velocity at toe-off and touch-down. A raw sine has a
        # sharp endpoint slope that looks like a paw being flicked.
        lift = limb.lift * math.sin(math.pi * amount) ** 1.5

    root = body_transform(limb.root, phase)
    return Vector((limb.paw.x + offset_x, GROUND_Y - lift))


def leg_pose(
    limb: LimbSpec,
    phase: float,
) -> tuple[BonePose, BonePose, BonePose]:
    root = body_transform(limb.root, phase)
    paw = leg_target(limb, phase)

    # Cats are digitigrade. A hind leg is not one knee plus a long rubber
    # lower leg: the knee and hock are separate joints. Forelegs likewise
    # need an elbow and carpus. Preserve the generated limb's three segment
    # lengths and let the distal segment become more vertical during swing.
    local_phase = (phase + limb.phase_offset) % 1.0
    stance_fraction = 0.64
    if local_phase < stance_fraction:
        swing_flex = 0.0
    else:
        amount = (local_phase - stance_fraction) / (1.0 - stance_fraction)
        swing_flex = math.sin(math.pi * amount) ** 1.5
    rest_foot_vector = limb.paw - limb.ankle
    rest_foot_angle = math.atan2(
        rest_foot_vector.y,
        rest_foot_vector.x,
    )
    vertical_angle = math.pi / 2.0
    foot_angle = (
        rest_foot_angle * (1.0 - 0.62 * swing_flex)
        + vertical_angle * (0.62 * swing_flex)
    )
    current_foot_vector = Vector(
        (
            math.cos(foot_angle),
            math.sin(foot_angle),
        )
    ) * limb.foot_length
    ankle = paw - current_foot_vector
    joint = solve_two_bone_ik(
        root,
        ankle,
        limb.upper_length,
        limb.middle_length,
        limb.bend_sign,
    )
    return (
        BonePose(root, joint),
        BonePose(joint, ankle),
        BonePose(ankle, paw),
    )


def deform_limb_point(
    point: Vector,
    limb: LimbSpec,
    phase: float,
) -> Vector:
    rest_upper = BonePose(limb.root, limb.joint)
    rest_middle = BonePose(limb.joint, limb.ankle)
    rest_foot = BonePose(limb.ankle, limb.paw)
    current_upper, current_middle, current_foot = leg_pose(limb, phase)

    upper_point = map_segment(point, rest_upper, current_upper)
    middle_point = map_segment(point, rest_middle, current_middle)
    foot_point = map_segment(point, rest_foot, current_foot)

    # The old automatic distance weights blended almost the entire limb
    # between two transforms. At large strides that inflated the foreleg and
    # melted the hind hock. These source sprites are authored top-to-bottom,
    # so use narrow joint bands in their local Y coordinate: each segment is
    # rigid away from a real joint, with only the fur around that joint bent.
    local_y = point.y - limb.position.y
    joint_band = 12.0
    ankle_band = 10.0
    upper_to_middle = smoothstep(
        limb.joint_local.y - joint_band,
        limb.joint_local.y + joint_band,
        local_y,
    )
    skinned = upper_point.lerp(middle_point, upper_to_middle)
    middle_to_foot = smoothstep(
        limb.ankle_local.y - ankle_band,
        limb.ankle_local.y + ankle_band,
        local_y,
    )
    skinned = skinned.lerp(foot_point, middle_to_foot)

    # Keep the visible paw pad and toes level. Only the metacarpal/metatarsal
    # above it inherits the third bone's rotation.
    translated_paw = point + (current_foot.end - rest_foot.end)
    paw_lock_start = (
        limb.ankle_local.y
        + (limb.paw_local.y - limb.ankle_local.y) * 0.62
    )
    paw_weight = smoothstep(
        paw_lock_start,
        limb.paw_local.y,
        local_y,
    )
    skinned = skinned.lerp(translated_paw, paw_weight)

    # Keep the entire proximal fur overlap attached to the torso, not just a
    # tiny band at the root. With a C1-derived layer the mask necessarily
    # contains some shoulder/hip pixels; letting those rotate immediately
    # exposes the internal polygon edge as a triangular flap. Articulation
    # therefore fades in only around the elbow/knee, safely below the body
    # silhouette.
    root_blend = smoothstep(
        limb.joint_local.y - 70.0,
        limb.joint_local.y + 18.0,
        local_y,
    )
    return body_transform(point, phase).lerp(skinned, root_blend)


def tail_pose(phase: float) -> tuple[BonePose, ...]:
    _, body_angle = body_motion(phase)
    sway_1 = math.radians(2.2) * math.sin(phase * math.tau)
    sway_2 = math.radians(3.6) * math.sin(
        phase * math.tau - math.pi / 4.0
    )
    sway_3 = math.radians(5.0) * math.sin(
        phase * math.tau - math.pi / 2.0
    )
    angles = (
        body_angle + sway_1,
        body_angle + sway_1 + sway_2,
        body_angle + sway_1 + sway_2 + sway_3,
    )

    rest_root = TAIL_REST_BONES[0].start
    current_root = body_transform(rest_root, phase)
    poses: list[BonePose] = []
    for rest, angle in zip(TAIL_REST_BONES, angles):
        rest_vector = rest.end - rest.start
        current_end = current_root + rotate(rest_vector, angle)
        poses.append(BonePose(current_root, current_end))
        current_root = current_end
    return tuple(poses)


def deform_tail_point(point: Vector, phase: float) -> Vector:
    current_bones = tail_pose(phase)
    candidates = []
    for rest, current in zip(TAIL_REST_BONES, current_bones):
        distance, amount = distance_to_segment(point, rest.start, rest.end)
        candidates.append((distance, amount, map_segment(point, rest, current)))
    candidates.sort(key=lambda item: item[0])
    nearest = candidates[0]
    if len(candidates) == 1:
        return nearest[2]
    second = candidates[1]
    total = nearest[0] + second[0]
    second_weight = nearest[0] / total if total > 1e-9 else 0.0
    return nearest[2].lerp(second[2], second_weight * 0.28)


def image_to_world(
    point: Vector,
    depth: float = 0.0,
) -> tuple[float, float, float]:
    return (
        (point.x - CANVAS_WIDTH / 2.0) / WORLD_SCALE,
        (CANVAS_HEIGHT / 2.0 - point.y) / WORLD_SCALE,
        depth,
    )


def reset_scene() -> bpy.types.Scene:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (
        bpy.data.meshes,
        bpy.data.curves,
        bpy.data.materials,
        bpy.data.cameras,
        bpy.data.lights,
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
    scene.render.film_transparent = True
    scene.render.image_settings.compression = 35
    scene.render.fps = 12
    scene.render.fps_base = 1.0
    return scene


def create_raster_material(
    source_path: Path,
    name: str,
) -> bpy.types.Material:
    material = bpy.data.materials.new(f"Wubai_{name}_Material")
    material.use_nodes = True
    material.surface_render_method = "DITHERED"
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
    depth: float,
    columns: int,
    rows: int,
    limb: LimbSpec | None = None,
    render_size: Vector | None = None,
) -> SpriteMesh:
    image = bpy.data.images.load(str(source_path), check_existing=False)
    width, height = image.size
    rendered_width = render_size.x if render_size is not None else width
    rendered_height = render_size.y if render_size is not None else height
    rest_points: list[Vector] = []
    vertices = []
    uvs = []
    for row in range(rows + 1):
        local_y = rendered_height * row / rows
        for column in range(columns + 1):
            local_x = rendered_width * column / columns
            point = position + Vector((local_x, local_y))
            rest_points.append(point)
            vertices.append(image_to_world(point, depth))
            uvs.append(
                (
                    column / columns,
                    1.0 - row / rows,
                )
            )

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

    material = create_raster_material(source_path, name)
    mesh.materials.append(material)
    object_ = bpy.data.objects.new(f"Wubai_{name}", mesh)
    bpy.context.collection.objects.link(object_)
    return SpriteMesh(object_, name, depth, rest_points, limb)


def create_sprites(components: Path) -> list[SpriteMesh]:
    metadata = json.loads(
        (components / "components.json").read_text(encoding="utf-8")
    )
    for component in (
        "body",
        "tail",
        *(limb.name for limb in LIMBS),
    ):
        if component not in metadata["components"]:
            raise KeyError(f"Missing component metadata: {component}")

    for c1_layer in (
        "c1_core",
        "c1_tail",
        *(f"c1_{limb.name}" for limb in LIMBS),
    ):
        if not (components / f"{c1_layer}.png").is_file():
            raise FileNotFoundError(components / f"{c1_layer}.png")

    sprites = [
        create_grid_sprite(
            components / "c1_tail.png",
            "c1_tail",
            Vector((0.0, 0.0)),
            0.005,
            40,
            32,
        ),
    ]
    for limb in sorted(LIMBS, key=lambda item: item.depth):
        sprites.append(
            create_grid_sprite(
                components / f"c1_{limb.name}.png",
                limb.name,
                limb.position,
                limb.depth,
                72,
                72,
                limb,
            )
        )
    sprites.append(
        create_grid_sprite(
            components / "body.png",
            "body",
            BODY_POSITION,
            0.040,
            8,
            5,
            render_size=BODY_RENDER_SIZE,
        )
    )
    sprites.append(
        create_grid_sprite(
            components / "c1_core.png",
            "c1_core",
            Vector((0.0, 0.0)),
            0.050,
            24,
            18,
        )
    )
    return sprites


def create_armature_reference() -> bpy.types.Object:
    armature = bpy.data.armatures.new("WubaiLayeredQuadrupedRig")
    armature_object = bpy.data.objects.new(
        "WubaiLayeredQuadrupedRig",
        armature,
    )
    bpy.context.collection.objects.link(armature_object)
    bpy.context.view_layer.objects.active = armature_object
    armature_object.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def add_bone(
        name: str,
        start: Vector,
        end: Vector,
        parent=None,
    ):
        bone = armature.edit_bones.new(name)
        bone.head = image_to_world(start, 0.10)
        bone.tail = image_to_world(end, 0.10)
        bone.parent = parent
        return bone

    spine = add_bone(
        "spine",
        BODY_POSITION + Vector((120.0, 220.0)),
        BODY_POSITION + Vector((690.0, 225.0)),
    )
    neck = add_bone(
        "neck",
        BODY_POSITION + Vector((120.0, 220.0)),
        HEAD_PIVOT,
        spine,
    )
    add_bone(
        "head",
        HEAD_PIVOT,
        HEAD_POSITION + Vector((120.0, 175.0)),
        neck,
    )
    parent = spine
    for index, rest in enumerate(TAIL_REST_BONES, start=1):
        parent = add_bone(f"tail_{index:02d}", rest.start, rest.end, parent)
    for limb in LIMBS:
        upper = add_bone(
            f"{limb.name}_upper",
            limb.root,
            limb.joint,
            spine,
        )
        middle = add_bone(
            f"{limb.name}_middle",
            limb.joint,
            limb.ankle,
            upper,
        )
        add_bone(
            f"{limb.name}_foot",
            limb.ankle,
            limb.paw,
            middle,
        )

    bpy.ops.object.mode_set(mode="OBJECT")
    armature_object.hide_render = True
    armature_object.show_in_front = True
    armature_object.display_type = "WIRE"
    return armature_object


def create_camera(scene: bpy.types.Scene) -> None:
    camera_data = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", camera_data)
    bpy.context.collection.objects.link(camera)
    # Match the approved C1 runtime frame: visual center x=360 and the lowest
    # planted paw at the shared y=593 feet baseline.
    camera.location = (0.175, 0.58, 10.0)
    camera.rotation_euler = (0.0, 0.0, 0.0)
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 12.50
    scene.camera = camera


def apply_frame(
    sprites: list[SpriteMesh],
    frame_index: int,
) -> None:
    phase = frame_index / FRAME_COUNT
    for sprite in sprites:
        for vertex, rest_point in zip(
            sprite.object.data.vertices,
            sprite.rest_points,
        ):
            if sprite.limb is not None:
                deformed = deform_limb_point(
                    rest_point,
                    sprite.limb,
                    phase,
                )
            elif sprite.name == "body":
                deformed = body_transform(rest_point, phase)
            elif sprite.name == "c1_core":
                deformed = body_transform(rest_point, phase)
            elif sprite.name == "c1_tail":
                deformed = deform_tail_point(rest_point, phase)
            else:
                deformed = rest_point
            vertex.co = image_to_world(deformed, sprite.depth)
        sprite.object.data.update()


def write_gait_metrics(output: Path) -> None:
    """Persist semantic foot tracks that cannot be recovered from flat PNGs."""
    tracks: dict[str, list[dict[str, float]]] = {
        limb.name: [] for limb in LIMBS
    }
    for frame_index in range(FRAME_COUNT):
        phase = frame_index / FRAME_COUNT
        for limb in LIMBS:
            target = leg_target(limb, phase)
            tracks[limb.name].append(
                {
                    "frame": frame_index,
                    "x": round(target.x, 4),
                    "y": round(target.y, 4),
                }
            )

    pairs = {}
    for pair_name, near_name, far_name in (
        ("fore", "near_fore", "far_fore"),
        ("hind", "near_hind", "far_hind"),
    ):
        differences = [
            near["x"] - far["x"]
            for near, far in zip(tracks[near_name], tracks[far_name])
        ]
        pairs[pair_name] = {
            "near": near_name,
            "far": far_name,
            "xDifferences": [round(value, 4) for value in differences],
            "passesInFrontAndBehind": min(differences) < 0 < max(differences),
        }

    contacts = sorted(
        (
            {
                "limb": limb.name,
                "phase": round((-limb.phase_offset) % 1.0, 4),
            }
            for limb in LIMBS
        ),
        key=lambda item: item["phase"],
    )
    (output / "gait-metrics.json").write_text(
        json.dumps(
            {
                "frameCount": FRAME_COUNT,
                "feet": tracks,
                "contactOrder": contacts,
                "pairedLegCrossings": pairs,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


def main() -> None:
    args = parse_args()
    components = args.components.expanduser().resolve()
    output = args.output.expanduser().resolve()
    frames = output / "frames"
    frames.mkdir(parents=True, exist_ok=True)

    if not (components / "components.json").is_file():
        raise FileNotFoundError(components / "components.json")

    scene = reset_scene()
    sprites = create_sprites(components)
    create_armature_reference()
    create_camera(scene)

    for frame_index in range(FRAME_COUNT):
        apply_frame(sprites, frame_index)
        scene.frame_set(frame_index + 1)
        scene.render.filepath = str(frames / f"walk_{frame_index:02d}.png")
        bpy.ops.render.render(write_still=True)

    if args.debug_limbs:
        for limb_sprite in (
            sprite for sprite in sprites if sprite.limb is not None
        ):
            debug_frames = output / "limb-debug" / limb_sprite.name
            debug_frames.mkdir(parents=True, exist_ok=True)
            for sprite in sprites:
                sprite.object.hide_render = sprite is not limb_sprite
            for frame_index in range(FRAME_COUNT):
                apply_frame(sprites, frame_index)
                scene.frame_set(frame_index + 1)
                scene.render.filepath = str(
                    debug_frames / f"walk_{frame_index:02d}.png"
                )
                bpy.ops.render.render(write_still=True)
        for sprite in sprites:
            sprite.object.hide_render = False

    write_gait_metrics(output)
    apply_frame(sprites, 0)
    bpy.ops.wm.save_as_mainfile(
        filepath=str(output / "wubai-layered-bone-rig.blend")
    )
    print(f"Rendered {FRAME_COUNT} frames to {frames}", flush=True)


if __name__ == "__main__":
    main()
