extends Node3D
## The species' bodies in every pose, in front of a wall of the new ship. Open
## scenes/player/crew_preview.tscn and run it (F6), or:
##     godot --path . scenes/player/crew_preview.tscn
##
## Left and Right go from view to view, Up and Down closer and back, and dragging with the
## right mouse button turns whoever is in view. T puts an air tank on them, J a jetpack, and
## O shows today's body instead.
##
## "cast" and "face" are seen from the same place, and in much the same light, as the
## concept pictures docs/design/jerry-rig-v2/img/cast.jpg and face_moss.jpg.
##
## "limp", "limp-run", "limp-wall", "limp-crate" and "limp-drift" play a blackout over and
## over with SuitLimp: standing, running, into a wall, onto a crate and without gravity, and
## then waking up. The same with "-steps" show five moments of it, and "six-limp" and
## "six-limp-drift" are for timing six of them.
##
## `-- --view=NAME` starts with that view, and `-- --view=moves` goes through the ones that
## move, each played once, in a loop:
##
## "slide", "slide-item", "ring", "climb" (with gravity on) and "climb-drift" play over and
## over: along the rail, a stop partway, on, and back. "slide-steps" and "climb-steps" show
## moments of that side by side. They use CrewHold and a real GripRail, as the game does.
##
## "bump" (a run into each other), "brush" (past each other) and "bump-drift" (without
## gravity) play a bump over and over with CrewBump, and "bump-steps", "brush-steps" and
## "bump-drift-steps" show four moments of each, before the contact and after it.

