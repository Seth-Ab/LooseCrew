extends SceneTree
## Headless check of crew looks and bodies, in one process. Run it with
## tools/look_test.sh. It checks that sanitize() fixes bad looks, that every hair
## goes with every hat and every other part builds, and that a crewmate's working
## hands stay on what they hold: it hosts a session, adds a second player that no
## peer owns, and moves that player by hand. With BODY=species in the environment that
## player has each species' body in turn (SuitFigure), whose elbows and knees it watches all
## the while, and otherwise today's. PART=bumps, which needs --fixed-fps, has two of them run
## into each other (CrewBump), each time with and without the reaction to tell them apart.
## PART=limp, which needs it too, blacks one out all over the Jerry-Rig (SuitLimp).

## How far a working palm may be from its target.
const PALM_TOLERANCE := 0.02
const OVERALL_TIMEOUT_S := 100.0
## A hand may not get further in a frame than it does at this speed, in meters a second.
const HAND_SPEED := 16.0

var _failed := false
# The body whose joints are watched, and the worst seen of each thing, with the pose.
var _watched: Array[Node3D] = []
var _worst := {}
var _sliding := 0  # How many are still at it.


func _initialize() -> void:
	create_timer(OVERALL_TIMEOUT_S * (5.0 if OS.get_environment("PART") in ["bumps", "limp"] else 1.0)).timeout.connect(func() -> void:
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
	if OS.get_environment("BODY") != "species":
		_check_sanitize()
		_check_parts()
	await _check_body(main)
	if not _failed and OS.get_environment("PART") == "rails":
		print("PASS: a species' body holds on by where the grip is, and reaches, grabs and pulls along rails, rings and ladders")
	elif not _failed and OS.get_environment("PART") == "bumps":
		print("PASS: two of a species who touch rock away and settle, their working hands stay put and nobody moves for it")
	elif not _failed and OS.get_environment("PART") == "limp":
		print("PASS: a blacked-out body goes limp within its joints' limits, stays out of the ship, comes to rest and wakes up without a jump")
	elif not _failed:
		print("PASS: %s" % ("a species' hands stay on target, its elbows and knees bend the right way and its eyes follow the look" \
			if OS.get_environment("BODY") == "species" else "looks are cleaned up, every part builds, working hands stay on target"))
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
	_check(not usual.has("species") and not look_script.random(usual).has("species"), "a look has a species by itself")
	for id: String in look_script.SPECIES:
		var alien: Dictionary = look_script.sanitize({"species": id})
		_check(alien == usual.merged({"species": id}), "sanitize lost the species %s: %s" % [id, alien])
		_check(look_script.describe(alien) == look_script.describe(usual) + ",species:" + id, "the log doesn't say %s" % id)
	for bad: Variant in ["kraken", "", "Moss", 1, null, ["moss"], {"moss": 1}]:
		_check(look_script.sanitize({"species": bad}) == usual, "the species %s got through" % [bad])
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
			_check(body.figure == null, "%s %s got a species' body" % [slot, id])
			body.free()
	for id: String in look_script.SPECIES:
		for slot: String in look_script.COLORS:
			for color: String in look_script.COLORS[slot]:
				var body: Node3D = body_script.new()
				body.set_look(usual.merged({"species": id, slot: color}, true))
				_check(body.figure != null and body.figure.head.get_child_count() > 0, "%s has no body or no head" % id)
				_check(_is_sound(body), "%s in %s has bad geometry" % [id, color])
				body.free()
	# Every pose of today's body has one for the suit too.
	var figure_script: GDScript = load("res://scripts/player/suit_figure.gd")
	for pose: String in body_script.POSES:
		_check(figure_script.POSES.has(pose), "the suit has no pose '%s'" % pose)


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
	if OS.get_environment("BODY") != "species":
		await _check_hands(main, mate, body, home)
		_check(body._harness.visible and body._jetpack.visible, "worn gear doesn't show")
		await _check_blackout(mate, body)
		return
	for species: String in load("res://scripts/player/crew_look.gd").SPECIES:
		print("  as %s:" % species)
		mate.look = mate.look.merged({"species": species}, true)
		mate._show_look()
		_watched = [body]
		_worst = {}
		process_frame.connect(_watch_joints)
		if OS.get_environment("PART") == "bumps":
			await _check_bumps(main, species, home)
			process_frame.disconnect(_watch_joints)
			_report_joints()
			continue
		if OS.get_environment("PART") == "limp":
			await _check_limp(main, mate, body, home)
			process_frame.disconnect(_watch_joints)
			_report_joints()
			continue
		if OS.get_environment("PART") == "rails":
			await _check_still_grips(mate, body, home)
			await _check_slides(main, home)
			process_frame.disconnect(_watch_joints)
			_report_joints()
			continue
		await _check_hands(main, mate, body, home)
		_check(body.figure._pack.visible and body.figure._pods.visible, "worn gear doesn't show")
		await _check_moving(mate, body, home)
		await _check_holding(main, mate, body, home)
		await _check_blackout(mate, body)
		process_frame.disconnect(_watch_joints)
		_report_joints()


## Hands on the ship, on a tank and on a docket. It ends in zero-g with the gear on.
func _check_hands(main: Node, mate: Node3D, body: Node3D, home: Vector3) -> void:
	mate.has_jetpack = false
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
			if t > 0.85 and body.figure:
				var arm: PackedVector3Array = body.figure.hands[mate._grip_hand].joints
				var length: float = (arm[0].distance_to(arm[1]) + arm[1].distance_to(arm[2])) / body.figure.ARM
				_check(length < 1.2, "an arm holding on at %s is %.2f times as long" % [offset, length])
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

	# Worn gear. It leaves the hand free for a docket.
	_hold(item, 3)
	await _check_docket(main, mate, body)

	mate.has_jetpack = true
	await create_timer(0.1).timeout


func _check_blackout(mate: Node3D, body: Node3D) -> void:
	mate.sync_gripping = false
	await create_timer(0.1).timeout
	_check(not body._closed, "eyes shut while awake")
	var air: Node = get_first_node_in_group("life_support")
	air._blackout_until_ms[2] = Time.get_ticks_msec() + 1000
	await create_timer(0.2).timeout
	_check(body._closed, "eyes open while blacked out")
	if body.figure:
		# With gravity on they end up lying on the floor, and not in it.
		root.get_node("GameState").request_gravity(true)
		air._blackout_until_ms[2] = Time.get_ticks_msec() + 1500
		await create_timer(1.4).timeout
		var low := INF
		var high := -INF
		# From the floor: the start points are a bit above it.
		var ray := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 0.5, body.global_position + Vector3.DOWN, 1)
		var ground: float = body.get_world_3d().direct_space_state.intersect_ray(ray).position.y
		for at in _skinned(body.figure):
			low = minf(low, at.y - ground)
			high = maxf(high, at.y - ground)
		_check(low > -0.06 and low < 0.05 and high < 1.0, "blacked out on the floor from %.2f to %.2f m" % [low, high])
		print("  blacked out from %.2f to %.2f m above the floor" % [low, high])
	await create_timer(0.3).timeout


## Everything that isn't done with a hand, and the eyes on the way.
func _check_moving(mate: Node3D, body: Node3D, home: Vector3) -> void:
	var state := root.get_node("GameState")
	mate.sync_position = home
	mate.sync_gripping = false
	for gravity: bool in [true, false]:
		state.request_gravity(gravity)
		for way: Vector3 in [Vector3.ZERO, Vector3(0, 0, -3), Vector3(3, 0, 0), Vector3(0, 0, 3)]:
			mate.sync_velocity = way
			await create_timer(0.7).timeout
	mate.sync_velocity = Vector3.ZERO
	mate.sync_free = true
	await create_timer(0.8).timeout
	mate.sync_free = false
	state.request_gravity(true)
	for turn: Vector3 in [Vector3(0, 0.6, 0), Vector3(0.5, 0, 0), Vector3(-0.6, -0.4, 0)]:
		mate.sync_head = Basis.from_euler(turn).get_rotation_quaternion()
		await create_timer(1.2).timeout
		var way: Vector3 = -mate._head.global_basis.z
		for eye: Vector3 in body.figure.head.gaze():
			_check(rad_to_deg(eye.angle_to(way)) < 8.0, "an eye looks %.0f degrees off" % rad_to_deg(eye.angle_to(way)))
	mate.sync_head = Quaternion.IDENTITY


