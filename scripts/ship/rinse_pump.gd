class_name RinsePump
extends HandControl
## The hand pump on the galley's counter. Holding E for HOLD_MS is one stroke, which rinses
## the spent cartridge in the cradle beside it (RinseCradle). It takes
## RecyclerCartridge.RINSES of them to make it fresh. It works during an alarm, because
## that's when a crew needs it.
##
## Its value counts the strokes. The host rinses the cartridge on each.

const HOLD_MS := 3000
const CRADLE := "RinseCradle"
## The handle's angle at rest and at the end of a stroke.
const UP := -0.5
const DOWN := 0.45
## Slower than other controls, so a stroke takes about as long as the hold.
const STROKE_EASE := 1.6

var _handle: Node3D


func _ready() -> void:
	super()
	changed.connect(_on_changed)


func interact(player: Node) -> void:
	if _dirty():
		super(player)


## E was down for HOLD_MS (Player).
func held() -> void:
	_set_value(value + 1)


func _is_held_kind() -> bool:
	return true


func _result(_to: int) -> int:
	return _host_value + 1 if _dirty() else -1


func _on_changed() -> void:
	if multiplayer.is_server() and Network.is_in_session() and _dirty():
		_dirty().host_rinse()


## The spent cartridge in the cradle, or null.
func _dirty() -> RecyclerCartridge:
	var cradle := ItemSocket.find(get_tree(), CRADLE)
	var cartridge := cradle.shown_occupant() as RecyclerCartridge if cradle else null
	return cartridge if cartridge and cartridge.spent else null


func _action_hint() -> String:
	var cartridge := _dirty()
	if cartridge:
		return "Hold E: pump (rinsed %d of %d)" % [cartridge.rinsed, RecyclerCartridge.RINSES]
	var cradle := ItemSocket.find(get_tree(), CRADLE)
	return "The cartridge is clean" if cradle and cradle.shown_occupant() else "Rinse pump: put a spent cartridge under the tap first"


# --- Looks ------------------------------------------------------------------------------

func _is_pumping() -> bool:
	return _mine or holder != 0


## 0 up, 1 down.
func _goal() -> float:
	return 1.0 if _is_pumping() else 0.0


func _process(delta: float) -> void:
	super(delta * (STROKE_EASE / EASE if _is_pumping() else 0.5))


func _pose() -> void:
	_handle.rotation.x = lerpf(UP, DOWN, _at)


func _build() -> void:
	var kit := ShipKit.new()
	kit.cylinder("dark", 0.065, 0.03, ShipKit.at(0, 0.015, 0.08))
	kit.cylinder("steel", 0.045, 0.34, ShipKit.at(0, 0.19, 0.08))
	kit.ball("brass", 0.052, ShipKit.at(0, 0.36, 0.08))
	add_child(kit.build("Base"))
	add_child(ShipKit.lettering("Pump", ShipKit.at(0, 0.12, 0.128), Vector2(0.075, 0.03), "ink", 800))
	kit = ShipKit.new()
	kit.cylinder("steel", 0.014, 0.24, ShipKit.at(0, 0, 0.12, Vector3(PI / 2.0, 0, 0)))
	kit.capsule("grip", 0.022, 0.12, ShipKit.at(0, 0, 0.24, Vector3(0, 0, PI / 2.0)))
	_handle = kit.build("Handle")
	_handle.position = Vector3(0, 0.37, 0.08)
	add_child(_handle)
	var box := BoxShape3D.new()
	box.size = Vector3(0.15, 0.46, 0.24)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(0, 0.23, 0.1)
	add_child(shape)
