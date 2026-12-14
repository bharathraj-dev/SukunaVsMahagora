"""Build deterministic, Godot-ready reference assets with Blender 5.1.

Run:
  /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
    --python "/Users/bharathraj/Documents/sukuna vs mahagora/Blender/build_reference_assets.py"

Only the generated GLB files in assets/generated are written. Source assets are
opened read-only by Blender's importers; images are packed into each GLB.
"""

import bpy
import json
import math
import os
import random
import re
import struct
from mathutils import Matrix, Quaternion, Vector

ROOT = "/Users/bharathraj/Documents/sukuna vs mahagora"
GODOT = os.path.join(ROOT, "GodotSukunaVsMahagora")
ASSETS = os.path.join(GODOT, "assets")
OUT = os.path.join(ASSETS, "generated")
BLENDER = "/Applications/Blender.app/Contents/MacOS/Blender"
FPS = 30

SUKUNA_GLTF = os.path.join(ROOT, "extracted_models/shibuya_env/scene.gltf")
SUKUNA_FBX = os.path.join(ASSETS, "sukuna/Sukuna.fbx")
SUKUNA_BASE = os.path.join(ASSETS, "sukuna/sukunaTexture.png")
SUKUNA_EMISSION = os.path.join(ASSETS, "sukuna/Emission.png")
MAHAGORA_FBX = os.path.join(ASSETS, "mahagora/Mahagora.fbx")
MAHAGORA_TEXTURE = os.path.join(ASSETS, "mahagora/T_CN_240_00_Body_CX.png")
DOMAIN_FBX = os.path.join(ASSETS, "effects/domain/MalevolentShrine.fbx")
DOMAIN_TEXTURES = os.path.join(ASSETS, "effects/domain")
WHEEL_FBX = os.path.join(ASSETS, "effects/wheel/DharmaChakra.fbx")
BARK_TEXTURES = os.path.join(ASSETS, "models/Ets files/textures pack1/bark 2")

ACTION_NAMES = [
    "idle", "walk", "run", "cleave", "slash", "dismantle",
    "hand_to_hand", "hand_to_hand_technique", "domain_expansion",
    "fuga", "dodge", "hit", "death",
]
ACTION_DURATIONS = {
    "idle": 2.0, "walk": 1.2, "run": 0.8, "cleave": 1.1,
    "slash": 0.7, "dismantle": 1.8, "hand_to_hand": 1.0,
    "hand_to_hand_technique": 1.6, "domain_expansion": 3.0,
    "fuga": 1.5, "dodge": 0.6, "hit": 0.6, "death": 1.4,
}
MANIFEST = []


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.fps = FPS
    scene.frame_start = 1


def patch_fbx_light_compat():
    """Blender 5.1's FBX addon references a removed Cycles light property."""
    bpy.ops.object.light_add(type="POINT", location=(0, 0, 0))
    light = bpy.context.object.data
    cls = type(light.cycles)
    if not hasattr(cls, "cast_shadow"):
        cls.cast_shadow = bpy.props.BoolProperty(default=True)
    obj = bpy.context.object
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.lights.remove(light)


def import_fbx(path, use_anim=False):
    patch_fbx_light_compat()
    bpy.ops.import_scene.fbx(
        filepath=path, use_anim=use_anim, use_image_search=False,
        ignore_leaf_bones=True, automatic_bone_orientation=False,
    )


def remove_object(obj):
    if obj and obj.name in bpy.data.objects:
        bpy.data.objects.remove(obj, do_unlink=True)


def canonical(name):
    name = re.sub(r"[_.-]\d+$", "", name.lower())
    return "".join(ch for ch in name if ch.isalnum())


def clean_imported_helpers(keep_empty_ancestors=True):
    for obj in list(bpy.data.objects):
        if obj.type in {"CAMERA", "LIGHT", "SPEAKER"}:
            remove_object(obj)
            continue
        if obj.type != "MESH":
            continue
        name = canonical(obj.name)
        helper_name = any(token in name for token in ("helper", "collision", "gizmo"))
        primitive_helper = (
            name in {"cube", "box", "icosphere", "sphere"}
            and len(obj.data.vertices) <= 64
            and not obj.data.materials
        )
        if helper_name or primitive_helper or obj.hide_viewport or not obj.data.polygons:
            remove_object(obj)

    if keep_empty_ancestors:
        needed = set()
        for obj in bpy.data.objects:
            if obj.type not in {"MESH", "ARMATURE"}:
                continue
            parent = obj.parent
            while parent:
                needed.add(parent)
                parent = parent.parent
        for obj in list(bpy.data.objects):
            if obj.type == "EMPTY" and obj not in needed:
                remove_object(obj)
    else:
        for obj in list(bpy.data.objects):
            if obj.type == "EMPTY":
                for child in list(obj.children):
                    matrix = child.matrix_world.copy()
                    child.parent = None
                    child.matrix_world = matrix
                remove_object(obj)


def clear_source_animation():
    for obj in bpy.data.objects:
        obj.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action, do_unlink=True)
    bpy.context.scene.frame_set(1)


def mesh_objects():
    return [obj for obj in bpy.data.objects if obj.type == "MESH"]


def armature_objects():
    return [obj for obj in bpy.data.objects if obj.type == "ARMATURE"]


def world_bounds(objects):
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    points = []
    for obj in objects:
        if obj.type != "MESH":
            continue
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        points.extend(obj.matrix_world @ vertex.co for vertex in mesh.vertices)
        evaluated.to_mesh_clear()
    if not points:
        raise RuntimeError("Asset has no visible mesh vertices")
    low = Vector(tuple(min(p[i] for p in points) for i in range(3)))
    high = Vector(tuple(max(p[i] for p in points) for i in range(3)))
    return low, high, high - low


def triangle_count(objects):
    return sum(max(0, len(poly.vertices) - 2) for obj in objects if obj.type == "MESH" for poly in obj.data.polygons)


def find_armature():
    candidates = armature_objects()
    if not candidates:
        raise RuntimeError("No armature found")
    return max(candidates, key=lambda obj: len(obj.data.bones))


def validate_fighter_skin(objects, armature):
    if not objects or not armature.data.bones:
        raise RuntimeError("Fighter import has no mesh or bones")
    for obj in objects:
        modifiers = [mod for mod in obj.modifiers if mod.type == "ARMATURE"]
        if not modifiers or not obj.vertex_groups:
            raise RuntimeError("Fighter mesh is not skinned: " + obj.name)
        if not any(mod.object == armature for mod in modifiers):
            raise RuntimeError("Fighter mesh uses an unexpected armature: " + obj.name)


def load_image(path, noncolor=False):
    if not os.path.isfile(path):
        raise FileNotFoundError(path)
    image = bpy.data.images.load(path, check_existing=True)
    if image.size[0] <= 0 or image.size[1] <= 0:
        raise RuntimeError("Unreadable image: " + path)
    if noncolor:
        image.colorspace_settings.name = "Non-Color"
    else:
        image.colorspace_settings.name = "sRGB"
    if not image.packed_file:
        image.pack()
    return image


