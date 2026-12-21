# Diag 3: dump EVERY render-blocking switch in the scene, then force them all on.
import bpy

scene = bpy.context.scene
r = scene.render
print("D3 view_layers:", [(vl.name, vl.use) for vl in scene.view_layers])
print("D3 use_sequencer:", r.use_sequencer, "| use_compositing:", r.use_compositing)

# Force everything on.
for vl in scene.view_layers:
    vl.use = True
r.use_sequencer = False
r.use_compositing = False

def force(lc):
    lc.exclude = False
    lc.hide_viewport = False
    for c in lc.children:
        force(c)
force(bpy.context.view_layer.layer_collection)
for o in scene.objects:
    o.hide_render = False
    o.hide_viewport = False

mesh = bpy.data.objects.get("BG3 Female")
cam_data = bpy.data.cameras.new("D3Cam")
cam = bpy.data.objects.new("D3Cam", cam_data)
scene.collection.objects.link(cam)
cam_data.lens = 35
cam.location = (0.0, -4.0, 1.4)
direction = __import__("mathutils").Vector((0, 0, 1.0)) - __import__("mathutils").Vector(cam.location)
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

print("D3 pre-render: vl_use=%s engine=%s" % (
    [ (vl.name, vl.use) for vl in scene.view_layers ], scene.render.engine))
scene.render.filepath = r"D:\Godot\WarLoop\dev\previews\_diag3.png"
bpy.ops.render.render(write_still=True)
print("D3 RENDER DONE")
