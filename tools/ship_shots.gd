extends SceneTree
## Hosts a session aboard the Jerry-Rig, puts a camera at each of the design pages'
## viewpoints and saves an image of each, or measures how long a frame takes there.
## Run it with tools/ship_shots.sh, which sets the SHOTS_* variables. It doesn't use
## class names, because a -s script compiles before the autoloads exist.

## Name: [where the camera stands, what it looks at]. From ROOMS in
## docs/design/jerry-rig/view.js.
const ROOMS := {
	"bridge": [Vector3(0, 1.6, -7.9), Vector3(0, 1.35, -13)],
	# From the exterior page: "From the bridge".
	"seat": [Vector3(0, 1.86, -9.5), Vector3(0, 1.86, -13)],
	# Not on the design page: along the window, from beside it.
	"window": [Vector3(-3.9, 1.7, -12.9), Vector3(1.5, 1.8, -15.2)],
	# Not on the design page: the desk from the port seat, and each wing from where its user stands.
	"pilot": [Vector3(-0.94, 1.35, -11.2), Vector3(-0.1, 1.2, -13)],
	# Not on the design page: the desk's status screen from the ladder platform, and all three screens.
	"platform": [Vector3(0.6, 5.1, -7.7), Vector3(0, 1.35, -13)],
	"screens": [Vector3(-1.9, 1.75, -9.3), Vector3(1.0, 1.25, -12.6)],
	"wing-port": [Vector3(-1.67, 1.6, -11.56), Vector3(-2.35, 1.05, -12.35)],
	"wing-starboard": [Vector3(1.67, 1.6, -11.56), Vector3(2.35, 1.05, -12.35)],
	"ladder": [Vector3(0.35, 1.6, -11.75), Vector3(-0.35, 3.1, -7.2)],
	"corridor": [Vector3(0, 1.6, 2.35), Vector3(0, 1.42, -4)],
	"artport": [Vector3(-2.05, 1.6, -4.0), Vector3(-6.8, 1.35, -4.7)],
	"artstar": [Vector3(2.05, 1.6, -4.0), Vector3(6.8, 1.35, -4.7)],
	"utility": [Vector3(-2.0, 1.6, 1.35), Vector3(-6.7, 1.05, 0.9)],
	"cargo": [Vector3(5.0, 1.6, -1.45), Vector3(2.7, 1.75, 2.4)],
	"engine": [Vector3(-4.9, 1.7, 5.0), Vector3(-0.2, 2.75, 11.4)],
	"grav": [Vector3(1.0, 1.75, 6.5), Vector3(4.4, 1.55, 5.4)],
	"crewhall": [Vector3(0, 5.1, -6.2), Vector3(0.9, 4.75, 2.6)],
	"obs": [Vector3(-5.9, 5.1, 5.75), Vector3(2.4, 3.5, 8.6)],
	# Not on the design page: the electrical room, its door, and the view from its window.
	"electrical": [Vector3(4.35, 5.1, 6.1), Vector3(6.1, 4.75, 4.4)],
	"electrical-door": [Vector3(0.6, 5.1, 5.6), Vector3(5.0, 4.8, 5.4)],
	"electrical-window": [Vector3(5.1, 5.1, 5.75), Vector3(3.2, 2.9, 11.4)],
	"electrical-below": [Vector3(2.4, 1.7, 10.6), Vector3(5.2, 4.0, 6.4)],
	"crew1": [Vector3(-2.0, 5.1, -3.4), Vector3(-6.4, 4.35, -5.6)],
	"crew2": [Vector3(-2.0, 5.1, 1.7), Vector3(-6.4, 4.35, -0.6)],
	"crew3": [Vector3(2.0, 5.1, -3.4), Vector3(6.4, 4.35, -5.6)],
}
const ROOM_FOV := 68.0
## Name: [degrees round the ship from the stern, degrees up, distance, what it looks at].
## From VIEWS in docs/design/jerry-rig-exterior/view.js, but for the starboard side.
const OUTSIDE := {
	"out-bow": [-138.7, 11.5, 41.0, Vector3(0, 3, -1.5)],
	"out-side": [-90.0, 2.9, 46.0, Vector3(0, 3.4, -1.5)],
	"out-starboard": [90.0, 2.9, 46.0, Vector3(0, 3.4, -1.5)],
	"out-front": [-180.0, 3.4, 33.0, Vector3(0, 2.6, -6)],
	"out-window": [-155.8, 6.9, 15.0, Vector3(0, 2, -14.4)],
	"out-stern": [-35.5, 12.6, 42.0, Vector3(0, 3, 1.5)],
	"out-above": [-126.1, 54.4, 46.0, Vector3(0, 3, -1.5)],
}
const OUTSIDE_FOV := 34.0
const SETTLE_FRAMES := 40
const PERF_VIEWS: Array[String] = ["engine", "corridor", "menu"]
const PERF_WARM_UP_MS := 700
const PERF_MS := 3000
## macOS won't show more than 120 frames a second, even without vsync. So the view is
## drawn this many more times each frame, and the time divided by all of them.
const PERF_COPIES := 24

