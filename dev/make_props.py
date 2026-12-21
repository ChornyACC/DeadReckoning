# Procedural low-poly WWII prop pack (headless Blender).
# ----------------------------------------------------------------------------
# Usage:
#   blender --background --factory-startup --python make_props.py -- [out_dir]
#
# Builds each prop in a FRESH empty scene (no big file load — this runs in
# seconds), exports one GLB per prop with simple Principled materials (these
# translate to glTF cleanly, no baking needed), and renders a preview each.
# Origin convention: feet/base at z=0, centered on x/y — matches the
# LevelBuilder placement contract in the game.
import bpy
import os
import sys
import math
import random

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT_DIR = argv[0] if argv else r"D:\Godot\WarLoop\assets\props"
PREVIEW_DIR = r"D:\Godot\WarLoop\dev\prop_previews"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

rng = random.Random(19440606)  # D-Day seed: deterministic prop variants


def log(*a):
    print("[props]", *a)


# --- Material helper ---------------------------------------------------------

def mat(name, color, rough=0.9, metallic=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    return m


MAT_WOOD = mat("wood", (0.32, 0.22, 0.13))
MAT_WOOD_DARK = mat("wood_dark", (0.18, 0.12, 0.07))
MAT_OLIVE = mat("olive", (0.23, 0.26, 0.15))
MAT_RUST = mat("rust", (0.42, 0.2, 0.12), 0.8)
MAT_CANVAS = mat("canvas", (0.55, 0.5, 0.38))
MAT_STONE = mat("stone", (0.35, 0.35, 0.33))
MAT_BARK = mat("bark", (0.25, 0.17, 0.1))
MAT_LEAF = mat("leaf", (0.13, 0.24, 0.11))
MAT_LEAF2 = mat("leaf2", (0.16, 0.29, 0.12))
METAL = mat("metal", (0.3, 0.3, 0.28), 0.6, 0.6)


def box(name, size, location, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    o.data.materials.append(material)
    return o


def cyl(name, r, depth, location, material, verts=12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth,
                                        vertices=verts, location=location,
                                        rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


def cone(name, r, depth, location, material, verts=10):
    bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=0.01, depth=depth,
                                    vertices=verts, location=location)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


def sphere(name, r, location, material, subdivisions=2):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=r, subdivisions=subdivisions,
                                          location=location)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


def jitter(obj, amount):
    for v in obj.data.vertices:
        v.co.x += rng.uniform(-amount, amount)
        v.co.y += rng.uniform(-amount, amount)
        v.co.z += rng.uniform(-amount, amount) * 0.4


# --- Prop builders (each returns a list of top-level objects) ----------------

def prop_pine_tree():
    objs = [
        cyl("trunk", 0.18, 3.6, (0, 0, 1.8), MAT_BARK, 8),
        cone("c1", 1.5, 1.8, (0, 0, 3.4), MAT_LEAF, 8),
        cone("c2", 1.15, 1.6, (0, 0, 4.4), MAT_LEAF2, 8),
        cone("c3", 0.8, 1.4, (0, 0, 5.3), MAT_LEAF, 8),
    ]
    for o in objs:
        o.rotation_euler.z = rng.uniform(0, 3.1)
    return objs


def prop_oak_tree():
    objs = [
        cyl("trunk", 0.24, 2.8, (0, 0, 1.4), MAT_BARK, 8),
        sphere("f1", 1.7, (0, 0, 3.6), MAT_LEAF, 2),
        sphere("f2", 1.2, (0.9, 0.4, 3.0), MAT_LEAF2, 2),
        sphere("f3", 1.1, (-0.8, -0.5, 3.1), MAT_LEAF2, 2),
    ]
    for o in objs[1:]:
        jitter(o, 0.25)
    return objs


def prop_rock():
    o = sphere("rock", 1.0, (0, 0, 0.55), MAT_STONE, 2)
    jitter(o, 0.3)
    o.scale = (1.3, 1.0, 0.8)
    return [o]


def prop_crate_ammo():
    body = box("body", (1.0, 0.6, 0.5), (0, 0, 0.25), MAT_OLIVE)
    lid = box("lid", (1.04, 0.64, 0.06), (0, 0, 0.53), MAT_WOOD_DARK)
    slats = [box("slat%d" % i, (0.08, 0.66, 0.56), (x, 0, 0.25), MAT_WOOD_DARK)
             for i, x in enumerate((-0.46, 0.46))]
    return [body, lid] + slats


def prop_crate_wood():
    objs = [box("body", (0.9, 0.6, 0.55), (0, 0, 0.28), MAT_WOOD)]
    for i, z in enumerate((0.12, 0.28, 0.44)):
        objs.append(box("plank%d" % i, (0.94, 0.64, 0.1), (0, 0, z), MAT_WOOD_DARK))
    return objs


def prop_barrel():
    body = cyl("body", 0.42, 1.1, (0, 0, 0.55), MAT_RUST, 14)
    rings = [cyl("ring%d" % i, 0.44, 0.07, (0, 0, z), METAL, 14)
             for i, z in enumerate((0.25, 0.85))]
    return [body] + rings


def prop_sandbags():
    objs = []
    rows = [(3, 0.0, 0.16), (2, 0.0, 0.42), (1, 0.0, 0.66)]
    for i, (count, y, z) in enumerate(rows):
        for j in range(count):
            x = (j - (count - 1) / 2.0) * 0.72
            o = sphere("bag_%d_%d" % (i, j), 0.36, (x, y + rng.uniform(-0.04, 0.04), z), MAT_CANVAS, 2)
            o.scale = (1.0, 0.62, 0.5)
            o.rotation_euler.z = rng.uniform(-0.2, 0.2)
            objs.append(o)
    return objs


def prop_fence():
    posts = [box("post%d" % i, (0.14, 0.14, 1.3), (x, 0, 0.65), MAT_WOOD_DARK)
             for i, x in enumerate((-0.95, 0.95))]
    rails = [box("rail%d" % i, (2.1, 0.07, 0.14), (0, 0, z), MAT_WOOD)
             for i, z in enumerate((0.5, 1.0))]
    return posts + rails


def prop_campfire():
    logs = [cyl("log%d" % i, 0.11, 1.3, (0, 0, 0.12), MAT_WOOD_DARK, 7,
                rot=(0, math.radians(90), math.radians(a)))
            for i, a in enumerate((0, 60, 120))]
    stones = [sphere("stone%d" % i, 0.18,
                     (math.cos(a) * 0.85, math.sin(a) * 0.85, 0.12), MAT_STONE, 1)
              for i, a in enumerate([i * math.tau / 7 for i in range(7)])]
    for s in stones:
        s.scale = (1.0, 0.8, 0.7)
    return logs + stones


def prop_tent():
    a = box("side_a", (2.4, 0.06, 1.5), (0, -0.8, 0.72), MAT_CANVAS,
            rot=(math.radians(30), 0, 0))
    b = box("side_b", (2.4, 0.06, 1.5), (0, 0.8, 0.72), MAT_CANVAS,
            rot=(math.radians(-30), 0, 0))
    pole = cyl("pole", 0.04, 1.7, (0, 0, 0.85), MAT_WOOD_DARK, 6)
    return [a, b, pole]


def prop_ruined_truck():
    bed = box("bed", (2.6, 2.0, 0.7), (0.6, 0, 0.75), MAT_OLIVE,
              rot=(0, 0, math.radians(6)))
    cab = box("cab", (1.3, 1.9, 1.0), (-1.1, 0.1, 0.9), MAT_OLIVE,
              rot=(0, 0, math.radians(-4)))
    wheels = [cyl("wheel%d" % i, 0.38, 0.24,
                  ((-1.4, -0.75, 0.38), (-1.4, 0.75, 0.38),
                   (1.2, -0.8, 0.38), (1.2, 0.8, 0.38))[i],
                  MAT_WOOD_DARK, 10, rot=(math.radians(90), 0, 0))
              for i in range(4)]
    return [bed, cab] + wheels


def prop_watchtower():
    legs = [box("leg%d" % i, (0.16, 0.16, 3.2),
                (x, y, 1.6), MAT_WOOD_DARK)
            for i, (x, y) in enumerate(((-0.7, -0.7), (0.7, -0.7),
                                        (-0.7, 0.7), (0.7, 0.7)))]
    deck = box("deck", (1.9, 1.9, 0.12), (0, 0, 3.26), MAT_WOOD)
    walls = [box("wall%d" % i, (1.9, 0.08, 0.9), p, MAT_WOOD)
             for i, p in enumerate(((0, 0.91, 3.77), (0, -0.91, 3.77),
                                    (0.91, 0, 3.77), (-0.91, 0, 3.77)))]
    roof = box("roof", (2.2, 2.2, 0.1), (0, 0, 4.5), MAT_WOOD_DARK)
    ladder = [box("rung%d" % i, (0.5, 0.05, 0.06), (0.97, 0, z), MAT_WOOD_DARK)
              for i, z in enumerate([0.5 + i * 0.45 for i in range(6)])]
    return legs + [deck] + walls + [roof] + ladder


PROPS = {
    "pine_tree": prop_pine_tree,
    "oak_tree": prop_oak_tree,
    "rock": prop_rock,
    "crate_ammo": prop_crate_ammo,
    "crate_wood": prop_crate_wood,
    "barrel": prop_barrel,
    "sandbags": prop_sandbags,
    "fence": prop_fence,
    "campfire": prop_campfire,
    "tent": prop_tent,
    "ruined_truck": prop_ruined_truck,
    "watchtower": prop_watchtower,
}


# --- Export + preview ---------------------------------------------------------

scene = bpy.context.scene


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def setup_render():
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 16
    scene.render.resolution_x = 384
    scene.render.resolution_y = 384
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    if scene.world.use_nodes:
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.45, 0.45, 0.45, 1.0)
    for vl in scene.view_layers:
        vl.use = True
    scene.render.use_sequencer = False
    scene.render.use_compositing = False


