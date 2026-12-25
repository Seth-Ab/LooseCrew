class_name HoseSocket
extends ItemSocket
## Where a fuel hose fits: a thruster's port, which takes any hose once there's a
## thruster in the bay, or a reel on the rack, which takes only its own.
## EngineSystem builds them in code over the models, which show everything, so a
## HoseSocket draws nothing itself. +Z points at whoever is using it.

const ITEM_TYPE := &"fuel_hose"

## The bay (from 0) a port belongs to, or -1 for a reel.
var bay := -1
## The hose (from 1) a reel belongs to, or 0 for a port.
var reel := 0

var _engines: EngineSystem
var _solid := CollisionShape3D.new()


func setup_port(engines: EngineSystem, p_bay: int, place: Transform3D) -> void:
	_engines = engines
	bay = p_bay
	_build("ThrusterPort%d" % (bay + 1), place, Vector3(0.26, 0.44, 0.1), 0.03, 0.12)


func setup_reel(i: int, place: Transform3D) -> void:
	reel = i + 1
	_build("HoseReel%d" % reel, place, Vector3(0.36, 0.34, 0.1), 0.0, 0.14)


func _build(p_name: String, place: Transform3D, size: Vector3, middle: float, mount: float) -> void:
	name = p_name
	transform = place
	accepted_type = ITEM_TYPE
	var box := BoxShape3D.new()
	box.size = size
	_solid.shape = box
	_solid.position.z = middle
	add_child(_solid)
	# What ItemSocket expects. The models have their own lamps and signs.
	var at := Marker3D.new()
	at.name = "Mount"
	at.position.z = mount
	add_child(at)
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	add_child(lamp)
	var label := Label3D.new()
	label.name = "Label"
	label.visible = false
	add_child(label)


## A lower bay's port is part of its thruster, so an empty one has none.
func update_solid() -> void:
	_solid.disabled = bay >= 0 and bay < 2 and not _engines.has_thruster(bay)


func accepts(item: Item) -> bool:
	if not item is FuelHose:
		return false
	return item.number == reel if bay < 0 else _engines.has_thruster(bay)


func interact_hint() -> String:
	if bay < 0:
		return "Reel for fuel hose %d" % reel
	return "Thruster %d needs a hose" % (bay + 1) if _engines.has_thruster(bay) else "Bay %d has no thruster" % (bay + 1)


func insert_hint(_item: Item) -> String:
	return "put the hose back" if bay < 0 else "connect the hose to thruster %d" % (bay + 1)


func take_hint(_item: Item) -> String:
	return "take a hose" if bay < 0 else "unhook the hose from thruster %d" % (bay + 1)
