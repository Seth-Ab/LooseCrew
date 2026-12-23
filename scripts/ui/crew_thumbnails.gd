class_name CrewThumbnails
extends Node
## Draws the small pictures on the crew locker's buttons: your look with one part
## swapped. They're made one at a time over the next frames, so opening a tab
## doesn't stall, and finished pictures are kept for a while.

const PIXELS := 144
const MAX_KEPT := 160
## Slots that show the whole body rather than the head.
const BODY_SLOTS: Array[String] = ["build", "suit"]

var _kept := {}
# TextureRect -> [look, slot], the newest request for each.
var _queue := {}
var _busy := false
var _viewport := SubViewport.new()
var _camera := Camera3D.new()


func _ready() -> void:
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = Vector2i(PIXELS, PIXELS)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d3d1d6")
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.8
	environment.tonemap_white = 6.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff1dc")
	sun.light_energy = 1.3
	_viewport.add_child(sun)
	sun.look_at_from_position(Vector3(1.5, 2.5, 3), Vector3.ZERO)
	_camera.fov = 24.0
	_viewport.add_child(_camera)


## Puts a picture of `look`, with `slot` set to `id`, in `target` when ready.
func request(target: TextureRect, look: Dictionary, slot: String, id: String) -> void:
	var shown := look.duplicate()
	shown[slot] = id
	if slot in BODY_SLOTS:
		shown.name = ""
	elif slot != "hat":
		shown.hat = "none"
	var key := _key(shown, slot)
	if _kept.has(key):
		target.texture = _kept[key]
		_queue.erase(target)
		return
	_queue[target] = [shown, slot]
	if not _busy:
		_work()


## Forgets what's still waiting.
func clear() -> void:
	_queue.clear()


## What a picture depends on. Head pictures don't show the suit.
static func _key(look: Dictionary, slot: String) -> String:
	if slot in BODY_SLOTS:
		return slot + CrewLook.describe(look)
	var parts := PackedStringArray([slot])
	for part: String in ["skin", "eyes", "brows", "mouth", "beard", "hair", "hair_color", "hat", "trim_color"]:
		parts.append(look[part])
	return "/".join(parts)


func _work() -> void:
	_busy = true
	while not _queue.is_empty():
		var target: Variant = _queue.keys()[0]
		var job: Array = _queue[target]
		_queue.erase(target)
		if not is_instance_valid(target):
			continue
		var texture := await _draw(job[0], job[1])
		if _kept.size() >= MAX_KEPT:
			_kept.erase(_kept.keys()[0])
		_kept[_key(job[0], job[1])] = texture
		if is_instance_valid(target) and not _queue.has(target):
			target.texture = texture
	_busy = false


func _draw(look: Dictionary, slot: String) -> Texture2D:
	var model: Node3D
	if slot in BODY_SLOTS:
		var body := CrewBody.new()
		body.set_look(look)
		body.rotation.y = -0.3
		_viewport.add_child(body)
		body.tick(0.0, "stand")
		if not body.is_painted():
			await body.suit_painted
		model = body
		_aim(0.95 if slot == "suit" else 0.95, 2.9 if slot == "suit" else 4.5, 0.9)
	else:
		model = CrewHead.new(look)
		var face := slot in ["eyes", "brows", "mouth"]
		model.rotation.y = 0.0 if face else (-0.6 if slot == "hair" else -0.4)
		_viewport.add_child(model)
		_aim(-0.02 if face else 0.05, 1.05 if face else (2.05 if slot == "hat" else 1.85),
			-0.02 if face else (0.06 if slot == "hat" else 0.0))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	model.free()
	return ImageTexture.create_from_image(image)


func _aim(height: float, back: float, at: float) -> void:
	_camera.look_at_from_position(Vector3(0, height, back), Vector3(0, at, 0))