def principled_material(name, color, roughness=0.65, metallic=0.0,
                        emission=None, emission_strength=0.0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    output = nodes.new("ShaderNodeOutputMaterial")
    shader = nodes.new("ShaderNodeBsdfPrincipled")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if emission is not None:
        shader.inputs["Emission Color"].default_value = (*emission, 1.0)
        shader.inputs["Emission Strength"].default_value = emission_strength
    material.node_tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    material.diffuse_color = (*color, 1.0)
    return material, shader


def add_texture_node(material, shader, image, input_name, noncolor=False):
    node = material.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    if noncolor:
        node.image.colorspace_settings.name = "Non-Color"
    material.node_tree.links.new(node.outputs["Color"], shader.inputs[input_name])
    return node


def add_normal_material(material, shader, image, strength=0.75):
    node = material.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    node.image.colorspace_settings.name = "Non-Color"
    normal = material.node_tree.nodes.new("ShaderNodeNormalMap")
    normal.inputs["Strength"].default_value = strength
    material.node_tree.links.new(node.outputs["Color"], normal.inputs["Color"])
    material.node_tree.links.new(normal.outputs["Normal"], shader.inputs["Normal"])


def assign_material(obj, material):
    obj.data.materials.clear()
    obj.data.materials.append(material)


def relink_sukuna():
    base = load_image(SUKUNA_BASE)
    emission = load_image(SUKUNA_EMISSION)
    body, shader = principled_material("Sukuna_Textured", (0.8, 0.8, 0.8), 0.62)
    add_texture_node(body, shader, base, "Base Color")
    add_texture_node(body, shader, emission, "Emission Color")
    shader.inputs["Emission Strength"].default_value = 0.65
    outline, outline_shader = principled_material(
        "Sukuna_Outline", (0.002, 0.002, 0.003), 0.8,
        emission=(0.05, 0.05, 0.06), emission_strength=0.25,
    )
    add_texture_node(outline, outline_shader, emission, "Emission Color")
    for obj in mesh_objects():
        assign_material(obj, outline if "outline" in obj.name.lower() else body)


def relink_mahagora():
    image = load_image(MAHAGORA_TEXTURE)
    body, body_shader = principled_material("Mahagora_Body", (0.8, 0.8, 0.8), 0.68)
    add_texture_node(body, body_shader, image, "Base Color")
    metal, metal_shader = principled_material("Mahagora_Metal", (0.8, 0.8, 0.8), 0.3, 0.72)
    add_texture_node(metal, metal_shader, image, "Base Color")
    for obj in mesh_objects():
        assign_material(obj, metal if any(token in obj.name.lower() for token in ("metal", "ring")) else body)


class BoneRig:
    ALIASES = {
        "pelvis": ("hips", "pelvis", "cog"),
        "spine": ("spine", "spine1", "waist"),
        "chest": ("spine2", "chest"),
        "neck": ("neck",),
        "head": ("head",),
        "clavicle_L": ("leftshoulder", "lcollar", "leftclavicle"),
        "clavicle_R": ("rightshoulder", "rcollar", "rightclavicle"),
        "upper_arm_L": ("leftarm", "lupperarm", "larm"),
        "upper_arm_R": ("rightarm", "rupperarm", "rarm"),
        "forearm_L": ("leftforearm", "lelbow", "lforearm"),
        "forearm_R": ("rightforearm", "relbow", "rforearm"),
        "hand_L": ("lefthand", "lhand", "lwrist"),
        "hand_R": ("righthand", "rhand", "rwrist"),
        "thigh_L": ("leftupleg", "lthigh", "lleg", "leftthigh"),
        "thigh_R": ("rightupleg", "rthigh", "rleg", "rightthigh"),
        "shin_L": ("leftleg", "lshin", "lknee", "leftknee"),
        "shin_R": ("rightleg", "rshin", "rknee", "rightknee"),
        "foot_L": ("leftfoot", "lankle", "lfoot"),
        "foot_R": ("rightfoot", "rankle", "rfoot"),
        "toe_L": ("lefttoebase", "ltoe", "lefttoe"),
        "toe_R": ("righttoebase", "rtoe", "righttoe"),
        "wheel": ("ring", "wheel"),
    }

    def __init__(self, armature):
        self.armature = armature
        if armature.animation_data is None:
            armature.animation_data_create()
        self.by_name = {canonical(pb.name): pb for pb in armature.pose.bones}
        self.bones = {}
        for key, aliases in self.ALIASES.items():
            for alias in aliases:
                if alias in self.by_name:
                    self.bones[key] = self.by_name[alias]
                    break
        required = {"pelvis", "chest", "head", "upper_arm_L", "upper_arm_R", "thigh_L", "thigh_R"}
        missing = required - set(self.bones)
        if missing:
            raise RuntimeError("Unrecognized fighter rig; missing semantic bones: " + ", ".join(sorted(missing)))
        self.rest = {}
        self.neutral_rotation = {}
        self.neutral_location = {}
        for pb in armature.pose.bones:
            pb.rotation_mode = "QUATERNION"
            self.rest[pb.name] = pb.bone.matrix_local.to_quaternion()
            self.neutral_rotation[pb.name] = pb.rotation_quaternion.copy()
            self.neutral_location[pb.name] = pb.location.copy()
        self.forward = self._detect_forward()
        self.right = self.forward.cross(Vector((0, 0, 1))).normalized()
        self.up = Vector((0, 0, 1))
        inverse_armature_rotation = armature.matrix_world.to_quaternion().inverted()
        self.forward_local = (inverse_armature_rotation @ self.forward).normalized()
        self.right_local = (inverse_armature_rotation @ self.right).normalized()
        self.up_local = (inverse_armature_rotation @ self.up).normalized()

    def _detect_forward(self):
        directions = []
        for side in ("L", "R"):
            foot = self.bones.get("foot_" + side) or self.bones.get("shin_" + side)
            toe = self.bones.get("toe_" + side)
            if not foot:
                continue
            if toe:
                delta = self.armature.matrix_world @ toe.head - self.armature.matrix_world @ foot.head
                if delta.length < 0.03:
                    delta = self.armature.matrix_world @ toe.tail - self.armature.matrix_world @ foot.tail
            else:
                delta = self.armature.matrix_world @ foot.tail - self.armature.matrix_world @ foot.head
            delta.z = 0
            if delta.length > 0.03:
                directions.append(delta.normalized())
        if not directions:
            raise RuntimeError("Could not determine fighter forward direction from feet/toes")
        forward = sum(directions, Vector((0, 0, 0))).normalized()
        print("RIG", self.armature.name, "forward", [round(v, 3) for v in forward],
              "semantic_bones", len(self.bones), "total_bones", len(self.armature.data.bones))
        return forward

    def reset_pose(self):
        for pb in self.armature.pose.bones:
            pb.rotation_quaternion = self.neutral_rotation[pb.name]
            pb.location = self.neutral_location[pb.name]

    def apply_pose(self, pose, frame, last_quaternions):
        for key, pb in self.bones.items():
            pitch, yaw, roll = pose.get(key, (0.0, 0.0, 0.0))
            world_delta = (
                Quaternion(self.right_local, math.radians(pitch))
                @ Quaternion(self.up_local, math.radians(yaw))
                @ Quaternion(self.forward_local, math.radians(roll))
            )
            rest = self.rest[pb.name]
            local_delta = rest.inverted() @ world_delta @ rest
            rotation = self.neutral_rotation[pb.name] @ local_delta
            previous = last_quaternions.get(pb.name)
            if previous is not None and previous.dot(rotation) < 0:
                rotation.negate()
            last_quaternions[pb.name] = rotation.copy()
            pb.rotation_quaternion = rotation
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=pb.name)
            if key == "pelvis":
                drop = pose.get("drop", 0.0)
                offset = rest.inverted() @ Vector((0, 0, drop))
                pb.location = self.neutral_location[pb.name] + offset
                pb.keyframe_insert(data_path="location", frame=frame, group=pb.name)


