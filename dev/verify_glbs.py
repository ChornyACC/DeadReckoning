# Verify the exported GLBs: import each into an EMPTY scene and render
# front/back. This reflects exactly what Godot will receive — no big blend
# load, fast iteration.
# blender --background --factory-startup --python verify_glbs.py
import bpy
import os
import glob
import math

DIR = r"D:\Godot\WarLoop\assets\characters"
OUT = r"D:\Godot\WarLoop\dev\previews"

scene = bpy.context.scene
for vl in scene.view_layers:
    vl.use = True
scene.render.use_sequencer = False
scene.render.use_compositing = False

cam_data = bpy.data.cameras.new("VCam")
cam = bpy.data.objects.new("VCam", cam_data)
scene.collection.objects.link(cam)
cam_data.lens = 40

sun_data = bpy.data.lights.new("VSun", 'SUN')
sun_data.energy = 6.0
sun = bpy.data.objects.new("VSun", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(30))

scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 24
scene.render.resolution_x = 480
scene.render.resolution_y = 640
scene.world = bpy.data.worlds.new("VerifyWorld")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.45, 0.45, 1)

glbs = sorted(glob.glob(os.path.join(DIR, "*.glb")))
for path in glbs:
    name = os.path.splitext(os.path.basename(path))[0]
    if name.endswith("_nude"):
        continue  # verify the clothed game files only

    # Wipe imported content between files.
    for o in list(scene.objects):
        if o.name not in ("VCam", "VSun"):
            bpy.data.objects.remove(o, do_unlink=True)
    for block_list in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.images):
        for block in list(block_list):
            if block.users == 0:
                block_list.remove(block)

    bpy.ops.import_scene.gltf(filepath=path)

    mesh_count = len([o for o in scene.objects if o.type == 'MESH'])
    arm_count = len([o for o in scene.objects if o.type == 'ARMATURE'])
    bones = 0
    for o in scene.objects:
        if o.type == 'ARMATURE':
            bones += len(o.data.bones)
    tris = 0
    height = 0.0
    for o in scene.objects:
        if o.type == 'MESH':
            tris += len(o.data.polygons)
            height = max(height, o.matrix_world.translation.z + (o.dimensions.z * 0.5))
    print("VERIFY %s: meshes=%d armatures=%d bones=%d tris=%d" % (
        name, mesh_count, arm_count, bones, tris))

    # Frame the whole character.
    import mathutils
    ys = [o.matrix_world.translation.y for o in scene.objects if o.type == 'MESH']
    cx = 0.0
    cam.location = (cx, -3.0, 1.4)
    target = mathutils.Vector((cx, 0.0, 1.0))
    for tag, off in (("front", mathutils.Vector((0.0, -3.0, 0.0))),
                     ("back", mathutils.Vector((0.0, 3.0, 0.0)))):
        cam.location = (cx, off.y, 1.4)
        direction = target - cam.location
        cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
        scene.camera = cam
        scene.render.filepath = os.path.join(OUT, "glb_%s_%s.png" % (name, tag))
        bpy.ops.render.render(write_still=True)
    print("VERIFY %s: previews written" % name)

print("VERIFY ALL DONE")
