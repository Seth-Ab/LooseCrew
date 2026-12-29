extends SceneTree
## Saves a picture of each view of a preview scene, or measures how long one takes to draw
## and, if the scene has a pose(), to pose. Run it with tools/worn_shots.sh (the new ship's
## kit) or tools/crew_shots.sh (the crew), which set the SHOTS_* variables.

const SETTLE_FRAMES := 12
const WARM_UP_MS := 700
const MEASURE_MS := 3000
const POSES := 500
const COPIES := 24  # As in tools/ship_shots.gd: more than the screen's rate.

var _views: Array = []
var _next := -1
var _wait := 0
var _frames := 0
var _started_ms := 0
var _copies: Array[Camera3D] = []
var _perf := OS.get_environment("SHOTS_PERF") == "1"


func _initialize() -> void:
	change_scene_to_file(OS.get_environment("SHOTS_SCENE"))


func _process(_delta: float) -> bool:
	if current_scene == null:
		return false
	if _views.is_empty():
		var wanted := OS.get_environment("SHOTS_VIEWS")
		_views = Array(wanted.split(",")) if wanted else current_scene.VIEWS.keys()
		if _perf:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			for i in COPIES:
				var copy := SubViewport.new()
				copy.size = root.size
				copy.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				copy.positional_shadow_atlas_size = root.positional_shadow_atlas_size
				copy.world_3d = root.world_3d
				root.add_child(copy)
				_copies.append(Camera3D.new())
				copy.add_child(_copies[i])
	if _next >= 0:
		if _perf:
			var ms := Time.get_ticks_msec() - _started_ms
			if ms < WARM_UP_MS:
				return false
			_frames += 1
			if ms < WARM_UP_MS + MEASURE_MS:
				return false
			print("PERF %-14s %.2f ms a view, %d draw calls, %d triangles" % [_views[_next], float(ms - WARM_UP_MS) / _frames / (COPIES + 1),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) / (COPIES + 1),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / (COPIES + 1)])
		else:
			_wait -= 1
			if _wait > 0:
				return false
			var path := "%s/%s.png" % [OS.get_environment("SHOTS_OUT"), _views[_next]]
			if root.get_texture().get_image().save_png(path) == OK:
				print("SHOT " + path)
	_next += 1
	if _next == _views.size():
		quit()
		return true
	if not current_scene.VIEWS.has(_views[_next]):
		printerr("Unknown view '%s'. Known: %s" % [_views[_next], ", ".join(current_scene.VIEWS.keys())])
		quit(1)
		return true
	current_scene.show_view(_views[_next])
	if _perf and current_scene.has_method("pose"):
		for i in 30:
			current_scene.pose(1.0 / 60.0)
		var from := Time.get_ticks_usec()
		for i in POSES:
			current_scene.pose(1.0 / 60.0)
		print("PERF %-14s %.3f ms to pose everybody" % [_views[_next], (Time.get_ticks_usec() - from) / 1000.0 / POSES])
	var camera := root.get_camera_3d()
	for copy in _copies:
		copy.fov = camera.fov
		copy.global_transform = camera.global_transform
	_wait = SETTLE_FRAMES
	_frames = 0
	_started_ms = Time.get_ticks_msec()
	return false