def R(pitch=0.0, yaw=0.0, roll=0.0):
    return (pitch, yaw, roll)


def pose(**rotations):
    result = {key: value for key, value in rotations.items() if key != "drop"}
    result["drop"] = rotations.get("drop", 0.0)
    return result


def guard_pose():
    return pose(
        upper_arm_L=R(28, 0, 16), upper_arm_R=R(28, 0, -16),
        forearm_L=R(62), forearm_R=R(62), chest=R(-4, -5), drop=-0.035,
    )


def idle_poses():
    neutral = pose(upper_arm_L=R(-3), upper_arm_R=R(-3), forearm_L=R(8), forearm_R=R(8))
    breath = pose(chest=R(-2), head=R(0, 4), upper_arm_L=R(1), upper_arm_R=R(1),
                  forearm_L=R(11), forearm_R=R(11), drop=0.012)
    return [(0.0, neutral), (0.5, breath), (1.0, neutral)]


def locomotion_poses(run=False):
    amplitude = 48.0 if run else 32.0
    arm_amplitude = 34.0 if run else 22.0
    elbow = 58.0 if run else 18.0
    lean = -12.0 if run else -5.0
    keys = []
    for phase in (0.0, 0.25, 0.5, 0.75, 1.0):
        swing = math.cos(phase * math.tau)
        left_thigh = amplitude * swing
        right_thigh = -left_thigh
        left_shin = -10.0 - max(0.0, -swing) * (58.0 if run else 36.0)
        right_shin = -10.0 - max(0.0, swing) * (58.0 if run else 36.0)
        keys.append((phase, pose(
            thigh_L=R(left_thigh), thigh_R=R(right_thigh),
            shin_L=R(left_shin), shin_R=R(right_shin),
            foot_L=R(-(left_thigh + left_shin) * 0.65),
            foot_R=R(-(right_thigh + right_shin) * 0.65),
            upper_arm_L=R(-arm_amplitude * swing, 0, 7),
            upper_arm_R=R(arm_amplitude * swing, 0, -7),
            forearm_L=R(elbow), forearm_R=R(elbow),
            chest=R(lean), head=R(-lean * 0.45),
            drop=-(0.07 if run else 0.035) - (0.025 if run else 0.012) * abs(math.sin(phase * math.tau)),
        )))
    return keys