def preview(objs, name):
    # Auto-frame: measure the prop's bounding box and pull the camera back
    # enough to see the whole thing (trees are 6 m, crates are 1 m).
    import mathutils
    mins = mathutils.Vector((1e9, 1e9, 1e9))
    maxs = mathutils.Vector((-1e9, -1e9, -1e9))
    for o in objs:
        for corner in o.bound_box:
            world = o.matrix_world @ mathutils.Vector(corner)
            mins = mathutils.Vector(map(min, mins, world))
            maxs = mathutils.Vector(map(max, maxs, world))
    center = (mins + maxs) / 2.0
    radius = max(0.6, (maxs - mins).length / 2.0)

    cam_data = bpy.data.cameras.new("PCam")
    cam = bpy.data.objects.new("PCam", cam_data)
    scene.collection.objects.link(cam)
    cam_data.lens = 40
    sun_data = bpy.data.lights.new("PSun", 'SUN')
    sun_data.energy = 4.0
    sun = bpy.data.objects.new("PSun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    dist = radius * 2.4
    cam.location = center + mathutils.Vector((-dist, -dist * 0.8, radius * 0.9))
    direction = center - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.filepath = os.path.join(PREVIEW_DIR, name + ".png")
    bpy.ops.render.render(write_still=True)


setup_render()
for name, builder in PROPS.items():
    clear_scene()
    objs = builder()
    # Parent under one empty at origin so the GLB has a clean single root.
    root = bpy.data.objects.new(name, None)
    scene.collection.objects.link(root)
    for o in objs:
        o.parent = root

    path = os.path.join(OUT_DIR, name + ".glb")
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path,
        use_selection=True,
        export_format='GLB',
        export_yup=True,
        export_animations=False,
        export_image_format='JPEG',
        export_image_quality=80,
    )
    log("exported %s (%.2f MB)" % (path, os.path.getsize(path) / (1024 * 1024)))
    for o in objs:
        o.hide_render = False
    preview(objs, name)

log("ALL PROPS DONE — %d assets" % len(PROPS))
