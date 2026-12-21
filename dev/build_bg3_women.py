# BG3 female character builder/exporter v2 (headless Blender) — BAKE PIPELINE.
# ----------------------------------------------------------------------------
# WHY v2: the pack's materials use custom node groups and bendy bones that
# glTF cannot represent. Direct export produced black bodies, missing arms and
# scrambled textures in Godot (verified). v2 therefore bakes everything into
# dumb, reliable geometry:
#
#   * shape-key mix  -> baked into vertices (face morphs fixed)
#   * materials      -> baked to albedo+normal textures on simple Principled
#                       materials (custom node groups never exported)
#   * armature       -> APPLIED (bendy-bone/IK mess baked into vertex
#                       positions); exported GLBs are static meshes
#
# The exported characters are static A-pose figures — perfect for the
# prototype. Real animation comes later via a clean game rig + retarget.
#
# Usage:
#   blender --background --enable-autoexec --factory-startup <blend> \
#       --python build_bg3_women.py -- <specs.json> [--render-only]
import bpy
import json
import os
import sys
import math
import time as _time

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SPECS_PATH = next((a for a in argv if not a.startswith("--")),
                  r"D:\Godot\WarLoop\dev\women_specs.json")
RENDER_ONLY = "--render-only" in argv
## --only=reyes,harlan: build just these characters (used by the parallel
## launcher that runs one Blender session per character).
ONLY_IDS = []
for a in argv:
    if a.startswith("--only="):
        ONLY_IDS = [s.strip() for s in a.split("=", 1)[1].split(",") if s.strip()]

## HARD WALL-CLOCK BUDGET. Characters are processed in priority order (specs
## order: squad first, villagers last). When the budget runs out, remaining
## characters are SKIPPED (their previous files stay on disk) — the run always
## ends within this window, no matter how slow a bake turns out.
BUDGET_MINUTES = 52
_START = _time.time()

with open(SPECS_PATH, "r", encoding="utf-8") as f:
    CONFIG = json.load(f)

OUT_DIR = CONFIG["out_dir"]
PREVIEW_DIR = CONFIG["preview_dir"]
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

FEMALE_RIG = "BG3 Female Rig"
FEMALE_MESH = "BG3 Female"
CLOTHING_RIG = "BG3 Female Clothing Rig"
# Prototype-tier bake budget: keeps the whole 7-character build ~30 min.
# Quality is fine at in-game distances; raise these when doing close-ups.
BAKE_ALBEDO = 1024
BAKE_NORMAL = 512


def log(*a):
    print("[builder]", *a)


def walk_to_armature(obj):
    par = obj.parent
    while par is not None and par.type != 'ARMATURE':
        par = par.parent
    return par