## A hand on a control, and one on another player.
func _check_holding(main: Node, mate: Node3D, body: Node3D, home: Vector3) -> void:
	for item in get_nodes_in_group("items"):
		if item.net_holder == 2:
			item._host_change(0, 0, "", item.global_position, Quaternion.IDENTITY, Vector3.ZERO, 0)
	var worst := 0.0
	for control: Node3D in get_nodes_in_group("hand_controls"):
		# The host lets go for a player who isn't really there, so hold on every frame.
		var hold := func() -> void: control.holder = 2
		process_frame.connect(hold)
		# In front of it, or at the near edge of a desk, facing it as they must to hold it.
		var out: Vector3 = control.global_basis.z if absf(control.global_basis.z.y) < 0.7 else -control.global_basis.y
		out = Vector3(out.x, 0, out.z).normalized()
		mate.sync_position = control.global_position + out * 0.55
		# On the deck under it: aboard the Jerry-Rig v2 they're on both.
		var down := PhysicsRayQueryParameters3D.create(Vector3(mate.sync_position.x, control.global_position.y, mate.sync_position.z),
			Vector3(mate.sync_position.x, control.global_position.y - 3.0, mate.sync_position.z), 1)
		var floor_hit := mate.get_world_3d().direct_space_state.intersect_ray(down)
		mate.sync_position.y = floor_hit.position.y if floor_hit else home.y
		mate.sync_yaw = atan2(out.x, out.z)
		await create_timer(0.8).timeout
		_check(body.reach.has(&"hand_r"), "no hand on %s" % control.name)
		worst = maxf(worst, body.limb_position(&"hand_r").distance_to(control.hand_place()))
		process_frame.disconnect(hold)
		control.holder = 0
		await create_timer(0.1).timeout
		_check(not body.reach.has(&"hand_r"), "the hand stays on %s with nobody holding it" % control.name)
	_check(worst <= PALM_TOLERANCE, "the hand was %.3f m off a control" % worst)
	print("  hand on %d controls at most %.4f m off" % [get_nodes_in_group("hand_controls").size(), worst])

	root.get_node("GameState").request_gravity(false)
	var other: Node3D = main.get_node("Players/1")
	worst = 0.0
	mate.grab.target = 1
	for around: Vector3 in [Vector3(0, 0, 0.9), Vector3(0.7, 0.3, 0), Vector3(-0.5, -0.4, -0.6)]:
		mate.sync_position = other.global_position + around
		mate.sync_yaw = atan2(around.x, around.z)
		await create_timer(0.6).timeout
		if body.reach.has(&"hand_r"):
			worst = maxf(worst, body.limb_position(&"hand_r").distance_to(body.reach[&"hand_r"]))
		else:
			_check(false, "no hand on the crewmate")
	mate.grab.target = 0
	mate.sync_yaw = 0.0
	mate.sync_position = home
	_check(worst <= PALM_TOLERANCE, "the hand was %.3f m off the crewmate" % worst)
	print("  hand on a crewmate at most %.4f m off" % worst)


## A rail of its own, away from the ship's.
func _add_rail(at: Vector3, turn: Vector3, long: float) -> Node3D:
	var rail: Node3D = load("res://scenes/ship/grip_rail.tscn").instantiate()
	rail.length = long
	rail.position = at
	rail.rotation = turn
	root.add_child(rail)
	return rail


## Holding on overhead, beside, below and in front: the hand on the grip point, and no two alike.
func _check_still_grips(mate: Node3D, body: Node3D, home: Vector3) -> void:
	root.get_node("GameState").request_gravity(false)
	var far := home + Vector3(0, 60, 0)
	var looks := {}
	var worst := 0.0
	for grip: Array in [["overhead", Vector3(-0.1, 2.3, -0.1), PI / 2.0], ["beside", Vector3(0.7, 1.45, -0.1), 0.0],
			["below", Vector3(0.1, 0.95, -0.3), PI / 2.0], ["in front", Vector3(0.1, 1.6, -0.7), PI / 2.0]]:
		mate.sync_gripping = false
		mate.sync_position = far
		mate.sync_velocity = Vector3.ZERO
		await create_timer(0.1).timeout
		var rail := _add_rail(far + grip[1], Vector3(0, 0, grip[2]) if grip[2] else Vector3(PI / 2.0, 0, 0), 2.0)
		await physics_frame
		await physics_frame
		mate.sync_grip_point = rail.closest_point(far + Vector3(0, 1.6, 0))
		mate.sync_gripping = true
		await create_timer(1.8).timeout
		worst = maxf(worst, body.limb_position(mate._grip_hand).distance_to(mate.sync_grip_point))
		_check(mate._hold.closed and mate._hold.rail == rail, "no fist on the rail %s" % grip[0])
		looks[grip[0]] = body.global_transform.affine_inverse() * (body.limb_position(&"foot_r") + body.limb_position(&"foot_l")) / 2.0
		rail.free()
	_check(worst <= PALM_TOLERANCE, "a hand at rest was %.3f m off its grip point" % worst)
	var nearest := INF
	for a: String in looks:
		for b: String in looks:
			if a < b:
				nearest = minf(nearest, looks[a].distance_to(looks[b]))
	_check(nearest > 0.12, "two ways to hold on look alike: the feet are %.2f m apart: %s" % [nearest, looks])
	print("  still grips at most %.4f m off, the feet at least %.2f m apart" % [worst, nearest])
	mate.sync_gripping = false


## Along a rail, round a ring and up and down a ladder, both ways and with stops partway, with
## and without an item, and with positions that come late: a closed fist is on the rail and
## stays where it is, only the short reach is without one, no hand jumps, and every stop ends
## on the grip point.
func _check_slides(main: Node, home: Vector3) -> void:
	var state := root.get_node("GameState")
	var tanks := get_nodes_in_group("items").filter(func(i: Node) -> bool: return i.item_type == &"air_tank")
	var free := range(2, 7)
	for id: int in free:
		if not main.has_node("Players/%d" % id):
			main._spawn_player(id)
	await process_frame
	for kinds: Array in [["ladder", "ladder by an upright", "ladder with a tank"], ["rail", "ring", "ladder in zero-g", "rail with a tank", "rail, late"]]:
		state.request_gravity(kinds[0] == "ladder")
		_sliding = kinds.size()
		for i in kinds.size():
			var mate: Node3D = main.get_node("Players/%d" % free[i])
			mate.look = mate.look.merged({"species": load("res://scripts/player/crew_look.gd").SPECIES.keys()[0]}, true)
			mate._show_look()
			_watched.append(mate.get_node("Body/CrewBody"))
			var tank: Node = tanks[0] if kinds[i].contains("tank") else null
			_slide_one(mate, home + Vector3(0, 60, 30 * i), kinds[i], tank)
		while _sliding > 0:
			await process_frame
		_watched = _watched.slice(0, 1)
	state.request_gravity(false)


func _slide_one(mate: Node3D, far: Vector3, kind: String, tank: Node) -> void:
	mate.sync_gripping = false
	mate.sync_position = far
	mate.sync_velocity = Vector3.ZERO
	mate.sync_yaw = 0.0
	if tank:
		tank._host_change(1, mate.peer_id(), "", far, Quaternion.IDENTITY, Vector3.ZERO, 0)
	var rail: Node3D
	if kind.begins_with("ladder"):
		rail = _add_rail(far + Vector3(-0.3, 4.0, -0.62), Vector3(0, PI / 2.0, 0), 12.0)
		rail.rungs = 39
		rail.rung_reach = 0.3
		# With a hidden rail round it, as the ships' ladders have.
		var catch: Node3D = rail.duplicate()
		catch.rungs = 0
		catch.blocks_bodies = false
		catch.catch_radius = 0.3
		root.add_child(catch)
		rail.tree_exiting.connect(catch.queue_free)
		if not kind.contains("upright"):
			catch.position.x += 0.3  # And one down the middle, where players hold on.
			catch.visible = false
	elif kind == "ring":
		rail = _add_rail(far + Vector3(0, 1.75, -1.6), Vector3.ZERO, 1.0)
		rail.ring_radius = 0.95
	else:
		rail = _add_rail(far + Vector3(0, 1.95, -0.6), Vector3(0, 0, PI / 2.0), 14.0)
	await create_timer(0.15).timeout
	await _slide(mate, mate.get_node("Body/CrewBody"), rail, far, kind)
	mate.sync_gripping = false
	mate.sync_velocity = Vector3.ZERO
	mate.sync_yaw = 0.0
	if tank:
		tank._host_change(0, 0, "", far, Quaternion.IDENTITY, Vector3.ZERO, 0)
	rail.free()
	_sliding -= 1


