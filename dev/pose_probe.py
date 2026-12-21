# Quick probe: enumerate the female mesh's shape keys (find body-curve
# sliders) and the rig's non-FACE custom properties (pose/IK switches).
# Runs on the ORIGINAL blend (no modification, no bake).
import bpy

OUT = r"D:\Godot\WarLoop\dev\pose_probe.txt"
lines = []

female = bpy.data.objects.get("BG3 Female")
rig = bpy.data.objects.get("BG3 Female Rig")
if female and female.data.shape_keys:
    lines.append("== SHAPEKEYS (%d) ==" % len(female.data.shape_keys.key_blocks))
    for kb in female.data.shape_keys.key_blocks:
        lines.append("%s  (value %.2f)" % (kb.name, kb.value))

if rig:
    lines.append("\n== RIG PROPS (non-FACE) ==")
    for k in sorted(rig.keys()):
        if k.startswith("FACE_") or k.startswith("_"):
            continue
        v = rig[k]
        try:
            if hasattr(v, "to_list"):
                v = v.to_list()
        except Exception:
            pass
        lines.append("%s = %s" % (k, v))

    lines.append("\n== ARM BONES (upper arm candidates) ==")
    for pb in rig.pose.bones:
        n = pb.name.lower()
        if "upper" in n and "arm" in n or n in ("upperarm.l", "upperarm.r"):
            lines.append(pb.name)

with open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines))
print("PROBE DONE")