## Name: [where the camera is, what it looks at, its field of view up and down].
const NEAR := [Vector3(0.0, 1.35, 4.2), Vector3(0, 1.08, 0), 34.0]
const HIGH := [Vector3(0, 2.0, 7.6), Vector3(0, 1.95, 0), 34.0]
const FAR := [Vector3(0, 1.7, 6.4), Vector3(0, 1.6, 0), 34.0]
const PAIRS := [Vector3(0, 1.5, 11.0), Vector3(0, 1.1, 0), 22.0]
const LOW := [Vector3(1.2, 1.7, 4.2), Vector3(0, 0.75, 0), 34.0]
const ROW := [Vector3(0, 2.2, 10.5), Vector3(0, 0.85, 0), 24.0]
const VIEWS := {
	"cast": [Vector3(0, 1.4, 7.6), Vector3(0, 1.12, 0), 23.8],
	"face": [Vector3(0, 1.72, 2.3), Vector3(0, 1.62, 0), 28.8],
	"stand": NEAR, "back": NEAR, "walk": NEAR, "carry": NEAR, "docket": NEAR, "rail": NEAR, "ladder": NEAR, "wall": NEAR,
	"drift": NEAR, "jetpack": NEAR, "control": NEAR, "crewmate": NEAR, "out": NEAR,
	"collapsed": [Vector3(1.6, 1.9, 3.4), Vector3(0, 0.25, 0.2), 34.0],
	"limp": LOW, "limp-run": LOW, "limp-wall": LOW, "limp-crate": LOW, "limp-drift": NEAR,
	"limp-steps": ROW, "limp-run-steps": ROW, "limp-wall-steps": ROW, "limp-crate-steps": ROW, "limp-drift-steps": ROW,
	"six-limp": NEAR, "six-limp-drift": NEAR,
	"hand": [Vector3(-1.25, 2.05, 0.95), Vector3(-0.36, 1.6, 0.4), 26.0],
	"mark": [Vector3(0.3, 1.6, 2.0), Vector3(0, 1.25, 0), 28.0],
	"six": NEAR, "six-today": NEAR,
	"over": [Vector3(0, 1.5, 5.0), Vector3(0, 1.35, 0), 34.0], "beside": NEAR, "below": NEAR, "front": NEAR,
	"slide": FAR, "slide-item": FAR, "ring": [Vector3(0, 2.6, 6.4), Vector3(0, 1.3, 0), 34.0], "climb": HIGH, "climb-drift": HIGH,
	"slide-steps": [Vector3(0, 1.5, 9.6), Vector3(0, 1.25, 0), 24.0], "climb-steps": [Vector3(0, 1.7, 9.6), Vector3(0, 1.6, 0), 24.0],
	"bump": NEAR, "brush": NEAR, "bump-drift": NEAR, "bump-steps": PAIRS, "brush-steps": PAIRS, "bump-drift-steps": PAIRS,
}
## View: [the pose, which way they face, whether the stage has gravity].
const SCENES := {
	"cast": ["stand", 0.17], "face": ["stand", 0.31], "stand": ["stand", 0.5], "back": ["stand", 2.75], "walk": ["stand", 1.1],
	"carry": ["stand", 0.6], "docket": ["stand", 0.6], "rail": ["grip", 2.3], "ladder": ["grip", 2.2], "wall": ["grip", 2.4],
	"drift": ["drift", 0.5], "jetpack": ["fly", 0.7], "control": ["stand", 2.2], "crewmate": ["drift", 1.3], "out": ["out", 0.5],
	"collapsed": ["collapsed", 0.0], "hand": ["grip", 0.2], "mark": ["stand", 2.9], "six": ["stand", 0.0], "six-today": ["stand", 0.0],
	"over": ["grip", 0.5], "beside": ["grip", 0.4], "below": ["grip", 1.1], "front": ["grip", 1.1],
	"slide": ["grip", 0.0], "slide-item": ["grip", 0.0], "ring": ["grip", 0.0], "climb": ["grip", -2.2], "climb-drift": ["grip", -2.2],
	"slide-steps": ["grip", 0.0], "climb-steps": ["grip", -2.2],
	"bump": ["stand", 0.0], "brush": ["stand", 0.0], "bump-drift": ["drift", 0.0],
	"limp": ["collapsed", 0.4], "limp-run": ["collapsed", 0.9], "limp-wall": ["collapsed", 2.7], "limp-crate": ["collapsed", 0.5], "limp-drift": ["out", 0.5],
	"limp-steps": ["collapsed", 0.4], "limp-run-steps": ["collapsed", 0.9], "limp-wall-steps": ["collapsed", 2.7], "limp-crate-steps": ["collapsed", 0.5],
	"limp-drift-steps": ["out", 0.5], "six-limp": ["collapsed", 0.0], "six-limp-drift": ["out", 0.0],
	"bump-steps": ["stand", 0.0], "brush-steps": ["stand", 0.0], "bump-drift-steps": ["drift", 0.0],
}
## What a still grip is on: where the rail is from the feet, and which way it runs.
const GRIPS := {
	"over": [Vector3(-0.12, 2.3, 0.1), Vector3.RIGHT], "beside": [Vector3(-0.72, 1.5, 0.12), Vector3.BACK],
	"below": [Vector3(-0.12, 0.95, 0.3), Vector3.RIGHT], "front": [Vector3(-0.1, 1.62, 0.7), Vector3.RIGHT],
}
## The views that move: where the feet are from the rail, how far each stretch goes in
## meters, and how fast. It goes to each of the STRETCHES, shares of the way, and rests there.
const MOVES := {
	"slide": [Vector3(0, -1.95, -0.62), 3.2, 2.2], "slide-item": [Vector3(0, -1.95, -0.62), 3.2, 2.2], "ring": [Vector3(0, -1.7, 0), 5.4, 2.0],
	"climb": [Vector3(0.0, 0, -0.62), 1.5, 1.3], "climb-drift": [Vector3(0.0, 0, -0.62), 1.5, 2.0],
	"slide-steps": [Vector3(0, -1.95, -0.62), 6.0, 2.2], "climb-steps": [Vector3(0.0, 0, -0.62), 2.0, 1.3],
}
## The views with a bump: how fast each of the two comes, how far to the side they pass, and
## how close they get before they stop, or 0 to go on.
const BUMPS := {"bump": [3.0, 0.1, 0.5], "brush": [2.5, 0.5, 0.0], "bump-drift": [2.0, 0.1, 0.45]}
const BUMP_LOOP_S := 2.6
## The views with a blackout: the pose before it, how fast they move then, and how far in
## front of the wall they are. It starts after a moment and lasts as long as in the game.
const LIMPS := {"limp": ["stand", 0.0, 1.6], "limp-run": ["stand", 3.5, 1.6], "limp-wall": ["stand", 2.5, 0.55], "limp-crate": ["stand", 0.0, 1.6], "limp-drift": ["drift", 0.6, 1.6]}
const LIMP_FROM_S := 0.6
const LIMP_LOOP_S := 5.0
const LIMP_MOMENTS: Array[float] = [0.25, 0.5, 0.9, 2.9, 3.25]
const LIMP_APART := 1.9
const CRATE := Vector3(0.55, 0.5, 0.55)
const STRETCHES: Array[float] = [0.6, 1.0, 0.0]
const REST_S := 1.0
const TOUR: Array[String] = ["slide", "ring", "climb", "climb-drift", "slide-item", "bump", "brush", "bump-drift", "limp", "limp-run", "limp-wall", "limp-crate", "limp-drift"]
const RING := 0.9
## The moments in the side by side views, in seconds, and the space between them.
const MOMENTS := {"slide-steps": [0.35, 0.5, 0.65, 0.74, 0.85], "climb-steps": [0.3, 0.45, 0.6, 0.72, 0.85]}
const APART := 1.25
## The moments of a bump, in seconds from when the two touch.
const BUMP_MOMENTS: Array[float] = [-0.04, 0.09, 0.22, 0.9]
const PAIRS_APART := 1.75
const SUITS: Array[String] = ["teal", "brick", "olive", "charcoal", "bone", "plum"]
const TURNS: Array[float] = [10, -6, 6, -5, 5, -12]
const EYES := Vector3(0, 1.6, 0)

