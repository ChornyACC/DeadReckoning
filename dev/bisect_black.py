# BISECT: why did reyes' material bake turn black?
# Builds 4 reyes copies in ONE session with different feature sets and renders
# a small preview of each, so the culprit is visible by direct comparison.
#   A control  : exact 17:15 recipe (no curves, no roughness, no ArmsVertical)
#   B curves   : body shape sliders + ArmsVertical
#   C rough    : roughness 0.55 + specular only
#   D full     : curves + roughness (current v3)
import bpy
import os
import sys
import math
import time as _time

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
PREVIEW_DIR = r"D:\Godot\WarLoop\dev\previews"
os.makedirs(PREVIEW_DIR, exist_ok=True)


def log(*a):
    print("[bisect]", *a)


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

# Prune to the minimum (reyes needs: rig, female, leather outfit, her hair).
NEED = {"BG3 Female Rig", "BG3 Female", "BG3 Female Clothing Rig"}
for o in bpy.data.objects:
    if o.type == 'MESH' and o.name.startswith("HAIR_HUM_F_Braids_Short_E"):
        NEED.add(o.name)
        par = o.parent
        while par is not None:
            NEED.add(par.name)
            par = par.parent
    if o.type == 'MESH' and o.name in bpy.data.collections["Clothing Female Leather"].all_objects:
        NEED.add(o.name)
        par = o.parent
        while par is not None:
            NEED.add(par.name)
            par = par.parent
for o in list(bpy.data.objects):
    if o.name not in NEED:
        bpy.data.objects.remove(o, do_unlink=True)
log("pruned to", len(bpy.data.objects), "objects")


def bake_shapekeys(mesh_obj, curves=None):
    shape_keys = mesh_obj.data.shape_keys
    if shape_keys:
        kb = shape_keys.key_blocks
        for name, value in (curves or {}).items():
            k = kb.get(name)
            if k:
                k.value = value
            else:
                log("!! unknown shape key:", name)
        for arm_key in ("ArmsVertical_L", "ArmsVertical_R"):
            k = kb.get(arm_key)
            if k:
                k.value = 1.0
        bpy.context.view_layer.update()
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


def _find_original_alpha_image(mesh_obj):
    for slot in mesh_obj.material_slots:
        mat = slot.material
        if not mat or not mat.use_nodes:
            continue
        for node in mat.node_tree.nodes:
            if node.type != 'TEX_IMAGE' or node.image is None:
                continue
            alpha_out = node.outputs.get("Alpha")
            if alpha_out and alpha_out.is_linked:
                img = node.image
                if img.source == 'TILED' or "UDIM" in img.name.upper():
                    continue
                return img
    return None


