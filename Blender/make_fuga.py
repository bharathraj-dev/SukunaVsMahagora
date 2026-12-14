import bpy
import bmesh
from mathutils import Vector

# Clear existing mesh objects
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

# Fuga - speed trail / motion blur effect
bm = bmesh.new()

# Elongated cone for speed trail
bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=16, radius=0.5, depth=4.0)
trail_verts = [v for v in bm.verts[:]]
for v in trail_verts:
    v.co.x *= 2.0

mesh = bpy.data.meshes.new("FugaTrail")
bm.to_mesh(mesh)
bm.free()

obj = bpy.data.objects.new("FugaTrail", mesh)
bpy.context.collection.objects.link(obj)

# Material - electric blue/cyan speed effect
mat = bpy.data.materials.new(name="FugaMaterial")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
bsdf = nodes.new('ShaderNodeBsdfPrincipled')
bsdf.inputs['Base Color'].default_value = (0.0, 0.6, 1.0, 1.0)
bsdf.inputs['Emission Color'].default_value = (0.2, 0.8, 1.0, 1.0)
bsdf.inputs['Emission Strength'].default_value = 8.0
bsdf.inputs['Roughness'].default_value = 0.0
bsdf.inputs['Specular'].default_value = 0.0
output = nodes.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
obj.data.materials.append(mat)

bpy.context.view_layer.objects.active = obj
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')

print("Fuga model created. Export: File > Export > glTF 2.0 -> res://assets/effects/fuga/Fuga.glb")