var _views: Array[String] = []
var _next := -1
var _frame := 0
var _wait := 0
var _camera: Camera3D
var _alarm := OS.get_environment("SHOTS_LIGHT") == "alarm"
var _perf := OS.get_environment("SHOTS_PERF") == "1"
var _started_ms := 0
var _frames := 0
var _copies: Array[Camera3D] = []


func _initialize() -> void:
	var known: Array = ROOMS.keys() + OUTSIDE.keys() + ["menu"]
	var wanted := OS.get_environment("SHOTS_VIEWS")
	for view: String in wanted.split(",") if wanted else (PERF_VIEWS if _perf else known):
		if not known.has(view):
			printerr("Unknown view '%s'. Known: %s" % [view, ", ".join(known)])
			quit(1)
			return
		_views.append(view)
	change_scene_to_file("res://scenes/main.tscn")


func _process(_delta: float) -> bool:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_frame += 1
	if _views.is_empty():
		return false
	if _frame == 10 and root.get_node("Network").host(OS.get_environment("PORT").to_int()) != OK:
		quit(1)
		return true
	if _frame < 60:
		return false
	if _camera == null:
		_camera = Camera3D.new()
		root.add_child(_camera)
		if _perf:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
			_add_copies()
		if _alarm:
			get_first_node_in_group("ship_systems").host_fail()
			_wait = 90
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		layer.process_mode = Node.PROCESS_MODE_DISABLED  # The HUD shows itself each frame.
		layer.visible = false
	for label: Label3D in root.find_children("StateLabel", "Label3D", true, false):
		label.transparency = 1.0
	for player: Node3D in root.get_node("Main/Players").get_children():
		player.visible = false
	if _wait > 0:
		_wait -= 1
		return false
	if _next >= 0 and not (_measured() if _perf else _saved()):
		return false
	_next += 1
	if _next == _views.size():
		quit()
		return true
	_look(_views[_next])
	return false


func _look(view: String) -> void:
	if ROOMS.has(view):
		_camera.fov = ROOM_FOV
		_camera.look_at_from_position(ROOMS[view][0], ROOMS[view][1])
	elif OUTSIDE.has(view):
		var from: Array = OUTSIDE[view]
		var out := Vector3.BACK.rotated(Vector3.LEFT, deg_to_rad(from[1])).rotated(Vector3.UP, deg_to_rad(from[0]))
		_camera.fov = OUTSIDE_FOV
		_camera.look_at_from_position(from[3] + out * from[2], from[3])
	else:
		_camera.fov = root.get_node("Main/MenuCamera").fov
		_camera.global_transform = root.get_node("Main/World/ExteriorView").global_transform
	_camera.current = true
	for copy in _copies:
		copy.fov = _camera.fov
		copy.global_transform = _camera.global_transform
	_wait = 0 if _perf else SETTLE_FRAMES
	_started_ms = Time.get_ticks_msec()
	_frames = 0


## In an alarm, wait for the red lights to be at their brightest (they pulse once
## a second), so every picture shows the same moment.
func _saved() -> bool:
	if _alarm and absf(fposmod(Time.get_ticks_msec() / 1000.0, 1.0) - 0.25) > 0.03:
		return false
	var path := "%s/%s.png" % [OS.get_environment("SHOTS_OUT"), _views[_next]]
	if root.get_texture().get_image().save_png(path) == OK:
		print("SHOT %s" % path)
	return true


func _measured() -> bool:
	var ms := Time.get_ticks_msec() - _started_ms
	if ms < PERF_WARM_UP_MS:
		return false
	_frames += 1
	if ms < PERF_WARM_UP_MS + PERF_MS:
		return false
	print("PERF %-14s %.2f ms a view, %d draw calls" % [_views[_next],
		float(ms - PERF_WARM_UP_MS) / _frames / (PERF_COPIES + 1),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) / (PERF_COPIES + 1)])
	return true


func _add_copies() -> void:
	for i in PERF_COPIES:
		var view := SubViewport.new()
		view.size = root.size
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.positional_shadow_atlas_size = root.positional_shadow_atlas_size
		view.msaa_3d = root.msaa_3d
		view.world_3d = root.world_3d
		root.add_child(view)
		_copies.append(Camera3D.new())
		view.add_child(_copies[i])
