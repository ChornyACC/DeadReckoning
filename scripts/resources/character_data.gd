class_name CharacterData
extends Resource
## ============================================================================
## CHARACTER DATA — static per-character definition (Resource).
## ----------------------------------------------------------------------------
## Static facts only: identity, personality hint, visual color, and the
## relationship baseline + intimacy gate configuration. RUNTIME state (trust
## right now, this-loop flags) lives in RelationshipManager.RelationshipState.
##
## One resource per character, stored in resources/characters/*.tres.
## Works for ANY future partner: squad, civilians (Marta), prisoners, etc.
## ============================================================================

@export var id: String = ""                       # stable key used everywhere
@export var visual_asset_id: String = ""          # optional GLB id when visual and narrative ids differ
@export var display_name: String = ""
@export var role: String = ""                     # "Squad Leader", "Medic"...
@export var personality_hint: String = ""         # for writers, not for logic
@export var base_color: Color = Color(0.7, 0.7, 0.7)  # greybox body tint
@export var is_squad: bool = true                 # civilians/partsners: false

## --- Relationship baseline (what a fresh loop starts from) ------------------
@export var baseline_trust: float = 35.0
@export var baseline_fear: float = 10.0
@export var baseline_attraction: float = 5.0

## --- Intimacy gate ----------------------------------------------------------
## Hard numbers the player can influence in THIS loop. Intimacy is meant to be
## EARNED through shared danger and quiet moments, never purchasable.
@export var trust_for_intimacy: float = 65.0

## Flags that must ALL be set this loop before the window can open.
## Examples: "shared_fire" (sat together at the campfire),
##           "fought_beside" (fired at enemies while you were close),
##           "bandaged_by_player" (you personally patched them up).
@export var required_flags: PackedStringArray = PackedStringArray()

## TODO(writing): per-character intimacy personality data — pace, tone,
## what they need emotionally before they allow closeness. Add here when the
## scenes themselves are written.
