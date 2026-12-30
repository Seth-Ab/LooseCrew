class_name SparesSocket
extends ItemSocket
## A shaped spares rack on the workshop's fore shelves (air tank, tank, recycler cartridge or
## grappling hook). The host owns what's in it (ItemSocket). Each rack builds a mount shaped
## for its item with a live status lamp on its front lip; the shelf's enamel name plate sits
## on the fore wall above it. Origin is on the shelf top, +Z into the room.

const LAMP_ENERGY := 1.4

@export var tag := ""

var _was_full := -1


func _ready() -> void:
	super()
	_label.visible = false
	_configure_mount()
	_build_mount()
	_update_lamp(true)


func interact_hint() -> String:
	var state := "full" if shown_occupant() else "empty"
	match accepted_type:
		&"air_tank":
			return "Air tank rack (%s)" % state
		&"tank":
			return "Tank rack (%s)" % state
		&"recycler_cartridge":
			return "Spare cartridge bay (%s)" % state
		&"grappling_hook":
			return "Grappling hook holster (%s)" % state
	return super()


func insert_hint(item: Item) -> String:
	match accepted_type:
		&"air_tank":
			return "rack the air tank"
		&"tank":
			return "rack the tank"
		&"recycler_cartridge":
			return "stow the cartridge"
		&"grappling_hook":
			return "holster the grappling hook"
	return super(item)


func take_hint(item: Item) -> String:
	match accepted_type:
		&"air_tank":
			return "take the air tank"
		&"tank":
			return "take the tank"
		&"recycler_cartridge":
			return "take the cartridge"
		&"grappling_hook":
			return "take the grappling hook"
	return super(item)


func _process(_delta: float) -> void:
	_update_lamp(false)


func _update_lamp(force: bool) -> void:
	var full := 1 if shown_occupant() != null else 0
	if not force and full == _was_full:
		return
	_was_full = full
	var color: Color = WornKit.COLORS["leaf"] if full == 1 else WornKit.COLORS["hazard"]
	_lamp_material.albedo_color = color
	_lamp_material.emission = color
	_lamp_material.emission_energy_multiplier = LAMP_ENERGY


func _configure_mount() -> void:
	var shape_node: CollisionShape3D = $CollisionShape3D
	var box := BoxShape3D.new()
	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.056, 0.016, 0.014)
	_lamp.mesh = lamp_mesh
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match accepted_type:
		&"air_tank":
			box.size = Vector3(0.36, 0.08, 0.36)
			shape_node.position = Vector3(0, 0.04, 0)
			_mount.position = Vector3(0, 0.34, 0.01)
			_mount.rotation = Vector3.ZERO
			_lamp.position = Vector3(0, 0.018, 0.184)
		&"tank":
			box.size = Vector3(0.38, 0.08, 0.36)
			shape_node.position = Vector3(0, 0.04, 0)
			_mount.position = Vector3(0, 0.34, 0.01)
			_mount.rotation = Vector3.ZERO
			_lamp.position = Vector3(0, 0.018, 0.184)
		&"recycler_cartridge":
			box.size = Vector3(0.36, 0.08, 0.36)
			shape_node.position = Vector3(0, 0.04, 0)
			_mount.position = Vector3(0, 0.252, 0.01)
			_mount.rotation = Vector3.ZERO
			_lamp.position = Vector3(0, 0.018, 0.184)
		&"grappling_hook":
			box.size = Vector3(0.56, 0.08, 0.28)
			shape_node.position = Vector3(0, 0.04, 0)
			_mount.position = Vector3(0, 0.30, 0.02)
			_mount.rotation_degrees = Vector3(0, 90, 0)
			_lamp.position = Vector3(0, 0.018, 0.144)
		_:
			box.size = Vector3(0.36, 0.08, 0.36)
			shape_node.position = Vector3(0, 0.04, 0)
			_mount.position = Vector3(0, 0.3, 0)
			_lamp.position = Vector3(0, 0.018, 0.184)
	shape_node.shape = box


