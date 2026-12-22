class_name DialogueCatalog
extends RefCounted
## PLACEHOLDER dialogue data. Lines are not approved canon.
## Each speaker has an ordered rule list; the first rule whose conditions all hold is played.
## Rule keys (all optional except "line"):
##   knows / unknown: knowledge IDs required known / not yet known (persistent profile)
##   known_before_loop: knowledge IDs that must have been learned in an earlier loop
##   flag / no_flag:  loop flags required set / not set (current loop only)
##   learns:          knowledge IDs taught when the rule plays
##   sets:            loop flags set when the rule plays
## Put a rule with no conditions last as the fallback.

const SPEAKERS := {
	"lena": [
		{
			"unknown": ["lena_hoffmann"],
			"learns": ["lena_hoffmann"],
			"line": "Lena: \"Hoffmann. Medic. The truck is finished - we need to be off this road before something comes along it. I'll stay with you.\"",
		},
		{
			"knows": ["officer_involvement"],
			"no_flag": ["lena_heard_officer"],
			"sets": ["lena_heard_officer"],
			"line": "Lena: \"Signed orders. One of our own officers, outside the squad. I'll believe it when I see his face - but I'm not going back to him.\"",
		},
		{
			"knows": ["route_schedule"],
			"no_flag": ["lena_heard_schedule"],
			"sets": ["lena_heard_schedule"],
			"line": "Lena: \"A schedule with our convoy on it, circled in advance? Then they did not stumble onto us. Someone told them. Say nothing to the others yet.\"",
		},
		{
			"knows": ["road_patrol_0630"],
			"no_flag": ["lena_listened"],
			"sets": ["lena_listened"],
			"line": "Lena: \"A patrol at half past six? ... How could you know that? Fine. We'll keep to the trees, well clear of the road.\"",
		},
		{
			"flag": ["lena_listened"],
			"line": "Lena: \"Keep away from the road. I'll follow you.\"",
		},
		{
			"line": "Lena: \"Stay close. Keep your head down.\"",
		},
	],
	"checkpoint_soldier": [
		{
			"unknown": ["checkpoint_soldier"],
			"learns": ["checkpoint_soldier"],
			"line": "Soldier: \"Halt. The road is closed - turn around. Do not test me.\"",
		},
		{
			"known_before_loop": ["checkpoint_brother"],
			"no_flag": ["soldier_softened"],
			"sets": ["soldier_softened"],
			"line": "Soldier: \"My brother? At the northern post? ... Who told you that? Fine. Say what you want - but the barrier stays down.\"",
		},
		{
			"flag": ["soldier_softened"],
			"line": "Soldier: \"I am listening. Be quick. I am still not opening the barrier.\"",
		},
		{
			"line": "Soldier: \"Road closed. Go back.\"",
		},
	],
}

static func _matches(rule: Dictionary) -> bool:
	for id in rule.get("knows", []):
		if not MetaProfile.knows(id):
			return false
	for id in rule.get("known_before_loop", []):
		if not MetaProfile.knew_before_loop(id):
			return false
	for id in rule.get("unknown", []):
		if MetaProfile.knows(id):
			return false
	for id in rule.get("flag", []):
		if not GameState.has_flag(id):
			return false
	for id in rule.get("no_flag", []):
		if GameState.has_flag(id):
			return false
	return true

## Returns the line for the speaker and applies the rule's side effects, or "" if nothing matches.
static func speak(speaker: String) -> String:
	for rule: Dictionary in SPEAKERS.get(speaker, []):
		if not _matches(rule):
			continue
		for id in rule.get("learns", []):
			MetaProfile.learn(id)
		for id in rule.get("sets", []):
			GameState.set_flag(id)
		return String(rule["line"])
	return ""