var view := "stand"
var today := false

var _crew: Array[CrewBody] = []
var _props := Node3D.new()
var _yaw := 0.0
var _back := 0.0
var _tank := false
var _jet := false
var _gaze := Vector3.ZERO
var _holds: Array[CrewHold] = []
var _rail: GripRail
var _clock := 0.0
var _touring := false
var _bumps: Array[CrewBump] = []

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	var kit := WornKit.new(103)
	var wall := ShipKit.Wall.new()
	wall.frame = Transform3D(Basis.IDENTITY, Vector3(-7, 0, -1.6))
	wall.length = 14.0
	wall.height = 3.8
	kit.plates(wall, 0.15, {"bone": 8, "putty": 8, "gun": 3}, Rect2(), Vector2(0.8, 1.7))
	kit.deck(Rect2(-7, -1.6, 14, 9), 0.0)
	add_child(kit.build("Stage"))
	add_child(_props)
	_add_solid(Vector3(14, 1, 9), Vector3(0, -0.5, 2.9))
	_add_solid(Vector3(14, 4, 1), Vector3(0, 2, -2.05))
	for spec: Array in [[Vector3(-3.5, 4.2, 4.5), Vector3(-0.3, 1.2, 0), "#ffe0bc", 7.0, true], [Vector3(5, 2.2, 3.5), Vector3(0, 1.3, 0), "#7fb8c8", 2.2, false],
			[Vector3(0.6, 3.3, -1.1), Vector3(0, 1.4, 0), "#ffb468", 2.4, false]]:
		var lamp := SpotLight3D.new()
		lamp.spot_range = 14.0
		lamp.spot_angle = 52.0
		lamp.spot_attenuation = 0.7
		lamp.light_energy = spec[3]
		lamp.light_color = Color(spec[2])
		lamp.light_size = 0.25
		lamp.shadow_enabled = spec[4]
		add_child(lamp)
		lamp.look_at_from_position(spec[0], spec[1])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="):
			view = arg.trim_prefix("--view=")
	_touring = view == "moves"
	if _touring:
		view = TOUR[0]
	if not VIEWS.has(view):
		printerr("Unknown view '%s'. Known: moves, %s" % [view, ", ".join(VIEWS.keys())])
		view = "stand"
	show_view(view)


## Something for a limp body to lie on.
func _add_solid(size: Vector3, at: Vector3, under: Node = self) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	under.add_child(body)


