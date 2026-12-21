extends Node
## ============================================================================
## EVENTS — global signal bus (autoload).
## ----------------------------------------------------------------------------
## Every cross-system conversation goes through here. Systems never hold
## hard references to each other where a signal will do; this keeps the loop
## reset trivial (autoloads reset their own state, the scene tree is rebuilt).
##
## Naming convention: past-tense or state-change names, all lowercase.
## ============================================================================


## --- HUD feedback -----------------------------------------------------------
signal toast(text: String)
## Player's rifle connected with an enemy — HUD shows a hitmarker.
signal hit_confirmed()

## --- Player -----------------------------------------------------------------
signal player_died(cause: String)                       # LoopManager + HUD react
signal player_health_changed(health: float, max_health: float)
signal player_ammo_changed(mag: int, reserve: int)
signal player_supplies_changed()                        # medkits / rations changed
signal player_damaged()                                 # HUD damage vignette flash

## --- Interaction ------------------------------------------------------------
## Emitted every physics frame by the player with the current interaction
## prompt ("" when nothing is in range). The HUD just displays it.
signal interaction_prompt_changed(text: String)

## --- Noise / perception -----------------------------------------------------
## Fired whenever ANY rifle goes off (player, squad, enemies). Enemies use the
## position to hear it. This is the backbone of the stealth loop.
signal shot_fired(position: Vector3)

## --- Time -------------------------------------------------------------------
signal hour_changed(hour: float)                        # every frame; sun + clock UI
signal time_block_changed(block: int)                   # DAWN/MORNING/.../NIGHT
signal day_ended()                                      # LoopManager forces a loop

## --- Loop -------------------------------------------------------------------
signal loop_started(loop_count: int)                    # loop_count = completed resets
signal loop_reset_beginning(cause: String)              # HUD fade overlay

## --- Progress ---------------------------------------------------------------
signal objective_completed(id: String)
signal camp_established()
signal crate_looted(total_looted: int)

## --- Squad ------------------------------------------------------------------
signal squad_member_state_changed(id: String, state: int)
signal squad_member_down(id: String)

## --- Dialogue ---------------------------------------------------------------
## data = { "speaker": String, "text": String,
##          "options": [ { "label": String, "action": Callable }, ... ] }
## The HUD shows the panel; picking an option calls its action and closes it.
signal dialogue_requested(data: Dictionary)

## --- Relationship / intimacy ------------------------------------------------
signal relationship_changed(id: String)
signal intimate_scene_started(id: String)
signal intimate_scene_finished(id: String)
