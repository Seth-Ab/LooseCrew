extends SternNozzle
## The new ship's nozzles: today's, but out of the haze that's inside the ship.

static var _clear := {}  # Material -> the same one without fog.


func show_state(type: String, running: bool) -> void:
	super(type, running)
	for node: Node in _shown.find_children("*", "MeshInstance3D", true, false) + [_shown]:
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		if mesh.material_override is BaseMaterial3D:
			mesh.material_override.disable_fog = true
			continue
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if material == null:
				continue
			if not _clear.has(material):
				_clear[material] = material.duplicate()
				_clear[material].disable_fog = true
			mesh.set_surface_override_material(i, _clear[material])