def select_only(objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        if o is not None:
            o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


# ============================================================================
# FILE-STATE REPAIRS — the pack ships in a render-hostile state.
# ============================================================================
scene = bpy.context.scene
for vl in scene.view_layers:
    vl.use = True                      # the view layer ships DISABLED
scene.render.use_sequencer = False     # empty sequencer = black frames
scene.render.use_compositing = False


def _force_layer_visible(lc):
    lc.exclude = False                 # ~half the collections ship excluded
    lc.hide_viewport = False
    for child in lc.children:
        _force_layer_visible(child)


_force_layer_visible(bpy.context.view_layer.layer_collection)
for col in bpy.data.collections:
    col.hide_render = False            # most collections ship render-hidden
    col.hide_viewport = False
for o in bpy.context.scene.objects:
    o.hide_viewport = False

rig = bpy.data.objects.get(FEMALE_RIG)
female = bpy.data.objects.get(FEMALE_MESH)
if rig is None or female is None:
    raise RuntimeError("BG3 Female rig/mesh not found!")
log("Rig:", rig.name, "| Mesh:", female.name)

# The pack's drivers call helper functions defined in text datablocks;
# re-register them so morph/pose drivers evaluate.
for t in list(bpy.data.texts):
    try:
        src = t.as_string()
    except Exception:
        continue
    if "evalMorphs" in src:
        try:
            exec(compile(src, t.name, "exec"), bpy.app.driver_namespace)
            log("registered driver helpers:", t.name)
        except Exception as e:
            log("!! driver helper registration failed:", e)

# NOTE: deliberately NO source-texture downscale. A previous attempt scaled
# the pack's images at load and the bakes came out BLACK (scale() on the
# pack's DDS sources corrupts them). Bakes are correct at full source size;
# the per-bake sync cost is constant, so we don't gain from downscaling —
# we parallelize sessions instead (one Blender per character).


# ============================================================================
# SCENE PRUNING — CRITICAL FOR SPEED.
# Every bake forces a full depsgraph sync; with ~1650 objects that sync takes
# ~10 minutes each. We only need the female base + each spec's hair set and
# outfit meshes — delete everything else (~85% of the scene).
# ============================================================================
def _is_headwear(obj) -> bool:
    probe = obj.name.upper()
    for m in obj.data.materials:
        if m:
            probe += " " + m.name.upper()
    return "HOOD" in probe or "HEADWEAR" in probe


def _collect_needed_objects():
    keep = set()
    keep.add(FEMALE_RIG)
    keep.add(FEMALE_MESH)
    keep.add(CLOTHING_RIG)
    for spec in CONFIG["characters"]:
        root = spec.get("hair_root", "")
        for o in bpy.data.objects:
            if o.type == 'MESH' and o.name.startswith(root):
                keep.add(o.name)
                arm = walk_to_armature(o)
                if arm:
                    keep.add(arm.name)
        col = bpy.data.collections.get(spec.get("outfit", "") or "")
        if col:
            for o in col.all_objects:
                if o.type == 'MESH' and not _is_headwear(o):
                    keep.add(o.name)
                    arm = walk_to_armature(o)
                    if arm:
                        keep.add(arm.name)
    return keep


_needed = _collect_needed_objects()
log("pruning scene: keeping %d of %d objects" % (
    len(_needed & {o.name for o in bpy.data.objects}), len(bpy.data.objects)))
for o in list(bpy.data.objects):
    if o.name not in _needed:
        bpy.data.objects.remove(o, do_unlink=True)
try:
    bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=False, do_recursive=False)
except Exception:
    pass
log("prune done: %d objects remain" % len(bpy.data.objects))

## !! DO NOT add a data/image purge here. Two independent experiments proved
## that purging orphaned materials/images after the object prune (or
## downscaling source images) makes EVERY subsequent material bake come out
## BLACK, while the identical bake without those steps is correct. Cause
## uninvestigated — the known-good recipe is: prune objects only, bake,
## accept the sync cost, and parallelize sessions instead.


# ============================================================================
# BAKE HELPERS
# ============================================================================

def _set_engine_for_bake():
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 1


def _needs_udim(mesh_obj) -> int:
    """Returns the highest UDIM tile used, or 0 if the UVs fit in 0..1."""
    best = 0
    for layer in mesh_obj.data.uv_layers:
        for poly in mesh_obj.data.polygons:
            for li in poly.loop_indices:
                u, v = layer.data[li].uv
                tx = int(u + 10.0)
                ty = int(v + 10.0)
                tile = 1001 + tx + 10 * ty
                if tx > 0 or ty > 0:
                    best = max(best, tile)
    return best


def _new_bake_image(name, size, udim_tile, colorspace):
    ## Plain bake image ONLY. UDIM (tiled) bake targets are unsupported in
    ## this pipeline: Cycles can't sample a generated TILED image without a
    ## file path (magenta render), and the glTF exporter only carries the
    ## first tile. Meshes spanning multiple tiles are SPLIT per tile instead
    ## (split_by_udim), so every bake happens inside plain 0..1 UV space.
    img = bpy.data.images.new(name, size, size, alpha=True)
    img.colorspace_settings.name = colorspace
    return img


