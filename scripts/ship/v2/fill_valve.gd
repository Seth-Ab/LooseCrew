class_name FillValve
extends HandControl
## The air store's filling valve, beside the cradle (FillCradle). A tap of E opens it, and the
## air tank in the cradle then fills by itself, FILL_S from empty to full. Another tap shuts
## it. It shuts by itself when the tank is full or taken out, or when an oxygen recycler
## fails: otherwise a crew could breathe from tanks for ever instead of repairing. The tank
## keeps what it got. It's free, and takes nothing from the cabin's air.
##
## The host owns the valve (`value`: 0 shut, 1 open, sent by HandControl) and fills the tank.
## Its air goes out with the item's Synchronizer. problem() says on any peer why the valve
## won't open. A session starts with it shut, so a tank left here comes back in a shut one.

enum State { IDLE, FILLING, FULL, DOWN }

## Seconds to fill an empty tank. A placeholder until a playtest.
const FILL_S := 25.0
const WHEEL_RADIUS := 0.082
const WHEEL_OFF := 0.07
## How far the wheel turns between shut and open.
const TURN := TAU * 0.8

# Host: the tank it was opened for.
var _filling: AirTank
var _wheel: Node3D

@onready var _cradle: ItemSocket = $"../FillCradle"


## Why it can't fill, or "".
func problem() -> String:
	var tank := _tank()
	if _is_recycler_down():
		return "won't fill until the oxygen recycler works"
	if tank == null:
		return "no air tank in the cradle"
	if tank.air >= 1.0:
		return "the tank is full"
	return ""


## What the station's lamp shows.
func state() -> State:
	var tank := _tank()
	if _is_recycler_down():
		return State.DOWN
	if tank and tank.air >= 1.0:
		return State.FULL
	return State.FILLING if tank and value == 1 else State.IDLE


func interact(_player: Node) -> void:
	if value == 1 or problem() == "":
		_set_value(1 - value)


func _action_hint() -> String:
	if value == 1 and _tank():
		return "E: shut the valve (filling, %s)" % _tank().detail()
	var why := problem()
	return "E: open the valve, to fill the tank" if why == "" else "Filling valve: %s" % why


## The tank in the cradle: the host goes by what's really there.
func _tank() -> AirTank:
	return (_cradle.host_occupant() if multiplayer.is_server() else _cradle.shown_occupant()) as AirTank


func _is_recycler_down() -> bool:
	return get_tree().get_nodes_in_group("ship_systems").any(
		func(system: Node) -> bool: return system is OxygenRecycler and system.is_failed())


# --- Host --------------------------------------------------------------------------

func _result(to: int) -> int:
	if to == 1 and problem() != "":
		return -1
	if to == 1 and _host_value == 0:
		_filling = _tank()
	return super(to)


func _physics_process(delta: float) -> void:
	super(delta)
	if _host_value == 0 or not multiplayer.is_server() or not Network.is_in_session():
		return
	var tank := _tank()
	if tank == _filling and problem() == "":
		tank.host_fill(tank.capacity_s * delta / FILL_S)
	if tank != _filling or problem() != "":
		print("[fill] shuts by itself: %s" % ("the tank was taken" if tank != _filling else problem()))
		_apply_state.rpc(0, 0, 0, 0)


# --- Looks ---------------------------------------------------------------------------

func _pose() -> void:
	_wheel.rotation.z = _at * TURN


func _build() -> void:
	var kit := WornKit.new(284)
	kit.tidy()
	kit.plate("gun", Vector2(0.2, 0.2), Transform3D.IDENTITY, 0.012)
	kit.bolts(ShipKit.at(0, 0, 0.012), Vector2(0.2, 0.2), 0.02, 0.008)
	kit.turned("brass", [Vector2(0.036, 0.012), Vector2(0.036, 0.03), Vector2(0.018, 0.036), Vector2(0.018, WHEEL_OFF + 0.01), Vector2(0, WHEEL_OFF + 0.01)],
		Transform3D.IDENTITY, 0.4, 0.45, 12)
	# Down to where the hose starts.
	kit.tube("brass", 0.014, [Vector3(0, -0.02, 0.02), Vector3(0, -0.17, 0.02)], Transform3D.IDENTITY, false, 0.4, 0.45, 8)
	add_child(kit.build("Base"))
	# Red, like no other wheel in the room, with a pale mark that shows how far it's turned.
	kit = WornKit.new(285)
	kit.tidy()
	var rim := PackedVector3Array()
	for i in 25:
		rim.append(Vector3(cos(i * TAU / 24.0), sin(i * TAU / 24.0), 0) * WHEEL_RADIUS)
	kit.tube("warning", 0.012, rim, Transform3D.IDENTITY, false, 0.45, 0.0, 8)
	for i in 3:
		var out := Vector3.UP.rotated(Vector3.BACK, i * TAU / 3.0)
		kit.tube("warning", 0.008, [out * 0.015, out * WHEEL_RADIUS], Transform3D.IDENTITY, false, 0.45, 0.0, 6)
	kit.turned("warning", [Vector2(0.024, -0.008), Vector2(0.024, 0.012), Vector2(0, 0.012)], Transform3D.IDENTITY, 0.45, 0.0, 12)
	kit.block("letters", Vector3(0.018, 0.026, 0.008), ShipKit.at(0, WHEEL_RADIUS, 0.012))
	_wheel = kit.build("Wheel")
	_wheel.position.z = WHEEL_OFF
	add_child(_wheel)
	_no_shadow(_wheel)
	_solid(Vector3(0.21, 0.21, 0.09))
