# DIRECT-EXPORT variant of Reyes (no material baking at all).
# ----------------------------------------------------------------------------
# Motivation: the alcina-godot-sample proves DAZ-style GLBs import into Godot
# with original materials + UDIM textures working. This script replicates that
# recipe for the BG3 female:
#   * prune to the character's objects,
#   * face morph + body curves + ArmsVertical baked into shape keys,
#   * VERTEX COLOR ATTRIBUTES STRIPPED (the pack's painted masks otherwise
#     import into Godot as COLOR_0 and tint everything green/brown),
#   * original materials kept as-is (they carry the real skin/outfit look),
#   * export GLB (static, no skeleton needed for the prototype).
# If this renders correctly in Godot, it replaces the whole bake pipeline.
import bpy
import os
import sys
import time as _time

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else r"D:\Godot\WarLoop\assets\characters\reyes_direct.glb"
PREVIEW = argv[1] if len(argv) > 1 else r"D:\Godot\WarLoop\dev\previews\reyes_direct.png"


def log(*a):
    print("[direct]", *a)


# The pack's pose drivers call helper functions that were never registered in
# headless sessions -> NameError spam, and in Blender 4.5 the failed-driver
# path can escalate to a hard crash (EXCEPTION_ACCESS_VIOLATION in
# BKE_animsys_eval_driver). A zero-return stub keeps the drivers valid; the
# affected bones merely keep their rest pose, which we don't need anyway.
if "evalMorphs2" not in bpy.app.driver_namespace:
    bpy.app.driver_namespace["evalMorphs2"] = lambda *args: 0.0


scene = bpy.context.scene
for vl in scene.view_layers:
    vl.use = True
scene.render.use_sequencer = False
scene.render.use_compositing = False


def _force(lc):
    lc.exclude = False
    lc.hide_viewport = False
    for c in lc.children:
        _force(c)


_force(bpy.context.view_layer.layer_collection)
for col in bpy.data.collections:
    col.hide_render = False
    col.hide_viewport = False
for o in bpy.context.scene.objects:
    o.hide_viewport = False

rig = bpy.data.objects.get("BG3 Female Rig")
female = bpy.data.objects.get("BG3 Female")
log("rig/mesh:", rig is not None, female is not None)

# Prune to reyes's set (body + rig + clothing rig + leather outfit + her hair).
NEED = {"BG3 Female Rig", "BG3 Female", "BG3 Female Clothing Rig"}
for o in bpy.data.objects:
    if o.type == 'MESH' and (o.name.startswith("HAIR_HUM_F_Braids_Short_E")):
        NEED.add(o.name)
        par = o.parent
        while par is not None:
            NEED.add(par.name)
            par = par.parent
leather = bpy.data.collections.get("Clothing Female Leather")
if leather:
    for o in leather.all_objects:
        if o.type == 'MESH':
            NEED.add(o.name)
            par = o.parent
            while par is not None:
                NEED.add(par.name)
                par = par.parent
for o in list(bpy.data.objects):
    if o.name not in NEED:
        bpy.data.objects.remove(o, do_unlink=True)
log("pruned to %d objects" % len(bpy.data.objects))

# --- Per-character body copy -------------------------------------------------
mesh_obj = female.copy()
mesh_obj.data = female.data.copy()
scene.collection.objects.link(mesh_obj)
mesh_obj.hide_render = False
mesh_obj.hide_viewport = False

# Face + curves + arms down.
for key in list(rig.keys()):
    if key.startswith("FACE_"):
        rig[key] = 1.0 if key == "FACE_Humans_C" else 0.0
sk = mesh_obj.data.shape_keys
if sk:
    for name, value in {"Body Shape 6 - Athletic": 1.0, "Breasts Large": 0.3}.items():
        k = sk.key_blocks.get(name)
        if k:
            k.value = value
    for arm_key in ("ArmsVertical_L", "ArmsVertical_R"):
        k = sk.key_blocks.get(arm_key)
        if k:
            k.value = 1.0
bpy.context.view_layer.update()

# Bake the shape mix into base vertices, then drop all shape keys.
saved = {}
for mod in mesh_obj.modifiers:
    saved[mod.name] = mod.show_viewport
    mod.show_viewport = False
bpy.context.view_layer.update()
depsgraph = bpy.context.evaluated_depsgraph_get()
ev = mesh_obj.evaluated_get(depsgraph)
ev_mesh = ev.to_mesh()
for i, v in enumerate(ev_mesh.vertices):
    mesh_obj.data.vertices[i].co = v.co
ev.to_mesh_clear()
for mod in mesh_obj.modifiers:
    mod.show_viewport = saved[mod.name]