func _build_mount() -> void:
	var kit := WornKit.new(absi(String(name).hash()) % 900 + 401)
	kit.handles = false
	kit.tidy()
	match accepted_type:
		&"air_tank":
			_build_tank_rack(kit, "petrol", "alloy", 0.36, [0.21, 0.49], true)
		&"tank":
			_build_tank_rack(kit, "oxide", "oxide", 0.38, [0.22, 0.52], false)
		&"recycler_cartridge":
			_build_cartridge_bay(kit)
		&"grappling_hook":
			_build_hook_holster(kit)
	var mesh := kit.build("MountMesh")
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## Bolted plinth, shaped retaining cup (tapered bowl for capsule air tanks, flat collar for
## cylinder tanks), rear spine stanchion and twin curved C-clamps with brass latch knuckles.
func _build_tank_rack(kit: WornKit, accent: String, clamp_tint: String, wide: float, clamp_ys: Array[float], capsule_cup: bool) -> void:
	# Base plinth seated 6 mm into the steel worktop (no coplanar overlap with shelf top).
	kit.block("gun", Vector3(wide, 0.042, 0.36), ShipKit.at(0, 0.015, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.bolt(ShipKit.at(sx * (wide * 0.5 - 0.032), 0.036, sz * 0.148, Vector3(-PI / 2.0, 0, 0)), 0.008, 0.006)
	# Front status lamp bezel housing.
	kit.block("umber", Vector3(0.088, 0.030, 0.024), ShipKit.at(0, 0.018, 0.174))
	# Retaining cup shaped for the tank bottom (concave bowl for air tank, straight collar for cylinder tank).
	var cup_center := ShipKit.at(0, 0.030, 0.01, Vector3(-PI / 2.0, 0, 0))
	if capsule_cup:
		kit.turned(accent, [Vector2(0.168, 0.0), Vector2(0.168, 0.052), Vector2(0.152, 0.070),
			Vector2(0.132, 0.070), Vector2(0.114, 0.026), Vector2(0.0, 0.026)], cup_center, 0.48, 0.22, 20)
		kit.turned("rubber", [Vector2(0.128, 0.064), Vector2(0.128, 0.076), Vector2(0.112, 0.076), Vector2(0.112, 0.034), Vector2(0.0, 0.034)], cup_center, 0.85, 0.0, 16)
	else:
		kit.turned(accent, [Vector2(0.172, 0.0), Vector2(0.172, 0.052), Vector2(0.150, 0.058), Vector2(0.147, 0.014), Vector2(0.0, 0.014)], cup_center, 0.5, 0.2, 20)
		kit.turned("rubber", [Vector2(0.144, 0.014), Vector2(0.144, 0.026), Vector2(0.0, 0.026)], cup_center, 0.85, 0.0, 16)
	# Rear vertical spine stanchion + bolted upper wall-tie flange (clear of wall panels at -0.215).
	kit.block("gun", Vector3(0.13, 0.55, 0.028), ShipKit.at(0, 0.305, -0.176))
	kit.block("umber", Vector3(0.08, 0.37, 0.010), ShipKit.at(0, 0.275, -0.158))
	kit.block("gun", Vector3(0.19, 0.056, 0.024), ShipKit.at(0, 0.52, -0.196))
	for side: float in [-1.0, 1.0]:
		kit.bolt(ShipKit.at(side * 0.080, 0.52, -0.184), 0.008, 0.006)
	# Twin curved C-clamps wrapping 210 deg around the tank, clear of its glowing band.
	for y: float in clamp_ys:
		kit.block("gun", Vector3(0.15, 0.036, 0.042), ShipKit.at(0, y, -0.162))
		var arc := PackedVector3Array()
		var steps := 16
		var r := 0.158
		for i in steps + 1:
			var a := lerpf(-1.84, 1.84, float(i) / steps)
			arc.append(Vector3(sin(a) * r, y, 0.01 - cos(a) * r))
		kit.tube(clamp_tint, 0.014, arc, Transform3D.IDENTITY, false, 0.45, 0.3, 8)
		# Brass toggle latch knuckles at both front tips of the C-clamp.
		for side: float in [-1.0, 1.0]:
			var tip := Vector3(side * sin(1.84) * r, y, 0.01 - cos(1.84) * r)
			kit.block("brass", Vector3(0.022, 0.030, 0.038), ShipKit.at(tip.x + side * 0.008, tip.y, tip.z + 0.012), 0.38, 0.55)
	_front_tag(kit, wide, 0.181)


## Slide-in box bay with corner guides, ribbed backframe, twin spring-clamp arms and a top
## dust-cap hood shaped for RecyclerCartridge (0.26 x 0.42 x 0.26 with 0.28 caps and top port).
func _build_cartridge_bay(kit: WornKit) -> void:
	kit.block("gun", Vector3(0.36, 0.042, 0.36), ShipKit.at(0, 0.015, 0))
	kit.block("rubber", Vector3(0.28, 0.010, 0.28), ShipKit.at(0, 0.038, 0.01))
	kit.block("umber", Vector3(0.088, 0.030, 0.024), ShipKit.at(0, 0.018, 0.174))
	# Front stop bumpers flanking the status lamp.
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.048, 0.032, 0.018), ShipKit.at(side * 0.092, 0.040, 0.152))
	# Four raised corner L-guides hugging the cartridge's bottom cap (non-overlapping arms).
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.block("umber", Vector3(0.020, 0.068, 0.056), ShipKit.at(sx * 0.150, 0.068, 0.01 + sz * 0.132))
			kit.block("umber", Vector3(0.036, 0.060, 0.020), ShipKit.at(sx * 0.120, 0.064, 0.01 + sz * 0.150))
			kit.bolt(ShipKit.at(sx * 0.150, 0.036, 0.01 + sz * 0.150, Vector3(-PI / 2.0, 0, 0)), 0.007, 0.006)
	# Rear vertical backframe with twin guide ribs & spring-clamp arms over the upper cap.
	kit.block("gun", Vector3(0.34, 0.51, 0.026), ShipKit.at(0, 0.285, -0.174))
	kit.block("petrol", Vector3(0.25, 0.046, 0.014), ShipKit.at(0, 0.455, -0.156))
	for side: float in [-1.0, 1.0]:
		kit.block("alloy", Vector3(0.018, 0.34, 0.018), ShipKit.at(side * 0.105, 0.245, -0.157))
		kit.block("alloy", Vector3(0.018, 0.032, 0.25), ShipKit.at(side * 0.153, 0.392, -0.030))
		kit.turned("brass", [Vector2(0.016, 0), Vector2(0.016, 0.018), Vector2(0.010, 0.024), Vector2(0, 0.024)],
			ShipKit.at(side * 0.162, 0.392, 0.055, Vector3(0, side * PI / 2.0, 0)), 0.38, 0.55, 8)
	kit.block("putty", Vector3(0.14, 0.070, 0.012), ShipKit.at(0, 0.26, -0.156))
	# Top hooded yoke with circular brass dust collar & front latch handle above the cartridge port.
	kit.block("gun", Vector3(0.24, 0.030, 0.22), ShipKit.at(0, 0.530, -0.055))
	kit.block("brass", Vector3(0.088, 0.016, 0.024), ShipKit.at(0, 0.530, 0.060), 0.38, 0.55)
	kit.turned("brass", [Vector2(0.072, 0.0), Vector2(0.072, 0.022), Vector2(0.058, 0.022), Vector2(0.058, 0.004), Vector2(0, 0.004)],
		ShipKit.at(0, 0.515, 0.01, Vector3(PI / 2.0, 0, 0)), 0.38, 0.55, 16)
	_front_tag(kit, 0.36, 0.181)


