extends RefCounted
## How the tests' players load the first contract's crate from the loading bay under the
## Jerry-Rig v2, with real key events, one player alone. tools/first_contract_test.gd and
## tools/v2_job_test.gd use it, and `test` is the one of them that's running: it lends its
## _aim(), _tap(), _until() and _check().
##
## It doesn't use class names, because a -s script compiles before the autoloads exist.

const BOTTOM := -6.35  # The bay's floor.
const UP := 0  # CargoLift.Mode.
const DOWN := 1
const LOOSE := 0
const REASON := "Can't leave: the customer's cargo is still in the loading bay"


static func has_bay(tree: SceneTree) -> bool:
	return tree.get_first_node_in_group("cargo_bay_spot") != null


## Where the crate is when the job has just been taken.
static func spot(tree: SceneTree) -> Vector3:
	return tree.get_first_node_in_group("cargo_bay_spot" if has_bay(tree) else "cargo_spot").global_position


## Gets the crate up and leaves it in the hold. `way` is "carry" (in the hands, on the lift),
## "ride" (standing on the lift by itself, beside the player) or "drift" (gravity off, through
## the open shaft).
static func load_it(test: SceneTree, player: Node3D, crate: Node3D, way: String) -> void:
	var lift: Node3D = test.get_first_node_in_group("cargo_lift")
	var on_lift: Node3D = lift.find_child("LiftButtonPlatform", true, false)
	await test._aim(Vector3(-0.5, 0.05, 7.4), on_lift)
	test._check(player.hud_state().hint == "E: send the lift down to the loading bay", "the lift's button says: %s" % player.hud_state().hint)
	await test._tap()
	await test._until(func() -> bool: return lift.mode == DOWN, "the lift to be down")
	test._check(absf(player.global_position.y - BOTTOM) < 0.1, "the player didn't ride down: %s" % player.global_position)
	if way == "drift":
		test.root.get_node("GameState").request_gravity(false)
		await test._until(func() -> bool: return not test.root.get_node("GameState").gravity_on, "no gravity")
	await pick_up(test, player, crate, Vector3(crate.global_position.x + 1.1, BOTTOM + 0.05, crate.global_position.z))
	match way:
		"drift":
			# Up the middle of the shaft on pulses alone, and over the barrier.
			player._bot_teleport(Vector3(0.0, BOTTOM + 0.3, 7.4))
			player.reset_look(0.0, deg_to_rad(85.0))
			while player.global_position.y < 1.4:
				await test._until(func() -> bool: return player._thruster_timer <= 0.0 or player.global_position.y >= 1.4, "a pulse, or to be up")
				await _key(test, "push")
			test._check(crate.net_holder == player.peer_id(), "the crate came out of the hand on the way up")
			player._bot_teleport(Vector3(-2.8, 0.6, 4.2))
			player.reset_look(0.0, 0.0)  # So that the crate lands on its feet.
		_:
			if way == "ride":
				player._bot_teleport(Vector3(0.4, BOTTOM + 0.05, 7.0))
				player.reset_look(PI, 0.0)
				await test._until(test._stands, "to stand on the lift")
				await test._seconds(0.3)  # For the hand to come along.
				crate.request_release(player.hand_transform(), Vector3.ZERO)
				await test._until(func() -> bool: return crate.net_state == LOOSE, "the crate on the lift")
				await test._seconds(1.0)
			await test._aim(Vector3(-0.5, BOTTOM + 0.05, 7.4), on_lift)
			test._check(player.hud_state().hint == "E: bring the lift up", "the lift's button says: %s" % player.hud_state().hint)
			await test._tap()
			await test._until(func() -> bool: return lift.mode == UP, "the lift to be up")
			if way == "carry":
				player._bot_teleport(Vector3(-2.8, 0.05, 4.2))
	if way != "ride":
		await test._until(test._stands, "to stand beside the lift")
		await test._seconds(0.3)
		crate.request_release(player.hand_transform(), Vector3.ZERO)
		await test._until(func() -> bool: return crate.net_state == LOOSE, "the crate out of the hand")
	if way == "drift":
		await test._aim(Vector3(2.7, 0.05, 7.4), lift.find_child("LiftButtonHold", true, false))
		await test._tap()
		await test._until(func() -> bool: return lift.mode == UP, "the lift to be up")
		test.root.get_node("GameState").request_gravity(true)
		await test._until(func() -> bool: return test.root.get_node("GameState").gravity_on, "gravity")
	await test._until(func() -> bool: return lift.leave_problem() == "", "a crate that's aboard, not at %s" % crate.global_position)
	test._check(crate.global_position.y > 0.0, "the crate is at %s" % crate.global_position)


## Takes the crate with E, from a place beside it. The aim is at its side: E on its lid is for
## the seal.
static func pick_up(test: SceneTree, player: Node3D, crate: Node3D, from: Vector3) -> void:
	var side := Node3D.new()
	test.root.add_child(side)
	side.global_position = crate.global_position + (from - crate.global_position).slide(Vector3.UP).limit_length(0.2)
	await test._aim(from, side, crate)
	side.queue_free()
	await test._tap()
	await test._until(func() -> bool: return crate.net_holder == player.peer_id(), "the crate in hand")


static func _key(test: SceneTree, action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await test.physics_frame
		await test.physics_frame
