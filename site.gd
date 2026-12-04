extends RefCounted
## Where the crew camp. The bundled Ponyville Overhaul reshapes the town's ground, roads and
## streams, so the camp has one site for the game as shipped without it and one for the
## Overhaul. The choice is made from the mods that are switched on, which only change on a
## restart, so a session always keeps one site.
##
## Each site is the tent's centre and yaw (the door faces the tent's -Z). The balloon stands in
## the same place beside the tent at both: BALLOON_OFFSET in the tent's own frame, turned by
## BALLOON_TURN relative to the tent. Heights are measured from the live terrain (site_pad.gd).

const OVERHAUL := "ponyville_overhaul"
const SITES := {
	## Open meadow west of town, the door facing the north-west road 12 m away.
	"vanilla": {"x": -164.0, "z": -164.0, "yaw": 1.18},
	## Open grass north-east of town, the door facing the dirt road 10 m north (its bridge just
	## west). Checked in the live game with the Overhaul on: ground within 0.2 m over a 36 m square,
	## nothing standing within 18 m, the canals 40 m away.
	"overhaul": {"x": 140.0, "z": -24.0, "yaw": 0.418},
}
const BALLOON_OFFSET := Vector2(-12.54, 1.16)
const BALLOON_TURN := 1.2
const TENT_HALF := Vector2(5.5, 4.5)
const BALLOON_HALF := Vector2(4.5, 4.5)


static func key() -> String:
	var mods: Node = Engine.get_main_loop().root.get_node_or_null("Mods") if Engine.get_main_loop() is SceneTree else null
	if mods != null and mods.has_method("is_active") and bool(mods.call("is_active", OVERHAUL)): return "overhaul"
	return "vanilla"


static func tent() -> Dictionary:
	return SITES[key()]


static func tent_position() -> Vector3:
	var site := tent()
	return Vector3(float(site.x), 0.0, float(site.z))


static func tent_yaw() -> float:
	return float(tent().yaw)


static func balloon_position() -> Vector3:
	var yaw := tent_yaw()
	var offset := Vector3(BALLOON_OFFSET.x, 0.0, BALLOON_OFFSET.y).rotated(Vector3.UP, yaw)
	return tent_position() + offset


static func balloon_yaw() -> float:
	return tent_yaw() + BALLOON_TURN


## The flattened pads: centre x, centre z, half width, half depth, yaw.
static func pads() -> Array[Array]:
	var t := tent_position()
	var b := balloon_position()
	return [
		[t.x, t.z, TENT_HALF.x, TENT_HALF.y, tent_yaw()],
		[b.x, b.z, BALLOON_HALF.x, BALLOON_HALF.y, tent_yaw()],
	]