def action_poses(name, rig):
    neutral = pose()
    guard = guard_pose()
    if name == "idle":
        return idle_poses()
    if name in {"walk", "run"}:
        return locomotion_poses(name == "run")
    if name == "cleave":
        return [
            (0.0, guard),
            (0.30, pose(upper_arm_R=R(-38, 15, -28), forearm_R=R(95),
                        upper_arm_L=R(35, 0, 20), forearm_L=R(75), chest=R(5, 28), drop=-0.08)),
            (0.52, pose(upper_arm_R=R(105, -12, -8), forearm_R=R(8),
                        upper_arm_L=R(-20, 0, 25), forearm_L=R(30), chest=R(-22, -28), drop=-0.12)),
            (0.76, pose(upper_arm_R=R(58, -5, -12), forearm_R=R(25),
                        upper_arm_L=R(15, 0, 15), forearm_L=R(45), chest=R(-10, -12), drop=-0.06)),
            (1.0, neutral),
        ]
    if name == "slash":
        return [
            (0.0, guard),
            (0.22, pose(upper_arm_R=R(-15, 55, -35), forearm_R=R(90), chest=R(0, 35))),
            (0.48, pose(upper_arm_R=R(78, -65, -55), forearm_R=R(12),
                        upper_arm_L=R(15, 20, 35), chest=R(-12, -48), drop=-0.08)),
            (0.74, pose(upper_arm_R=R(48, -25, -25), forearm_R=R(30), chest=R(-5, -20))),
            (1.0, neutral),
        ]
    if name == "dismantle":
        return [
            (0.0, neutral),
            (0.18, pose(upper_arm_L=R(70, 0, 25), upper_arm_R=R(70, 0, -25),
                        forearm_L=R(85), forearm_R=R(85), chest=R(-8), drop=-0.06)),
            (0.36, pose(upper_arm_L=R(95, 45, 30), forearm_L=R(15),
                        upper_arm_R=R(25, -15, -20), chest=R(-10, 25))),
            (0.55, pose(upper_arm_R=R(95, -45, -30), forearm_R=R(15),
                        upper_arm_L=R(25, 15, 20), chest=R(-10, -25))),
            (0.74, pose(upper_arm_L=R(105, 35, 35), forearm_L=R(8),
                        upper_arm_R=R(70, -20, -25), forearm_R=R(45), chest=R(-16, 20), drop=-0.10)),
            (1.0, neutral),
        ]
    if name == "hand_to_hand":
        return [
            (0.0, guard),
            (0.24, pose(upper_arm_L=R(88, 12, 5), forearm_L=R(12),
                        upper_arm_R=R(25, 0, -20), forearm_R=R(70), chest=R(-7, 18))),
            (0.48, pose(upper_arm_R=R(92, -18, -5), forearm_R=R(10),
                        upper_arm_L=R(20, 0, 20), forearm_L=R(65), chest=R(-8, -22))),
            (0.72, pose(upper_arm_L=R(72, 25, 62), forearm_L=R(55),
                        upper_arm_R=R(20, 0, -20), chest=R(-5, 28), drop=-0.07)),
            (1.0, neutral),
        ]
    if name == "hand_to_hand_technique":
        return [
            (0.0, guard),
            (0.16, pose(upper_arm_L=R(90, 10, 5), forearm_L=R(10), chest=R(-6, 18))),
            (0.32, pose(upper_arm_R=R(92, -15, -5), forearm_R=R(10), chest=R(-7, -22))),
            (0.50, pose(upper_arm_R=R(48, -30, -65), forearm_R=R(95), chest=R(-3, -35), drop=-0.08)),
            (0.68, pose(thigh_R=R(62), shin_R=R(-88), foot_R=R(20),
                        upper_arm_L=R(60, 0, 30), upper_arm_R=R(-20, 0, -25), chest=R(10, 15), drop=-0.06)),
            (0.84, pose(upper_arm_L=R(100, 30, 25), forearm_L=R(5),
                        upper_arm_R=R(55, -20, -30), forearm_R=R(40), chest=R(-14, 25), drop=-0.10)),
            (1.0, neutral),
        ]
    if name == "domain_expansion":
        clasp = pose(upper_arm_L=R(72, 0, 28), upper_arm_R=R(72, 0, -28),
                     forearm_L=R(95), forearm_R=R(95), hand_L=R(0, 0, 25), hand_R=R(0, 0, -25),
                     chest=R(-8), head=R(12), drop=-0.16)
        spread = pose(upper_arm_L=R(145, 0, 28), upper_arm_R=R(145, 0, -28),
                      forearm_L=R(12), forearm_R=R(12), chest=R(4), head=R(-8), drop=0.04)
        if "wheel" in rig.bones:
            clasp["wheel"] = R(0, 150)
            spread["wheel"] = R(0, 330)
        return [
            (0.0, neutral),
            (0.16, pose(thigh_L=R(-22), thigh_R=R(-22), shin_L=R(-42), shin_R=R(-42),
                        upper_arm_L=R(20, 0, 35), upper_arm_R=R(20, 0, -35), chest=R(-12), drop=-0.28)),
            (0.36, clasp),
            (0.58, spread),
            (0.78, clasp),
            (1.0, neutral),
        ]
    if name == "fuga":
        if "wheel" in rig.bones:
            return [
                (0.0, guard),
                (0.22, pose(upper_arm_R=R(82, 0, -12), forearm_R=R(65), chest=R(-6, -15), wheel=R(0, 0))),
                (0.46, pose(upper_arm_R=R(95, 0, -15), forearm_R=R(35), upper_arm_L=R(35, 0, 25),
                            chest=R(-10, -25), wheel=R(0, 120))),
                (0.70, pose(upper_arm_R=R(105, 0, -18), forearm_R=R(10), upper_arm_L=R(70, 0, 30),
                            chest=R(-14, -35), wheel=R(0, 240))),
                (0.88, pose(upper_arm_L=R(110, 0, 30), upper_arm_R=R(105, 0, -20),
                            forearm_L=R(8), forearm_R=R(8), chest=R(-12), wheel=R(0, 360))),
                (1.0, neutral),
            ]
        return [
            (0.0, guard),
            (0.25, pose(upper_arm_L=R(78, 0, 30), upper_arm_R=R(78, 0, -30),
                        forearm_L=R(90), forearm_R=R(90), chest=R(-8), drop=-0.08)),
            (0.52, pose(upper_arm_R=R(110, -35, -25), forearm_R=R(5),
                        upper_arm_L=R(40, 20, 30), chest=R(-12, -30))),
            (0.76, pose(upper_arm_L=R(105, 30, 30), forearm_L=R(5),
                        upper_arm_R=R(65, -15, -25), chest=R(-14, 25), drop=-0.08)),
            (1.0, neutral),
        ]
    if name == "dodge":
        return [
            (0.0, neutral),
            (0.28, pose(pelvis=R(0, 0, -12), chest=R(-10, 12, -32), head=R(8, -12, 15),
                        upper_arm_L=R(35, 0, 45), upper_arm_R=R(35, 0, -45),
                        forearm_L=R(75), forearm_R=R(75), thigh_L=R(18), thigh_R=R(-12),
                        shin_L=R(-35), shin_R=R(-25), drop=-0.20)),
            (0.62, pose(chest=R(-4, -8, 18), upper_arm_L=R(15, 0, 25),
                        upper_arm_R=R(15, 0, -25), drop=-0.10)),
            (1.0, neutral),
        ]
    if name == "hit":
        return [
            (0.0, neutral),
            (0.24, pose(chest=R(26, -8), head=R(22, 10), upper_arm_L=R(-18, 0, 35),
                        upper_arm_R=R(-18, 0, -35), forearm_L=R(25), forearm_R=R(25), drop=-0.07)),
            (0.60, pose(chest=R(8, 4), head=R(5), drop=-0.025)),
            (1.0, neutral),
        ]
    if name == "death":
        return [
            (0.0, neutral),
            (0.22, pose(chest=R(24), head=R(18), upper_arm_L=R(-20, 0, 30),
                        upper_arm_R=R(-20, 0, -30), drop=-0.08)),
            (0.58, pose(pelvis=R(0, 0, 48), chest=R(15, 0, 24), head=R(10, 0, 15),
                        upper_arm_L=R(-15, 0, 55), upper_arm_R=R(-15, 0, -55),
                        thigh_L=R(-18), thigh_R=R(-25), shin_L=R(-48), shin_R=R(-55), drop=-0.48)),
            (1.0, pose(pelvis=R(0, 0, 78), chest=R(20, 0, 28), head=R(12, 0, 18),
                       upper_arm_L=R(-25, 0, 65), upper_arm_R=R(-25, 0, -65),
                       thigh_L=R(-25), thigh_R=R(-30), shin_L=R(-58), shin_R=R(-62), drop=-0.72)),
        ]
    raise ValueError(name)


def set_linear_interpolation(action):
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for curve in bag.fcurves:
                    for keyframe in curve.keyframe_points:
                        keyframe.interpolation = "LINEAR"


def create_fighter_animations(rig):
    for name in ACTION_NAMES:
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        action["procedural"] = True
        action["loop_ready"] = name in {"idle", "walk", "run"}
        rig.armature.animation_data.action = action
        rig.reset_pose()
        last_quaternions = {}
        duration = ACTION_DURATIONS[name]
        end_frame = 1 + int(round(duration * FPS))
        for phase, key_pose in action_poses(name, rig):
            frame = 1 + phase * (end_frame - 1)
            rig.apply_pose(key_pose, frame, last_quaternions)
        set_linear_interpolation(action)
    rig.armature.animation_data.action = bpy.data.actions[ACTION_NAMES[-1]]
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = 1 + int(round(ACTION_DURATIONS["death"] * FPS))
    bpy.context.scene.frame_set(1)
    rig.reset_pose()


