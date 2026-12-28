class_name EngineSystem
extends Node
## The ship's engines: up to three fuel cells of gas and four thruster bays, each
## fed by a hose the crew plugs in by hand. A thruster runs when it's fitted, a hose
## is in its port, its lever is on and there's gas. Only travelling will use gas
## (M3), so running with the ship parked costs nothing. A stopped thruster isn't a
## ship failure: it only shows on the bay's lamp.
##
## Authority: the host owns `state` (the Dictionary EngineView describes) and sends
## the whole of it as a reliable RPC on every change, and to a peer when it
## connects. Which hose is in which port isn't sent here, because the hoses are
## Items (FuelHose) and carry that themselves. The host works "hose" and "on" out
## from what its ports hold. Every peer draws the hoses where it sees the items, so
## the local player's own predicted actions show at once, and a thruster starts
## when the host says so.

## Everything a thruster does. Gas is per parsec. Placeholder numbers.
const THRUSTERS := {
	"scrap": {"gas": 3.0, "thrust": 1.0},
	"standard": {"gas": 2.5, "thrust": 2.0},
	"efficient": {"gas": 1.2, "thrust": 1.5},
	"heavy": {"gas": 6.0, "thrust": 5.0},
}
## How long a trip takes: this times its parsecs over the thrust, and at least the
## minimum. Placeholder numbers.
const MINUTES_PER_PARSEC := 2.0
const MIN_TRIP_MINUTES := 1.0

## Replicated from the host. See EngineView.
var state := {}

var _ports: Array[HoseSocket] = []
var _shown := []
# How a session starts, from --engine-preset and --fuel. Fuel below 0 means full.
var _start_preset := "day-one"
var _start_fuel := -1.0
# Host: the session's hoses are in place.
var _started := false

@onready var _view: EngineView = get_tree().get_first_node_in_group("engine_view")


func _ready() -> void:
	add_to_group("engine_system")
	for i in EngineView.BAYS:
		var bay := _view.bays[i]
		var port := HoseSocket.new()
		port.setup_port(self, i, Transform3D(Basis(Vector3.UP, PI), bay.to_global(bay.port)))
		add_child(port)
		_ports.append(port)
		var lever := EngineLever.new()
		lever.setup(self, i, port.transform)
		add_child(lever)
		var reel := HoseSocket.new()
		reel.setup_reel(i, Transform3D(Basis.IDENTITY, _view.rack.to_global(HoseRack.reel(i))))
		add_child(reel)
	multiplayer.peer_connected.connect(_on_peer_connected)
	ShipUpgrades.find(get_tree()).changed.connect(_on_upgrades_changed)
	Network.session_ended.connect(func(_reason: String) -> void: reset())
	reset()


static func find(tree: SceneTree) -> EngineSystem:
	return tree.get_first_node_in_group("engine_system") as EngineSystem


## How sessions this peer hosts start. Call it before hosting.
func set_start(preset: String, fuel: float) -> void:
	if EngineView.PRESETS.has(preset):
		_start_preset = preset
	else:
		push_warning("Unknown engine preset '%s'. Known: %s" % [preset, ", ".join(EngineView.PRESETS.keys())])
	_start_fuel = fuel
	reset()


## Back to how a session starts, on this peer only.
func reset() -> void:
	_started = false
	state = EngineView.PRESETS[_start_preset].duplicate(true)
	if _start_fuel >= 0.0:
		state.fuel = minf(_start_fuel, state.cells * EngineView.CELL)
	_show()


# --- What the engines can do ---------------------------------------------------

func is_running(bay: int) -> bool:
	return EngineView.is_running(state, bay)


func has_thruster(bay: int) -> bool:
	return state.bays[bay].type != ""


## Gas used per parsec by everything that's running.
func gas_per_parsec() -> float:
	return _total("gas")


func thrust() -> float:
	return _total("thrust")


## How far the gas lasts, in parsecs. 0 when nothing runs.
func fuel_range() -> float:
	var use := gas_per_parsec()
	return state.fuel / use if use > 0.0 else 0.0


## How far a full tank would last, in parsecs. 0 when nothing runs.
func full_range() -> float:
	var use := gas_per_parsec()
	return capacity() / use if use > 0.0 else 0.0


## How much gas the fitted cells hold when full.
func capacity() -> float:
	return state.cells * EngineView.CELL


## Gas a trip uses with what's running now.
func trip_gas(parsecs: float) -> float:
	return parsecs * gas_per_parsec()


## How long a trip takes with what's running now. INF when nothing runs.
func trip_minutes(parsecs: float) -> float:
	var power := thrust()
	return maxf(MINUTES_PER_PARSEC * parsecs / power, MIN_TRIP_MINUTES) if power > 0.0 else INF


func _total(what: String) -> float:
	var sum := 0.0
	for i in EngineView.BAYS:
		if is_running(i):
			sum += THRUSTERS[state.bays[i].type][what]
	return sum