def split_by_udim(mesh_obj):
    """Splits a mesh into one object per used UDIM tile, each piece's UVs
    remapped to fractional 0..1 space. A mesh entirely inside tile 1001
    comes back unchanged (single-element list)."""
    me = mesh_obj.data
    if not me.uv_layers or not me.polygons:
        return [mesh_obj]
    uvl = me.uv_layers.active.data

    poly_tile = {}
    for poly in me.polygons:
        tile = 1001
        for li in poly.loop_indices:
            u, v = uvl[li].uv
            tx = int(math.floor(u + 10.0))
            ty = int(math.floor(v + 10.0))
            tile = max(tile, 1001 + tx + 10 * ty)
        poly_tile[poly.index] = tile

    tiles = sorted(set(poly_tile.values()))
    log("    tiles used: %s" % tiles)
    if tiles == [1001]:
        return [mesh_obj]

    pieces = []
    for tile in tiles:
        tx = (tile - 1001) % 10
        ty = (tile - 1001) // 10
        new_me = bpy.data.meshes.new("%s_t%d" % (me.name, tile))
        new_obj = bpy.data.objects.new(new_me.name, new_me)
        bpy.context.scene.collection.objects.link(new_obj)
        new_obj.matrix_world = mesh_obj.matrix_world.copy()

        # Material slots: copy the full list; faces keep their indices.
        for slot_mat in me.materials:
            new_me.materials.append(slot_mat)

        used_verts = set()
        faces = []
        for poly in me.polygons:
            if poly_tile[poly.index] != tile:
                continue
            faces.append(poly)
            used_verts.update(poly.vertices)

        vmap = {}
        new_verts = []
        for vi in sorted(used_verts):
            vmap[vi] = len(new_verts)
            new_verts.append(me.vertices[vi].co.copy())

        face_loops = []
        for poly in faces:
            idxs = [vmap[vi] for vi in poly.vertices]
            loops = []
            for li in poly.loop_indices:
                u, v = uvl[li].uv
                loops.append((u - tx, v - ty))
            face_loops.append((idxs, poly.material_index, loops))

        # Build face vertex-index lists in original loop order.
        ## NOTE: no validate() here — it can delete degenerate faces and
        ## desync the polygon list from face_loops below.
        new_me.from_pydata(new_verts, [], [fl[0] for fl in face_loops])
        new_me.update()

        uvl_new = new_me.uv_layers.new(name="UVMap")
        for fi, poly in enumerate(new_me.polygons):
            if fi >= len(face_loops):
                break
            _idxs, mat_index, loops = face_loops[fi]
            if len(poly.loop_indices) != len(loops):
                log("    !! loop count mismatch on a face - UVs skipped")
                continue
            for j, li in enumerate(poly.loop_indices):
                u, v = loops[j]
                uvl_new.data[li].uv = (u, v)
            poly.material_index = mat_index

        new_obj.hide_render = False
        new_obj.hide_viewport = False
        pieces.append(new_obj)
    return pieces


