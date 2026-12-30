class_name V2Fittings
extends RefCounted
## What the finished rooms of the Jerry-Rig v2 have more than one of, put together from the
## worn kit: maintenance terminals and walls of breakers. They're only looks until stage 5
## (docs/PLAN.md), and they look it: a shutter over the terminal's keys and a locked grille
## over the breakers. Nothing in here collides or can be used.

## What a terminal has to fit in: the layout's block (GrayBlock), its back to the wall.
const TERMINAL := Vector3(0.6, 1.5, 0.3)
const SCREEN := Vector2(0.44, 0.34)
## How high the bars on its screen are, of BARS_HIGH.
const BARS: Array[int] = [3, 5, 6, 5, 8, 9, 6, 5, 7, 6, 4, 2]
const BARS_HIGH := 10
const BREAKER := Vector2(0.12, 0.2)
const GRILLE_REACH := 0.1


## `place` is on the floor at the middle of its back, with Z into the room.
static func terminal(kit: WornKit, place: Transform3D, tint := "screen") -> void:
	var deep := TERMINAL.z
	var worn_by := kit.wear
	kit.wear = 1.0
	# The pedestal, with cut corners in front.
	kit.prism("gun", [Vector2(-0.29, 0.0), Vector2(-0.29, -0.19), Vector2(-0.22, -0.26), Vector2(0.22, -0.26), Vector2(0.29, -0.19), Vector2(0.29, 0.0)],
		0.86, place * ShipKit.at(0, 0.43, 0, Vector3(-PI / 2.0, 0, 0)))
	kit.plate("ash", Vector2(0.4, 0.5), place * ShipKit.at(0, 0.45, 0.26), 0.012)
	kit.bolts(place * ShipKit.at(0, 0.45, 0.272), Vector2(0.4, 0.5), 0.04, 0.01)
	kit.hazard(Vector2(0.4, 0.05), place * ShipKit.at(0, 0.06, 0.26))
	# Its desk, and the shutter that's down over the keys.
	kit.block("oxide", Vector3(0.6, 0.07, 0.29), place * ShipKit.at(0, 0.87, deep / 2.0 - 0.003))
	var shutter := place * ShipKit.at(0, 0.945, 0.185, Vector3(-0.95, 0, 0))
	for i in 5:
		kit.block("alloy", Vector3(0.492, 0.034, 0.014), shutter * ShipKit.at(0, (i - 2) * 0.036, 0.012), 0.5)
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.03, 0.2, 0.03), shutter * ShipKit.at(side * 0.262, 0, 0.008))
	kit.sticker(Vector2(0.2, 0.06), shutter * ShipKit.at(0.08, -0.018, 0.02), "paper", "KEYS LOCKED")
	# The monitor.
	var case := place * ShipKit.at(0, 1.25, 0.135, Vector3(-0.13, 0, 0))
	var outer := SCREEN + Vector2(0.11, 0.12)
	kit.wear = 0.7
	kit.block("cream", Vector3(outer.x, outer.y, 0.15), case * ShipKit.at(0, 0, -0.005))
	kit.block("shell", Vector3(outer.x * 0.8, outer.y * 0.8, 0.06), case * ShipKit.at(0, 0, -0.09))
	for way: float in [-1.0, 1.0]:
		kit.block("cream", Vector3(0.055, outer.y, 0.045), case * ShipKit.at(way * (SCREEN.x + 0.055) / 2.0, 0, 0.0925))
		kit.block("cream", Vector3(SCREEN.x, 0.06, 0.045), case * ShipKit.at(0, way * (SCREEN.y + 0.06) / 2.0, 0.0925))
	_bars(kit, case * ShipKit.at(0, 0, 0.075), tint)
	# Lamps, not buttons: flush, and behind a lip.
	for i in 3:
		kit.lamp([tint, "working", "failed"][i], Vector3(0.022, 0.012, 0.007), case * ShipKit.at(0.1 + i * 0.04, -(SCREEN.y + 0.06) / 2.0, 0.1155), [0.12, 0.12, 0.05][i])
	kit.wear = worn_by


