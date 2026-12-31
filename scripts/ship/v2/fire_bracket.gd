class_name FireBracket
extends ItemSocket
## The fire extinguisher's place at the landing's fire point: a foot it stands on, two clips
## behind it and a lamp. The host fills it up while it's here (FireExtinguisher). The lamp is
## green when it's full, amber while it fills and red with nothing in it. Its origin is on
## the wall, at the height of the foot's top, with +Z into the room.

const FOOT := Vector3(0.24, 0.08, 0.24)
const LAMP_ENERGY := 1.4

var _shown := ""


func _ready() -> void:
	super()
	_label.visible = false
	_lamp_material.emission_energy_multiplier = LAMP_ENERGY
	var kit := WornKit.new(278)
	kit.handles = false
	kit.tidy()
	kit.block("gun", Vector3(FOOT.x - 0.02, 0.03, FOOT.z - 0.045), ShipKit.at(0, -0.018, FOOT.z / 2.0 + 0.017))
	kit.turned("rubber", [Vector2(0.1, -0.004), Vector2(0.1, 0.014), Vector2(0.09, 0.014), Vector2(0.088, 0.003), Vector2(0, 0.003)],
		ShipKit.at(0, 0, _mount.position.z, Vector3(-PI / 2.0, 0, 0)), 0.85, 0.0, 20)
	for side: float in [-1.0, 1.0]:
		kit.block("gun", Vector3(0.018, 0.05, 0.15), ShipKit.at(side * 0.08, -0.055, 0.115, Vector3(0.25, 0, 0)))
	kit.block("umber", Vector3(0.09, 0.036, 0.018), ShipKit.at(0, -0.018, FOOT.z - 0.004))
	# The clips go round the back of the bottle, clear of its band and its horn.
	for y: float in [0.32, 0.44]:
		kit.block("iron", Vector3(0.1, 0.028, 0.04), ShipKit.at(0, y, 0.044), 0.42, 0.45)
		var arc := PackedVector3Array()
		for i in 13:
			var turn := lerpf(-1.75, 1.2, i / 12.0)
			arc.append(Vector3(sin(turn) * 0.093, y, _mount.position.z - cos(turn) * 0.093))
		kit.tube("iron", 0.007, arc, Transform3D.IDENTITY, false, 0.42, 0.45, 6)
	var looks := kit.build("Looks")
	looks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(looks)
	_show_lamp()


func interact_hint() -> String:
	return "Fire extinguisher bracket (%s)" % ("full" if shown_occupant() else "empty")


func insert_hint(_item: Item) -> String:
	return "put the fire extinguisher back, to fill it"


func take_hint(item: Item) -> String:
	return "take the fire extinguisher (%s)" % item.detail()


func _process(_delta: float) -> void:
	_show_lamp()


func _show_lamp() -> void:
	var bottle := shown_occupant() as FireExtinguisher
	var tint := "failed"
	if bottle:
		tint = "working" if bottle.charge >= 1.0 else "screen"
	if tint == _shown:
		return
	_shown = tint
	_lamp_material.albedo_color = WornKit.color(tint)
	_lamp_material.emission = WornKit.color(tint)