func _slide(mate: Node3D, body: Node3D, rail: Node3D, far: Vector3, kind: String) -> void:
	var hold: RefCounted = mate._hold
	var late := kind.ends_with("late")
	var up := kind.begins_with("ladder")
	var ring := kind == "ring"
	# Down a ladder's middle there's a hidden rail, and hands hold the rungs.
	var middle := up and not kind.contains("upright")
	var first := rail.position + Vector3(0.1, rail.rung_start - 6.0, 0)
	var at_rest := 0.181 if middle else PALM_TOLERANCE
	var way := 0.0
	var pace := 0.0
	var off := 0.0
	var crept := 0.0
	var fastest := 0.0
	var off_rail := 0.0
	var ended := 0.0
	var grabs := 0
	var swaps := 0
	var fist := Vector3.INF
	var was := {}
	var before := {}
	var last_hand: StringName = &""
	var stepped := {}
	var open_s := 0.0
	var next_sample := 0.0
	var clock := 0.0
	# Speed and seconds: off, a stop partway, on at full speed, back, slowly on, and a stop.
	for leg: Array in [[0.0, 0.6], [2.0, 0.9], [0.0, 0.9], [3.0, 0.9], [-3.0, 1.3], [0.4, 1.2], [0.0, 1.0]]:
		var left: float = leg[1]
		while left > 0.0:
			await process_frame
			var delta := root.get_process_delta_time()
			left -= delta
			clock += delta
			# What was drawn in the last frame, and then where they are in this one.
			var hand: StringName = mate._grip_hand
			var palm: Vector3 = body.limb_position(hand) if hand != &"" else Vector3.INF
			if clock > 0.6 and hand != &"":
				if hold.closed:
					var on: Vector3 = rail.closest_point(palm)
					if middle:
						on = palm.clamp(first, first + Vector3(0.4, 12, 0))
						on.y = first.y + roundf((palm.y - first.y) / rail.rung_spacing) * rail.rung_spacing
						on.z = first.z
					off = maxf(off, palm.distance_to(on))
					if fist.is_finite():
						crept = maxf(crept, palm.distance_to(fist))
					else:
						fist = palm
						grabs += 1
					off_rail = 0.0
				else:
					fist = Vector3.INF
					off_rail += delta
					open_s = maxf(open_s, off_rail)
				if last_hand != &"" and hand != last_hand:
					swaps += 1
				last_hand = hand
				for id: StringName in [&"hand_r", &"hand_l"]:
					var now: Vector3 = body.global_transform.affine_inverse() * body.limb_position(id)
					if before.has(id):
						fastest = maxf(fastest, now.distance_to(before[id]) - HAND_SPEED * maxf(delta, was.delta))
					before[id] = now
				was.delta = delta
				if kind.contains("tank"):
					_check(hand == &"hand_l", "%s: the hand with the tank holds the rail" % kind)
					off = maxf(off, body.limb_position(&"hand_r").distance_to(body.reach[&"hand_r"]))
				for id: StringName in body.steps:
					# On a rung whenever it isn't between two.
					var on: float = (body.limb_position(id).y - (rail.position.y - 6.0 + rail.rung_start) - hold.ON_RUNG) / rail.rung_spacing
					if absf(on - roundf(on)) < 0.05:
						stepped[[id, roundi(on)]] = true
			# As _grip_move() does: the velocity follows, and the grip is what's nearest the eyes.
			pace = lerpf(pace, leg[0], 1.0 - exp(-8.0 * delta))
			way += pace * delta
			if not late or clock >= next_sample:
				# Late ones come in uneven bunches, up to 0.15 s apart.
				next_sample = clock + [0.03, 0.15, 0.05, 0.1][int(clock * 7.0) % 4]
				var at := far + (Vector3.UP if up else Vector3.RIGHT) * way
				var speed := (Vector3.UP if up else Vector3.RIGHT) * pace
				if ring:
					var turn := Basis(Vector3.UP, way / 0.95)
					at = far + Vector3(0, 0, -1.6) + turn * Vector3(0, 0, 1.6)
					speed = turn * Vector3(pace * 1.6 / 0.95, 0, 0)
					mate.sync_yaw = wrapf(way / 0.95, -PI, PI)
				mate.sync_position = at
				mate.sync_velocity = speed
				mate.sync_grip_point = rail.closest_point(at + Vector3(0, 1.6, 0)) + (Vector3(0.3, 0, 0) if middle else Vector3.ZERO)
				mate.sync_gripping = true
		if leg[0] == 0.0:
			# After a slow frame the body eases in for a bit longer.
			var more := 1.0
			while more > 0.0 and (not hold.closed or body.limb_position(mate._grip_hand).distance_to(mate.sync_grip_point) > at_rest):
				await process_frame
				more -= root.get_process_delta_time()
			fist = Vector3.INF
			before.clear()
			ended = maxf(ended, body.limb_position(mate._grip_hand).distance_to(mate.sync_grip_point))
			_check(hold.closed, "%s: no closed fist after a stop" % kind)
	print("  %s: fist %.4f m off, crept %.4f, stopped %.4f from the grip point, %d grabs, %d changes of hand, off for %.2f s at most, %d steps" % [
		kind, off, crept, ended, grabs, swaps, open_s, stepped.size()])
	_check(off <= PALM_TOLERANCE, "%s: a closed fist was %.3f m off" % [kind, off])
	_check(crept <= 0.005, "%s: a closed fist slid %.3f m along" % [kind, crept])
	_check(ended <= at_rest, "%s: a stop ended %.3f m off the grip point" % [kind, ended])
	_check(fastest <= 0.02, "%s: a hand jumped %.3f m" % [kind, fastest])
	_check(grabs >= 6 and grabs <= 20, "%s: %d grabs" % [kind, grabs])
	_check(open_s < 0.35, "%s: no hand on the rail for %.2f s" % [kind, open_s])
	_check(swaps <= 4, "%s: hands changed %d times" % [kind, swaps])
	if kind.begins_with("ladder"):
		if kind.contains("zero-g"):
			_check(stepped.is_empty(), "feet on the rungs in zero-g")
		else:
			_check(stepped.size() >= 8, "%s: only %d steps on the rungs" % [kind, stepped.size()])


