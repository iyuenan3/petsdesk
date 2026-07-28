"""Build a small 2.5D skeletal-warp walking trial for Wubai.

Run with Blender, not the system Python:

  blender --background --python tools/wubai_bone_walk.py -- \
    --source assets/trials/wubai/shortlist/c1-tactile-primary.png \
    --output assets/trials/wubai/bone-walk

This is deliberately a production-pipeline experiment, not a runtime
dependency. It keeps the approved raster master as one textured mesh, applies
an explicit quadruped skeleton and two-link IK, and renders twelve transparent
PNG frames for the existing PetsDesk frame renderer.
"""

from __future__ import annotations

import argparse
import math
import os
import sys
from dataclasses import dataclass
from pathlib import Path

import bpy
from mathutils import Vector


CANVAS_WIDTH = 1448.0
CANVAS_HEIGHT = 1086.0
GRID_COLUMNS = 145
GRID_ROWS = 109
OUTPUT_WIDTH = 720
OUTPUT_HEIGHT = 614
FRAME_COUNT = 12
WORLD_SCALE = 100.0


@dataclass(frozen=True)
class BonePose:
    start: Vector
    end: Vector


@dataclass
class RasterLayer:
    object: bpy.types.Object
    kind: str
    depth: float
    leg: "LegRig | None" = None
    segment: str | None = None


@dataclass(frozen=True)
class LegRig:
    name: str
    root: Vector
    joint: Vector
    paw: Vector
    polygon: tuple[tuple[float, float], ...]
    phase_offset: float
    stride: float
    lift: float
    bend_sign: float
    depth: float
    cut_y: float

    @property
    def upper_length(self) -> float:
        return (self.joint - self.root).length

    @property
    def lower_length(self) -> float:
        return (self.paw - self.joint).length


LEGS = (
    LegRig(
        name="near_hind",
        root=Vector((1026.0, 650.0)),
        joint=Vector((1084.0, 790.0)),
        paw=Vector((1060.0, 938.0)),
        polygon=((958, 615), (1128, 610), (1142, 965), (965, 965)),
        phase_offset=0.00,
        stride=82.0,
        lift=46.0,
        bend_sign=-1.0,
        depth=0.05,
        cut_y=724.0,
    ),
    LegRig(
        name="near_fore",
        root=Vector((520.0, 662.0)),
        joint=Vector((470.0, 808.0)),
        paw=Vector((405.0, 938.0)),
        polygon=((330, 650), (566, 640), (585, 760), (510, 865), (478, 970), (320, 970)),
        phase_offset=0.25,
        stride=82.0,
        lift=48.0,
        bend_sign=1.0,
        depth=0.06,
        cut_y=746.0,
    ),
    LegRig(
        name="far_hind",
        root=Vector((902.0, 690.0)),
        joint=Vector((842.0, 806.0)),
        paw=Vector((792.0, 908.0)),
        polygon=((735, 674), (958, 670), (955, 790), (895, 872), (858, 930), (720, 930)),
        phase_offset=0.50,
        stride=72.0,
        lift=38.0,
        bend_sign=1.0,
        depth=0.02,
        cut_y=738.0,
    ),
    LegRig(
        name="far_fore",
        root=Vector((607.0, 682.0)),
        joint=Vector((623.0, 802.0)),
        paw=Vector((624.0, 907.0)),
        polygon=((552, 661), (686, 665), (697, 928), (548, 928)),
        phase_offset=0.75,
        stride=72.0,
        lift=38.0,
        bend_sign=-1.0,
        depth=0.01,
        cut_y=735.0,
    ),
)

HEAD_CENTER = Vector((382.0, 487.0))
BODY_CENTER = Vector((780.0, 585.0))
TAIL_BASE = Vector((1025.0, 475.0))


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True)
    parser.add_argument("--output", required=True)
    return parser.parse_args(argv)


