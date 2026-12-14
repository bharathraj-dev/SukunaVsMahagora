import bpy
import bmesh
from mathutils import Vector
import random

# Clear existing mesh objects
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

# Landscape - rocky terrain
bm = bmesh.new()

# Ground plane
bmesh.ops.create_grid(bm, x_segments=20, y_segments=20, size=20)
ground_verts = [v for v in bm.verts[:]]
random.seed(42)
for v in ground_verts:
    v.co.z = random.uniform(-0.5, 0.5)

# Add rocks
for i in range(15):
    bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=8, radius=random.uniform(0.3, 0.8))
    rx = random.uniform(-8, 8)
    ry = random.uniform(-8, 8)
    rz = random.uniform(-1, 0)
    for v in bm.verts[len(ground_verts):]:
        v.co.x += rx
        v.co.y += ry
        v.co.z += rz

mesh = bpy.data.meshes.new("Landscape")
bm.to_mesh(mesh)
bm.free()

obj = bpy.data.objects.new("Landscape", mesh)
bpy.context.collection.objects.link(obj)

# Material - earthy/gray rock
mat = bpy.data.materials.new(name="LandscapeMaterial")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
bsdf = nodes.new('ShaderNodeBsdfPrincipled')
bsdf.inputs['Base Color'].default_value = (0.4, 0.35, 0.3, 1.0)
bsdf.inputs['Roughness'].default_value = 0.8
output = nodes.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
obj.data.materials.append(mat)

bpy.context.view_layer.objects.active = obj
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')

print("Landscape model created. Export: File > Export > glTF 2.0 -> res://assets/environments/Landscape.glb")