def bake_materials(mesh_obj, out_name, rough, with_normal=False, with_alpha=False):
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 1
    img_a = bpy.data.images.new(out_name + "_albedo", 1024, 1024, alpha=True)
    img_a.colorspace_settings.name = 'sRGB'
    img_n = None
    if with_normal:
        img_n = bpy.data.images.new(out_name + "_normal", 512, 512, alpha=True)
        img_n.colorspace_settings.name = 'Non-Color'
    injected = []
    for slot in mesh_obj.material_slots:
        mat = slot.material
        if not mat or not mat.use_nodes:
            continue
        nt = mat.node_tree
        ta = nt.nodes.new('ShaderNodeTexImage')
        ta.image = img_a
        nt.nodes.active = ta
        tn = None
        if with_normal:
            tn = nt.nodes.new('ShaderNodeTexImage')
            tn.image = img_n
            tn.image.colorspace_settings.name = 'Non-Color'
        injected.append((nt, ta, tn))
    bpy.context.view_layer.objects.active = mesh_obj
    mesh_obj.select_set(True)
    for nt, ta, tn in injected:
        nt.nodes.active = ta
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'},
                        use_clear=True, margin=8, use_selected_to_active=False)
    if with_normal:
        for nt, ta, tn in injected:
            nt.nodes.active = tn
        bpy.ops.object.bake(type='NORMAL', use_clear=True, margin=8,
                            normal_space='TANGENT',
                            use_selected_to_active=False)
    for nt, ta, tn in injected:
        nt.nodes.remove(ta)
        if tn:
            nt.nodes.remove(tn)
    new_mat = bpy.data.materials.new(out_name + "_baked")
    new_mat.use_nodes = True
    nt = new_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex_a = nt.nodes.new('ShaderNodeTexImage')
    tex_a.image = img_a
    nt.links.new(tex_a.outputs["Color"], bsdf.inputs["Base Color"])
    if with_normal and img_n:
        tex_n = nt.nodes.new('ShaderNodeTexImage')
        tex_n.image = img_n
        nmap = nt.nodes.new('ShaderNodeNormalMap')
        nt.links.new(tex_n.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    if with_alpha:
        alpha_img = _find_original_alpha_image(mesh_obj)
        if alpha_img:
            tex_al = nt.nodes.new('ShaderNodeTexImage')
            tex_al.image = alpha_img
            nt.links.new(tex_al.outputs["Alpha"], bsdf.inputs["Alpha"])
            new_mat.blend_method = 'HASHED'
            log("  alpha from:", alpha_img.name)
    if rough:
        bsdf.inputs["Roughness"].default_value = 0.55
        try:
            bsdf.inputs["Specular IOR Level"].default_value = 0.35
        except Exception:
            pass
    for slot in mesh_obj.material_slots:
        slot.material = new_mat
    log("baked", out_name)


CURVES = { "Body Shape 6 - Athletic": 1.0, "Breasts Large": 0.3 }
VARIANTS = [
    ("E_normal", None, False, True, False),
    ("F_alpha", None, False, False, True),
    ("G_fullbuild", CURVES, True, True, True),
]

for tag, curves, rough, with_normal, with_alpha in VARIANTS:
    t0 = _time.time()
    mesh_obj = female.copy()
    mesh_obj.data = female.data.copy()
    scene.collection.objects.link(mesh_obj)
    mesh_obj.hide_render = False
    mesh_obj.hide_viewport = False
    for key in list(rig.keys()):
        if key.startswith("FACE_"):
            rig[key] = 1.0 if key == "FACE_Humans_C" else 0.0
    bpy.context.view_layer.update()
    bake_shapekeys(mesh_obj, curves)
    bake_materials(mesh_obj, "bisect_" + tag, rough, with_normal, with_alpha)
    # Solo render
    for o in bpy.context.scene.objects:
        o.hide_render = True
    rig.hide_render = False
    mesh_obj.hide_render = False
    cam_data = bpy.data.cameras.new("BPCam")
    cam = bpy.data.objects.new("BPCam", cam_data)
    scene.collection.objects.link(cam)
    cam_data.lens = 45
    sun_data = bpy.data.lights.new("BSun", 'SUN')
    sun_data.energy = 6.0
    sun = bpy.data.objects.new("BSun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    fill_data = bpy.data.lights.new("BFill", 'AREA')
    fill_data.energy = 400.0
    fill_data.size = 2.0
    fill = bpy.data.objects.new("BFill", fill_data)
    scene.collection.objects.link(fill)
    fill.rotation_euler = (math.radians(-20), 0, math.radians(40))
    char_pos = mesh_obj.matrix_world.translation
    sun.location = char_pos + __import__("mathutils").Vector((2, -2, 3))
    fill.location = char_pos + __import__("mathutils").Vector((-1.5, -1.2, 1.8))
    target = char_pos + __import__("mathutils").Vector((0, 0, 1.0))
    cam.location = char_pos + __import__("mathutils").Vector((0.0, -2.4, 0.6))
    direction = target - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 24
    scene.render.resolution_x = 400
    scene.render.resolution_y = 520
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    if scene.world.use_nodes:
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.45, 0.45, 0.45, 1.0)
    scene.render.filepath = os.path.join(PREVIEW_DIR, "bisect_%s.png" % tag)
    bpy.ops.render.render(write_still=True)
    log("variant %s done (%.1f s)" % (tag, _time.time() - t0))
    # cleanup for next variant
    for o in list(bpy.context.scene.objects):
        if o.name not in ("BG3 Female Rig", "BG3 Female"):
            bpy.data.objects.remove(o, do_unlink=True)

log("BISECT DONE")
