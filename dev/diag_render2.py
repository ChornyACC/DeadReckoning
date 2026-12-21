# Diag 2: identify and neutralize whatever bypasses the render pipeline.
import bpy

scene = bpy.context.scene
print("D2 engine:", scene.render.engine)
print("D2 use_sequencer:", scene.render.use_sequencer)
print("D2 sequence_editor:", scene.sequence_editor is not None)
print("D2 use_compositing:", scene.render.use_compositing)
print("D2 use_nodes:", scene.use_nodes)
print("D2 view_transform:", scene.view_settings.view_transform)
try:
    print("D2 sequencer strips:", len(scene.sequence_editor.sequences_all) if scene.sequence_editor else 0)
except Exception as e:
    print("D2 sequencer err:", e)

# Neutralize everything that could bypass or blank the render output.
scene.render.use_sequencer = False
scene.render.use_compositing = False
scene.use_nodes = False
scene.view_settings.view_transform = 'Standard'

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
cam_data = bpy.data.cameras.new("D2Cam")
cam = bpy.data.objects.new("D2Cam", cam_data)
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

print("D2 pre-render: engine=%s sequencer=%s nodes=%s" % (
    scene.render.engine, scene.render.use_sequencer, scene.use_nodes))
scene.render.filepath = r"D:\Godot\WarLoop\dev\previews\_diag2.png"
bpy.ops.render.render(write_still=True)
print("D2 RENDER DONE")