func show_view(to: String) -> void:
	view = to
	_yaw = SCENES[to][1]
	_back = 0.0
	for body in _crew:
		body.queue_free()
	_crew.clear()
	_holds.clear()
	_bumps.clear()
	_rail = null
	_clock = 0.0
	for prop in _props.get_children():
		prop.queue_free()
	var many := to == "cast" or to.begins_with("six")
	for i in 6 if many else 2 if to == "crewmate" or BUMPS.has(to) else 2 * BUMP_MOMENTS.size() if _bump_kind() else 5 if MOMENTS.has(to) or to.begins_with("limp") and to.ends_with("-steps") else 1:
		var body := CrewBody.new()
		var who := i % 2 if _bump_kind() else i
		var look := {"number": [7, 23, 4, 88, 12, 51][who], "name": ["Moss", "Burp", "Tick", "Fern", "Dot", "Ink"][who], "suit_color": SUITS[who], "trim_color": "white"}
		if not (today or to == "six-today"):
			look.species = "moss"
		body.set_look(CrewLook.sanitize(look))
		body.pivot = EYES
		body.floats = false
		add_child(body)
		body.set_gear(_tank or to == "back" and _tank, _jet or to == "jetpack")
		if to == "cast":
			body.position.x = (i - 2.5) * 1.1
			body.rotation.y = deg_to_rad(TURNS[i])
		elif many:
			body.position = Vector3((i % 3 - 1) * 0.95, 0, -0.9 * (i / 3) + 0.4)
		_crew.append(body)
		_holds.append(CrewHold.new())
		_bumps.append(CrewBump.new())
		if _bump_kind():
			body.bump = _bumps[i]
	_set_stage()
	if _bump_kind():
		_start_bumps()
	if _limp_kind():
		_start_limps()
	_place_camera()


## Whatever a pose needs to hold on to.
func _set_stage() -> void:
	var body := _crew[0]
	if _bump_kind():
		return
	if _limp_kind():
		_set_limp_stage()
		return
	if not (view == "cast" or view.begins_with("six")):
		body.rotation.y = _yaw
	_gaze = Vector3.ZERO
	var on := body.global_transform
	body.reach.clear()
	body.holds.clear()
	var kit := WornKit.new(5)
	if GRIPS.has(view):
		var way: Vector3 = on.basis * (GRIPS[view][1] as Vector3)
		_rail = _add_rail(on * (GRIPS[view][0] as Vector3), way, 1.7)
		_gaze = {"over": Vector3(-0.5, 0, 0), "beside": Vector3(0, -0.5, 0), "below": Vector3(0.6, 0, 0)}.get(view, Vector3.ZERO)
		for hold in _holds:
			hold.take(_rail, null)
	elif MOVES.has(view):
		_set_track()
	match view:
		"walk":
			body.stride = 0.9
			body.stride_size = 0.26
		"rail", "hand":
			var at := Vector3(-0.3, 1.62, 0.5) if view == "hand" else Vector3(-0.32, 1.75, 0.62)
			_grab(&"hand_r", on * at, {"along": on.basis * Vector3(1, 0.0, 0.1).normalized()})
			kit.tube("grip", 0.035, [on * (at + Vector3(-0.8, 0, -0.08)), on * (at + Vector3(0.9, 0, 0.09))])
			_gaze = Vector3(0.1, 0.35, 0)
		"ladder":
			_grab(&"hand_l", on * Vector3(0.28, 1.8, 0.6), {"along": Vector3.UP})
			for x: float in [-0.28, 0.28]:
				kit.tube("grip", 0.035, [on * Vector3(x, 0, 0.6), on * Vector3(x, 3, 0.6)])
			for i in 9:
				kit.tube("bare", 0.022, [on * Vector3(-0.28, 0.2 + i * 0.3, 0.6), on * Vector3(0.28, 0.2 + i * 0.3, 0.6)])
		"wall":
			_grab(&"hand_r", on * Vector3(-0.25, 1.75, 0.7), {"facing": on.basis * Vector3.BACK})
			kit.plate("putty", Vector2(1.3, 1.4), on * ShipKit.at(-0.3, 1.8, 0.75, Vector3(0, PI, 0)), 0.05)
		"carry":
			# As Player holds it: at the Hand marker, by its outer side.
			var hand := on * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.28, 1.28, 0.55))
			_put("res://scenes/items/recycler_cartridge.tscn", hand)
			_grab(&"hand_r", hand * (Vector3(0.8, 0, 0.6) * 0.15), {"facing": -(hand.basis * Vector3(0.8, 0, 0.6)), "round": true})
		"docket":
			var hand := on * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.28, 1.28, 0.55))
			kit.plate("paper", Vector2(0.2, 0.3), hand * ShipKit.at(0, 0.06, 0), 0.003)
			_grab(&"hand_r", hand * Vector3(0, -0.1, 0), {"along": hand.basis.y})
		"control":
			var panel := on * ShipKit.at(-0.2, 1.22, 0.72, Vector3(0, PI, 0))
			kit.block("ash", Vector3(0.7, 0.5, 0.1), panel * ShipKit.at(0, 0, -0.05))
			kit.turned("iron", [Vector2(0.05, 0), Vector2(0.05, 0.03), Vector2(0.04, 0.036), Vector2(0, 0.036)], panel)
			_grab(&"hand_r", panel * Vector3(0, 0, 0.045), {"facing": -panel.basis.z, "round": true})
			_gaze = Vector3(0.25, -0.2, 0)
		"crewmate":
			_crew[1].position = on * Vector3(-0.15, -0.1, 0.95)
			_crew[1].rotation.y = _yaw + 1.9
			var chest := _crew[1].to_global(Vector3(0, 1.0, 0))
			_grab(&"hand_r", chest + chest.direction_to(on * Vector3(0, 1.1, 0)) * 0.17, {"along": Vector3.UP})
	if _tank:
		var tank := _put("res://scenes/items/air_tank.tscn", on * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.2, -0.42)))
		tank.name = "Tank"
	_props.add_child(kit.build("Props"))


