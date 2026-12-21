# BG3 model pack inventory scan (headless Blender).
# Usage: blender --background --factory-startup "<file>.blend" --python scan_bg3.py
# Dumps every object, armature custom properties (the character sliders),
# mesh shapekey counts, material slots and the full material library to JSON.
import bpy
import json

OUT = r"D:\Godot\WarLoop\dev\bg3_scan.json"

result = {}

objects = []
for o in bpy.data.objects:
    entry = {"name": o.name, "type": o.type}
    if o.type == 'ARMATURE':
        props = {}
        for k in o.keys():
            if k.startswith("_"):
                continue
            try:
                v = o[k]
                if hasattr(v, "to_list"):
                    props[k] = v.to_list()
                elif isinstance(v, (str, int, float, bool)):
                    props[k] = v
                else:
                    props[k] = str(type(v))
            except Exception:
                props[k] = "<unreadable>"
        entry["custom_properties"] = props
    if o.type == 'MESH':
        sk = o.data.shape_keys
        entry["shapekeys"] = len(sk.key_blocks) if sk else 0
        entry["material_slots"] = [m.name if m else "<empty>" for m in o.data.materials]
        entry["vertex_count"] = len(o.data.vertices)
        entry["poly_count"] = len(o.data.polygons)
    objects.append(entry)
result["object_count"] = len(objects)
result["objects"] = objects

mats = []
for m in bpy.data.materials:
    mats.append(m.name)
result["material_count"] = len(mats)
result["materials"] = sorted(mats)

result["collections"] = [c.name for c in bpy.data.collections]
result["scenes"] = [s.name for s in bpy.data.scenes]
result["images"] = len(bpy.data.images)

with open(OUT, "w", encoding="utf-8") as f:
    json.dump(result, f, indent=1, default=str)

print("SCAN DONE: %d objects, %d materials" % (len(objects), len(mats)))