while mesh_obj.data.shape_keys:
    mesh_obj.shape_key_remove(mesh_obj.data.shape_keys.key_blocks[-1])

# --- Strip vertex color attributes (the green-camo culprit in Godot) --------
try:
    n_attrs = len(mesh_obj.data.color_attributes)
    mesh_obj.data.color_attributes.clear()
    log("stripped %d color attributes" % n_attrs)
except Exception as e:
    log("!! color attribute strip failed:", e)

# --- Static: apply armature (bendy bones -> vertex positions) ----------------
bpy.context.view_layer.objects.active = mesh_obj
mesh_obj.select_set(True)
for mod in list(mesh_obj.modifiers):
    if mod.type == 'ARMATURE':
        try:
            bpy.ops.object.modifier_apply(modifier=mod.name)
        except Exception as e:
            log("!! apply failed:", e)
            mesh_obj.modifiers.remove(mod)
    else:
        mesh_obj.modifiers.remove(mod)

# Hair copies: static too.
hair_static = []
seen = set()
for o in bpy.data.objects:
    if o.type == 'MESH' and o.name.startswith("HAIR_HUM_F_Braids_Short_E"):
        base = o.name.split(".0")[0]
        if base in seen:
            continue
        seen.add(base)
        c = o.copy()
        c.data = o.data.copy()
        scene.collection.objects.link(c)
        c.hide_render = False
        c.hide_viewport = False
        bpy.context.view_layer.objects.active = c
        c.select_set(True)
        for mod in list(c.modifiers):
            if mod.type == 'ARMATURE':
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception as e:
                    log("!! hair apply failed:", e)
                    c.modifiers.remove(mod)
            else:
                c.modifiers.remove(mod)
        try:
            c.data.color_attributes.clear()
        except Exception:
            pass
        hair_static.append(c)

# Outfit copies: static too (exclude hood/headwear).
outfit_static = []
if leather:
    for o in leather.all_objects:
        if o.type != 'MESH':
            continue
        probe = o.name.upper()
        for m in o.data.materials:
            if m:
                probe += " " + m.name.upper()
        if "HOOD" in probe or "HEADWEAR" in probe:
            continue
        c = o.copy()
        c.data = o.data.copy()
        scene.collection.objects.link(c)
        c.hide_render = False
        c.hide_viewport = False
        bpy.context.view_layer.objects.active = c
        c.select_set(True)
        for mod in list(c.modifiers):
            if mod.type == 'ARMATURE':
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception as e:
                    log("!! outfit apply failed:", e)
                    c.modifiers.remove(mod)
            else:
                c.modifiers.remove(mod)
        try:
            c.data.color_attributes.clear()
        except Exception:
            pass
        outfit_static.append(c)

# --- Export ------------------------------------------------------------------
bpy.ops.object.select_all(action='DESELECT')
select_set = [mesh_obj] + hair_static + outfit_static
for o in select_set:
    o.select_set(True)
bpy.context.view_layer.objects.active = mesh_obj
bpy.ops.export_scene.gltf(
    filepath=OUT,
    use_selection=True,
    export_format='GLB',
    export_yup=True,
    export_animations=False,
    export_morph=False,
    export_apply=False,
    export_skins=False,
)
log("exported %s (%.1f MB)" % (OUT, os.path.getsize(OUT) / (1024 * 1024)))

# --- Preview -----------------------------------------------------------------
mathutils = __import__("mathutils")
cam_data = bpy.data.cameras.new("DCam")
cam = bpy.data.objects.new("DCam", cam_data)
scene.collection.objects.link(cam)
cam_data.lens = 40
sun_data = bpy.data.lights.new("DSun", 'SUN')
sun_data.energy = 6.0
sun = bpy.data.objects.new("DSun", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
fill_data = bpy.data.lights.new("DFill", 'AREA')
fill_data.energy = 400.0
fill_data.size = 2.0
fill = bpy.data.objects.new("DFill", fill_data)
scene.collection.objects.link(fill)
fill.rotation_euler = (math.radians(-20), 0, math.radians(40))

char_pos = mesh_obj.matrix_world.translation
sun.location = char_pos + mathutils.Vector((2, -2, 3))
fill.location = char_pos + mathutils.Vector((-1.5, -1.2, 1.8))
target = char_pos + mathutils.Vector((0, 0, 0.95))
cam.location = char_pos + mathutils.Vector((0.0, -2.4, 0.6))
direction = target - cam.location
cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 24
scene.render.resolution_x = 448
scene.render.resolution_y = 560
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
if scene.world.use_nodes:
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.45, 0.45, 0.45, 1.0)
scene.render.filepath = PREVIEW
bpy.ops.render.render(write_still=True)
log("preview written:", PREVIEW)
log("DIRECT EXPORT DONE")