func _grab(hand: StringName, at: Vector3, hold: Dictionary) -> void:
	if SCENES[view][0] == "grip":
		_crew[0].grip_pose = CrewHold.pose_for(_crew[0].to_local(at) - CrewHold.CHEST, -1.0 if hand == &"hand_r" else 1.0, 0.0)
	_crew[0].reach[hand] = at
	_crew[0].holds[hand] = hold


func _add_rail(at: Vector3, way: Vector3, length: float) -> GripRail:
	var rail: GripRail = load("res://scenes/ship/grip_rail.tscn").instantiate()
	rail.length = length
	rail.position = at
	var across := Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT
	rail.basis = Basis(way.cross(across).normalized(), way, way.cross(across).normalized().cross(way))
	_props.add_child(rail)
	return rail


## The rail, ring or ladder of a view that moves, and everyone on it from the start.
func _set_track() -> void:
	var frame := Transform3D(Basis(Vector3.UP, _yaw), Vector3.ZERO)
	if view == "slide-item":
		_put("res://scenes/items/recycler_cartridge.tscn", frame).name = "Item"
	for i in _crew.size() if MOMENTS.has(view) and view.begins_with("climb") else 1:
		var shift := Vector3((i - 2) * APART, 0, 0) if _crew.size() > 1 else Vector3.ZERO
		if view.begins_with("climb"):
			for s: float in [-1.0, 1.0]:
				var rail := _add_rail(shift + frame * Vector3(s * 0.3, 2.1, 0.0), Vector3.UP, 4.2)
				rail.basis = frame.basis * Basis(Vector3.UP, PI / 2.0)  # Its Z runs along +X.
				rail.rungs = 14
				rail.rung_start = 0.2
				rail.rung_reach = -s * 0.3
				if s < 0.0:
					# Crewmates hold the hidden rail down its middle, as aboard the ship.
					var middle := _add_rail(shift + frame * Vector3(0, 2.1, 0), Vector3.UP, 4.2)
					middle.visible = false
					middle.blocks_bodies = false
					_holds[i].take(middle, rail)
		elif view == "ring":
			_rail = _add_rail(Vector3(0, 1.7, 0), Vector3.UP, 1.0)
			_rail.ring_radius = RING
		else:
			_rail = _add_rail(frame * Vector3(0, 1.95, 0.62), frame.basis.x, 14.0 if MOMENTS.has(view) else 4.6)
	for i in _crew.size():
		if _holds[i].rail == null:
			_holds[i].take(_rail, null)
		_crew[i].settle()
		var until: float = MOMENTS[view][i] if MOMENTS.has(view) else 0.05
		_clock = 0.0
		while _clock < until:
			_move(i, 1.0 / 120.0)