def create_normalized_root(objects, label, target_height=None, target_diameter=None,
                           source_forward=None, target_forward=None):
    root = bpy.data.objects.new(label + "_Root", None)
    bpy.context.collection.objects.link(root)
    object_set = set(objects)
    for obj in objects:
        if obj.parent in object_set:
            continue
        matrix = obj.matrix_world.copy()
        obj.parent = root
        obj.matrix_world = matrix
    _, _, size = world_bounds(objects)
    if target_height is not None:
        scale = target_height / size.z
    else:
        scale = target_diameter / max(size.x, size.y)
    root.scale = (scale, scale, scale)
    if target_forward is not None:
        source = (source_forward or Vector((0, -1, 0))).normalized()
        target = target_forward.normalized()
        angle = math.atan2(source.x * target.y - source.y * target.x, source.dot(target))
        root.rotation_euler.z = angle
    bpy.context.view_layer.update()
    low, high, final_size = world_bounds(objects)
    center = (low + high) * 0.5
    root.location.x -= center.x
    root.location.y -= center.y
    root.location.z -= low.z
    bpy.context.view_layer.update()
    low, high, final_size = world_bounds(objects)
    return root, low, high, final_size, scale


def prepare_fighter(label, source_path):
    clean_imported_helpers(keep_empty_ancestors=True)
    objects = mesh_objects()
    armature = find_armature()
    validate_fighter_skin(objects, armature)
    armature.name = label.title() + "_Armature"
    for index, obj in enumerate(sorted(objects, key=lambda item: item.name)):
        original = obj.name.lower() + " " + " ".join(
            material.name.lower() for material in obj.data.materials if material
        )
        if "outline" in original:
            suffix = "Outline"
        elif label == "mahagora":
            semantic = next((token for token in ("metal", "ring", "mouth", "teeth", "pants", "wrap")
                             if token in original), None)
            suffix = semantic.title() if semantic else ("Body" if index == 0 else "Part_%02d" % index)
        else:
            suffix = "Body" if index == 0 else "Part_%02d" % index
        obj.name = label.title() + "_" + suffix
    if label == "sukuna":
        relink_sukuna()
    else:
        relink_mahagora()
    rig = BoneRig(armature)
    bpy.context.scene.render.fps = FPS
    bpy.context.scene.render.fps_base = 1.0
    root, low, high, size, scale = create_normalized_root(
        objects + [armature], label.title(), target_height=3.0,
        source_forward=rig.forward, target_forward=Vector((0, 1, 0)),
    )
    create_fighter_animations(rig)
    print("NORMALIZED", label, "height", round(size.z, 4), "ground", round(low.z, 4),
          "scale", round(scale, 5), "forward", "Godot -Z")
    return {"source": source_path, "height": size.z, "ground": low.z, "rig": rig}


def build_sukuna():
    reset_scene()
    source = SUKUNA_GLTF
    try:
        bpy.ops.import_scene.gltf(filepath=SUKUNA_GLTF)
        info = prepare_fighter("sukuna", source)
    except Exception as exc:
        print("WARN Sukuna glTF fallback:", repr(exc))
        reset_scene()
        source = SUKUNA_FBX
        import_fbx(source, use_anim=False)
        info = prepare_fighter("sukuna", source)
    export_asset("sukuna.glb", info, expected_actions=ACTION_NAMES, require_skin=True)


def build_mahagora():
    reset_scene()
    import_fbx(MAHAGORA_FBX, use_anim=False)
    info = prepare_fighter("mahagora", MAHAGORA_FBX)
    export_asset("mahagora.glb", info, expected_actions=ACTION_NAMES, require_skin=True)


def build_domain():
    reset_scene()
    import_fbx(DOMAIN_FBX, use_anim=False)
    clean_imported_helpers(keep_empty_ancestors=False)
    clear_source_animation()
    materials = {}
    for code in "ABCDE":
        paths = {
            "C": os.path.join(DOMAIN_TEXTURES, "T_SQ_MalevolentShrine_01%s_C.png" % code),
            "G": os.path.join(DOMAIN_TEXTURES, "T_SQ_MalevolentShrine_01%s_G.png" % code),
            "M": os.path.join(DOMAIN_TEXTURES, "T_SQ_MalevolentShrine_01%s_M.png" % code),
            "N": os.path.join(DOMAIN_TEXTURES, "T_SQ_MalevolentShrine_01%s_N.png" % code),
        }
        for path in paths.values():
            if not os.path.isfile(path):
                raise FileNotFoundError(path)
        material, shader = principled_material("MalevolentShrine_01%s" % code, (0.5, 0.5, 0.5), 0.72)
        add_texture_node(material, shader, load_image(paths["C"]), "Base Color")
        add_texture_node(material, shader, load_image(paths["G"]), "Emission Color")
        shader.inputs["Emission Strength"].default_value = 0.8
        metallic_node = material.node_tree.nodes.new("ShaderNodeTexImage")
        metallic_node.image = load_image(paths["M"], noncolor=True)
        material.node_tree.links.new(metallic_node.outputs["Color"], shader.inputs["Metallic"])
        add_normal_material(material, shader, load_image(paths["N"], noncolor=True), 0.65)
        materials[code] = material
    cameo, _ = principled_material(
        "MalevolentShrine_Cameo_Fallback", (0.025, 0.008, 0.012), 0.82,
        emission=(0.07, 0.002, 0.005), emission_strength=0.25,
    )
    for obj in mesh_objects():
        name = obj.name.lower()
        if "megumi" in name or "sukuna" in name:
            material = cameo
            obj.name = "MalevolentShrine_Cameo"
        else:
            if "shrine" in name:
                code = "A"
            elif "bull" in name or "skull" in name:
                code = "B"
            elif "mouth" in name:
                code = "C"
            elif "tree" in name:
                code = "D"
            elif "land" in name:
                code = "E"
            else:
                code = "A"
            material = materials[code]
            obj.name = "MalevolentShrine_" + obj.name.replace("MS_", "").replace(" ", "_")
        assign_material(obj, material)
    objects = mesh_objects()
    _, low, high, size, scale = create_normalized_root(objects, "MalevolentShrine", target_height=18.0)
    info = {"source": DOMAIN_FBX, "height": size.z, "ground": low.z, "textures": 20}
    export_asset("malevolent_shrine.glb", info, expected_actions=[], require_skin=False)


def build_wheel():
    reset_scene()
    import_fbx(WHEEL_FBX, use_anim=False)
    clean_imported_helpers(keep_empty_ancestors=False)
    clear_source_animation()
    color = load_image(os.path.join(BARK_TEXTURES, "bark 2 color.png"))
    normal = load_image(os.path.join(BARK_TEXTURES, "bark 2_Normal_OpenGL.png"), noncolor=True)
    roughness = load_image(os.path.join(BARK_TEXTURES, "bark 2_Roughness.png"), noncolor=True)
    material, shader = principled_material("AdaptationWheel_Bark", (0.55, 0.38, 0.22), 0.8)
    add_texture_node(material, shader, color, "Base Color")
    rough_node = material.node_tree.nodes.new("ShaderNodeTexImage")
    rough_node.image = roughness
    material.node_tree.links.new(rough_node.outputs["Color"], shader.inputs["Roughness"])
    add_normal_material(material, shader, normal, 0.85)
    original_names = [obj.name for obj in mesh_objects()]
    for obj in mesh_objects():
        assign_material(obj, material)
    for index, name in enumerate(original_names):
        obj = bpy.data.objects.get(name)
        if not obj:
            continue
        lower = name.lower()
        if lower == "circle":
            obj.name = "AdaptationWheel_OuterRim"
        elif lower == "circle.001":
            obj.name = "AdaptationWheel_InnerRing"
        elif lower == "cube":
            obj.name = "AdaptationWheel_CarvedBand"
        elif "sphere.008" in lower:
            obj.name = "AdaptationWheel_Hub"
        else:
            obj.name = "AdaptationWheel_Node_%02d" % index
    objects = mesh_objects()
    _, low, high, size, scale = create_normalized_root(objects, "AdaptationWheel", target_diameter=3.0)
    info = {"source": WHEEL_FBX, "diameter": max(size.x, size.y), "ground": low.z, "textures": 3}
    export_asset("adaptation_wheel.glb", info, expected_actions=[], require_skin=False)