## For logs, for example "40/40 gas; 1 scrap hose on running; 2 empty; ...".
func describe() -> String:
	var parts := PackedStringArray(["%.1f/%.0f gas" % [state.fuel, state.cells * EngineView.CELL]])
	for i in EngineView.BAYS:
		var bay: Dictionary = state.bays[i]
		parts.append("%d empty" % (i + 1) if bay.type == "" else "%d %s %s %s %s" % [i + 1, bay.type,
			"hose" if bay.hose else "no-hose", "on" if bay.on else "off", "running" if is_running(i) else "stopped"])
	parts.append("use %.1f thrust %.1f range %.1f" % [gas_per_parsec(), thrust(), fuel_range()])
	return "; ".join(parts)


## For logs: which thrusters this peer shows running, and where it draws each hose,
## for example "running 1, hoses bay1 reel hand reel".
func describe_shown() -> String:
	var running := PackedStringArray()
	for i in EngineView.BAYS:
		if EngineView.is_running(_view.state, i):
			running.append(str(i + 1))
	var hoses := PackedStringArray()
	for bay in _view.hoses:
		hoses.append("reel" if bay == EngineView.ON_REEL else "hand" if bay == EngineView.IN_HAND else "bay%d" % (bay + 1))
	return "running %s, hoses %s" % [",".join(running) if running else "none", " ".join(hoses)]


# --- Host --------------------------------------------------------------------------

## Host only, once the session's items are spawned and its upgrades are fitted:
## fills every cell (or as --fuel says) and plugs in the hoses that start that way.
## The others wait on their reels.
func host_start() -> void:
	state.cells = _cells()
	state.fuel = capacity() if _start_fuel < 0.0 else minf(_start_fuel, capacity())
	for hose: Item in get_tree().get_nodes_in_group("items"):
		if hose is FuelHose and state.bays[hose.number - 1].hose:
			hose.host_secure(_ports[hose.number - 1])
	_started = true
	_apply_state.rpc(state)


## What the session started with, or more if they've been bought since.
func _cells() -> int:
	return maxi(EngineView.PRESETS[_start_preset].cells, ShipUpgrades.find(get_tree()).fuel_cells())


## Host: a fuel cell fitted during a session comes empty, and one taken out takes
## the gas that no longer fits.
func _on_upgrades_changed() -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session() or state.cells == _cells():
		return
	state.cells = _cells()
	state.fuel = minf(state.fuel, capacity())
	_apply_state.rpc(state)


## Host only. Fills every cell, at a place with fuel (ShipState). It's free until there
## are funds.
func host_refuel() -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session() or state.fuel >= capacity():
		return
	state.fuel = capacity()
	_apply_state.rpc(state)


func _physics_process(_delta: float) -> void:
	if not _started or not multiplayer.is_server() or not Network.is_in_session():
		return
	var changed := false
	for i in EngineView.BAYS:
		var bay: Dictionary = state.bays[i]
		var plugged := _ports[i].host_occupant() != null
		if plugged != bay.hose:
			# Plugging a hose in starts the thruster, and taking it out stops it.
			bay.hose = plugged
			bay.on = plugged
			changed = true
	if changed:
		_apply_state.rpc(state)


## Ask the host to turn a thruster's lever. Safe to call on any peer.
func request_lever(bay: int, on: bool) -> void:
	if multiplayer.is_server():
		_rpc_lever(bay, on)
	else:
		_rpc_lever.rpc_id(1, bay, on)


@rpc("any_peer", "reliable")
func _rpc_lever(bay: int, on: bool) -> void:
	if not multiplayer.is_server() or not Network.is_in_session() or bay < 0 or bay >= EngineView.BAYS:
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	var player := Player.find(get_tree(), peer)
	if player == null or not state.bays[bay].hose \
			or player.global_position.distance_to(_ports[bay].global_position) > Item.HOST_REACH:
		print("[engine] denied lever %d for %d" % [bay + 1, peer])
		return
	if state.bays[bay].on != on:
		state.bays[bay].on = on
		_apply_state.rpc(state)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, state)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(to: Dictionary) -> void:
	state = to.duplicate(true)
	print("[engine] %s" % describe())


func _process(_delta: float) -> void:
	_show()


## Draws the replicated state, with each hose where this peer sees its item.
func _show() -> void:
	var to := state.duplicate(true)
	var hoses := EngineView.hoses_in(state)
	if Network.is_in_session():
		hoses.fill(EngineView.ON_REEL)
		for bay: Dictionary in to.bays:
			bay.hose = false
		for hose: Item in get_tree().get_nodes_in_group("items"):
			if not hose is FuelHose:
				continue
			var socket := ItemSocket.find(get_tree(), hose.socket_name()) as HoseSocket if hose.state() == Item.State.SECURED else null
			if socket == null or hose.is_winding():
				hoses[hose.number - 1] = EngineView.IN_HAND
			elif socket.bay >= 0:
				hoses[hose.number - 1] = socket.bay
				to.bays[socket.bay].hose = true
	if [to, hoses] != _shown:
		_shown = [to, hoses]
		_view.show_state(to, hoses)
		for port in _ports:
			port.update_solid()
		get_tree().call_group("engine_levers", "update_solid")
