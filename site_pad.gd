extends RefCounted
## Levels the ground under the crew's tent and balloon, feathered into the hillside. Terrain
## regions stream in and out and reload from disk, so main.gd calls apply() whenever one loads.
## Road ground is never touched, so the road beside the site stays as the game made it.
##
## The pads sit where site.gd puts the camp. Each pad's floor is the median of the ground it
## covers, measured from the game's terrain the first time that ground is in memory: terrain mods
## such as the bundled Ponyville Overhaul move the ground by metres, and a fixed height would dig
## a pit or raise a mound.

const SITE := preload("res://mods/mare_fair/site.gd")
const FEATHER := 4.0
const ROAD_TEXTURE := 1

## Measured floor heights, by pad index. Kept for the whole session, so a pad that has already
## been levelled is never re-measured from its own flattened ground.
static var _floors: Dictionary = {}
static var _pads: Array[Array] = []


static func pads() -> Array[Array]:
	if _pads.is_empty(): _pads = SITE.pads()
	return _pads


## The floor height of pad `index` (0 the tent, 1 the balloon), or NAN until it has been measured.
static func floor_height(index: int) -> float:
	return float(_floors.get(index, NAN))


## The median ground height over a pad's flat floor, from the terrain as loaded.
static func _measure(data: Object, pad: Array) -> float:
	var cx := float(pad[0])
	var cz := float(pad[1])
	var reach := ceilf(Vector2(float(pad[2]), float(pad[3])).length())
	var heights: Array[float] = []
	var x := cx - reach
	while x <= cx + reach:
		var z := cz - reach
		while z <= cz + reach:
			if _outside(pad, x, z) <= 0.0:
				var ground := float(data.call("get_height", Vector3(x, 0, z)))
				if is_finite(ground): heights.append(ground)
			z += 1.0
		x += 1.0
	if heights.is_empty(): return NAN
	heights.sort()
	return snappedf(heights[heights.size() / 2], 0.01)


## How far a point lies outside a pad's flat floor; 0 inside it.
static func _outside(pad: Array, x: float, z: float) -> float:
	var local := Vector2(x - float(pad[0]), z - float(pad[1])).rotated(float(pad[4]))
	return Vector2(maxf(absf(local.x) - float(pad[2]), 0.0), maxf(absf(local.y) - float(pad[3]), 0.0)).length()


## True when the point is on some pad's flat floor.
static func _on_floor(x: float, z: float) -> bool:
	for pad: Array in pads():
		if _outside(pad, x, z) <= 0.0: return true
	return false


static func _texture_at(data: Object, point: Vector3) -> int:
	var bits := int(data.call("get_control", point))
	if bits == 0xffffffff: return -1
	var blend := float((bits >> 14) & 255) / 255.0
	return (bits >> 22) & 31 if blend > 0.5 else (bits >> 27) & 31


## True once every pad's ground was in memory and has been levelled.
static func apply(terrain: Object) -> bool:
	if terrain == null or terrain.get("data") == null: return false
	var data: Object = terrain.get("data")
	var changed := false
	var complete := true
	var all := pads()
	for index in all.size():
		var pad: Array = all[index]
		var cx := float(pad[0])
		var cz := float(pad[1])
		if not data.call("has_regionp", Vector3(cx, 0, cz)):
			complete = false
			continue
		if not _floors.has(index):
			var measured := _measure(data, pad)
			if not is_finite(measured):
				complete = false
				continue
			_floors[index] = measured
		var target := floor_height(index)
		var reach := ceilf(Vector2(float(pad[2]), float(pad[3])).length() + FEATHER)
		var x := cx - reach
		while x <= cx + reach:
			var z := cz - reach
			while z <= cz + reach:
				var point := Vector3(x, 0, z)
				var out := _outside(pad, x, z)
				# A pad's feathered edge never touches another pad's flat floor.
				if out < FEATHER and (out <= 0.0 or not _on_floor(x, z)) and _texture_at(data, point) != ROAD_TEXTURE:
					var ground := float(data.call("get_height", point))
					if is_finite(ground):
						var blend: float = smoothstep(0.0, 1.0, out / FEATHER)
						var level := lerpf(target, ground, blend)
						if absf(level - ground) > 0.01:
							data.call("set_height", point, level)
							changed = true
				z += 1.0
			x += 1.0
	if changed:
		data.call("update_maps", 0, true, false)
		var collision: Variant = terrain.get("collision")
		if collision is Object and (collision as Object).has_method("build"): (collision as Object).call("build")
	return complete