## How far along its rail someone is after `t` seconds: up to speed, a rest, on, and back.
func _way_along(t: float) -> float:
	var top: float = MOVES[view][2]
	var from := 0.0
	var legs: Array[Array] = []
	for share in STRETCHES:
		var to: float = share * MOVES[view][1]
		legs.append([from, to, absf(to - from) / top])
		from = to
	t = fmod(t, _loop_s())
	for leg in legs:
		if t < leg[2] + REST_S:
			# As the game does it: velocity follows with CATCH_DAMPING, so it eases in and out.
			const LAG := 1.0 / 8.0
			var gone := t - LAG * (1.0 - exp(-t / LAG))
			var over := maxf(t - leg[2], 0.0)
			gone -= over - LAG * (1.0 - exp(-over / LAG))
			return leg[0] + signf(leg[1] - leg[0]) * gone * top
		t -= leg[2] + REST_S
	return 0.0


## How long a view that moves takes to play once.
func _loop_s() -> float:
	var all := 0.0
	var from := 0.0
	for share in STRETCHES:
		all += absf(share - from) * MOVES[view][1] / MOVES[view][2] + REST_S
		from = share
	return all


## One frame of someone on a rail that moves along it.
func _move(i: int, delta: float) -> void:
	_clock += delta
	var body := _crew[i]
	var hold := _holds[i]
	var far := _way_along(_clock)
	var frame := Transform3D(Basis(Vector3.UP, _yaw), Vector3.ZERO)
	var from: Vector3 = MOVES[view][0]
	if view == "ring":
		# Outside it, facing its middle.
		var round_ := far / RING + _yaw
		body.global_transform = Transform3D(Basis(Vector3.UP, round_ + PI), Basis(Vector3.UP, round_) * Vector3(0, 0.05, RING + 0.68))
	elif view.begins_with("climb"):
		body.global_transform = frame.translated_local(from + Vector3(0, 0.05 + far, 0))
	else:
		var middle: float = far - (MOVES[view][1] as float) / 2.0
		body.global_transform = frame.translated_local(Vector3(middle, 0, 0))
	if MOMENTS.has(view):
		var end: float = MOMENTS[view][i]
		var shift := (i - 2) * APART
		# Everyone ends in their own place, side by side.
		if view.begins_with("climb"):
			body.global_position.x += shift
		else:
			body.global_position.x = shift + far - _way_along(end)
	body.reach.clear()
	body.holds.clear()
	body.steps.clear()
	var busy := view == "slide-item"
	if busy:
		var hand := body.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.28, 1.28, 0.55))
		_props.get_node("Item").global_transform = hand
		body.reach[&"hand_r"] = hand * (Vector3(0.8, 0, 0.6) * 0.15)
		body.holds[&"hand_r"] = {"facing": -(hand.basis * Vector3(0.8, 0, 0.6)), "round": true}
	_hold_on(body, hold, delta, busy, view == "climb" or view == "climb-steps")
	body.look_basis = body.global_basis
	body.tick(delta, "grip")


## Which of BUMPS the view shows, or "".
func _bump_kind() -> String:
	var kind := view.trim_suffix("-steps")
	return kind if BUMPS.has(kind) else ""


## Plays each pair to its moment, or the only one to just before the two meet.
func _start_bumps() -> void:
	for i in _crew.size():
		_crew[i].settle()
		_bumps[i].clear()
	for pair in _crew.size() / 2:
		var touch := 1.0  # As _bump_place() has it.
		_clock = 0.0
		var until: float = touch + BUMP_MOMENTS[pair] if _crew.size() > 2 else 0.3
		while _clock < until:
			_bump_pair(pair, 1.0 / 120.0)


