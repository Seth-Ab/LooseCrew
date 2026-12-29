class_name FlightLever
extends StaticBody3D
## The lever at the port end of the pilot's desk. Holding E on it asks the host to
## leave for the taken contract's place (ShipState), or for a tow when the ship can't go
## on by itself. It takes a hold because one
## player can do it alone, and the ship can't turn back. The lever stands forward,
## toward the window, while the ship is on its way, and back otherwise.

## How long E is held. Longer than for the contract terminal's lever, which only prints.
const HOLD_MS := 800
## How far it tips from upright: back when parked, forward when travelling.
const TIP := 0.5
## How far it gives when the host says no.
const STUCK := 0.12
## How long the hint gives the host's reason.
const REASON_MS := 3000

var _lever: Node3D
var _tween: Tween
var _forward := false
var _reason := ""
var _reason_ms := 0


func _ready() -> void:
	add_to_group("flight_lever")
	var kit := ShipKit.new()
	kit.block("dark", Vector3(0.2, 0.024, 0.3), ShipKit.at(0, 0.008, 0), 0.01)
	kit.block("ink", Vector3(0.03, 0.03, 0.2), ShipKit.at(0, 0.01, -0.02), 0.005)
	add_child(kit.build("Base"))
	add_child(ShipKit.lettering("Leave", ShipKit.at(0, 0.0215, 0.115, Vector3(-PI / 2.0, 0, 0)), Vector2(0.16, 0.045), "pale", 800))
	kit = ShipKit.new()
	kit.cylinder("steel", 0.014, 0.2, ShipKit.at(0, 0.1, 0))
	kit.capsule("grip", 0.024, 0.13, ShipKit.at(0, 0.21, 0, Vector3(0, 0, PI / 2.0)))
	_lever = kit.build("Lever")
	_lever.position = Vector3(0, 0.01, -0.02)
	_lever.rotation.x = TIP
	add_child(_lever)
	var ship := ShipState.find(get_tree())
	if ship:  # Not in a scene with only the console.
		ship.changed.connect(_follow)
		ship.refused.connect(_on_refused)
		# A new course may be what it was refused for.
		StarChart.find(get_tree()).changed.connect(_follow)


## All the HUD says while it's aimed at.
func hold_hint() -> String:
	var ship := ShipState.find(get_tree())
	if ship.offers_tow():
		var price := ship.tow_price()
		return "Hold E: call a tow to %s%s" % [ShipState.MAP.place_name(ship.tow_place()),
			" for %s cr, with gas" % ContractDef.money(price) if price > 0 else ""]
	var problem := ship.leave_problem()
	if Time.get_ticks_msec() - _reason_ms < REASON_MS and _reason != "":
		problem = _reason
	if problem != "":
		return "Can't leave: %s" % problem
	return "Hold E: leave for %s" % ContractBoard.find(get_tree()).taken().place_name()


## E went down on it. The player calls held() if it stays down for HOLD_MS.
func interact(player: Node) -> void:
	player.hold_interact(self)


## The host answers even when this peer can tell that it will refuse.
func held() -> void:
	var ship := ShipState.find(get_tree())
	if ship.offers_tow():
		ship.request_tow()
	else:
		ship.request_leave()


func _follow() -> void:
	_reason = ""
	var forward := ShipState.find(get_tree()).is_travelling()
	if forward != _forward:
		_forward = forward
		_move([-TIP if forward else TIP], 0.25)


func _on_refused(why: String) -> void:
	_reason = why
	_reason_ms = Time.get_ticks_msec()
	var rest := -TIP if _forward else TIP
	_move([rest - signf(rest) * STUCK, rest], 0.1)


func _move(angles: Array, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	for angle: float in angles:
		_tween.tween_property(_lever, "rotation:x", angle, seconds)
