extends Node
## Optional unfplap integration, through unfplap's public cross-mod API (its api.gd facade, found
## by the pinned group "unfplap_api_v1"). Without unfplap installed this node only waits and does
## nothing. Registration is metadata only: it names the mascots in unfplap's settings and gives
## each a starting profile the player can still edit there. It spawns nopony and grants nothing.
##
## Soirée is never available. She is registered with a provider-only `eligible: false` assertion,
## which unfplap never lets a player value override, and with both participation flags off.

const GROUP := "group:unfplap_api_v1"
const SOURCE := "mare_fair"
const BLOCKED := "soiree"
const MARES := {
	"fair_flyer": {
		"name": "Fair Flyer",
		"preferences": {
			"intensity": "firm",
			"pattern": "steady",
			"touch": ["caress", "kiss"],
			"talk": ["playful", "praise"],
			"warmth": "normal",
			"tolerance": "forgiving",
			"notes": "Sunny and eager to please, a little wilder than she looks.",
		},
	},
	"matinee": {
		"name": "Matinée",
		"preferences": {
			"intensity": "firm",
			"pattern": "teasing",
			"touch": ["kiss", "caress"],
			"talk": ["praise", "playful"],
			"warmth": "normal",
			"tolerance": "normal",
			"notes": "Theatrical and flirty; she wants to be the star of the show.",
		},
	},
	"morning_mimosa": {
		"name": "Morning Mimosa",
		"preferences": {
			"intensity": "rough",
			"pattern": "quick",
			"touch": ["smack", "caress"],
			"talk": ["dirty", "playful"],
			"warmth": "quick",
			"tolerance": "normal",
			"notes": "The glasses come off and the shitposting stops.",
		},
	},
	"fun_raiser": {
		"name": "Fun Raiser",
		"preferences": {
			"intensity": "soft",
			"pattern": "steady",
			"touch": ["caress", "kiss"],
			"talk": ["reassurance", "praise"],
			"warmth": "slow",
			"tolerance": "forgiving",
			"notes": "Warm and unhurried; still a little baffled by it all, and charmed.",
		},
	},
}


func _ready() -> void:
	Mods.on_node(GROUP, _on_unfplap)


## Runs once per facade: when unfplap is already up, when it appears later, and again each time it
## is switched back on (its switch-off drops every layer).
func _on_unfplap(api: Node) -> void:
	if not api.has_method("supports") or not api.call("supports", "registry.mare"): return
	var profiled: bool = api.call("supports", "profile.mare")
	for id: String in MARES:
		var entry: Dictionary = MARES[id]
		_register(api, {"id": id, "source": SOURCE, "name": entry.name, "preferences": entry.preferences})
	if not profiled:
		push_warning("Mare Fair: this unfplap cannot take a profile veto, so Soirée cannot be kept out of it.")
		return
	_register(api, {
		"id": BLOCKED,
		"source": SOURCE,
		"name": "Soirée",
		"eligible": false,
		"profile": {"participation": {"acts": false, "anatomy": false}},
	})


func _register(api: Node, descriptor: Dictionary) -> void:
	var result: Variant = api.call("register_mare", self, descriptor)
	if not result is Dictionary: return
	if not bool((result as Dictionary).get("ok", false)):
		push_warning("Mare Fair: unfplap refused %s: %s" % [descriptor.id, (result as Dictionary).get("errors", [])])
	elif not ((result as Dictionary).get("warnings", []) as Array).is_empty():
		push_warning("Mare Fair: unfplap warned on %s: %s" % [descriptor.id, result.warnings])