## Two crewmates touching, on foot and in zero-g. Players 2 and 3 are moved by hand.
func _check_bumps(main: Node, species: String, home: Vector3) -> void:
	var state := root.get_node("GameState")
	if not main.has_node("Players/3"):
		main._spawn_player(3)
	await process_frame
	var pair: Array[Node3D] = [main.get_node("Players/2"), main.get_node("Players/3")]
	pair[1].look = pair[1].look.merged({"species": species}, true)
	pair[1]._show_look()
	_watched = [pair[0].get_node("Body/CrewBody"), pair[1].get_node("Body/CrewBody")]
	var far := home + Vector3(0, 60, 0)
	for gravity: bool in [true, false]:
		state.request_gravity(gravity)
		var where := "on foot" if gravity else "in zero-g"
		var peaks: Array[float] = []
		for speed: float in [0.8, 1.8, 3.2, 5.0]:
			var with := await _run_together(pair, far, speed, 0.05, true)
			var without := await _run_together(pair, far, speed, 0.05, false)
			var least := INF
			for i in 2:
				_check(with.counts[i] == 1, "%s at %.1f m/s, one reacted %d times" % [where, speed, with.counts[i]])
				_check(without.counts[i] == 0, "a body without a CrewBump reacted")
				var away := 0.0
				var leaned := 0.0
				var rest := 0.0
				# How far limbs still move, which is what they do floating about without a bump.
				var limbs := _limbs_move(with.frames, i, with.touched + 60) - _limbs_move(without.frames, i, with.touched + 60)
				for f in with.frames.size():
					var a: Dictionary = with.frames[f][i]
					var b: Dictionary = without.frames[f][i]
					var out: Vector3 = Vector3.LEFT if i == 0 else Vector3.RIGHT
					var moved: Vector3 = a.neck - b.neck
					away = maxf(away, moved.dot(out))
					leaned = maxf(leaned, (a.up - b.up).dot(out))
					if f >= with.touched + 60:
						rest = maxf(rest, moved.length())
					if gravity:
						# The stride itself lifts them a bit.
						_check(minf(a.limbs[2].y, a.limbs[3].y) - maxf(minf(b.limbs[2].y, b.limbs[3].y), far.y + 0.1) < 0.02, "%s: no foot on the floor" % where)
				_check(away > 0.004 and leaned > 0.004, "%s at %.1f m/s, one moved %.3f m away and leaned %.3f" % [where, speed, away, leaned])
				_check(rest < 0.005 and limbs < 0.025, "%s at %.1f m/s, still %.3f m off a second later, limbs moving %.3f" % [where, speed, rest, limbs])
				_check(with.braced[i] or speed < 1.0, "%s at %.1f m/s, no hand between the two" % [where, speed])
				least = minf(least, away)
			peaks.append(least)
		_check(peaks[1] > peaks[0] * 1.3 and peaks[2] > peaks[1] * 1.3, "%s, a faster bump isn't more: %s" % [where, peaks])
		_check(absf(peaks[3] / peaks[2] - 1.0) < 0.12, "%s, there's no limit: %s" % [where, peaks])
		print("  bumps %s: %s m away" % [where, ", ".join(peaks.map(func(p: float) -> String: return "%.3f" % p))])

		# A brush turns the shoulders and hardly rocks.
		var brush := await _run_together(pair, far, 2.5, 0.5, true, true)
		var plain := await _run_together(pair, far, 2.5, 0.5, false, true)
		if gravity:
			for i in 2:
				var turned := 0.0
				var away := 0.0
				for f in brush.frames.size():
					turned = maxf(turned, rad_to_deg(brush.frames[f][i].front.angle_to(plain.frames[f][i].front)))
					away = maxf(away, brush.frames[f][i].up.angle_to(plain.frames[f][i].up))
				_check(turned > 20.0 and turned < 70.0, "a brush turned the shoulders by %.0f degrees" % turned)
				_check(rad_to_deg(away) < 10.0, "a brush rocked one by %.0f degrees" % rad_to_deg(away))
				print("  a brush turns the shoulders by %.0f degrees" % turned)

		# Standing close, with places that tremble a little.
		var counts := pair.map(func(mate: Node3D) -> int: return mate._bump.count)
		var most := 0.0
		for f in 120:
			for i in 2:
				_put_bumper(pair[i], far, i, 0.68 + 0.02 * sin(f * 0.9), 0.05, 0.1 * cos(f * 0.9))
			await process_frame
			if f > 60:
				for mate in pair:
					most = maxf(most, mate._bump.push.position.length() + mate._bump.twist.position.length() + mate._bump.brace)
		_check(counts == pair.map(func(mate: Node3D) -> int: return mate._bump.count), "%s, standing close is a bump" % where)
		_check(most < 0.001, "%s, two who stand close don't stay calm: %.4f" % [where, most])

	# Free hands keep out of someone's torso.
	var inside := {}
	for on: bool in [false, true]:
		await _run_together(pair, far, 0.0, 0.0, on)
		for f in 90:
			for i in 2:
				_put_bumper(pair[i], far, i, 0.3, 0.45, 0.0)
			await process_frame
		inside[on] = INF
		for i in 2:
			for id: StringName in [&"hand_r", &"hand_l"]:
				var wrist: Vector3 = _watched[i].figure.to_global(_watched[i].figure.hands[id].joints[2])
				var other: Node3D = pair[1 - i]
				inside[on] = minf(inside[on], wrist.distance_to(Geometry3D.get_closest_point_to_segment(wrist,
					other._on_body(other.TORSO_LOW), other._on_body(other.TORSO_HIGH))))
	_check(inside[true] > 0.2 and inside[true] > inside[false] + 0.02, "hands %.2f m from the middle of a torso, %.2f without giving way" % [inside[true], inside[false]])
	print("  free hands %.2f m from the middle of a torso, %.2f without giving way" % [inside[true], inside[false]])

	await _check_busy_bumps(main, pair, far)
	await _check_same_end(main, pair, far, home)


func _limbs_move(frames: Array, i: int, from: int) -> float:
	var most := 0.0
	for f in range(from, frames.size()):
		for k in 4:
			most = maxf(most, frames[f][i].limbs[k].distance_to(frames[from][i].limbs[k]))
	return most


## Puts one of the two on their side of the middle, facing the other, `gap` apart along the way.
func _put_bumper(mate: Node3D, far: Vector3, i: int, gap: float, miss: float, speed: float) -> void:
	var s := -1.0 if i == 0 else 1.0
	mate.sync_position = far + Vector3(s * gap / 2.0, 0, s * miss / 2.0)
	mate.sync_velocity = Vector3(-s * speed, 0, 0)
	mate.sync_yaw = s * PI / 2.0
	# As if it had come long ago, so that they're drawn just there.
	mate.global_position = mate.sync_position
	mate._placed = mate.sync_position
	mate._slip = Vector3.ZERO
	mate.rotation.y = mate.sync_yaw


## Has the two come together at `speed` each and stop, or go on past each other, and returns
## what was drawn in each frame. Without `react` their bodies don't know of each other.
func _run_together(pair: Array[Node3D], far: Vector3, speed: float, miss: float, react: bool, past := false, each := Callable()) -> Dictionary:
	const DELTA := 1.0 / 60.0
	var out := {"frames": [], "touched": 0, "counts": [0, 0], "braced": [false, false]}
	for i in 2:
		_put_bumper(pair[i], far, i, 0.7 + speed * 1.0, miss, 0.0)
		pair[i]._bump.clear()
		_watched[i].bump = pair[i]._bump if react else null
		_watched[i]._time = 0.0
		_watched[i]._phase = 1.0 + i
		_watched[i].stride_size = 0.0
	for f in 30:
		await process_frame
	var before := pair.map(func(mate: Node3D) -> int: return mate._bump.count)
	for i in 2:
		_watched[i]._time = 0.0
		_watched[i].settle()
	var gap := 0.7 + speed * 1.0
	var pace := speed
	for f in 150:
		if gap < 0.7 and out.touched == 0:
			out.touched = f
		if not past and gap < 0.62:
			pace = lerpf(pace, 0.0, 0.4)
		for i in 2:
			_put_bumper(pair[i], far, i, gap, miss, pace)
		gap -= 2.0 * pace * DELTA
		await process_frame
		var now := []
		for i in 2:
			var figure: Node3D = _watched[i].figure
			var neck: Transform3D = figure.global_transform * figure._chest
			now.append({"neck": neck.origin, "up": neck.basis.y, "front": neck.basis.z, "limbs": [&"hand_r", &"hand_l", &"foot_r", &"foot_l"].map(
				func(id: StringName) -> Vector3: return figure.to_global((figure.hands if figure.hands.has(id) else figure.feet)[id].joints[2]))})
			var ahead := Vector3.RIGHT if i == 0 else Vector3.LEFT
			for k in 2:
				var hand: Vector3 = now[i].limbs[k] - pair[i].global_position
				if out.touched == 0 and hand.y > 1.1 and hand.dot(ahead) > 0.25:
					out.braced[i] = true
		out.frames.append(now)
		if each.is_valid():
			each.call()
	if not react:
		out.counts = [0, 0]
	else:
		for i in 2:
			out.counts[i] = pair[i]._bump.count - before[i]
	return out


