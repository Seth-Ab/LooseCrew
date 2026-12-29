class_name RinseHose
extends HandControl
## The end of the rinse pump's hose, at the tap over the cradle. While a second player holds
## E on it, it's steady, and the green on the pump's gauge is wider (RinsePump). It shakes
## while someone pumps and nobody holds it. Its value isn't used.

## Held for as long as E is down.
const HOLD_MS := INF
const SHAKE := 0.09

var _pump: RinsePump
var _end: Node3D


func _ready() -> void:
	super()
	_pump = get_node("../RinsePump")


func _is_held_kind() -> bool:
	return true


func _result(_to: int) -> int:
	return -1


func _action_hint() -> String:
	if hand() != 0:
		return "Holding the hose steady: the green is wider %s" % _pump.rinsed_text()
	return "Hold E: hold the hose steady for whoever pumps"


# --- Looks ------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	_pump.show_green()
	var shakes := _pump.hand() != 0 and hand() == 0
	if not shakes:
		set_process(false)
	_at = Time.get_ticks_msec() / 1000.0 if shakes else 0.0
	_pose()


func _pose() -> void:
	_end.rotation = Vector3(sin(_at * 31.0), 0, sin(_at * 23.0)) * SHAKE


## A crewmate's fist goes round the hose, just above its end.
func hand_place() -> Vector3:
	return global_position


func hand_hold() -> Dictionary:
	return {"along": global_basis.y}


func _build() -> void:
	var kit := ShipKit.new()
	# From the foot of the pump, 0.35 m to starboard, up to the tap's spout.
	kit.tube("dark", 0.014, PackedVector3Array([Vector3(0.33, -0.36, -0.1), Vector3(0.27, -0.12, -0.16),
		Vector3(0.14, 0.04, -0.1), Vector3(0, 0.05, 0)]))
	add_child(kit.build("Hose"))
	kit = ShipKit.new()
	kit.cylinder("grip", 0.027, 0.09, Transform3D.IDENTITY)
	kit.cylinder("steel", 0.02, 0.05, ShipKit.at(0, -0.065, 0), 0.026)
	_end = kit.build("End")
	_no_shadow(_end)
	add_child(_end)
	var box := BoxShape3D.new()
	box.size = Vector3(0.12, 0.18, 0.12)
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)