## Twin-fork horizontal holster rack shaped for GrapplingHook (barrel on port fork, grip in
## starboard rubber-lined pocket, glowing band left visible at the starboard end).
func _build_hook_holster(kit: WornKit) -> void:
	kit.block("gun", Vector3(0.58, 0.042, 0.28), ShipKit.at(0, 0.015, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.bolt(ShipKit.at(sx * 0.258, 0.036, sz * 0.108, Vector3(-PI / 2.0, 0, 0)), 0.008, 0.006)
	kit.block("umber", Vector3(0.088, 0.030, 0.024), ShipKit.at(0, 0.018, 0.134))
	# Rear steel mounting backboard with lighter putty shadow-plate & oxide header trim.
	kit.block("gun", Vector3(0.54, 0.44, 0.024), ShipKit.at(0, 0.25, -0.152))
	kit.block("putty", Vector3(0.46, 0.27, 0.014), ShipKit.at(0, 0.235, -0.137))
	kit.block("oxide", Vector3(0.46, 0.044, 0.014), ShipKit.at(0, 0.415, -0.137))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			kit.bolt(ShipKit.at(sx * 0.21, 0.235 + sy * 0.115, -0.130), 0.007, 0.005)
	# Left (port) barrel saddle: pedestal post + curved steel U-fork hugging the round barrel.
	kit.block("gun", Vector3(0.048, 0.23, 0.052), ShipKit.at(-0.16, 0.15, 0.02))
	var fork := PackedVector3Array()
	for i in 11:
		var a := lerpf(-2.15, 2.15, float(i) / 10.0)
		fork.append(Vector3(-0.16, 0.32 - cos(a) * 0.056, 0.02 + sin(a) * 0.056))
	kit.tube("steel", 0.013, fork, Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	kit.block("brass", Vector3(0.032, 0.022, 0.022), ShipKit.at(-0.16, 0.358, 0.072), 0.38, 0.55)
	# Right (starboard) grip holster pocket: rubber-lined U-cradle with oxide strap & latch.
	kit.block("gun", Vector3(0.128, 0.19, 0.068), ShipKit.at(0.06, 0.125, 0.02))
	kit.block("rubber", Vector3(0.144, 0.016, 0.100), ShipKit.at(0.06, 0.224, 0.02))
	for sz: float in [-1.0, 1.0]:
		kit.block("umber", Vector3(0.144, 0.155, 0.018), ShipKit.at(0.06, 0.300, 0.02 + sz * 0.056))
		kit.block("oxide", Vector3(0.034, 0.125, 0.010), ShipKit.at(0.06, 0.315, 0.02 + sz * 0.070))
	kit.turned("brass", [Vector2(0.014, 0), Vector2(0.014, 0.020), Vector2(0, 0.020)],
		ShipKit.at(0.06, 0.352, 0.095), 0.38, 0.55, 8)
	# Pair of iron line cleats on the front deck rail.
	for cx: float in [-0.20, 0.20]:
		kit.block("iron", Vector3(0.052, 0.016, 0.020), ShipKit.at(cx, 0.054, 0.095), 0.42, 0.45)
		kit.block("iron", Vector3(0.018, 0.018, 0.010), ShipKit.at(cx, 0.041, 0.095), 0.42, 0.45)
	_front_tag(kit, 0.58, 0.141)


## Small riveted stencil tag on the front-left corner of the base plinth.
func _front_tag(kit: WornKit, wide: float, front_z: float) -> void:
	if tag == "":
		return
	kit.stencil(tag.to_upper(), ShipKit.at(-wide * 0.28, 0.018, front_z + 0.002), 0.022, "letters")
