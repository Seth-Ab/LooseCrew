extends WornRoom
## A gallery of the crew deck, open to the hold on its inner side (docs/PLAN.md, V2, 4C):
## grated floor, the cabins' doors with a small lamp each, frames in line with the hold's and a
## big slope from over the doors to the ceiling, which makes the hold eight-sided up here. The two
## mirror each other, but for what's on the walls, and three pipes along the slope to starboard.

## What the bays and the slopes over them are, by the middle of each along the ship. Each side has
## its own, and its color.
const BAYS := {
	"port": {-6.2: "vent", -4.4: "locker", -3.0: "blank", 2.8: "patched", 4.7: "padded", 7.1: "service", 9.4: "vent"},
	"starboard": {-6.2: "blank", -4.4: "cables", -3.0: "blank", 2.8: "padded", 4.7: "pipes", 7.1: "patched", 9.4: "locker"},
}
const SLOPES: Array[String] = ["plain", "ribbed", "vent", "plain", "ribbed", "plain", "vent", "ribbed"]
const CEILING_TINTS: Array[String] = ["ash", "ash", "putty"]
## Both ends are plain plates, for the names on them.
const NAMED := 1.05
## Lamps in the ceiling, inboard of the rail, and those that burn. Each of these has a light.
const LAMPS: Array[float] = [-2.1, 0.92, 7.05]
const LIT: Array[float] = [-2.1, 7.05]
const LAMP_X := 4.2
## How much of the starboard slope is panels.
const PIPED := 0.62
## The small lamps beside the cabins' doors, in the gaps to the frames.
const DOOR_LAMPS: Array[float] = [-0.65, 0.01]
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
		kit.tidy()
		var on := flat_wall(side, wall, cuts[i], cuts[i + 1], low, top)
		var slope: Dictionary = slopes()[0]
		var cut: float = slope.cut
		var framed: Array[Vector2] = []
		for z in V2Hold.FRAMES:
			framed.append(Vector2(z - BANDS[0].x / 2.0, z + BANDS[0].x / 2.0))
		for free in between(cuts[i], cuts[i + 1], door_spans(side) + framed):
			var middle := (free.x + free.y) / 2.0
			var bay := flat_wall(side, wall, free.x, free.y, low, top - cut)
			if bay.length < 0.65:  # A sliver between a frame and a doorway.
				flat_plates(kit, bay, ["ash"])
			else:
				V2Panels.bay(kit, bay, V2Hold.nearest(BAYS[side], middle), V2Hold.PAINTS[side])
		for span: Vector2 in framed:  # Nothing shows past a frame's edges.
			var behind := Vector2(maxf(span.x, cuts[i]), minf(span.y, cuts[i + 1]))
			if behind.y > behind.x:
				backing(kit, flat_wall(side, wall, behind.x, behind.y, low, top - cut))
		var sheets := between(maxf(cuts[i], slope.from), cuts[i + 1], framed.duplicate())
		for j in sheets.size():
			_slope_bay(kit, slope_face(slope, sheets[j].x, sheets[j].y), SLOPES[(i * 4 + j) % SLOPES.size()], side == "starboard")
		if side == "starboard":
			_pipes(kit, slope_face(slope, maxf(cuts[i], slope.from), cuts[i + 1]))
		if i == 0:  # Its end, by the landing.
			flat_plates(kit, flat_wall(side, wall, fore, slope.from, top - cut, top - V2Panels.DEPTH), ["gun"])
			var end := Transform3D(Basis(Vector3(-out, 0, 0), Vector3.UP, Vector3(0, 0, -out)), Vector3(wall, top - cut, slope.from - 0.015))
			kit.prism("gun", [Vector2(0, 0), Vector2(cut, cut), Vector2(0, cut)], 0.03, end)
		var trays: Array[Vector2] = []
		for z in LAMPS:
			if z > cuts[i] and z < cuts[i + 1]:
				trays.append(Vector2(out * LAMP_X, z))
				lamp_tray(kit, Vector3(out * LAMP_X, top, z), z in LIT)
		V2Panels.ceiling(kit, Rect2(left + (cut if side == "port" else 0.0), cuts[i], wide - cut, on.length), top, trays, CEILING_TINTS)
		if i == 0:
			V2Panels.slope(kit, ceiling_wall(Rect2(left if side == "port" else left + wide - cut, fore, cut, slope.from - fore), top), "blank", "gun")
		var trim_a := maxf(cuts[i], fore + 0.165)
		var trim_b := minf(cuts[i + 1], aft - 0.165)
		if trim_b > trim_a:
			kit.block("gun", Vector3(0.05, 0.06, trim_b - trim_a), ShipKit.at(edge + out * 0.025, top - 0.03, (trim_a + trim_b) / 2.0))
		for z in V2Hold.FRAMES:
			if z >= cuts[i] and z < cuts[i + 1]:
				frame(kit, on, cuts[i + 1] - z if side == "port" else z - cuts[i], wide, cut)
		for z in DOOR_LAMPS:
			if z > cuts[i] and z < cuts[i + 1]:
				kit.bulkhead_lamp(flat_wall(side, wall, z, z, low, top).at(0, DOOR_LAMP_Y, 0.015), "amber", true, 0.04)
		var bars := Vector2(cuts[i] + (NAMED if i == 0 else 0.0), cuts[i + 1] - (NAMED if i == 1 else 0.0))
		grated(kit, Rect2(left, bars.x, wide, bars.y - bars.x), low)
		flat_deck(kit, Rect2(left, fore if i == 0 else aft - NAMED, wide, NAMED), low)
		_end_post(kit, Vector2(edge, fore if i == 0 else aft), Vector2(out, 1.0 if i == 0 else -1.0), true)
		if i == 0:
			slope_seams(kit)
			_dress_doorways(kit, top - low - cut)
		var mesh := kit.build("Dressing%d" % (i + 1))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	_alarm_lenses()


## Starboard, the upper part is left to the pipes.
func _slope_bay(kit: WornKit, on: ShipKit.Wall, design: String, piped: bool) -> void:
	if not piped:
		V2Panels.slope(kit, on, design, "putty")
		return
	backing(kit, on)
	V2Panels.sheets(kit, on, Rect2(0, 0, on.length, on.height * PIPED), "putty", true)


## Three pipes all along the slope.
func _pipes(kit: WornKit, on: ShipKit.Wall) -> void:
	var from := on.height * PIPED
	kit.plate("deck_dark", Vector2(on.length, on.height - from), on.at(on.length / 2.0, (on.height + from) / 2.0), 0.004, 0.8)
	for i in 3:
		var y := lerpf(from, on.height, (i + 0.5) / 3.0)
		kit.duct([on.at(0, y, 0.06).origin, on.at(on.length, y, 0.06).origin], PIPE, PIPE_TINTS[i])
