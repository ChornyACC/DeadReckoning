# Minimal render diagnostic for the BG3 file.
# blender --background --enable-autoexec --factory-startup bg3_models_v3.blend --python diag_render.py
import bpy
import os
import math

scene = bpy.context.scene

print("DIAG scenes:", [s.name for s in bpy.data.scenes])
print("DIAG context.scene:", scene.name)
print("DIAG engine:", scene.render.engine)
print("DIAG view_layers:", [vl.name for vl in scene.view_layers])
vl = bpy.context.view_layer
print("DIAG context.view_layer:", vl.name)

def count_lc(lc, stats):
    stats[0] += 1
    if lc.exclude:
        stats[1] += 1
    if lc.hide_viewport:
        stats[2] += 1
    for c in lc.children:
        count_lc(c, stats)

stats = [0, 0, 0]
count_lc(vl.layer_collection, stats)
print("DIAG layer collections: total=%d excluded=%d hidden=%d" % tuple(stats))

vis = [o for o in scene.objects if not o.hide_render]
print("DIAG render-visible objects:", len(vis))
print("DIAG scene.objects total:", len(scene.objects))

# Force everything visible.
def force(lc):
    lc.exclude = False
    lc.hide_viewport = False
    for c in lc.children:
        force(c)
force(vl.layer_collection)
for o in scene.objects:
    o.hide_render = False
    o.hide_viewport = False

mesh = bpy.data.objects.get("BG3 Female")
print("DIAG BG3 Female found:", mesh is not None)
if mesh:
    print("DIAG mesh loc:", tuple(round(v, 2) for v in mesh.matrix_world.translation),
          "dims:", tuple(round(v, 2) for v in mesh.dimensions),
          "hide_render:", mesh.hide_render)

# Camera at a fixed spot framing the female mesh.
cam_data = bpy.data.cameras.new("DiagCam")
cam = bpy.data.objects.new("DiagCam", cam_data)
scene.collection.objects.link(cam)
pos = (0.0, -4.0, 1.4) if mesh is None else tuple(mesh.matrix_world.translation + __import__("mathutils").Vector((0.0, -4.0, 1.4)))
cam.location = pos
cam_data.lens = 35
target = (0.0, 0.0, 1.0) if mesh is None else tuple(mesh.matrix_world.translation + __import__("mathutils").Vector((0, 0, 1.0)))
direction = __import__("mathutils").Vector(target) - __import__("mathutils").Vector(pos)
cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam

scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 16
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
if scene.world.use_nodes:
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.4, 0.4, 0.4, 1.0)
print("DIAG world:", scene.world.name, "engine now:", scene.render.engine)

vis2 = [o for o in scene.objects if not o.hide_render]
print("DIAG visible before render:", len(vis2))
print("DIAG camera:", scene.camera.name if scene.camera else None)

scene.render.filepath = r"D:\Godot\WarLoop\dev\previews\_diag_raw.png"
bpy.ops.render.render(write_still=True)
print("DIAG RENDER DONE")