def clamp(value: float, lower: float, upper: float) -> float:
    return max(lower, min(upper, value))


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    if edge0 == edge1:
        return float(value >= edge1)
    t = clamp((value - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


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
    # A walking cat carries its body almost level. Two small vertical weight
    # shifts occur during one four-beat cycle; the pitch is intentionally tiny.
    vertical = 3.5 * math.cos(phase * math.tau * 2.0)
    horizontal = 1.5 * math.sin(phase * math.tau)
    pitch = math.radians(0.7) * math.sin(phase * math.tau)
    return Vector((horizontal, vertical)), pitch


def body_transform(point: Vector, phase: float) -> Vector:
    translation, angle = body_motion(phase)
    return transform_about(point, BODY_CENTER, translation, angle)


def head_transform(point: Vector, phase: float) -> Vector:
    base = body_transform(point, phase)
    nod = math.radians(1.0) * math.sin(phase * math.tau + math.pi / 3.0)
    body_translation, body_angle = body_motion(phase)
    body_position = transform_about(
        point,
        BODY_CENTER,
        body_translation,
        body_angle,
    )
    head_pivot = body_transform(HEAD_CENTER, phase)
    return head_pivot + rotate(body_position - head_pivot, nod)


def tail_transform(point: Vector, phase: float) -> Vector:
    body_translation, body_angle = body_motion(phase)
    base = transform_about(point, BODY_CENTER, body_translation, body_angle)
    current_pivot = body_transform(TAIL_BASE, phase)
    sway = math.radians(1.6) * math.sin(phase * math.tau - math.pi / 4.0)
    return current_pivot + rotate(base - current_pivot, sway)


def point_in_polygon(point: Vector, polygon: tuple[tuple[float, float], ...]) -> bool:
    inside = False
    previous = polygon[-1]
    for current in polygon:
        x1, y1 = previous
        x2, y2 = current
        crosses = (y1 > point.y) != (y2 > point.y)
        if crosses:
            intersection_x = (x2 - x1) * (point.y - y1) / (y2 - y1) + x1
            if point.x < intersection_x:
                inside = not inside
        previous = current
    return inside


def distance_to_segment(point: Vector, start: Vector, end: Vector) -> tuple[float, float]:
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


def leg_target(leg: LegRig, phase: float) -> Vector:
    local_phase = (phase + leg.phase_offset) % 1.0
    stance_fraction = 0.62
    nominal_offset = leg.paw - leg.root
    if local_phase < stance_fraction:
        amount = local_phase / stance_fraction
        relative_x = -leg.stride / 2.0 + leg.stride * amount
        lift = 0.0
    else:
        amount = (local_phase - stance_fraction) / (1.0 - stance_fraction)
        eased = amount * amount * (3.0 - 2.0 * amount)
        relative_x = leg.stride / 2.0 - leg.stride * eased
        lift = leg.lift * math.sin(math.pi * amount)

    current_root = body_transform(leg.root, phase)
    return Vector(
        (
            current_root.x + nominal_offset.x + relative_x,
            leg.paw.y - lift,
        )
    )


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
    unit = direction.normalized() if direction.length > 1e-9 else Vector((0.0, 1.0))
    along = (
        upper_length * upper_length
        - lower_length * lower_length
        + distance * distance
    ) / (2.0 * distance)
    height_squared = max(0.0, upper_length * upper_length - along * along)
    perpendicular = Vector((-unit.y, unit.x)) * bend_sign
    return root + unit * along + perpendicular * math.sqrt(height_squared)


def leg_pose(leg: LegRig, phase: float) -> tuple[BonePose, BonePose]:
    root = body_transform(leg.root, phase)
    paw = leg_target(leg, phase)
    joint = solve_two_bone_ik(
        root,
        paw,
        leg.upper_length,
        leg.lower_length,
        leg.bend_sign,
    )
    return BonePose(root, joint), BonePose(joint, paw)


def deform_leg_point(point: Vector, leg: LegRig, phase: float) -> Vector:
    rest_upper = BonePose(leg.root, leg.joint)
    rest_lower = BonePose(leg.joint, leg.paw)
    current_upper, current_lower = leg_pose(leg, phase)

    upper_distance, upper_amount = distance_to_segment(
        point,
        rest_upper.start,
        rest_upper.end,
    )
    lower_distance, lower_amount = distance_to_segment(
        point,
        rest_lower.start,
        rest_lower.end,
    )
    upper_point = map_segment(point, rest_upper, current_upper)
    lower_point = map_segment(point, rest_lower, current_lower)

    # Crossfade at the joint instead of making a hard crease. Near the root,
    # keep a meaningful share of the torso transform so the shoulder or hip
    # does not tear away from the body.
    if upper_distance + lower_distance <= 1e-9:
        lower_weight = float(lower_amount > 0.0)
    else:
        lower_weight = upper_distance / (upper_distance + lower_distance)
    joint_blend = smoothstep(0.34, 0.72, upper_amount)
    lower_weight = 0.55 * lower_weight + 0.45 * joint_blend
    skinned = upper_point.lerp(lower_point, lower_weight)

    root_blend = smoothstep(0.02, 0.28, upper_amount)
    return body_transform(point, phase).lerp(skinned, root_blend)


def deform_body_point(point: Vector, phase: float) -> Vector:
    head_dx = (point.x - HEAD_CENTER.x) / 215.0
    head_dy = (point.y - HEAD_CENTER.y) / 205.0
    if point.x < 585.0 and head_dx * head_dx + head_dy * head_dy <= 1.0:
        return head_transform(point, phase)

    tail_polygon = (
        (972, 405),
        (1065, 438),
        (1260, 45),
        (1215, 410),
        (1100, 590),
        (992, 565),
    )
    if point_in_polygon(point, tail_polygon):
        return tail_transform(point, phase)

    return body_transform(point, phase)


def image_to_world(point: Vector, depth: float = 0.0) -> tuple[float, float, float]:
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


def create_raster_material(source_path: str) -> bpy.types.Material:
    material = bpy.data.materials.new("WubaiRasterMaterial")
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
    image_node.image = bpy.data.images.load(source_path, check_existing=False)
    image_node.interpolation = "Linear"
    links.new(image_node.outputs["Color"], emission.inputs["Color"])
    links.new(image_node.outputs["Alpha"], mix.inputs["Fac"])
    links.new(transparent.outputs["BSDF"], mix.inputs[1])
    links.new(emission.outputs["Emission"], mix.inputs[2])
    links.new(mix.outputs["Shader"], output.inputs["Surface"])
    return material


def create_textured_layers(
    source_path: str,
) -> tuple[list[RasterLayer], list[Vector]]:
    rest_points: list[Vector] = []
    vertices = []
    uvs = []
    faces_by_layer: dict[str, list[tuple[int, int, int, int]]] = {"body": []}
    for leg in LEGS:
        faces_by_layer[f"{leg.name}_upper"] = []
        faces_by_layer[f"{leg.name}_lower"] = []

    for row in range(GRID_ROWS + 1):
        py = CANVAS_HEIGHT * row / GRID_ROWS
        for column in range(GRID_COLUMNS + 1):
            px = CANVAS_WIDTH * column / GRID_COLUMNS
            point = Vector((px, py))
            rest_points.append(point)
            vertices.append(image_to_world(point))
            uvs.append((px / CANVAS_WIDTH, 1.0 - py / CANVAS_HEIGHT))

    row_width = GRID_COLUMNS + 1
    for row in range(GRID_ROWS):
        for column in range(GRID_COLUMNS):
            lower_left = row * row_width + column
            lower_right = lower_left + 1
            upper_left = lower_left + row_width
            upper_right = upper_left + 1
            face = (lower_left, lower_right, upper_right, upper_left)
            center = sum(
                (rest_points[index] for index in face),
                Vector((0.0, 0.0)),
            ) / 4.0
            cut_from_body = any(
                center.y >= leg.cut_y
                and point_in_polygon(center, leg.polygon)
                for leg in LEGS
            )
            if not cut_from_body:
                faces_by_layer["body"].append(face)
            # Limb layers intentionally overlap the body around each proximal
            # joint. The body is only cut lower down. This hides joint seams
            # during rotation without baking the original lower leg in place.
            for leg in LEGS:
                if point_in_polygon(center, leg.polygon):
                    upper_distance, _ = distance_to_segment(
                        center,
                        leg.root,
                        leg.joint,
                    )
                    lower_distance, _ = distance_to_segment(
                        center,
                        leg.joint,
                        leg.paw,
                    )
                    if upper_distance <= lower_distance:
                        faces_by_layer[f"{leg.name}_upper"].append(face)
                        primary_segment = "upper"
                    else:
                        faces_by_layer[f"{leg.name}_lower"].append(face)
                        primary_segment = "lower"

                    # A narrow overlap around the physical joint prevents
                    # sub-pixel cracks when two rigid textured segments rotate
                    # away from their shared rest angle.
                    if (center - leg.joint).length <= 20.0:
                        other_segment = (
                            "lower" if primary_segment == "upper" else "upper"
                        )
                        faces_by_layer[
                            f"{leg.name}_{other_segment}"
                        ].append(face)

    material = create_raster_material(source_path)
    layers: list[RasterLayer] = []

    def make_layer(
        name: str,
        faces: list[tuple[int, int, int, int]],
        depth: float,
        leg: LegRig | None,
        segment: str | None,
    ) -> RasterLayer:
        mesh = bpy.data.meshes.new(f"WubaiRasterMesh_{name}")
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        uv_layer = mesh.uv_layers.new(name="UVMap")
        for polygon in mesh.polygons:
            for loop_index in polygon.loop_indices:
                vertex_index = mesh.loops[loop_index].vertex_index
                uv_layer.data[loop_index].uv = uvs[vertex_index]
        mesh.materials.append(material)
        object_ = bpy.data.objects.new(f"WubaiRaster_{name}", mesh)
        bpy.context.collection.objects.link(object_)
        return RasterLayer(
            object=object_,
            kind="leg" if leg else "body",
            depth=depth,
            leg=leg,
            segment=segment,
        )

    # Camera sits above positive Z, so larger depth values render in front.
    layers.append(make_layer("body", faces_by_layer["body"], 0.04, None, None))
    for leg in sorted(LEGS, key=lambda item: item.depth):
        layers.append(
            make_layer(
                f"{leg.name}_upper",
                faces_by_layer[f"{leg.name}_upper"],
                leg.depth + 0.001,
                leg,
                "upper",
            )
        )
        layers.append(
            make_layer(
                f"{leg.name}_lower",
                faces_by_layer[f"{leg.name}_lower"],
                leg.depth + 0.002,
                leg,
                "lower",
            )
        )
    return layers, rest_points


def create_armature_reference() -> bpy.types.Object:
    armature = bpy.data.armatures.new("WubaiQuadrupedRig")
    armature_object = bpy.data.objects.new("WubaiQuadrupedRig", armature)
    bpy.context.collection.objects.link(armature_object)
    bpy.context.view_layer.objects.active = armature_object
    armature_object.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def add_bone(name: str, start: Vector, end: Vector, parent=None):
        bone = armature.edit_bones.new(name)
        bone.head = image_to_world(start, 0.2)
        bone.tail = image_to_world(end, 0.2)
        bone.parent = parent
        return bone

    spine = add_bone("spine", Vector((570, 565)), Vector((1005, 575)))
    neck = add_bone("neck", Vector((570, 565)), HEAD_CENTER, spine)
    add_bone("head", HEAD_CENTER, Vector((290, 490)), neck)
    tail_1 = add_bone("tail_01", TAIL_BASE, Vector((1100, 380)), spine)
    tail_2 = add_bone("tail_02", Vector((1100, 380)), Vector((1165, 250)), tail_1)
    add_bone("tail_03", Vector((1165, 250)), Vector((1200, 95)), tail_2)
    for leg in LEGS:
        upper = add_bone(f"{leg.name}_upper", leg.root, leg.joint, spine)
        add_bone(f"{leg.name}_lower", leg.joint, leg.paw, upper)

    bpy.ops.object.mode_set(mode="OBJECT")
    armature_object.hide_render = True
    armature_object.show_in_front = True
    armature_object.display_type = "WIRE"
    return armature_object


def create_camera(scene: bpy.types.Scene) -> None:
    camera_data = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (0.0, 0.0, 10.0)
    camera.rotation_euler = (0.0, 0.0, 0.0)
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 12.50
    scene.camera = camera


def apply_frame(
    layers: list[RasterLayer],
    rest_points: list[Vector],
    frame_index: int,
) -> None:
    phase = frame_index / FRAME_COUNT
    for layer in layers:
        for vertex, rest_point in zip(layer.object.data.vertices, rest_points):
            if layer.kind == "leg" and layer.leg is not None:
                current_upper, current_lower = leg_pose(layer.leg, phase)
                if layer.segment == "lower":
                    deformed = map_segment(
                        rest_point,
                        BonePose(layer.leg.joint, layer.leg.paw),
                        current_lower,
                    )
                else:
                    deformed = map_segment(
                        rest_point,
                        BonePose(layer.leg.root, layer.leg.joint),
                        current_upper,
                    )
            else:
                deformed = deform_body_point(rest_point, phase)
            vertex.co = image_to_world(deformed, layer.depth)
        layer.object.data.update()


def main() -> None:
    args = parse_args()
    source_path = str(Path(args.source).expanduser().resolve())
    output_directory = Path(args.output).expanduser().resolve()
    frames_directory = output_directory / "frames"
    frames_directory.mkdir(parents=True, exist_ok=True)

    if not os.path.isfile(source_path):
        raise FileNotFoundError(source_path)

    scene = reset_scene()
    raster_layers, rest_points = create_textured_layers(source_path)
    create_armature_reference()
    create_camera(scene)

    for frame_index in range(FRAME_COUNT):
        apply_frame(raster_layers, rest_points, frame_index)
        scene.frame_set(frame_index + 1)
        scene.render.filepath = str(
            frames_directory / f"walk_{frame_index:02d}.png"
        )
        bpy.ops.render.render(write_still=True)

    apply_frame(raster_layers, rest_points, 0)
    bpy.ops.wm.save_as_mainfile(
        filepath=str(output_directory / "wubai-bone-rig.blend")
    )
    print(
        f"Rendered {FRAME_COUNT} frames to {frames_directory}",
        flush=True,
    )


if __name__ == "__main__":
    main()