## Working hands through a bump, and those who don't react.
func _check_busy_bumps(main: Node, pair: Array[Node3D], far: Vector3) -> void:
	var state := root.get_node("GameState")
	var tank: Node = get_nodes_in_group("items").filter(func(i: Node) -> bool: return i.item_type == &"air_tank")[0]
	for gravity: bool in [false, true]:
		state.request_gravity(gravity)
		for grip: Vector3 in [Vector3(0.3, 1.9, -0.4), Vector3(0.05, 2.35, 0.2), Vector3(-0.3, 1.3, 0.6), Vector3(0.5, 0.9, 0.2)]:
			_hold(tank, 1)
			for i in 2:
				_put_bumper(pair[i], far, i, 6.7, 0.05, 0.0)
			pair[0].sync_grip_point = pair[0].sync_position + grip
			pair[0].sync_gripping = true
			await create_timer(0.6).timeout
			# The first holds on and keeps still, and the other runs into them.
			var still: Vector3 = pair[0].sync_position
			var worst := [0.0]
			var count: int = pair[0]._bump.count
			var gap := 3.0
			for f in 110:
				_put_bumper(pair[1], far, 1, 0.0, 0.05, 0.0)
				pair[1].sync_position = still + Vector3(gap, 0, 0.05)
				pair[1].global_position = pair[1].sync_position
				pair[1]._placed = pair[1].sync_position
				pair[1].sync_velocity = Vector3(-6.0 if gap > 0.6 else 0.0, 0, 0)
				gap += pair[1].sync_velocity.x / 60.0
				await process_frame
				var body := _watched[0]
				_check(body.reach.has(&"hand_l") and body.reach.has(&"hand_r"), "a working hand let go in a bump")
				for id: StringName in body.reach:
					worst[0] = maxf(worst[0], body.limb_position(id).distance_to(body.reach[id]))
			_check(pair[0]._bump.count == count + 1, "one who holds on doesn't feel a bump")
			_check(worst[0] <= PALM_TOLERANCE, "a bump took a working hand %.3f m off its target" % worst[0])
			print("  working hands at most %.4f m off in a bump, gripping at %s" % [worst[0], grip])
			pair[0].sync_gripping = false
	_host_drop(tank, far)

	# Two who hold each other, and one who's blacked out.
	state.request_gravity(false)
	await create_timer(0.2).timeout
	pair[0].grab.target = 3
	var linked := await _run_together(pair, far, 2.0, 0.05, true)
	_check(linked.counts == [0, 0], "two who hold each other bumped: %s" % [linked.counts])
	pair[0].grab.target = 0
	for gravity: bool in [false, true]:
		state.request_gravity(gravity)
		var air: Node = get_first_node_in_group("life_support")
		air._blackout_until_ms[2] = Time.get_ticks_msec() + 60000
		var out := await _run_together(pair, far, 2.0, 0.05, true)
		air._blackout_until_ms[2] = 0
		_check(out.counts == [0, 0 if gravity else 1], "with one blacked out, %s reacted" % [out.counts])


func _host_drop(item: Node, at: Vector3) -> void:
	item._host_change(0, 0, "", at + Vector3(0, 0, 20), Quaternion.IDENTITY, Vector3.ZERO, 0)


## Nothing a player's movement, aim or messages come from is touched, and someone who walks
## into a crewmate ends in the same place whether bodies react or not.
func _check_same_end(main: Node, pair: Array[Node3D], far: Vector3, home: Vector3) -> void:
	var walker: Node3D = main.get_node("Players/1")
	var known := func(mate: Node3D) -> Array:
		return [mate.global_transform, mate.velocity, mate._head.transform, mate._body.transform, mate._camera.transform, mate._camera.h_offset, mate._camera.v_offset,
			mate.sync_position, mate.sync_velocity, mate.sync_yaw, mate.sync_head, mate.sync_gripping, mate.sync_grip_point, mate.sync_tow]
	var check := func() -> void:
		for mate in pair + [walker]:
			if mate._crew.is_built():
				var before := pair.map(known) + [known.call(walker)]
				mate._feel_bumps(0.0)
				_check(before == pair.map(known) + [known.call(walker)], "a bump changed where a player is or looks")
	root.get_node("GameState").request_gravity(true)
	await _run_together(pair, far, 3.0, 0.05, true, false, check)
	var ends := {}
	var today: Dictionary = pair[0].look.duplicate()
	today.erase("species")
	var moss: Dictionary = pair[0].look
	for kind: String in ["reacts", "doesn't", "today's"]:
		pair[0].look = today if kind == "today's" else moss
		pair[0]._show_look()
		_watched[0].bump = null if kind == "doesn't" else pair[0]._bump
		pair[0]._bump.clear()
		_put_bumper(pair[1], far, 1, 20.0, 0.0, 0.0)
		walker._bot_aim(home, 0.0)
		var stand := home + Vector3(0.1, 0, -1.6)
		var count: int = pair[0]._bump.count
		for f in 90:
			if f == 30:
				Input.action_press("move_forward")
			elif f == 55:
				Input.action_release("move_forward")
			pair[0].sync_position = stand
			pair[0].sync_velocity = Vector3.ZERO
			pair[0].global_position = stand
			pair[0]._placed = stand
			await process_frame
		_check((pair[0]._bump.count > count) == (kind != "today's"), "%s: %d bumps" % [kind, pair[0]._bump.count - count])
		ends[kind] = walker.global_position
	pair[0].look = moss
	pair[0]._show_look()
	_check(ends["reacts"].distance_to(home) > 1.0, "the walker didn't get anywhere: %s" % ends)
	for kind: String in ends:
		_check(ends[kind].distance_to(ends["doesn't"]) < 0.001, "who walks into someone ends elsewhere: %s" % ends)
	print("  a walker ends at %s with the reaction and at %s without" % [ends["reacts"], ends["doesn't"]])


# --- Blackouts ------------------------------------------------------------------------------

## What's drawn keeps to SuitLimp's limits exactly, so this is for rounding.
const LIMP_SLACK := 0.02
## How far a joint moves in a frame at the most, falling or getting up.
const LIMP_STEP := 0.32
## A limb may cut this much off a corner, and be this deep in something.
const LIMP_CORNER := 0.16
const LIMP_DEEP := 0.03

var _limp_was := PackedVector3Array()
var _limp_seen := {}


func _black_out(mate: Node3D, on: bool) -> void:
	var air: Node = get_first_node_in_group("life_support")
	if on:
		# --fixed-fps runs faster than the clock that counts.
		air._blackout_until_ms[mate.peer_id()] = Time.get_ticks_msec() + 1000000
	else:
		air._blackout_until_ms[mate.peer_id()] = 0


## Puts a crewmate somewhere at once, as if they had been there for long.
func _put_mate(mate: Node3D, at: Vector3, speed := Vector3.ZERO) -> void:
	mate.sync_position = at
	mate.sync_velocity = speed
	mate.global_position = at
	mate._placed = at
	mate._slip = Vector3.ZERO
	mate._sample_ms = Time.get_ticks_msec()


## Where someone fits whose chest is about `far` from `point`, with nothing between.
func _room_by(mate: Node3D, point: Vector3, far: float, down: float) -> Vector3:
	var space := mate.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = CapsuleShape3D.new()
	query.shape.radius = 0.33
	query.shape.height = 1.76
	query.collision_mask = 1
	for i in 16:
		var at := point + Basis(Vector3.UP, i * TAU / 16.0) * Vector3(0, -down, far)
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.92)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * down, point.move_toward(at + Vector3.UP * down, 0.08), 1)
		if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(ray).is_empty():
			return at
	_check(false, "nobody fits by %s" % point)
	return point


## Blackouts standing, running, on a rail, on a ladder and drifting, then what may happen
## during one.
func _check_limp(main: Node, mate: Node3D, body: Node3D, home: Vector3) -> void:
	var state := root.get_node("GameState")
	var rails := main.get_node("World/Rails")
	var at := _limp_places(main, rails)
	var bridge: Vector3 = at.bridge
	var hall: Vector3 = at.hall
	var ladder: Vector3 = at.ladder
	var ceiling: Vector3 = at.ceiling
	var port: Vector3 = at.port
	for gravity: bool in [true, false]:
		state.request_gravity(gravity)
		var places := [["standing", home, Vector3.ZERO, null], ["standing in the hall", hall, Vector3.ZERO, null],
			["on a ladder", _room_by(mate, ladder, 0.62, 1.3), Vector3.ZERO, ladder],
			["on a rail", _room_by(mate, port, 0.6, minf(1.2, port.y - 0.01)) if gravity else _room_by(mate, ceiling + Vector3.DOWN * 0.3, 0.3, 1.75), Vector3.ZERO, port if gravity else ceiling]]
		for way: Vector3 in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
			places.append(["running" if gravity else "drifting", home if way.z else hall, way * (5.0 if gravity else 2.0), null])
		for place: Array in places:
			await _black_out_at(mate, body, place, gravity, bridge)
	await _check_limp_changes(main, mate, body, home, hall, bridge)


