extends SceneTree
## Headless check of crew looks and bodies, in one process. Run it with
## tools/look_test.sh. It checks that sanitize() fixes bad looks, that every hair
## goes with every hat and every other part builds, and that a crewmate's working
## hands stay on what they hold: it hosts a session, adds a second player that no
## peer owns, and moves that player by hand. With BODY=species in the environment that
## player has each species' body in turn (SuitFigure), whose elbows and knees it watches all
## the while, and otherwise today's.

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
	if OS.get_environment("BODY") != "species":
		_check_sanitize()
		_check_parts()
	await _check_body(main)
	if not _failed and OS.get_environment("PART") == "rails":
		print("PASS: a species' body holds on by where the grip is, and reaches, grabs and pulls along rails, rings and ladders")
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
		for at in _skinned(body.figure):
			low = minf(low, at.y - body.global_position.y)
			high = maxf(high, at.y - body.global_position.y)
		_check(low > -0.06 and low < 0.05 and high < 0.75, "blacked out on the floor from %.2f to %.2f m" % [low, high])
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
		mate.sync_position.y = home.y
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
	var hips := bones.get_bone_pose(rig.HIPS).basis
	for id: StringName in figure.hands:
		var hand: RefCounted = figure.hands[id]
		var arm: PackedVector3Array = hand.joints
		_note(body, "elbow bent backward, degrees", -_bend(bones, rig.bone(rig.UPPER, hand.side), rig.bone(rig.FORE, hand.side)))
		var out := _sticks_out(arm)
		if out.length() > 0.04 and arm[0].direction_to(arm[2]).y < 0.3:
			_note(body, "elbow pointing forward, m", out.dot(chest.z))
		var length := arm[0].distance_to(arm[1]) + arm[1].distance_to(arm[2])
		if hand.reached == 0.0 or hand.reached == 1.0:
			_note(body, "%s arm stretched, times" % ("working" if body.reach.has(id) else "free"), length / figure.ARM)
	for id: StringName in figure.feet:
		var foot: RefCounted = figure.feet[id]
		_note(body, "knee bent forward, degrees", -_bend(bones, rig.bone(rig.THIGH, foot.side), rig.bone(rig.SHIN, foot.side)))
		if foot.joints[0].direction_to(foot.joints[2]).dot(hips.y) < -0.2:  # Not with the foot up at the hip.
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
