# German Medic — Rig Notes

- Exported skeleton: 134 joints (133 source deform bones plus `prop_satchel`, per the production handoff).
- The working Blender file retains the ARP-style control rig; the GLB exports the deform skeleton.
- Bind/rest pose: T-pose.
- In Blender, the handoff identifies controls including `c_root_master.x`, `c_spine_0x.x`, `c_head.x`, `c_foot_ik.l/r`, `c_hand_ik.l/r`, leg/arm pole targets and `ik_fk_switch`.
- The satchel prop bone is `prop_satchel`.
- The source body had 55 facial shape keys, but they are not exported in the current GLB.
- Deformation was visually checked in crouch, kneel and run poses by the producing agent; this has not been independently repeated in the current environment.

See `MEDIC_ASSET_HANDOFF.md` for detailed source findings, mesh/material budget and known limitations.
