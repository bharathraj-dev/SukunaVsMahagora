import bpy
import bmesh
from mathutils import Vector

# Clear existing mesh objects
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

# Domain Expansion - Malevolent Shrine dome
bm = bmesh.new()

# Outer dome
bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=32, radius=6.0)
dome_verts = [v for v in bm.verts[:]]
for v in dome_verts:
    if v.co.z < 0:
        v.co.z = 0
    v.co.z += 3.0

# Inner core sphere
bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=24, radius=2.0)
core_verts = [v for v in bm.verts[len(dome_verts):]]
for v in core_verts:
    v.co.z += 3.0

mesh = bpy.data.meshes.new("DomainExpansion")
bm.to_mesh(mesh)
bm.free()

obj = bpy.data.objects.new("DomainExpansion", mesh)
bpy.context.collection.objects.link(obj)

# Material - glowing purple/pink domain
mat = bpy.data.materials.new(name="DomainMaterial")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
bsdf = nodes.new('ShaderNodeBsdfPrincipled')
bsdf.inputs['Base Color'].default_value = (0.8, 0.1, 0.6, 1.0)
bsdf.inputs['Emission Color'].default_value = (1.0, 0.2, 0.8, 1.0)
bsdf.inputs['Emission Strength'].default_value = 5.0
bsdf.inputs['Roughness'].default_value = 0.1
bsdf.inputs['Specular'].default_value = 0.0
output = nodes.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
obj.data.materials.append(mat)

bpy.context.view_layer.objects.active = obj
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')

print("Domain Expansion model created. Export: File > Export > glTF 2.0 -> res://assets/effects/domain/Domain.glb")