## One side of a block as a wall, `inset` behind its face, to put fronts on: at `turn` 0 the one
## its Z points out of, and then on round it, counterclockwise from above.
static func side_of(block: GrayBlock, turn: float, inset := 0.0) -> ShipKit.Wall:
	var across := absf(sin(turn)) > 0.5
	var out := ShipKit.Wall.new()
	out.length = block.size.z if across else block.size.x
	out.height = block.size.y
	var basis := block.transform.basis * Basis(Vector3.UP, turn)
	out.frame = Transform3D(basis, block.position + basis * Vector3(-out.length / 2.0, -out.height / 2.0, (block.size.x if across else block.size.z) / 2.0 - inset))
	return out


## Boxes, tins and coils in the compartments of a shelf, all behind its front `on`, which is
## `deep` in front of the shelf's back.
static func bins(kit: WornKit, on: ShipKit.Wall, area: Rect2, deep: float, columns: int, rows: int, first := 0) -> void:
	const TINTS: Array[String] = ["petrol", "bone", "olive", "ash", "oxide", "cream", "navy", "putty", "sand"]
	kit.plate("soot", area.size - Vector2.ONE * 0.02, on.at(area.get_center().x, area.get_center().y, 0.008 - deep), 0.004, 0.8)
	var cell := area.size / Vector2(columns, rows)
	for j in rows + 1:
		var outer_shelf := j == 0 or j == rows
		var shelf_w := area.size.x if outer_shelf else area.size.x - 0.06
		var shelf_d := deep - (0.012 if outer_shelf else 0.016)
		var shelf_z := (0.006 if outer_shelf else 0.004) - deep / 2.0
		kit.block("alloy", Vector3(shelf_w, 0.03, shelf_d), on.at(area.get_center().x, area.position.y + clampf(j * cell.y, 0.015, area.size.y - 0.015), shelf_z))
	for i in columns + 1:
		kit.block("gun", Vector3(0.03, area.size.y - 0.06, deep - 0.012), on.at(area.position.x + clampf(i * cell.x, 0.015, area.size.x - 0.015), area.get_center().y, 0.006 - deep / 2.0))
	for j in rows:
		for i in columns:
			var number := first + i * 2 + j * 5
			var foot := on.at(area.position.x + (i + 0.5) * cell.x, area.position.y + j * cell.y + 0.03, -deep / 2.0)
			var free := Vector2(cell.x - 0.07, cell.y - 0.09)
			var tint := TINTS[number % TINTS.size()]
			match number % 4:
				0, 1:  # A box with a handle and a label.
					var box := Vector3(free.x * 0.92, free.y * (0.8 if number % 2 else 0.95), deep * 0.72)
					kit.block(tint, box, foot * ShipKit.at(0, box.y / 2.0, 0))
					kit.block("iron", Vector3(minf(0.14, box.x * 0.5), 0.018, 0.014), foot * ShipKit.at(0, box.y * 0.7, box.z / 2.0 + 0.007), 0.42, 0.45)
					kit.sticker(Vector2(minf(0.16, box.x * 0.6), 0.05), foot * ShipKit.at(0, box.y * 0.35, box.z / 2.0), "paper", ["GASKETS", "FUSES", "FILTERS", "CLAMPS"][number / 2 % 4])
				2:  # Tins.
					var radius := minf(free.x / 4.3, deep * 0.3)
					for k in 2:
						var high := free.y * (0.75 - 0.2 * k)
						kit.turned(tint if k == 0 else TINTS[(number + 3) % TINTS.size()], [Vector2(radius, 0), Vector2(radius, high), Vector2(radius * 0.9, high), Vector2(0, high)],
							foot * ShipKit.at((k - 0.5) * 2.1 * radius, 0, 0.02, Vector3(-PI / 2.0, 0, 0)), 0.55, 0.0, 14)
				3:  # Coils of hose on top of each other.
					var radius := minf(free.x, deep * 0.8) / 2.0 - 0.03
					for k in 3:
						var ring := PackedVector3Array()
						for n in 17:
							ring.append(Vector3(cos(n * TAU / 16.0) * radius, 0.026 + k * 0.05, sin(n * TAU / 16.0) * radius))
						kit.tube(["rubber", "wire_red", "rubber"][k], 0.025, ring, foot, false, 0.6, 0.0, 6)


