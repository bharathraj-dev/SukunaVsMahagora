import bpy
import bmesh
from mathutils import Vector

# Clear existing mesh objects
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

# Attack effects - cleave/slash/dismantle visual slashes
bm = bmesh.new()

# Wide thin slash plane
bmesh.ops.create_grid(bm, x_segments=4, y_segments=16, size=1.0, x_size=6.0)

slash_verts = [v for v in bm.verts[:]]
for v in slash_verts:
    v.co.z += 2.0
    v.co.x *= 1.5

mesh = bpy.data.meshes.new("SlashEffect")
bm.to_mesh(mesh)
bm.free()

obj = bpy.data.objects.new("SlashEffect", mesh)
bpy.context.collection.objects.link(obj)

# Material - sharp white/silver slash
mat = bpy.data.materials.new(name="SlashMaterial")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
bsdf = nodes.new('ShaderNodeBsdfPrincipled')
bsdf.inputs['Base Color'].default_value = (0.9, 0.9, 1.0, 1.0)
bsdf.inputs['Emission Color'].default_value = (1.0, 1.0, 1.0, 1.0)
bsdf.inputs['Emission Strength'].default_value = 10.0
bsdf.inputs['Roughness'].default_value = 0.0
bsdf.inputs['Specular'].default_value = 0.0
output = nodes.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
obj.data.materials.append(mat)

bpy.context.view_layer.objects.active = obj
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')

print("Slash effect model created. Export: File > Export > glTF 2.0 -> res://assets/effects/attacks/Slash.glb")