## How far from the middle between them each of the two is, `t` seconds in. They touch at 1 s.
func _bump_place(t: float) -> float:
	var how: Array = BUMPS[_bump_kind()]
	var touch := sqrt(CrewBump.CONTACT * CrewBump.CONTACT - how[1] * how[1]) / 2.0
	var after := maxf(t - 1.0, 0.0)
	if how[2] == 0.0:
		return touch - (t - 1.0) * how[0]
	# Stopped by letting go of the key, and then pushed apart.
	var stop: float = (touch * 2.0 - how[2]) / 2.0
	return touch - minf(t - 1.0, 0.0) * how[0] - stop * (1.0 - exp(-after * how[0] / stop)) + (stop + 0.03) * smoothstep(0.3, 1.1, after)


func _bump_pair(pair: int, delta: float) -> void:
	var how: Array = BUMPS[_bump_kind()]
	var pose_name: String = SCENES[view][0]
	var shift := (pair - (_crew.size() / 2 - 1) / 2.0) * PAIRS_APART
	var was := _bump_place(_clock)
	_clock += delta
	var now := _bump_place(_clock)
	var speed := (now - was) / delta if delta > 0.0 else 0.0
	var frame := Basis(Vector3.UP, _yaw)
	for i in 2:
		var body := _crew[pair * 2 + i]
		var out := frame * Vector3.RIGHT * (1.0 if i else -1.0)
		body.rotation.y = _yaw + (-PI / 2.0 if i else PI / 2.0)
		body.position = Vector3(shift, 0.05 if pose_name == "drift" else 0.0, 0) + out * now + frame * Vector3(0, 0, how[1] / (2.0 if i else -2.0))
	for i in 2:
		var body := _crew[pair * 2 + i]
		var other := _crew[pair * 2 + 1 - i]
		var out := frame * Vector3.RIGHT * (1.0 if i else -1.0)
		if body.figure:
			var one: Array[Dictionary] = [{"id": 0, "at": other.global_position, "velocity": -out * speed,
				"low": other.global_position + Vector3.UP * Player.TORSO_LOW, "high": other.global_position + Vector3.UP * Player.TORSO_HIGH}]
			body.bump.tick(body, delta, body.global_position, out * speed, one, pose_name == "stand")
		var walking := pose_name == "stand" and speed < -Player.WALK_POSE_SPEED
		body.stride = fmod(body.stride - speed / Player.STRIDE_LENGTH * TAU * delta, TAU) if walking else 0.0
		body.stride_size = move_toward(body.stride_size, 0.26 if walking else 0.0, delta)
		body.look_basis = body.global_basis
		body.tick(delta, pose_name)


## Which of LIMPS the view shows, or "".
func _limp_kind() -> String:
	var kind := view.trim_suffix("-steps")
	return kind if LIMPS.has(kind) else ""


func _set_limp_stage() -> void:
	if _limp_kind() != "limp-crate":
		return
	var kit := WornKit.new(5)
	for i in _crew.size():
		var at := Vector3((i - (_crew.size() - 1) / 2.0) * LIMP_APART, CRATE.y / 2.0, 0) + Basis(Vector3.UP, _yaw) * Vector3(0.1, 0, 0.5)
		kit.block("putty", CRATE, ShipKit.at(at.x, at.y, at.z))
		_add_solid(CRATE, at, _props)
	_props.add_child(kit.build("Crates"))


## Plays each to its moment, once what's solid is really there.
func _start_limps() -> void:
	var shown := view
	_clock = 0.0
	for body in _crew:
		body.settle()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if view != shown or _crew.size() == 1:
		return
	for i in _crew.size():
		_clock = 0.0
		while _clock < LIMP_FROM_S + LIMP_MOMENTS[i]:
			_limp(i, 1.0 / 60.0)