class GeometryBatch:
    def __init__(self):
        self.vertices = []
        self.faces = []

    def add_face(self, points):
        start = len(self.vertices)
        self.vertices.extend(points)
        self.faces.append(tuple(range(start, start + len(points))))

    def add_triangle(self, a, b, c):
        self.add_face([a, b, c])

    def add_quad(self, a, b, c, d):
        self.add_face([a, b, c, d])

    def add_box(self, center, size, axes=None):
        center = Vector(center)
        axes = axes or (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
        rx, ry, rz = (Vector(axis) * (size[i] * 0.5) for i, axis in enumerate(axes))
        points = [
            center - rx - ry - rz, center + rx - ry - rz,
            center + rx + ry - rz, center - rx + ry - rz,
            center - rx - ry + rz, center + rx - ry + rz,
            center + rx + ry + rz, center - rx + ry + rz,
        ]
        for face in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
                     (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            self.add_face([points[index] for index in face])

    def add_cylinder(self, start, end, radius, segments=8):
        start, end = Vector(start), Vector(end)
        axis = (end - start).normalized()
        helper = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
        u = axis.cross(helper).normalized()
        v = axis.cross(u).normalized()
        lower = [start + radius * (math.cos(i * math.tau / segments) * u + math.sin(i * math.tau / segments) * v)
                 for i in range(segments)]
        upper = [end + radius * (math.cos(i * math.tau / segments) * u + math.sin(i * math.tau / segments) * v)
                 for i in range(segments)]
        self.add_face(list(reversed(lower)))
        self.add_face(upper)
        for i in range(segments):
            j = (i + 1) % segments
            self.add_quad(lower[i], lower[j], upper[j], upper[i])

    def add_sag_cable(self, start, end, sag=0.45, segments=5):
        start, end = Vector(start), Vector(end)
        for i in range(segments):
            a = start.lerp(end, i / segments)
            b = start.lerp(end, (i + 1) / segments)
            a.z -= sag * math.sin(math.pi * i / segments)
            b.z -= sag * math.sin(math.pi * (i + 1) / segments)
            self.add_cylinder(a, b, 0.022, 5)


def arena_materials():
    materials = {}
    specs = {
        "ground": ((0.018, 0.025, 0.04), 0.9, 0.0, None, 0),
        "asphalt": ((0.025, 0.034, 0.052), 0.34, 0.12, None, 0),
        "puddle": ((0.018, 0.04, 0.065), 0.12, 0.38, None, 0),
        "marking": ((0.72, 0.73, 0.67), 0.7, 0.0, None, 0),
        "yellow": ((0.95, 0.57, 0.08), 0.65, 0.0, (0.08, 0.025, 0.0), 0.1),
        "sidewalk": ((0.11, 0.13, 0.16), 0.82, 0.0, None, 0),
        "curb": ((0.28, 0.30, 0.32), 0.75, 0.0, None, 0),
        "metal": ((0.035, 0.045, 0.06), 0.38, 0.7, None, 0),
        "dark_window": ((0.012, 0.025, 0.04), 0.25, 0.35, None, 0),
        "building_0": ((0.075, 0.09, 0.13), 0.76, 0.05, None, 0),
        "building_1": ((0.12, 0.10, 0.14), 0.74, 0.05, None, 0),
        "building_2": ((0.08, 0.13, 0.14), 0.72, 0.08, None, 0),
        "building_3": ((0.16, 0.13, 0.12), 0.78, 0.0, None, 0),
        "window_cyan": ((0.02, 0.10, 0.13), 0.4, 0.1, (0.05, 0.75, 1.0), 2.2),
        "window_magenta": ((0.12, 0.025, 0.10), 0.4, 0.1, (1.0, 0.05, 0.55), 2.0),
        "window_amber": ((0.14, 0.07, 0.02), 0.45, 0.0, (1.0, 0.48, 0.08), 1.8),
        "window_white": ((0.10, 0.11, 0.10), 0.45, 0.0, (0.72, 0.86, 1.0), 1.5),
        "neon_pink": ((0.16, 0.01, 0.08), 0.35, 0.1, (1.0, 0.02, 0.32), 3.5),
        "neon_cyan": ((0.01, 0.10, 0.13), 0.35, 0.1, (0.01, 0.85, 1.0), 3.5),
        "neon_gold": ((0.14, 0.07, 0.01), 0.35, 0.1, (1.0, 0.55, 0.04), 3.0),
    }
    for key, (color, roughness, metallic, emission, strength) in specs.items():
        material, _ = principled_material("Shibuya_" + key, color, roughness, metallic, emission, strength)
        materials[key] = material
    return materials


def add_text_geometry(batch, text, location, size, normal, right=None):
    up = Vector((0, 0, 1))
    normal = Vector(normal).normalized()
    right = Vector(right).normalized() if right else up.cross(normal).normalized()
    basis = Matrix((right, up, normal)).transposed()
    bpy.ops.object.text_add(location=(0, 0, 0))
    obj = bpy.context.object
    obj.data.body = text
    obj.data.align_x = "CENTER"
    obj.data.align_y = "CENTER"
    obj.data.size = size
    obj.data.extrude = 0.018
    obj.data.bevel_depth = 0.0
    bpy.ops.object.convert(target="MESH")
    mesh = obj.data
    mesh.calc_loop_triangles()
    for triangle in mesh.loop_triangles:
        points = [Vector(location) + basis @ mesh.vertices[index].co for index in triangle.vertices]
        batch.add_face(points)
    remove_object(obj)


def build_arena():
    reset_scene()
    rng = random.Random(109)
    materials = arena_materials()
    batches = {}

    def batch(key):
        return batches.setdefault(key, GeometryBatch())

    def box(key, center, size, axes=None):
        batch(key).add_box(center, size, axes)

    # Road surface and a clear 70 x 70 m combat island.
    box("ground", (0, 0, -0.42), (180, 180, 0.5))
    box("asphalt", (0, 0, -0.10), (140, 140, 0.20))
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("sidewalk", (sx * 48, sy * 48, 0.10), (22, 22, 0.20))
            box("curb", (sx * 37, sy * 48, 0.12), (0.45, 22, 0.24))
            box("curb", (sx * 48, sy * 37, 0.12), (22, 0.45, 0.24))
        box("sidewalk", (sx * 67, 0, 0.10), (8, 140, 0.20))
        box("sidewalk", (0, sx * 67, 0.10), (140, 8, 0.20))

    # Zebra crossings remain flat and outside the central 70 m clear box.
    for sy in (-1, 1):
        for i in range(-5, 6):
            box("marking", (i * 1.55, sy * 32.0, 0.012), (0.85, 4.8, 0.018))
        box("marking", (0, sy * 36.0, 0.012), (17.5, 0.28, 0.018))
    for sx in (-1, 1):
        for i in range(-5, 6):
            box("marking", (sx * 32.0, i * 1.55, 0.012), (4.8, 0.85, 0.018))
        box("marking", (sx * 36.0, 0, 0.012), (0.28, 17.5, 0.018))
    for axis in (0, 1):
        for side in (-1, 1):
            for i in range(8):
                along = side * (39.5 + i * 3.1)
                center = (along, 0, 0.014) if axis == 0 else (0, along, 0.014)
                size = (1.5, 0.13, 0.02) if axis == 0 else (0.13, 1.5, 0.02)
                box("yellow", center, size)
    for _ in range(14):
        x, y = rng.uniform(-54, 54), rng.uniform(-54, 54)
        if abs(x) < 8 and abs(y) < 8:
            continue
        box("puddle", (x, y, 0.009), (rng.uniform(1.8, 4.8), rng.uniform(0.8, 2.1), 0.012))

    buildings = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            buildings.append(((sx * 48, sy * 48), 18, 18, rng.uniform(23, 39)))
    for sx in (-1, 1):
        for y in (-42, -14, 14, 42):
            buildings.append(((sx * 76, y), 14, 18, rng.uniform(17, 37)))
    for sy in (-1, 1):
        for x in (-42, -14, 14, 42):
            buildings.append(((x, sy * 76), 18, 14, rng.uniform(18, 40)))

    sign_words = ["SHIBUYA", "109", "NIGHT", "CROSSING", "NEON", "TOKYO", "MIDNIGHT"]
    window_keys = ["window_cyan", "window_magenta", "window_amber", "window_white"]
    for index, (center, width, depth, height) in enumerate(buildings):
        center = Vector((center[0], center[1], 0))
        if abs(center.x) >= abs(center.y):
            normal = Vector((-1 if center.x > 0 else 1, 0, 0))
        else:
            normal = Vector((0, -1 if center.y > 0 else 1, 0))
        box("building_%d" % (index % 4), (center.x, center.y, height * 0.5), (width, depth, height))
        box("building_%d" % ((index + 1) % 4), (center.x, center.y, height + 0.55),
            (width * 0.58, depth * 0.62, 1.1))
        if index % 3 == 0:
            box("metal", (center.x, center.y, height + 2.2), (0.16, 0.16, 3.2))
        if index % 4 == 1:
            batch("metal").add_cylinder(
                (center.x + width * 0.22, center.y, height + 1.0),
                (center.x + width * 0.22, center.y, height + 3.1), 0.75, 10,
            )
        for face_index, face_normal in enumerate((normal, Vector((-normal.y, normal.x, 0)))):
            up = Vector((0, 0, 1))
            right = up.cross(face_normal).normalized()
            support = abs(face_normal.x) * width * 0.5 + abs(face_normal.y) * depth * 0.5
            facade_width = abs(right.x) * width + abs(right.y) * depth
            face_center = center + face_normal * (support + 0.035)
            columns = max(2, int(facade_width / 2.8))
            rows = max(2, int((height - 3.0) / 3.0))
            window_width = min(1.35, facade_width / (columns + 1) * 0.62)
            window_height = 1.25
            for row in range(rows):
                z = 2.4 + row * 2.85
                if z > height - 1.2:
                    continue
                for column in range(columns):
                    across = (column - (columns - 1) * 0.5) * facade_width / columns
                    position = face_center + right * across + Vector((0, 0, z))
                    lit = rng.random() < (0.57 if face_index == 0 else 0.38)
                    key = rng.choice(window_keys) if lit else "dark_window"
                    box("dark_window", position + face_normal * 0.008,
                        (window_width + 0.16, window_height + 0.16, 0.035), (right, up, face_normal))
                    box(key, position + face_normal * 0.04,
                        (window_width, window_height, 0.045), (right, up, face_normal))
        right = Vector((0, 0, 1)).cross(normal).normalized()
        support = abs(normal.x) * width * 0.5 + abs(normal.y) * depth * 0.5
        face_center = center + normal * (support + 0.08)
        box("metal", face_center + Vector((0, 0, height - 0.45)),
            (width * 0.9, 0.12, 0.12), (right, Vector((0, 0, 1)), normal))
        if index % 2 == 0:
            neon_key = ("neon_pink", "neon_cyan", "neon_gold")[(index // 2) % 3]
            sign_z = min(height - 3.0, 7.5 + (index % 3) * 1.4)
            sign_center = face_center + Vector((0, 0, sign_z))
            box("metal", sign_center, (5.2, 1.85, 0.16), (right, Vector((0, 0, 1)), normal))
            box(neon_key, sign_center + normal * 0.10, (4.9, 1.55, 0.05),
                (right, Vector((0, 0, 1)), normal))
            add_text_geometry(batch(neon_key), sign_words[(index // 2) % len(sign_words)],
                              sign_center + normal * 0.15, 0.82, normal, right)
            box(neon_key, face_center + right * (width * 0.39) + normal * 0.12 + Vector((0, 0, 2.2)),
                (0.16, max(3.0, height * 0.32), 0.08), (right, Vector((0, 0, 1)), normal))

    # Utility poles, crossarms, insulators, and sagging overhead cables.
    pole_positions = [(37, -20), (37, 20), (-37, -20), (-37, 20),
                      (-20, 37), (20, 37), (-20, -37), (20, -37)]
    for x, y in pole_positions:
        batch("metal").add_cylinder((x, y, 0.20), (x, y, 8.6), 0.13, 8)
        box("metal", (x, y, 7.75), (2.5, 0.16, 0.18))
        for dx in (-0.95, 0, 0.95):
            batch("curb").add_cylinder((x + dx, y, 7.82), (x + dx, y, 8.12), 0.09, 6)
    for a, b in ((0, 1), (2, 3), (4, 5), (6, 7), (0, 6), (1, 7), (2, 4), (3, 5), (4, 5), (6, 7)):
        start = Vector((*pole_positions[a], 8.0))
        end = Vector((*pole_positions[b], 8.0))
        batch("metal").add_sag_cable(start, end, 0.5 if abs(start.x - end.x) + abs(start.y - end.y) > 30 else 0.28)

    # Four traffic-signal assemblies at the curb corners.
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 37.4, sy * 37.4
            batch("metal").add_cylinder((x, y, 0.2), (x, y, 5.4), 0.10, 8)
            box("metal", (x - sx * 1.1, y, 5.25), (2.3, 0.14, 0.14))
            housing = (x - sx * 2.0, y, 4.95)
            box("metal", housing, (0.55, 0.42, 1.45))
            for light_index, key in enumerate(("neon_pink", "window_amber", "window_cyan")):
                box(key, (housing[0] - sx * 0.30, housing[1], 5.48 - light_index * 0.48),
                    (0.08, 0.25, 0.25))

    batch_names = {
        "ground": "Shibuya_Ground", "asphalt": "Shibuya_Road", "puddle": "Shibuya_WetRoadPatches",
        "marking": "Shibuya_CrosswalksAndLaneMarks", "yellow": "Shibuya_CenterLines",
        "sidewalk": "Shibuya_Sidewalks", "curb": "Shibuya_CurbsAndInsulators",
        "metal": "Shibuya_MetalworkAndCables", "dark_window": "Shibuya_WindowFramesAndDarkGlass",
    }
    for index in range(4):
        batch_names["building_%d" % index] = "Shibuya_Buildings"
        batch_names["window_%s" % ("cyan", "magenta", "amber", "white")[index]] = "Shibuya_EmissiveWindows"
    batch_names.update({"neon_pink": "Shibuya_NeonSigns", "neon_cyan": "Shibuya_NeonSigns", "neon_gold": "Shibuya_NeonSigns"})
    grouped = {}
    for key, geometry in batches.items():
        grouped.setdefault(batch_names[key], []).append((key, geometry))
    for name, entries in grouped.items():
        vertices, faces, slots = [], [], []
        for key, geometry in entries:
            offset = len(vertices)
            vertices.extend(geometry.vertices)
            faces.extend(tuple(index + offset for index in face) for face in geometry.faces)
            slots.append(materials[key])
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        for material in slots:
            mesh.materials.append(material)
    info = {"source": "original procedural Blender geometry", "combat_area_m": [70, 70], "buildings": len(buildings)}
    export_asset("shibuya_arena.glb", info, expected_actions=[], require_skin=False, max_triangles=150000)


def read_glb(path):
    with open(path, "rb") as handle:
        magic, version, length = struct.unpack("<III", handle.read(12))
        if magic != 0x46546C67 or version != 2 or length != os.path.getsize(path):
            raise RuntimeError("Invalid GLB header: " + path)
        json_length, json_type = struct.unpack("<II", handle.read(8))
        if json_type != 0x4E4F534A:
            raise RuntimeError("Missing GLB JSON chunk: " + path)
        document = json.loads(handle.read(json_length).decode("utf-8").rstrip(" \x00"))
    return document


def glb_triangles(document):
    total = 0
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            if primitive.get("mode", 4) != 4:
                continue
            accessor_index = primitive.get("indices", primitive["attributes"]["POSITION"])
            total += document["accessors"][accessor_index]["count"] // 3
    return total


def animation_duration(document, animation):
    times = []
    for sampler in animation.get("samplers", []):
        accessor = document["accessors"][sampler["input"]]
        if "min" in accessor and "max" in accessor:
            times.append(accessor["max"][0] - accessor["min"][0])
    return max(times) if times else 0.0


def export_asset(filename, info, expected_actions, require_skin, max_triangles=None):
    os.makedirs(OUT, exist_ok=True)
    final_path = os.path.join(OUT, filename)
    temp_path = os.path.join(OUT, "." + filename.rsplit(".", 1)[0] + ".tmp.glb")
    if os.path.exists(temp_path):
        os.remove(temp_path)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.data.objects:
        if obj.type in {"MESH", "ARMATURE", "EMPTY"}:
            obj.select_set(True)
    bpy.context.view_layer.objects.active = next((obj for obj in bpy.data.objects if obj.type == "MESH"), None)
    bpy.ops.export_scene.gltf(
        filepath=temp_path, export_format="GLB", use_selection=True,
        export_animations=bool(expected_actions),
        export_animation_mode="ACTIONS", export_nla_strips=False,
        export_frame_range=False, export_force_sampling=True,
        export_sampling_interpolation_fallback="LINEAR",
        export_negative_frame="SLIDE", export_anim_slide_to_zero=False,
        export_optimize_animation_size=False, export_bake_animation=False,
        export_reset_pose_bones=True, export_rest_position_armature=True,
        export_skins=True, export_def_bones=False, export_leaf_bone=False,
        export_influence_nb=4, export_all_influences=False,
        export_apply=False, export_yup=True, export_materials="EXPORT",
        export_texcoords=True, export_normals=True, export_tangents=False,
        export_image_format="AUTO", export_unused_images=False,
        export_cameras=False, export_lights=False, export_extras=False,
        export_use_gltfpack=False,
    )
    document = read_glb(temp_path)
    names = [animation.get("name") for animation in document.get("animations", [])]
    if len(names) != len(expected_actions) or set(names) != set(expected_actions):
        raise RuntimeError("Animation mismatch in %s: %r" % (filename, names))
    names = [name for name in expected_actions if name in names]
    meshes = len(document.get("meshes", []))
    skins = len(document.get("skins", []))
    if meshes < 1 or (require_skin and skins < 1):
        raise RuntimeError("Missing mesh or skin in " + filename)
    triangles = glb_triangles(document)
    if max_triangles is not None and triangles > max_triangles:
        raise RuntimeError("Triangle budget exceeded in %s: %d" % (filename, triangles))
    images = document.get("images", [])
    if any("bufferView" not in image and "uri" not in image for image in images):
        raise RuntimeError("Unlinked image in " + filename)
    if expected_actions:
        for animation in document["animations"]:
            if not any(channel.get("target", {}).get("path") == "rotation" for channel in animation.get("channels", [])):
                raise RuntimeError("Animation has no bone rotations: " + str(animation.get("name")))
            duration = animation_duration(document, animation)
            if not (0.55 <= duration <= 3.05):
                raise RuntimeError("Unexpected animation duration: %s %.3f" % (animation.get("name"), duration))
    os.replace(temp_path, final_path)
    size_bytes = os.path.getsize(final_path)
    durations = ", ".join("%s=%.2fs" % (a.get("name"), animation_duration(document, a)) for a in document.get("animations", []))
    line = "%s | tris=%d meshes=%d skins=%d images=%d bytes=%d" % (
        final_path, triangles, meshes, skins, len(images), size_bytes,
    )
    if expected_actions:
        line += " | actions=[" + ", ".join(names) + "] | " + durations
    MANIFEST.append(line)
    print("OUTPUT", line)


def main():
    os.makedirs(OUT, exist_ok=True)
    print("ASSET_PIPELINE_START", BLENDER)
    build_sukuna()
    build_mahagora()
    build_arena()
    build_domain()
    build_wheel()
    print("MANIFEST_BEGIN")
    for line in MANIFEST:
        print(line)
    print("MANIFEST_END")
    print("PIPELINE_OK", len(MANIFEST), "GLB files")


if __name__ == "__main__":
    main()
