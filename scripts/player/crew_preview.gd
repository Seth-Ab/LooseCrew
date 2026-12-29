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

## Name: [where the camera is, what it looks at, its field of view up and down].
const NEAR := [Vector3(0.0, 1.35, 4.2), Vector3(0, 1.08, 0), 34.0]
const VIEWS := {
	"cast": [Vector3(0, 1.4, 7.6), Vector3(0, 1.12, 0), 23.8],
	"face": [Vector3(0, 1.72, 2.3), Vector3(0, 1.62, 0), 28.8],
	"stand": NEAR, "back": NEAR, "walk": NEAR, "carry": NEAR, "docket": NEAR, "rail": NEAR, "ladder": NEAR, "wall": NEAR,
	"drift": NEAR, "jetpack": NEAR, "control": NEAR, "crewmate": NEAR, "out": NEAR,
	"collapsed": [Vector3(1.6, 1.9, 3.4), Vector3(0, 0.25, 0.7), 34.0],
	"hand": [Vector3(-1.25, 2.05, 0.95), Vector3(-0.36, 1.6, 0.4), 26.0],
	"mark": [Vector3(0.3, 1.6, 2.0), Vector3(0, 1.25, 0), 28.0],
	"six": NEAR, "six-today": NEAR,
}
## View: [the pose, which way they face, whether the stage has gravity].
const SCENES := {
	"cast": ["stand", 0.17], "face": ["stand", 0.31], "stand": ["stand", 0.5], "back": ["stand", 2.75], "walk": ["stand", 1.1],
	"carry": ["stand", 0.6], "docket": ["stand", 0.6], "rail": ["grip", 2.3], "ladder": ["grip", 2.2], "wall": ["grip", 2.4],
	"drift": ["drift", 0.5], "jetpack": ["fly", 0.7], "control": ["stand", 2.2], "crewmate": ["drift", 1.3], "out": ["out", 0.5],
	"collapsed": ["collapsed", 0.0], "hand": ["grip", 0.2], "mark": ["stand", 2.9], "six": ["stand", 0.0], "six-today": ["stand", 0.0],
}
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
	show_view(view)


func show_view(to: String) -> void:
	view = to
	_yaw = SCENES[to][1]
	_back = 0.0
	for body in _crew:
		body.queue_free()
	_crew.clear()
	for prop in _props.get_children():
		prop.queue_free()
	var many := to == "cast" or to.begins_with("six")
	for i in 6 if many else 2 if to == "crewmate" else 1:
		var body := CrewBody.new()
		var look := {"number": [7, 23, 4, 88, 12, 51][i], "name": ["Moss", "Burp", "Tick", "Fern", "Dot", "Ink"][i], "suit_color": SUITS[i], "trim_color": "white"}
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
	_set_stage()
	_place_camera()


## Whatever a pose needs to hold on to.
func _set_stage() -> void:
	var body := _crew[0]
	if not (view == "cast" or view.begins_with("six")):
		body.rotation.y = _yaw
	_gaze = Vector3.ZERO
	var on := body.global_transform
	body.reach.clear()
	body.holds.clear()
	var kit := WornKit.new(5)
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
		var tank := _put("res://scenes/items/air_tank.tscn", on * Transform3D(Basis.IDENTITY, Vector3(0, 1.2, -0.42)))
		tank.name = "Tank"
	_props.add_child(kit.build("Props"))


func _grab(hand: StringName, at: Vector3, hold: Dictionary) -> void:
	_crew[0].reach[hand] = at
	_crew[0].holds[hand] = hold


## An item's looks, without the item.
func _put(scene: String, at: Transform3D) -> Node3D:
	var item: Node3D = load(scene).instantiate()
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


## One frame of everybody, for tools/worn_shots.gd to time too.
func pose(delta: float) -> void:
	for body in _crew:
		body.look_basis = body.global_basis * Basis.from_euler(_gaze)
		body.thrust = 1.0 if view == "jetpack" else 0.0
		body.tick(delta, SCENES[view][0])