def bake_mesh_materials(mesh_obj, out_name, with_normal=True, with_alpha=False):
    """Bakes the mesh's materials into ONE albedo (+ optional normal) texture
    and replaces all slots with a single simple Principled material."""
    _set_engine_for_bake()
    tile = 0
    try:
        tile = _needs_udim(mesh_obj)
    except Exception:
        tile = 0
    if tile:
        log("  UDIM tiles needed up to %d for %s" % (tile, out_name))

    img_a = _new_bake_image(out_name + "_albedo", BAKE_ALBEDO, tile, 'sRGB')
    img_n = _new_bake_image(out_name + "_normal", BAKE_NORMAL, tile, 'Non-Color') \
        if with_normal else None

    # Inject target image nodes into every material and mark them active.
    injected = []
    for slot in mesh_obj.material_slots:
        mat = slot.material
        if not mat or not mat.use_nodes:
            continue
        nt = mat.node_tree
        ta = nt.nodes.new('ShaderNodeTexImage')
        ta.image = img_a
        tn = None
        if with_normal:
            tn = nt.nodes.new('ShaderNodeTexImage')
            tn.image = img_n
            tn.image.colorspace_settings.name = 'Non-Color'
        injected.append((nt, ta, tn))

    bpy.context.view_layer.objects.active = mesh_obj
    mesh_obj.select_set(True)

    for nt, ta, _tn in injected:
        nt.nodes.active = ta
    _t0 = _time.time()
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'},
                        use_clear=True, margin=8,
                        use_selected_to_active=False)
    log("  bake albedo: %.1f s" % (_time.time() - _t0))
    # DEBUG: dump the baked albedo straight to disk - splits "bake is black"
    # from "render/export is black" with zero interpretation.
    try:
        os.makedirs(r"D:\Godot\WarLoop\dev\baked_dump", exist_ok=True)
        img_a.filepath_raw = r"D:\Godot\WarLoop\dev\baked_dump\%s_albedo.png" % out_name
        img_a.file_format = 'PNG'
        img_a.save()
        log("  dumped:", img_a.filepath_raw)
    except Exception as e:
        log("!! albedo dump failed:", e)
    if with_normal:
        for nt, _ta, tn in injected:
            nt.nodes.active = tn
        _t0 = _time.time()
        bpy.ops.object.bake(type='NORMAL', use_clear=True, margin=8,
                            normal_space='TANGENT',
                            use_selected_to_active=False)
        log("  bake normal: %.1f s" % (_time.time() - _t0))

    # Clean injected nodes out of the original materials.
    for nt, ta, tn in injected:
        nt.nodes.remove(ta)
        if tn:
            nt.nodes.remove(tn)

    # Build one simple PBR material from the bakes. Alpha comes straight from
    # the original material's own alpha texture (UVs are unchanged by the
    # bake, so it still aligns) — hair/clothing cards need real transparency.
    new_mat = bpy.data.materials.new(out_name + "_baked")
    new_mat.use_nodes = True
    nt = new_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex_a = nt.nodes.new('ShaderNodeTexImage')
    tex_a.image = img_a
    nt.links.new(tex_a.outputs["Color"], bsdf.inputs["Base Color"])
    # Live-skin look instead of matte plastic.
    try:
        bsdf.inputs["Roughness"].default_value = 0.55
        bsdf.inputs["Specular IOR Level"].default_value = 0.35
    except Exception:
        pass
    if img_n is not None:
        tex_n = nt.nodes.new('ShaderNodeTexImage')
        tex_n.image = img_n
        nmap = nt.nodes.new('ShaderNodeNormalMap')
        nt.links.new(tex_n.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    # !! ALPHA POLICY (hard-won): linking an arbitrary original texture's
    # alpha channel turned the ENTIRE character black in renders - the pack's
    # alpha-adjacent images (CLEA cleanup masks etc.) have near-zero alpha.
    # Body and clothes are opaque; ONLY hair gets an alpha link, and only
    # from a real mask file (MSKA/MSK/ALPH in the name).
    if with_alpha:
        alpha_img = _find_original_alpha_image(mesh_obj)
        if alpha_img:
            tex_al = nt.nodes.new('ShaderNodeTexImage')
            tex_al.image = alpha_img
            nt.links.new(tex_al.outputs["Alpha"], bsdf.inputs["Alpha"])
            new_mat.blend_method = 'HASHED'
            log("  alpha from:", alpha_img.name)
        else:
            log("  no valid alpha mask found - staying opaque")

    for slot in mesh_obj.material_slots:
        slot.material = new_mat
    log("  baked materials ->", out_name)


def _find_original_alpha_image(mesh_obj):
    """Finds a REAL alpha mask image for hair cards: the image name must
    contain a mask marker. Everything else (cleanup masks, normal maps,
    UDIM tiles) either renders black or crashes the exporter."""
    for slot in mesh_obj.material_slots:
        mat = slot.material
        if not mat or not mat.use_nodes:
            continue
        for node in mat.node_tree.nodes:
            if node.type != 'TEX_IMAGE' or node.image is None:
                continue
            img = node.image
            name = (img.name + " " + (img.filepath or "")).upper()
            if img.source == 'TILED' or "UDIM" in name:
                continue
            if ("MSK" in name or "MSKA" in name or "ALPH" in name):
                alpha_out = node.outputs.get("Alpha")
                if alpha_out and alpha_out.is_linked:
                    return img
    return None


def apply_static(mesh_obj):
    """Bakes the armature (incl. bendy bones/IK pose) into vertex positions.
    The exported mesh becomes static geometry — reliable in Godot."""
    bpy.context.view_layer.objects.active = mesh_obj
    mesh_obj.select_set(True)
    for mod in list(mesh_obj.modifiers):
        if mod.type == 'ARMATURE':
            try:
                bpy.ops.object.modifier_apply(modifier=mod.name)
            except Exception as e:
                log("!! modifier_apply failed on", mesh_obj.name, e)
                mesh_obj.modifiers.remove(mod)
        else:
            mesh_obj.modifiers.remove(mod)


def make_static_copy(obj):
    c = obj.copy()
    c.data = obj.data.copy()
    bpy.context.scene.collection.objects.link(c)
    c.hide_render = False
    c.hide_viewport = False
    return c


# ============================================================================
# SHARED-ASSET CACHES — hair & outfits are shared objects; process ONCE.
# ============================================================================

_hair_cache = {}


def process_hair(root):
    if root in _hair_cache:
        return _hair_cache[root]
    objs = []
    seen = set()
    for o in bpy.data.objects:
        if o.type == 'MESH' and o.name.startswith(root):
            base = o.name.split(".0")[0]
            if base in seen:
                continue
            seen.add(base)
            objs.append(o)
    log("hair set %s: %d mesh(es)" % (root, len(objs)))
    static = []
    for o in objs:
        c = make_static_copy(o)
        apply_static(c)
        pieces = split_by_udim(c)
        if pieces[0] is not c:
            bpy.data.objects.remove(c, do_unlink=True)
        for pi, piece in enumerate(pieces):
            bake_mesh_materials(piece, "hair_" + root[-20:] + str(pi),
                                with_normal=False, with_alpha=True)
            static.append(piece)
    _hair_cache[root] = static
    return static


_outfit_cache = {}


def process_outfit(coll_name):
    if coll_name in _outfit_cache:
        return _outfit_cache[coll_name]
    col = bpy.data.collections.get(coll_name)
    if col is None:
        log("!! missing outfit collection:", coll_name)
        _outfit_cache[coll_name] = []
        return []
    objs = [o for o in col.all_objects
            if o.type == 'MESH' and not _is_headwear(o)]
    log("outfit %s: %d mesh(es)" % (coll_name, len(objs)))
    static = []
    for o in objs:
        c = make_static_copy(o)
        apply_static(c)
        base_name = c.name[:10]
        pieces = split_by_udim(c)
        if pieces[0] is not c:
            bpy.data.objects.remove(c, do_unlink=True)
        for pi, piece in enumerate(pieces):
            bake_mesh_materials(piece,
                                "outfit_" + coll_name[-20:] + "_" + base_name + str(pi),
                                with_normal=False)
            static.append(piece)
    _outfit_cache[coll_name] = static
    return static


# ============================================================================
# CHARACTER ASSEMBLY
# ============================================================================

def bake_shapekeys(mesh_obj, curves=None):
    """Bakes the current shape-key mix into base vertices, then deletes all
    shape keys. The armature modifier is disabled for the evaluation so only
    the morph mix is captured (bind-pose geometry).

    `curves` sets the figure sliders (Body Shape X / Breasts Large) and
    ArmsVertical hangs the arms down for a natural stance instead of A-pose.
    """
    shape_keys = mesh_obj.data.shape_keys
    if shape_keys:
        kb = shape_keys.key_blocks
        for name, value in (curves or {}).items():
            k = kb.get(name)
            if k:
                k.value = value
            else:
                log("!! unknown shape key:", name)
        # Arms down: the rig ships A-pose; this correction morph hangs the
        # arms naturally along the body.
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


## Default figure when a spec has no explicit curves.
DEFAULT_CURVES = { "Body Shape 8 - Curvy": 0.9, "Breasts Large": 0.3 }


def build_character(spec):
    cid = spec["id"]
    log("=== Building %s (%s) ===" % (cid, spec.get("display", "")))

    # Per-character body copy (the shared rig + original mesh stay reusable).
    mesh_obj = female.copy()
    mesh_obj.data = female.data.copy()
    bpy.context.scene.collection.objects.link(mesh_obj)
    # The previous character's solo pass may have hidden the original; the
    # copy must be render-enabled for the bake.
    mesh_obj.hide_render = False
    mesh_obj.hide_viewport = False

    # Face morph via rig sliders, then bake into the mesh.
    for key in list(rig.keys()):
        if key.startswith("FACE_"):
            rig[key] = 1.0 if key == spec["face"] else 0.0
    bpy.context.view_layer.update()
    bake_shapekeys(mesh_obj, spec.get("curves", DEFAULT_CURVES))

    # Materials -> baked textures, then static geometry.
    bake_mesh_materials(mesh_obj, "body_" + cid)
    apply_static(mesh_obj)

    hair = process_hair(spec["hair_root"])
    outfit = process_outfit(spec["outfit"]) if spec.get("outfit") else []

    nude_set = [mesh_obj] + hair
    clothed_set = [mesh_obj] + hair + outfit

    dims = mesh_obj.dimensions
    log("body dims (m): %.2f x %.2f x %.2f" % (dims.x, dims.y, dims.z))
    entry = {"id": cid, "display": spec.get("display", cid),
             "face": spec["face"], "hair_root": spec["hair_root"],
             "outfit": spec.get("outfit"),
             "dims": [round(dims.x, 3), round(dims.y, 3), round(dims.z, 3)],
             "files": []}

    # Solo for export & preview (object-level hiding; collections visible).
    for o in bpy.context.scene.objects:
        o.hide_render = True
    for o in nude_set + outfit:
        o.hide_render = False

    def export_glb(objs, filepath):
        if RENDER_ONLY:
            return
        select_only(objs)

        def try_export(**overrides):
            args = dict(
                filepath=filepath,
                use_selection=True,
                export_format='GLB',
                export_yup=True,
                export_animations=False,
                export_morph=False,
                export_apply=False,
                export_skins=False,
            )
            args.update(overrides)
            bpy.ops.export_scene.gltf(**args)

        # Fallback chain: if the exporter chokes on a material detail, strip
        # one feature at a time and log exactly which variant succeeded.
        variants = [
            ("full", {}, None),
            ("no-normalmap", {}, "NORMALMAP"),
            ("no-alpha", {}, "ALPHA"),
            ("bare-color", {}, "COLORONLY"),
            ("placeholder", {"export_materials": 'PLACEHOLDER'}, None),
        ]
        for tag, overrides, strip in variants:
            if strip == "NORMALMAP":
                _strip_material_links(objs, ["Normal"])
            elif strip == "ALPHA":
                _strip_material_links(objs, ["Alpha"])
            elif strip == "COLORONLY":
                _strip_material_links(objs, ["Normal", "Alpha"])
            try:
                try_export(**overrides)
                log("exported %s (%.1f MB) [variant: %s]" % (
                    filepath, os.path.getsize(filepath) / (1024 * 1024), tag))
                entry["files"].append(filepath)
                # Log the GLB's texture inventory: verify UDIM tiles exported.
                try:
                    import struct
                    import json as _json
                    with open(filepath, "rb") as f:
                        struct.unpack("<III", f.read(12))
                        clen, _ctype = struct.unpack("<II", f.read(8))
                        js = _json.loads(f.read(clen))
                    imgs = [i.get("uri", i.get("name", "?")) for i in js.get("images", [])]
                    log("  GLB content: %d images, %d materials -> %s" % (
                        len(imgs), len(js.get("materials", [])),
                        [os.path.basename(str(x))[:26] for x in imgs[:6]]))
                except Exception as e:
                    log("  GLB inspect failed:", e)
                return
            except Exception as e:
                log("!! export variant '%s' failed: %s" % (tag, e))
        log("!! ALL export variants failed for", filepath)

    def _strip_material_links(objs, sockets):
        seen = set()
        for o in objs:
            if o.type != 'MESH':
                continue
            for slot in o.material_slots:
                mat = slot.material
                if not mat or mat.name in seen or not mat.use_nodes:
                    continue
                seen.add(mat.name)
                nt = mat.node_tree
                bsdf = nt.nodes.get("Principled BSDF")
                if not bsdf:
                    continue
                for sock in sockets:
                    inp = bsdf.inputs.get(sock)
                    if inp and inp.is_linked:
                        nt.links.remove(inp.links[0])

    export_glb(nude_set, os.path.join(OUT_DIR, cid + "_nude.glb"))
    if outfit:
        export_glb(clothed_set, os.path.join(OUT_DIR, cid + ".glb"))

    # --- Preview renders (front + back).
    cam_data = bpy.data.cameras.new("PrevCam")
    cam = bpy.data.objects.new("PrevCam", cam_data)
    scene.collection.objects.link(cam)
    cam_data.lens = 40

    sun_data = bpy.data.lights.new("PrevSun", 'SUN')
    sun_data.energy = 6.0
    sun = bpy.data.objects.new("PrevSun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    fill_data = bpy.data.lights.new("PrevFill", 'AREA')
    fill_data.energy = 300.0
    fill_data.size = 2.0
    fill = bpy.data.objects.new("PrevFill", fill_data)
    scene.collection.objects.link(fill)
    fill.rotation_euler = (math.radians(-20), 0, math.radians(40))

    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 12
    scene.render.resolution_x = 448
    scene.render.resolution_y = 560
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    if scene.world.use_nodes:
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.45, 0.45, 0.45, 1.0)

    mathutils = __import__("mathutils")
    char_pos = mesh_obj.matrix_world.translation
    sun.location = char_pos + mathutils.Vector((2.0, -2.0, 3.0))
    fill.location = char_pos + mathutils.Vector((-1.5, -1.2, 1.8))
    target = char_pos + mathutils.Vector((0.0, 0.0, 0.95))
    cam.location = char_pos + mathutils.Vector((0.0, -2.7, 0.35))
    direction = target - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.filepath = os.path.join(PREVIEW_DIR, "%s_front.png" % cid)
    bpy.ops.render.render(write_still=True)
    log("preview written:", scene.render.filepath)

    manifest["characters"].append(entry)


manifest = {"characters": []}
_skipped = []
for spec in CONFIG["characters"]:
    if ONLY_IDS and spec["id"] not in ONLY_IDS:
        continue
    _elapsed = (_time.time() - _START) / 60.0
    if _elapsed > BUDGET_MINUTES:
        log("TIME BUDGET REACHED (%.1f min) - skipping %s, prior file stays"
            % (_elapsed, spec["id"]))
        _skipped.append(spec["id"])
        continue
    build_character(spec)
    log("CHAR DONE: %s (total elapsed %.1f min)"
        % (spec["id"], (_time.time() - _START) / 60.0))

if _skipped:
    log("SKIPPED DUE TO BUDGET: %s" % ", ".join(_skipped))

for o in bpy.context.scene.objects:
    o.hide_render = False

with open(r"D:\Godot\WarLoop\dev\women_manifest.json", "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=1)

log("ALL DONE — %d characters built" % len(manifest["characters"]))
