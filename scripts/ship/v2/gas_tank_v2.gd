class_name GasTankV2
extends GasTank
## A fuel cell of the Jerry-Rig v2: one of three tubes in the gas column, between the foot and
## the cap that the engine room builds. It stands on the floor, and shows what's today's cell does.

const GLOW := preload("res://scripts/ship/v2/gas_glow.gdshader")
const SoftParts := preload("res://scripts/ship/v2/soft_parts.gd")
const RADIUS := 0.45
## How thick the column's foot is (V2EngineRoom).
const FOOT := 1.12
const LOW := 1.15
const HIGH := 5.45
const COLUMN := Vector3(0, 0, 17.6)

static var _gas: ShaderMaterial
static var _glass: StandardMaterial3D


func show_level(fitted: bool, level: float, text: String) -> void:
	if _shown:
		_shown.free()
	var kit := WornKit.new(40 + number)
	kit.tidy()
	# The plate goes round the column's foot, facing away from its middle.
	var out := (position - COLUMN).normalized()
	var face := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), COLUMN + Vector3.UP * 0.72 - position)
	SoftParts.curved_plate(kit, text if fitted else "NO CELL", FOOT, face, 0.62, "navy" if fitted else "gun")
	if fitted:
		for y: float in [LOW + 0.04, HIGH - 0.04]:
			kit.turned("brass", [Vector2(RADIUS, -0.07), Vector2(RADIUS + 0.045, -0.05), Vector2(RADIUS + 0.045, 0.05), Vector2(RADIUS, 0.07)],
				ShipKit.at(0, y, 0, Vector3(-PI / 2.0, 0, 0)), 0.42, 0.45, 32)
	else:
		# An empty cradle: a capped seat below, a capped feed above.
		for y: float in [LOW, HIGH]:
			var up := 1.0 if y == LOW else -1.0
			kit.turned("gun", [Vector2(RADIUS, 0), Vector2(RADIUS, 0.06), Vector2(RADIUS * 0.8, 0.1), Vector2(0.2, 0.1), Vector2(0.18, 0.18), Vector2(0, 0.18)],
				ShipKit.at(0, y, 0, Vector3(-PI / 2.0 * up, 0, 0)), 0.55, 0.0, 32)
	_shown = kit.build("Shown")
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shown)
	if not fitted:
		return
	var deep := (HIGH - LOW) * level
	if level > 0.002:
		_tube("Gas", RADIUS - 0.04, deep, LOW + deep / 2.0).material_override = _gas_material()
		var top := _tube("GasTop", RADIUS - 0.045, 0.02, LOW + deep)
		var bright := StandardMaterial3D.new()
		bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bright.albedo_color = ShipKit.color("fuel_top").darkened(0.12)
		top.material_override = bright
	var glass := _tube("Glass", RADIUS, HIGH - LOW, (HIGH + LOW) / 2.0)
	(glass.mesh as CylinderMesh).cap_top = false
	(glass.mesh as CylinderMesh).cap_bottom = false
	glass.material_override = _glass_material()


func _tube(part: String, radius: float, height: float, y: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.position.y = y
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.add_child(node)
	return node


static func _gas_material() -> ShaderMaterial:
	if _gas == null:
		_gas = ShaderMaterial.new()
		_gas.shader = GLOW
		var pink := ShipKit.color("fuel")
		_gas.set_shader_parameter("dark", pink.darkened(0.35))
		_gas.set_shader_parameter("light", pink.lerp(Color.WHITE, 0.12))
	return _gas


static func _glass_material() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = ShipKit.color("fuel").darkened(0.5)
		_glass.albedo_color.a = 0.16
		_glass.roughness = 0.2
		_glass.metallic = 0.2
	return _glass
