class_name EngineLever
extends StaticBody3D
## The yellow shut-off lever beside a thruster's port. Using it asks the host to
## flip it (EngineSystem). EngineBay draws it.

var _engines: EngineSystem
var _bay := 0
var _solid := CollisionShape3D.new()


func setup(engines: EngineSystem, bay: int, port: Transform3D) -> void:
	name = "Lever%d" % (bay + 1)
	_engines = engines
	_bay = bay
	# The port faces the bow, so the lever is on its -X side.
	transform = port * Transform3D(Basis.IDENTITY, Vector3(-0.25, 0, 0.04))
	var box := BoxShape3D.new()
	box.size = Vector3(0.22, 0.44, 0.12)
	_solid.shape = box
	add_child(_solid)
	add_to_group("engine_levers")


## Where there's no port, there's no lever (see HoseSocket).
func update_solid() -> void:
	_solid.disabled = _bay < 2 and not _engines.has_thruster(_bay)


## Whether E does anything here. If not, the hint says why.
func can_interact() -> bool:
	return _engines.state.bays[_bay].hose


func interact_hint() -> String:
	var number := _bay + 1
	if not _engines.has_thruster(_bay):
		return "Bay %d has no thruster" % number
	if not can_interact():
		return "Thruster %d needs a hose" % number
	var hint := "%s thruster %d" % ["Shut off" if _engines.state.bays[_bay].on else "Start", number]
	return hint if _engines.state.fuel > 0.0 else hint + " (no gas)"


func interact(_player: Node) -> void:
	if can_interact():
		_engines.request_lever(_bay, not _engines.state.bays[_bay].on)
