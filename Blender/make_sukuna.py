import bpy
import bmesh
from mathutils import Vector

# ============================================================================
# SUKUNA 3D MODEL - Stylized humanoid with curse mark patterns
# ============================================================================

# Clear existing mesh objects
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

bm = bmesh.new()

# Head
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius=1.0, depth=1.4)
head_verts = [v for v in bm.verts[:]]

# Torso
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius=0.9, depth=2.0)
torso_start = len(head_verts)
for v in bm.verts[torso_start:]:
    v.co.z -= 1.0

# Arms
for side in [-1, 1]:
    bmesh.ops.create_cylinder(bm, cap_ends=True, cap_tris=False, segments=8, radius=0.25, depth=1.8)
    arm_start = len(bm.verts)
    for v in bm.verts[arm_start:]:
        v.co.x += side * 1.1
        v.co.z += 0.5
        v.co.y += side * 0.3

# Legs
for side in [-1, 1]:
    bmesh.ops.create_cylinder(bm, cap_ends=True, cap_tris=False, segments=8, radius=0.3, depth=2.2)
    leg_start = len(bm.verts)
    for v in bm.verts[leg_start:]:
        v.co.x += side * 0.5
        v.co.z -= 2.5

# Curse mark details (extra geometry on face/torso)
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius=0.3, depth=0.4)
cm_start = len(bm.verts)
for v in bm.verts[cm_start:]:
    v.co.x += 0.7
    v.co.y += 0.7
    v.co.z += 3.4

mesh = bpy.data.meshes.new("SukunaBody")
bm.to_mesh(mesh)
bm.free()

obj = bpy.data.objects.new("Sukuna", mesh)
bpy.context.collection.objects.link(obj)

# Material - Red curse marks
mat = bpy.data.materials.new(name="SukunaCurseMark")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
bsdf = nodes.new('ShaderNodeBsdfPrincipled')
bsdf.inputs['Base Color'].default_value = (0.9, 0.1, 0.1, 1.0)
bsdf.inputs['Roughness'].default_value = 0.4
bsdf.inputs['Specular'].default_value = 0.5
bsdf.inputs['Emission Color'].default_value = (1.0, 0.2, 0.2, 1.0)
bsdf.inputs['Emission Strength'].default_value = 0.5
output = nodes.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
obj.data.materials.append(mat)

bpy.context.view_layer.objects.active = obj
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')

print("Sukuna model created. Export: File > Export > glTF 2.0 -> res://assets/sukuna/Sukuna.glb")