## Where the blackouts happen on the ship it's on: an open hall, a bridge to be moved to,
## the middle of a ladder, and a rail overhead and one on the port side of a passage.
func _limp_places(main: Node, rails: Node) -> Dictionary:
	var hall := Vector3(0, 0.1, -2.0)
	if not main.has_node("World/Doors"):
		return {"hall": hall, "bridge": main.find_child("Spawn4", true, false).global_position,
			"ladder": (rails.get_node("LadderLeft").global_position + rails.get_node("LadderRight").global_position) / 2.0,
			"ceiling": rails.get_node("CorridorRailCeiling").global_position,
			"port": rails.get_node("CorridorRailPort").global_position}
	# The port passage of the main deck: its highest rail, and a low one on its hull side.
	var passage := rails.get_children().filter(func(rail: Node3D) -> bool:
		var at := rail.global_position
		return at.x < -3.9 and at.x > -5.65 and at.y < 3.2 and absf(at.z) < 7.0)
	passage.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.y > b.global_position.y)
	_check(passage.size() > 1, "no rails in the port passage")
	var low := passage.filter(func(rail: Node3D) -> bool: return rail.global_position.y < 1.8 and rail.global_position.x < -5.0)
	return {"hall": hall, "bridge": Vector3(0, V2Layout.data.floors.crew + 0.05, -18.5),
		"ladder": (rails.get_node("LadderHoldPort").global_position + rails.get_node("LadderHoldStarboard").global_position) / 2.0,
		"ceiling": passage[0].global_position,
		"port": low[0].global_position if low else passage[-1].global_position}


func _black_out_at(mate: Node3D, body: Node3D, place: Array, gravity: bool, bridge: Vector3) -> void:
	var what := "%s, %s" % [place[0], "with gravity" if gravity else "in zero-g"]
	_limp_was.clear()
	_limp_seen = {}
	mate.sync_yaw = atan2(-place[2].x, -place[2].z) if place[2] != Vector3.ZERO else 0.7
	mate.sync_gripping = place[3] != null
	if place[3] != null:
		mate.sync_grip_point = place[3]
		var to: Vector3 = place[3] - place[1]
		mate.sync_yaw = atan2(-to.x, -to.z)
	for f in 45:
		# The last bit of a run, which ends there.
		_put_mate(mate, place[1] + place[2] * minf(f - 44, 0.0) / 60.0 * 0.4, place[2])
		mate.sync_position = mate.global_position
		await process_frame
	mate.sync_gripping = false
	_put_mate(mate, place[1])
	_black_out(mate, true)
	await _watch_limp(mate, body, what, 150, gravity)
	if gravity:
		_check(_limp_seen.still, "%s: not at rest after 2.5 s, still moving at %.2f m/s" % [what, _limp_seen.speed])
	else:
		_check(_limp_seen.turned > 20.0 and _limp_seen.turned < 400.0, "%s: it turned by %.0f degrees" % [what, _limp_seen.turned])
	print("  %s: at most %.2f m from the player, %.2f m in a frame, %.3f m deep, %.2f rad past a limit, turned %.0f degrees" % [
		what, _limp_seen.off, _limp_seen.step, _limp_seen.deep, _limp_seen.past, _limp_seen.turned])

	# Off to the bridge, as Player does it, where it falls again.
	mate.sync_yaw = 0.0
	_put_mate(mate, bridge)
	_limp_was.clear()
	await process_frame
	await process_frame
	_check(body.figure.limp != null and body.figure.limp.age < 0.1, "%s: moved to the bridge, it didn't go limp again" % what)
	_check(body.figure.limp.points[5].y > bridge.y + 1.2, "%s: on the bridge it doesn't start upright" % what)
	await _watch_limp(mate, body, what + ", on the bridge", 120, gravity)
	await _wake(mate, body, what)


## Runs `frames` of a blackout and checks each of them.
func _watch_limp(mate: Node3D, body: Node3D, what: String, frames: int, gravity: bool) -> void:
	_limp_seen = {"off": 0.0, "step": 0.0, "deep": 0.0, "past": 0.0, "turned": 0.0, "still": false, "speed": 0.0}
	var turn: Variant = null
	for f in frames:
		await process_frame
		if f < 2:
			continue
		var figure: Node3D = body.figure
		_check(figure.limp != null, "%s: not limp" % what)
		if figure.limp == null:
			return
		var now := _limp_joints(figure)
		var middle: Vector3 = mate.global_position + Vector3.UP * 0.95
		_check(_all_finite(now), "%s: a joint is nowhere" % what)
		_limp_seen.off = maxf(_limp_seen.off, now[0].distance_to(middle))
		_step_from(now, what)
		if figure._change >= 1.0:
			_limp_seen.past = maxf(_limp_seen.past, _past_limits(figure))
			_limp_seen.deep = maxf(_limp_seen.deep, _in_the_ship(mate, middle, now))
		var chest: Quaternion = (figure.global_transform * figure._chest).basis.get_rotation_quaternion()
		if turn != null:
			_limp_seen.turned += rad_to_deg(2.0 * acos(minf(absf(chest.dot(turn)), 1.0)))
		turn = chest
	_limp_seen.still = _limp_seen.speed < 0.02
	_check(_limp_seen.off < 1.0, "%s: the hips are %.2f m from the player's middle" % [what, _limp_seen.off])
	_check(_limp_seen.step < LIMP_STEP, "%s: a joint jumped %.2f m" % [what, _limp_seen.step])
	_check(_limp_seen.past < LIMP_SLACK, "%s: a joint is %.2f rad past its limit" % [what, _limp_seen.past])
	_check(_limp_seen.deep < LIMP_DEEP, "%s: a bone is %.3f m in the ship" % [what, _limp_seen.deep])
	_check(gravity or not body.figure.limp.asleep, "%s: it stopped drifting" % what)


func _all_finite(points: PackedVector3Array) -> bool:
	for point in points:
		if not point.is_finite():
			return false
	return true


## Notes how far the joints went since the last frame, and how fast the last of them does.
func _step_from(now: PackedVector3Array, _what: String) -> void:
	if not _limp_was.is_empty():
		var most := 0.0
		for i in now.size():
			most = maxf(most, now[i].distance_to(_limp_was[i]))
		_limp_seen.step = maxf(_limp_seen.step, most)
		_limp_seen.speed = most * 60.0
	_limp_was = now


## The bones as drawn, in the world: waist, neck, head, and for the right and then the left
## side shoulder, elbow, wrist, fingers, hip, knee and ankle.
func _limp_joints(figure: Node3D) -> PackedVector3Array:
	var rig: GDScript = load("res://scripts/player/suit_rig.gd")
	var bones: Skeleton3D = figure._bones
	var out := PackedVector3Array([bones.get_bone_pose(rig.HIPS).origin, bones.get_bone_pose(rig.CHEST).origin, figure._neck.transform * Vector3(0, 0.178, 0)])
	for s: float in [-1.0, 1.0]:
		for part: int in [rig.UPPER, rig.FORE, rig.HAND, rig.FINGERS, rig.THIGH, rig.SHIN, rig.FOOT]:
			out.append(bones.get_bone_pose(rig.bone(part, s)).origin)
	return figure.global_transform * out


