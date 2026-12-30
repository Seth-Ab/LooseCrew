extends WornRoom
## A gallery of the crew deck, open to the hold on its inner side (docs/PLAN.md, V2, 4C):
## grated floor, the cabins' doors with a small lamp each, and frames in line with the hold's.
## The two mirror each other, but for the upper outer corner: a slope to port, pipes to starboard.

const MIX := {"bone": 6, "putty": 8, "ash": 3, "olive": 1}
const DARK_MIX := {"putty": 5, "ash": 4, "gun": 3}
## Both ends are plain plates, for the names on them.
const NAMED := 1.05
## Lamps in the ceiling, inboard of the rail, and those that burn. Each of these has a light.
const LAMPS: Array[float] = [-2.1, 2.41, 7.05]
const LIT: Array[float] = [-2.1, 7.05]
const LAMP_X := 4.2
## The small lamps beside the cabins' doors, in the gaps to the frames.
const DOOR_LAMPS: Array[float] = [-1.08, -0.62, 8.5]
const DOOR_LAMP_Y := 1.95


func _dress() -> void:
	var side := "port" if inner().position.x < 0.0 else "starboard"
	var out := -1.0 if side == "port" else 1.0
	var outline := inner().grow(V2Layout.HALF_WALL)
	var fore := outline.position.y
	var aft := outline.end.y
	var low := V2Layout.floor_y(room)
	var top := V2Layout.top_y(room)
	var wall := wall_at(side)
	var edge := outline.end.x if side == "port" else outline.position.x
	var wide := absf(edge - wall)
	var left := minf(edge, wall)
	# In two pieces, so that what's behind the camera isn't drawn. The shell throws the shadows.
	var cuts: Array[float] = [fore, V2Hold.FRAMES[3], aft]
	for i in 2:
		var kit := WornKit.new(room.hash() % 1000 + i)
		kit.handles = false
		var on := flat_wall(side, wall, cuts[i], cuts[i + 1], low, top)
		for free in between(cuts[i], cuts[i + 1], door_spans(side)):
			kit.plates(flat_wall(side, wall, free.x, free.y, low, top - SLOPE), 0.27, MIX)
		var inside := left
		if side == "port":
			kit.plates(slope_wall(on), 0.2, MIX)
			inside += SLOPE
		else:
			pipes(kit, on)
		var trays: Array[Vector2] = []
		for z in LAMPS:
			if z > cuts[i] and z < cuts[i + 1]:
				trays.append(Vector2(out * LAMP_X, z))
				lamp_tray(kit, Vector3(out * LAMP_X, top, z), z in LIT)
		ceiling(kit, Rect2(inside, cuts[i], left + wide - inside, on.length), top, trays, DARK_MIX)
		kit.block("gun", Vector3(0.05, 0.06, on.length), ShipKit.at(edge + out * 0.023, top - 0.03, (cuts[i] + cuts[i + 1]) / 2.0))
		for z in V2Hold.FRAMES:
			if z >= cuts[i] and z < cuts[i + 1]:
				frame(kit, on, cuts[i + 1] - z if side == "port" else z - cuts[i], wide)
		for z in DOOR_LAMPS:
			if z > cuts[i] and z < cuts[i + 1]:
				kit.bulkhead_lamp(flat_wall(side, wall, z, z, low, top).at(0, DOOR_LAMP_Y, 0.015), "amber", true, 0.04)
		var bars := Vector2(cuts[i] + (NAMED if i == 0 else 0.0), cuts[i + 1] - (NAMED if i == 1 else 0.0))
		grated(kit, Rect2(left, bars.x, wide, bars.y - bars.x), low)
		flat_deck(kit, Rect2(left, fore if i == 0 else aft - NAMED, wide, NAMED), low)
		_end_post(kit, Vector2(edge, fore if i == 0 else aft), Vector2(out, 1.0 if i == 0 else -1.0), true)
		if i == 0:
			_dress_doorways(kit, top - low - SLOPE)
		var mesh := kit.build("Dressing%d" % (i + 1))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	_alarm_lenses()
