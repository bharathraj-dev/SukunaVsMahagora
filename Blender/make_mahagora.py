import bpy
import bmesh
from mathutils import Vector

# Clear existing mesh objects
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

bm = bmesh.new()

# Head
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius=1.0, depth=1.4)
head_verts = [v for v in bm.verts[:]]

# Torso - bulkier
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius=1.0, depth=2.2)
torso_start = len(head_verts)
for v in bm.verts[torso_start:]:
    v.co.z -= 1.1

# Arms - more muscular
for side in [-1, 1]:
    bmesh.ops.create_cylinder(bm, cap_ends=True, cap_tris=False, segments=8, radius=0.3, depth=2.0)
    arm_start = len(bm.verts)
    for v in bm.verts[arm_start:]:
        v.co.x += side * 1.2
        v.co.z += 0.6
        v.co.y += side * 0.4

# Legs - thicker
for side in [-1, 1]:
    bmesh.ops.create_cylinder(bm, cap_ends=True, cap_tris=False, segments=8, radius=0.35, depth=2.4)
    leg_start = len(bm.verts)
    for v in bm.verts[leg_start:]:
        v.co.x += side * 0.6
        v.co.z -= 2.7

mesh = bpy.data.meshes.new("MahagoraBody")
bm.to_mesh(mesh)
bm.free()

obj = bpy.data.objects.new("Mahagora", mesh)
bpy.context.collection.objects.link(obj)

# Material - Blue/cyan theme
mat = bpy.data.materials.new(name="MahagoraMaterial")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
bsdf = nodes.new('ShaderNodeBsdfPrincipled')
bsdf.inputs['Base Color'].default_value = (0.1, 0.3, 0.9, 1.0)
bsdf.inputs['Roughness'].default_value = 0.3
bsdf.inputs['Specular'].default_value = 0.7
bsdf.inputs['Emission Color'].default_value = (0.2, 0.5, 1.0, 1.0)
bsdf.inputs['Emission Strength'].default_value = 0.5
output = nodes.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
obj.data.materials.append(mat)

bpy.context.view_layer.objects.active = obj
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')

print("Mahagora model created. Export: File > Export > glTF 2.0 -> res://assets/mahagora/Mahagora.glb")