## One frame of someone who blacks out and wakes up.
func _limp(i: int, delta: float) -> void:
	_clock += delta
	var how: Array = LIMPS[_limp_kind()]
	var body := _crew[i]
	var out := _clock >= LIMP_FROM_S and _clock < LIMP_FROM_S + LifeSupport.BLACKOUT_S
	var turn := Basis(Vector3.UP, _yaw)
	var speed: float = how[1] if _clock < LIMP_FROM_S else 0.0
	body.rotation.y = _yaw
	body.position = Vector3((i - (_crew.size() - 1) / 2.0) * LIMP_APART, 0, how[2] - 1.55) + turn * Vector3.BACK * minf(_clock - LIMP_FROM_S, 0.0) * how[1]
	body.stride = fmod(body.stride + speed / Player.STRIDE_LENGTH * TAU * delta, TAU) if how[0] == "stand" else 0.0
	body.stride_size = 0.26 if speed > Player.WALK_POSE_SPEED and how[0] == "stand" else 0.0
	body.look_basis = body.global_basis
	body.tick(delta, SCENES[view][0] if out else how[0])


func _hold_on(body: CrewBody, hold: CrewHold, delta: float, busy: bool, gravity: bool) -> void:
	var point := hold.rail.closest_point(body.to_global(EYES))
	if body.figure:
		hold.hold(body, delta, point, Vector3.ZERO, busy, gravity)
	else:
		body.reach[&"hand_l" if busy or body.to_local(point).x > 0.0 else &"hand_r"] = point


## An item's looks, without the item.
func _put(scene: String, at: Transform3D) -> Node3D:
	var item: Item = load(scene).instantiate()
	item.dress()
	var out := Node3D.new()
	_props.add_child(out)
	for part in item.find_children("*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.material_override = part.material_override
		for i in part.get_surface_override_material_count():
			copy.set_surface_override_material(i, part.get_surface_override_material(i))
		var where: Transform3D = part.transform
		var above: Node = part.get_parent()
		while above and above != item:
			where = above.transform * where
			above = above.get_parent()
		out.add_child(copy)
		copy.transform = where
	item.free()
	out.global_transform = at
	return out


func _place_camera() -> void:
	var from: Array = VIEWS[view]
	_camera.fov = from[2]
	_camera.look_at_from_position(from[0] + (from[1] - from[0]) * clampf(_back, -1.0, 0.8), from[1])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var names := VIEWS.keys()
		_touring = false
		show_view(names[posmod(names.find(view) + (1 if event.is_action_pressed("ui_right") else -1), names.size())])
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_yaw += event.screen_relative.x * 0.01
		_set_again()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP:
				_back += 0.1
			KEY_DOWN:
				_back -= 0.1
			KEY_T:
				_tank = not _tank
			KEY_J:
				_jet = not _jet
			KEY_O:
				today = not today
				show_view(view)
		for body in _crew:
			body.set_gear(_tank, _jet or view == "jetpack")
		_set_again()
		_place_camera()


func _set_again() -> void:
	for prop in _props.get_children():
		prop.queue_free()
	_set_stage()


func _process(delta: float) -> void:
	pose(delta)
	if BUMPS.has(view) and _clock >= BUMP_LOOP_S and not _touring:
		_start_bumps()
	if LIMPS.has(view) and _clock >= LIMP_LOOP_S and not _touring:
		_start_limps()
	if _touring and _clock >= (LIMP_LOOP_S if LIMPS.has(view) else BUMP_LOOP_S if BUMPS.has(view) else _loop_s()):
		show_view(TOUR[(TOUR.find(view) + 1) % TOUR.size()])


## One frame of everybody, for tools/worn_shots.gd to time too.
func pose(delta: float) -> void:
	if _bump_kind():
		if BUMPS.has(view):
			_bump_pair(0, delta)
		return
	if _limp_kind():
		if LIMPS.has(view):
			_limp(0, delta)
		return
	if MOVES.has(view):
		if not MOMENTS.has(view):
			_move(0, delta)
		return
	for body in _crew:
		body.look_basis = body.global_basis * Basis.from_euler(_gaze)
		body.thrust = 1.0 if view == "jetpack" else 0.0
		if GRIPS.has(view):
			body.reach.clear()
			body.holds.clear()
			_hold_on(body, _holds[0], delta, false, false)
		body.tick(delta, SCENES[view][0])