## How far, in radians, the worst joint is past what it can do.
func _past_limits(figure: Node3D) -> float:
	var limp: GDScript = load("res://scripts/player/suit_limp.gd")
	var rig: GDScript = load("res://scripts/player/suit_rig.gd")
	var chest: Basis = figure._chest.basis
	var hips: Basis = figure._hips.basis
	var worst := 0.0
	var waist := (chest.transposed() * hips).get_euler(EULER_ORDER_XYZ)
	worst = maxf(worst, maxf(waist.x - limp.ARCH, -waist.x - limp.FOLD))
	worst = maxf(worst, maxf(absf(waist.y) - limp.TWIST, absf(waist.z) - limp.TILT))
	var head := chest.transposed() * Basis(figure._neck.quaternion).y
	worst = maxf(worst, maxf(atan2(head.z, head.y) - limp.NOD, -atan2(head.z, head.y) - limp.NOD_BACK))
	worst = maxf(worst, absf(asin(clampf(head.x, -1.0, 1.0))) - limp.NOD_SIDE)
	for id: StringName in figure.hands:
		var arm: PackedVector3Array = figure.hands[id].joints
		var upper := chest.transposed() * arm[0].direction_to(arm[1])
		worst = maxf(worst, maxf(-upper.z - limp.ARM_BACK, -upper.x * figure.hands[id].side - limp.ARM_ACROSS) - 0.03)
		worst = maxf(worst, arm[0].direction_to(arm[1]).angle_to(arm[1].direction_to(arm[2])) - limp.ELBOW_BEND)
		_check(absf(arm[0].distance_to(arm[1]) - rig.UPPER_LENGTH) + absf(arm[1].distance_to(arm[2]) - rig.FORE_LENGTH) < 0.004, "a limp arm is stretched")
	for id: StringName in figure.feet:
		var leg: PackedVector3Array = figure.feet[id].joints
		var thigh := hips.transposed() * leg[0].direction_to(leg[1])
		var up := atan2(thigh.z, -thigh.y)
		if Vector2(thigh.y, thigh.z).length() > 0.3:
			worst = maxf(worst, maxf(up - limp.THIGH_UP, -up - limp.THIGH_BACK))
		var out := asin(clampf(thigh.x * figure.feet[id].side, -1.0, 1.0))
		worst = maxf(worst, maxf(out - limp.THIGH_OUT, -out - limp.THIGH_IN))
		worst = maxf(worst, leg[0].direction_to(leg[1]).angle_to(leg[1].direction_to(leg[2])) - limp.KNEE_BEND)
		_check(absf(leg[0].distance_to(leg[1]) - rig.HIP_AT.distance_to(rig.KNEE_AT)) + absf(leg[1].distance_to(leg[2]) - rig.KNEE_AT.distance_to(rig.ANKLE_AT)) < 0.004, "a limp leg is stretched")
	return worst


## How deep the worst bone is in the ship. The middle of the player is outside of it, and from
## there on so must be each joint that the one before it sees, but for a corner cut short.
func _in_the_ship(mate: Node3D, middle: Vector3, now: PackedVector3Array) -> float:
	var space := mate.get_world_3d().direct_space_state
	var links: Array[Array] = [[middle, now[0]], [now[0], now[1]], [now[1], now[2]]]
	for i in 2:
		var at := 3 + 7 * i
		links.append_array([[now[1], now[at]], [now[at], now[at + 1]], [now[at + 1], now[at + 2]], [now[at + 2], now[at + 3]],
			[now[0], now[at + 4]], [now[at + 4], now[at + 5]], [now[at + 5], now[at + 6]]])
	var worst := 0.0
	for link in links:
		var there := PhysicsRayQueryParameters3D.create(link[0], link[1], 1)
		there.hit_back_faces = false
		var hit := space.intersect_ray(there)
		if hit.is_empty():
			continue
		var back := PhysicsRayQueryParameters3D.create(link[1], link[0], 1)
		back.hit_back_faces = false
		var other := space.intersect_ray(back)
		if not other.is_empty() and hit.position.distance_to(other.position) < LIMP_CORNER:
			continue
		worst = maxf(worst, hit.position.distance_to(link[1]))
	return worst


## The end of a blackout: up again within half a second, and then hands are exact.
func _wake(mate: Node3D, body: Node3D, what: String) -> void:
	_black_out(mate, false)
	_limp_seen.step = 0.0
	for f in 40:
		await process_frame
		_step_from(_limp_joints(body.figure), what)
	_check(body.figure.limp == null and body.figure._change >= 1.0, "%s: still limp after waking up" % what)
	_check(_limp_seen.step < LIMP_STEP, "%s: a joint jumped %.2f m waking up" % [what, _limp_seen.step])
	_check(body.limb_position(&"foot_r").y < mate.global_position.y + 0.8 and _limp_joints(body.figure)[2].y > mate.global_position.y + 1.3, "%s: not upright after waking up" % what)
	mate.sync_grip_point = mate.global_position + Vector3(0.3, 1.8, -0.4)
	mate.sync_gripping = true
	await create_timer(0.8).timeout
	var off: float = body.limb_position(mate._grip_hand).distance_to(body.reach[mate._grip_hand])
	_check(off <= PALM_TOLERANCE, "%s: after waking up a hand is %.3f m off" % [what, off])
	mate.sync_gripping = false
	await create_timer(0.2).timeout


## Two blackouts in a row, gravity going and coming during one, someone who wakes up holding
## on, one who has a tank on and one who leaves.
func _check_limp_changes(main: Node, mate: Node3D, body: Node3D, home: Vector3, hall: Vector3, bridge: Vector3) -> void:
	var state := root.get_node("GameState")
	state.request_gravity(true)
	_put_mate(mate, home)
	await create_timer(0.5).timeout
	for i in 2:
		_limp_was.clear()
		_black_out(mate, true)
		await _watch_limp(mate, body, "blackout %d in a row" % (i + 1), 100, true)
		_black_out(mate, false)
		for f in 9:  # Not even up yet.
			await process_frame
			_step_from(_limp_joints(body.figure), "")
		_check(_limp_seen.step < LIMP_STEP, "two in a row: a joint jumped %.2f m" % _limp_seen.step)

	_black_out(mate, true)
	await _watch_limp(mate, body, "gravity, before", 150, true)
	var low: float = body.figure.limp.points[0].y
	state.request_gravity(false)
	await _watch_limp(mate, body, "gravity goes", 120, false)
	var high: float = body.figure.limp.points[0].y
	_check(high > low + 0.3, "without gravity it stays on the floor: from %.2f to %.2f m" % [low, high])
	state.request_gravity(true)
	await _watch_limp(mate, body, "gravity comes back", 150, true)
	_check(body.figure.limp.points[0].y < high - 0.3 and _limp_seen.still, "with gravity back it doesn't fall and lie still")

	# Waking up with a hand already on something.
	mate.sync_grip_point = mate.global_position + Vector3(0.3, 1.8, -0.4)
	mate.sync_gripping = true
	_black_out(mate, false)
	_limp_seen.step = 0.0
	for f in 60:
		await process_frame
		_step_from(_limp_joints(body.figure), "")
	_check(_limp_seen.step < LIMP_STEP, "waking up on a grip: a joint jumped %.2f m" % _limp_seen.step)
	_check(body.limb_position(mate._grip_hand).distance_to(body.reach[mate._grip_hand]) <= PALM_TOLERANCE, "waking up on a grip, the hand is off it")
	mate.sync_gripping = false

	# What's worn stays on the back, and off the floor.
	var tank: Node = get_nodes_in_group("items").filter(func(i: Node) -> bool: return i.item_type == &"air_tank")[0]
	_hold(tank, 3)
	mate.has_jetpack = true
	for at: Vector3 in [home, hall, bridge]:
		_put_mate(mate, at)
		await create_timer(0.4).timeout
		_limp_was.clear()
		_black_out(mate, true)
		await _watch_limp(mate, body, "with a tank on", 150, true)
		var on_back: Vector3 = body.body_transform().affine_inverse() * tank.global_position
		_check(on_back.distance_to(Vector3(0, 1.2, -0.42)) < 0.05, "the tank is off the back, at %s" % on_back)
		_check(tank.global_position.y > at.y - 0.1 + 0.05, "the tank is in the floor, at %.2f m" % tank.global_position.y)
		_check(_limp_seen.still, "with a tank on it doesn't lie still")
		_black_out(mate, false)
		await create_timer(0.7).timeout
	_host_drop(tank, home)

	# Someone else, who leaves in the middle of it.
	main._spawn_player(3)
	await process_frame
	var other: Node3D = main.get_node("Players/3")
	other.look = mate.look.merged({"number": 23}, true)
	other._show_look()
	_put_mate(other, hall)
	_black_out(other, true)
	for f in 20:
		await process_frame
	_check(other.get_node("Body/CrewBody").figure.limp != null, "a second one doesn't go limp")
	other.queue_free()
	for f in 20:
		await process_frame
	_check(not main.has_node("Players/3"), "the one who left is still there")
	print("  two in a row, gravity going and coming, a tank and leaving")


