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
const OVERALL_TIMEOUT_S := 80.0

var _failed := false
# The body whose joints are watched, and the worst seen of each thing, with the pose.
var _watched: Node3D
var _worst := {}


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
	if not _failed:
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
		_watched = body
		_worst = {}
		process_frame.connect(_watch_joints)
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


## Each frame: elbows and knees bend one way only, elbows don't point forward from an arm
## that hangs, knees do, and arms don't stretch, but for a hand that works.
func _watch_joints() -> void:
	var figure: Node3D = _watched.figure
	var rig: GDScript = load("res://scripts/player/suit_rig.gd")
	var bones: Skeleton3D = figure._bones
	var chest := bones.get_bone_pose(rig.CHEST).basis
	var hips := bones.get_bone_pose(rig.HIPS).basis
	for id: StringName in figure.hands:
		var hand: RefCounted = figure.hands[id]
		var arm: PackedVector3Array = hand.joints
		_note("elbow bent backward, degrees", -_bend(bones, rig.bone(rig.UPPER, hand.side), rig.bone(rig.FORE, hand.side)))
		var out := _sticks_out(arm)
		if out.length() > 0.04 and arm[0].direction_to(arm[2]).y < 0.3:
			_note("elbow pointing forward, m", out.dot(chest.z))
		var length := arm[0].distance_to(arm[1]) + arm[1].distance_to(arm[2])
		if hand.reached == 0.0 or hand.reached == 1.0:
			_note("%s arm stretched, times" % ("working" if _watched.reach.has(id) else "free"), length / figure.ARM)
	for id: StringName in figure.feet:
		var foot: RefCounted = figure.feet[id]
		_note("knee bent forward, degrees", -_bend(bones, rig.bone(rig.THIGH, foot.side), rig.bone(rig.SHIN, foot.side)))
		if foot.joints[0].direction_to(foot.joints[2]).dot(hips.y) < -0.2:  # Not with the foot up at the hip.
			_note("knee pointing backward, m", -_sticks_out(foot.joints).dot(hips.z))


func _note(what: String, much: float) -> void:
	if not _worst.has(what) or much > _worst[what][0] or not is_finite(much):
		_worst[what] = [much, _watched._pose_name]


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
