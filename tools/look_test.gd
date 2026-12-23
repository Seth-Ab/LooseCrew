extends SceneTree
## Headless check of crew looks and bodies, in one process. Run it with
## tools/look_test.sh. It checks that sanitize() fixes bad looks, that every hair
## goes with every hat and every other part builds, and that a crewmate's working
## hands stay on what they hold: it hosts a session, adds a second player that no
## peer owns, and moves that player by hand.

## How far a working palm may be from its target.
const PALM_TOLERANCE := 0.02
const OVERALL_TIMEOUT_S := 50.0

var _failed := false


func _initialize() -> void:
	create_timer(OVERALL_TIMEOUT_S).timeout.connect(func() -> void:
		_check(false, "timed out")
		quit(1))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run(main)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("FAIL: %s" % what)


func _run(main: Node) -> void:
	await process_frame
	_check_sanitize()
	_check_parts()
	await _check_body(main)
	if not _failed:
		print("PASS: looks are cleaned up, every part builds, working hands stay on target")
	quit(1 if _failed else 0)


func _check_sanitize() -> void:
	var look_script: GDScript = load("res://scripts/player/crew_look.gd")
	var usual: Dictionary = look_script.DEFAULT
	for bad: Variant in [null, 7, [], "x", {}, {"hair": "antlers", "suit": 3, "evil": true, "number": NAN},
			{"hair": null, "name": 5, "number": "12"}]:
		_check(look_script.sanitize(bad) == usual, "sanitize(%s) isn't the default look" % [bad])
	var look: Dictionary = look_script.sanitize({"hair": "bob", "number": 1.0e300,
		"name": "  A\nB\u202eCDEFGHIJKLMN"})
	_check(look.hair == "bob" and look.number == 99, "sanitize lost a good value: %s" % look)
	_check(look.name == "ABCDEFGHIJ", "name cleaned to '%s'" % look.name)
	_check(look_script.sanitize(look) == look, "sanitize isn't stable")
	var free: Dictionary = look_script.with_free_suit(usual, ["brick", "teal"])
	_check(free.suit_color == "plum", "a clash went to %s" % free.suit_color)


func _check_parts() -> void:
	var look_script: GDScript = load("res://scripts/player/crew_look.gd")
	var head_script: GDScript = load("res://scripts/player/crew_head.gd")
	var body_script: GDScript = load("res://scripts/player/crew_body.gd")
	var usual: Dictionary = look_script.DEFAULT
	for hair: String in look_script.PARTS.hair:
		for hat: String in look_script.PARTS.hat:
			var head: Node3D = head_script.new(usual.merged({"hair": hair, "hat": hat}, true))
			_check(_is_sound(head), "hair %s with hat %s has bad geometry" % [hair, hat])
			head.free()
	for slot: String in ["build", "eyes", "brows", "mouth", "beard", "suit"]:
		for id: String in look_script.PARTS[slot]:
			var body: Node3D = body_script.new()
			body.set_look(usual.merged({slot: id}, true))
			_check(_is_sound(body), "%s %s has bad geometry" % [slot, id])
			body.free()


## Every mesh is finite and near the character.
func _is_sound(node: Node) -> bool:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		if not box.is_finite() or box.size.length() > 4.0 or mesh.mesh.get_surface_count() == 0:
			return false
	return true


func _check_body(main: Node) -> void:
	_check(root.get_node("Network").host(int(OS.get_environment("PORT"))) == OK, "couldn't host")
	await create_timer(0.3).timeout
	main._spawn_player(2)
	await process_frame
	var mate: Node3D = main.get_node("Players/2")
	var body: Node3D = mate.get_node("Body/CrewBody")
	var home := mate.global_position
	_check(mate.look.suit_color != main.get_node("Players/1").look.suit_color, "both default suits match")

	# Grips all around, with the body sliding past as it does on a rail.
	root.get_node("GameState").request_gravity(false)
	mate.sync_gripping = true
	var worst := 0.0
	for offset: Vector3 in [Vector3(0.3, 1.9, -0.5), Vector3(-0.5, 1.6, -0.5), Vector3(0.0, 2.3, -0.1),
			Vector3(0.6, 0.9, -0.4)]:
		mate.sync_gripping = false
		await create_timer(0.1).timeout
		mate.sync_gripping = true
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < 900:
			var t := (Time.get_ticks_msec() - start) / 1000.0
			mate.sync_position = home + Vector3(0, 0, -t)
			mate.sync_velocity = Vector3(0, 0, -1)
			mate.sync_grip_point = mate.sync_position + offset
			await process_frame
			if t > 0.3:
				worst = maxf(worst, body.limb_position(mate._grip_hand).distance_to(body.reach[mate._grip_hand]))
	_check(worst <= PALM_TOLERANCE, "gripping palm was %.3f m off its grip point" % worst)
	print("  gripping palm at most %.4f m off" % worst)

	# Carry a tank while looking up and down. The other hand grips.
	mate.sync_velocity = Vector3.ZERO
	var item: Node = get_nodes_in_group("items").filter(func(i: Node) -> bool: return i.item_type == &"air_tank")[0]
	_hold(item, 1)
	worst = 0.0
	for pitch: float in [-0.9, 0.0, 0.9]:
		mate.sync_head = Quaternion(Vector3.RIGHT, pitch)
		await create_timer(0.7).timeout
		_check(mate.held_item() == item, "the crewmate isn't holding the tank")
		_check(mate._grip_hand == &"hand_l", "the carrying hand grips too")
		worst = maxf(worst, body.limb_position(&"hand_r").distance_to(mate._palm_on(item)))
	_check(worst <= PALM_TOLERANCE, "carrying palm was %.3f m off the tank" % worst)
	print("  carrying palm at most %.4f m off" % worst)

	# Worn gear, then a blackout.
	_hold(item, 3)
	mate.has_jetpack = true
	await create_timer(0.1).timeout
	_check(body._harness.visible and body._jetpack.visible, "worn gear doesn't show")
	mate.sync_gripping = false
	await create_timer(0.1).timeout
	_check(not body._closed, "eyes shut while awake")
	var air: Node = get_first_node_in_group("life_support")
	air._blackout_until_ms[2] = Time.get_ticks_msec() + 1000
	await create_timer(0.2).timeout
	_check(body._closed, "eyes open while blacked out")


## Host: puts the item in player 2's hand (HELD, 1) or on its back (WORN, 3).
func _hold(item: Node, state: int) -> void:
	item._host_change(state, 2, "", item.global_position, Quaternion.IDENTITY, Vector3.ZERO, 0)