## Each frame: elbows and knees bend one way only, elbows don't point forward from an arm
## that hangs, knees do, and arms don't stretch, but for a hand that works.
func _watch_joints() -> void:
	for body in _watched:
		if body.figure:
			_watch(body)


func _watch(body: Node3D) -> void:
	var figure: Node3D = body.figure
	var rig: GDScript = load("res://scripts/player/suit_rig.gd")
	var bones: Skeleton3D = figure._bones
	var chest := bones.get_bone_pose(rig.CHEST).basis
	# On its way down, lying or getting up it's turned any way, so "up" is the body's own.
	var limp: bool = figure.limp != null or figure._change < 1.0
	var hips := bones.get_bone_pose(rig.HIPS).basis
	for id: StringName in figure.hands:
		var hand: RefCounted = figure.hands[id]
		var arm: PackedVector3Array = hand.joints
		_note(body, "elbow bent backward, degrees", -_bend(bones, rig.bone(rig.UPPER, hand.side), rig.bone(rig.FORE, hand.side)))
		var out := _sticks_out(arm)
		if not limp and out.length() > 0.04 and arm[0].direction_to(arm[2]).y < 0.3:
			_note(body, "elbow pointing forward, m", out.dot(chest.z))
		var length := arm[0].distance_to(arm[1]) + arm[1].distance_to(arm[2])
		if hand.reached == 0.0 or hand.reached == 1.0:
			_note(body, "%s arm stretched, times" % ("working" if body.reach.has(id) else "free"), length / figure.ARM)
	for id: StringName in figure.feet:
		var foot: RefCounted = figure.feet[id]
		_note(body, "knee bent forward, degrees", -_bend(bones, rig.bone(rig.THIGH, foot.side), rig.bone(rig.SHIN, foot.side)))
		if figure._change >= 1.0 and foot.joints[0].direction_to(foot.joints[2]).dot(hips.y) < -0.2:  # Not with the foot up at the hip.
			_note(body, "knee pointing backward, m", -_sticks_out(foot.joints).dot(hips.z))


func _note(body: Node3D, what: String, much: float) -> void:
	if not _worst.has(what) or much > _worst[what][0] or not is_finite(much):
		_worst[what] = [much, body._pose_name]


## How far the lower of two bones is turned about the joint between them, in degrees.
func _bend(bones: Skeleton3D, upper: int, lower: int) -> float:
	var hinge := bones.get_bone_pose(upper).basis.orthonormalized()
	var way := bones.get_bone_pose(lower).basis.orthonormalized().y
	return rad_to_deg(hinge.y.signed_angle_to(way, hinge.x))


## The way from the straight line between the ends of a limb to its joint.
func _sticks_out(limb: PackedVector3Array) -> Vector3:
	return limb[1] - Geometry3D.get_closest_point_to_segment(limb[1], limb[0], limb[2])


func _report_joints() -> void:
	const LIMITS := {"elbow bent backward, degrees": 1.0, "elbow pointing forward, m": 0.07, "free arm stretched, times": 1.001,
		"working arm stretched, times": 1.351, "knee bent forward, degrees": 1.0, "knee pointing backward, m": 0.005}
	_check(_worst.size() == LIMITS.size(), "not every joint was watched: %s" % [_worst.keys()])
	for what: String in _worst:
		var much: float = _worst[what][0]
		_check(is_finite(much) and much <= LIMITS[what], "%s: %.3f in '%s'" % [what, much, _worst[what][1]])
		print("  %s: at most %.3f, in '%s'" % [what, much, _worst[what][1]])


## Where the suit's vertices are in the world, or only those of `only` bones.
func _skinned(figure: Node3D, only := {}) -> PackedVector3Array:
	var bones: Skeleton3D = figure._bones
	var arrays: Array = figure._suit.surface_get_arrays(0)
	var turned: Array[Transform3D] = []
	for i in bones.get_bone_count():
		turned.append(figure.global_transform * bones.get_bone_pose(i) * bones.get_bone_rest(i).affine_inverse())
	var out := PackedVector3Array()
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var used: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in used.size() if not only.is_empty() else places.size():
		var v := used[i] if not only.is_empty() else i
		if not only.is_empty() and not only.has(ids[used[i - i % 3] * 4]):
			continue
		var at := Vector3.ZERO
		for k in 4:
			if shares[v * 4 + k] > 0.0:
				at += turned[ids[v * 4 + k]] * places[v] * shares[v * 4 + k]
		out.append(at)
	return out


## A docket is thin, so the hand must hold it by the blank foot and not come through
## the part with writing on it.
func _check_docket(main: Node, mate: Node3D, body: Node3D) -> void:
	main._print_docket("goats", main.find_child("DocketSlot", true, false))
	var docket: Node3D = get_nodes_in_group("items").filter(func(i: Node) -> bool:
		return i.name.begins_with("Docket") and not i.is_queued_for_deletion())[-1]
	_hold(docket, 1)
	var worst := 0.0
	var highest := -1.0
	for gravity: bool in [true, false]:
		root.get_node("GameState").request_gravity(gravity)
		mate.sync_gripping = not gravity
		for pitch: float in [-0.6, 0.0, 0.6]:
			mate.sync_head = Quaternion(Vector3.RIGHT, pitch)
			await create_timer(0.7).timeout
			worst = maxf(worst, body.limb_position(&"hand_r").distance_to(mate._palm_on(docket)))
			if body.figure:
				var rig: GDScript = load("res://scripts/player/suit_rig.gd")
				var hand := {}
				for part: int in [rig.HAND, rig.FINGERS, rig.TIPS, rig.THUMB]:
					hand[rig.bone(part, -1.0)] = true
				highest = maxf(highest, _highest_through(docket, _skinned(body.figure, hand), Transform3D.IDENTITY))
				continue
			for mesh: MeshInstance3D in body._limbs[&"hand_r"].end.find_children("*", "MeshInstance3D", true, false):
				highest = maxf(highest, _highest_through(docket, mesh.mesh.get_faces(), mesh.global_transform))
	_check(worst <= PALM_TOLERANCE, "carrying palm was %.3f m off the docket" % worst)
	var foot: Label3D = docket.get_node("Foot")
	var written := foot.position.y - foot.font.get_multiline_string_size(foot.text, HORIZONTAL_ALIGNMENT_LEFT,
		foot.width, foot.font_size).y * foot.pixel_size
	_check(highest > -1.0, "the hand doesn't touch the docket")
	_check(highest < written, "the hand comes through the docket at %.3f m, and its writing ends at %.3f" % [highest, written])
	print("  hand on the docket up to %.3f m, below the writing at %.3f" % [highest, written])


## How high up the docket's paper a mesh's faces go through it, or -1.
func _highest_through(docket: Node3D, faces: PackedVector3Array, place: Transform3D) -> float:
	var to_paper := docket.global_transform.affine_inverse() * place
	var highest := -1.0
	for i in faces.size():
		var a := to_paper * faces[i]
		var b := to_paper * faces[i + 1 if i % 3 < 2 else i - 2]
		if a.z * b.z > 0.0 or is_equal_approx(a.z, b.z):
			continue
		var at := a.lerp(b, a.z / (a.z - b.z))
		if absf(at.x) < docket.SIZE.x / 2.0 and at.y > docket.ABOVE - docket.SIZE.y and at.y < docket.ABOVE:
			highest = maxf(highest, at.y)
	return highest


## Host: puts the item in player 2's hand (HELD, 1) or on its back (WORN, 3).
func _hold(item: Node, state: int) -> void:
	item._host_change(state, 2, "", item.global_position, Quaternion.IDENTITY, Vector3.ZERO, 0)