## Dark glass that glows a little, with a row of bars.
static func _bars(kit: WornKit, place: Transform3D, tint: String) -> void:
	kit.lamp(tint, Vector3(SCREEN.x, SCREEN.y, 0.002), place, 0.02)
	var step := Vector2(SCREEN.x * 0.86 / BARS.size(), SCREEN.y * 0.8 / BARS_HIGH)
	for i in BARS.size():
		for j in BARS[i]:
			kit.lamp(tint, Vector3(step.x * 0.78, step.y * 0.58, 0.002),
				place * ShipKit.at((i - (BARS.size() - 1) / 2.0) * step.x, (j + 0.5) * step.y - SCREEN.y * 0.42, 0.004), 0.17)


## A wall of breakers behind a locked grille, `size` wide and high round `place`, facing its Z.
## It reaches GRILLE_REACH off the wall. `tripped` is about how many of 100 are off.
static func breakers(kit: WornKit, place: Transform3D, size: Vector2, tripped := 5, seed := 1) -> void:
	const RIM := 0.07
	const BACK := 0.012
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var inner := size - Vector2.ONE * 2.0 * RIM
	kit.plate("soot", inner, place, BACK, 0.8)
	var count := Vector2i(floori((inner.x - 0.02) / BREAKER.x), floori((inner.y - 0.02) / BREAKER.y))
	for i in count.x:
		for j in count.y:
			var at := place * ShipKit.at((i - (count.x - 1) / 2.0) * BREAKER.x, (j - (count.y - 1) / 2.0) * BREAKER.y, BACK)
			var on := random.randi() % 100 >= tripped
			kit.plate("ash", Vector2(0.08, 0.13), at, 0.03)
			kit.plate("rubber" if on else "warning", Vector2(0.034, 0.03), at * ShipKit.at(0, 0.03 if on else -0.03, 0.03), 0.022)
			kit.lamp("working" if on else "failed", Vector3(0.034, 0.022, 0.01), at * ShipKit.at(0, 0.083, 0.008), 0.14)
	# The frame and the bars, which run between the breakers and leave them in sight.
	for way: float in [-1.0, 1.0]:
		kit.plate("ash", Vector2(size.x, RIM), place * ShipKit.at(0, way * (size.y - RIM) / 2.0, 0), GRILLE_REACH - 0.015)
		kit.plate("ash", Vector2(RIM, inner.y), place * ShipKit.at(way * (size.x - RIM) / 2.0, 0, 0), GRILLE_REACH - 0.015)
	for i in count.x + 1:
		kit.tube("iron", 0.005, [Vector3((i - count.x / 2.0) * BREAKER.x, -inner.y / 2.0, 0.078), Vector3((i - count.x / 2.0) * BREAKER.x, inner.y / 2.0, 0.078)],
			place, false, 0.42, 0.45, 5)
	for j in range(0, count.y + 1, 2):
		kit.block("iron", Vector3(inner.x, 0.014, 0.006), place * ShipKit.at(0, (j - count.y / 2.0) * BREAKER.y, 0.07), 0.42, 0.45)
	# Shut, with a padlock on it.
	var lock := place * ShipKit.at(size.x / 2.0 - RIM * 0.5, 0, GRILLE_REACH - 0.015)
	kit.plate("iron", Vector2(0.05, 0.09), lock * ShipKit.at(0, 0.04, 0), 0.006, 0.42, 0.45)
	kit.plate("brass", Vector2(0.042, 0.04), lock * ShipKit.at(0, -0.03, 0), 0.014, 0.4, 0.45)
	kit.sticker(Vector2(0.2, 0.05), place * ShipKit.at(size.x * 0.22, (size.y - RIM) / 2.0, GRILLE_REACH - 0.014), "paper", "LOCKED")
	kit.hazard(Vector2(size.x - 0.2, 0.05), place * ShipKit.at(0, (RIM - size.y) / 2.0, GRILLE_REACH - 0.015))
