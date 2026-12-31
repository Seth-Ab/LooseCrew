class_name FillCradle
extends ItemSocket
## The air store's filling cradle: a socket for one air tank on the filling station's ledge.
## The host owns what's in it (ItemSocket), and the valve beside it (FillValve) fills it.
##
## This draws what the station shows: a gauge beside the cradle that follows the tank's air, a
## lamp (amber while it fills, green when the tank is full, red while the station can't work,
## dark otherwise) and a hose that's on the tank while there's one. All of it comes from what
## every peer already has, so nothing is sent for it. Its origin is on the ledge, +Z into
## the room.

const LAMP_ENERGY := 1.6
## Over the lamp and the valve, where the tank's label doesn't hide it.
const GAUGE := Vector3(0.44, 0.83, -0.18)
const GAUGE_RADIUS := 0.085
## Where the hose comes out under the valve, and the tank's own valve.
const HOSE_FROM := Vector3(0.44, 0.2, -0.16)
const HOSE_TO := Vector3(0, 0.684, -0.06)
## The lamp's color for each FillValve.State.
const TINTS := {
	FillValve.State.IDLE: "soot", FillValve.State.FILLING: "screen",
	FillValve.State.FULL: "working", FillValve.State.DOWN: "failed",
}

var _needle: MeshInstance3D
var _hose_on: MeshInstance3D
var _hose_off: MeshInstance3D
var _shown_state := -1
var _shown_air := -1

@onready var _valve: FillValve = $"../FillValve"


func _ready() -> void:
	super()
	_label.visible = false
	_build()
	_show()


func interact_hint() -> String:
	return "Filling cradle (%s)" % ("full" if shown_occupant() else "empty: it takes an air tank")


func insert_hint(_item: Item) -> String:
	return "put the air tank in, to fill it"


func take_hint(item: Item) -> String:
	return "take the air tank (%s)" % item.detail()


func _process(_delta: float) -> void:
	_show()


## Touches only what has changed: the gauge moves a percent at a time, like the tank's own.
func _show() -> void:
	var tank := shown_occupant() as AirTank
	var percent := roundi(tank.air * 100.0) if tank else 0
	if percent != _shown_air:
		_shown_air = percent
		_needle.rotation.z = WornKit.dial_turn(percent / 100.0)
	_hose_on.visible = tank != null
	_hose_off.visible = tank == null
	var now := _valve.state()
	if now != _shown_state:
		_shown_state = now
		var tint := WornKit.color(TINTS[now])
		_lamp_material.albedo_color = tint
		_lamp_material.emission = tint
		_lamp_material.emission_energy_multiplier = 0.0 if now == FillValve.State.IDLE else LAMP_ENERGY


func _build() -> void:
	var kit := WornKit.new(282)
	kit.handles = false
	kit.tidy()
	kit.block("gun", Vector3(0.35, 0.042, 0.34), ShipKit.at(0, 0.015, 0))
	# A bowl for the tank's round foot, lined with rubber, as in the workshop's racks.
	var bowl := ShipKit.at(0, 0.03, 0, Vector3(-PI / 2.0, 0, 0))
	kit.turned("petrol", [Vector2(0.166, 0.0), Vector2(0.166, 0.052), Vector2(0.152, 0.07),
		Vector2(0.132, 0.07), Vector2(0.114, 0.026), Vector2(0.0, 0.026)], bowl, 0.48, 0.22, 20)
	kit.turned("rubber", [Vector2(0.128, 0.064), Vector2(0.128, 0.076), Vector2(0.112, 0.076),
		Vector2(0.112, 0.034), Vector2(0.0, 0.034)], bowl, 0.85, 0.0, 16)
	# Its back, with two clips that go round the tank clear of its band.
	kit.block("gun", Vector3(0.15, 0.52, 0.02), ShipKit.at(0, 0.3, -0.165))
	for y: float in [0.2, 0.5]:
		kit.block("iron", Vector3(0.11, 0.03, 0.022), ShipKit.at(0, y, -0.156), 0.42, 0.45)
		var arc := PackedVector3Array()
		for i in 15:
			var turn := lerpf(-1.75, 1.75, i / 14.0)
			arc.append(Vector3(sin(turn) * 0.153, y, -cos(turn) * 0.153))
		kit.tube("steel", 0.01, arc, Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	kit.dial(GAUGE_RADIUS, ShipKit.at(GAUGE.x, GAUGE.y, GAUGE.z), 0.0, false)
	# The lamp's housing, with a hood over it.
	var lamp := _lamp.position
	kit.plate("gun", Vector2(0.17, 0.075), ShipKit.at(lamp.x, lamp.y, -0.182), 0.018)
	kit.block("gun", Vector3(0.17, 0.008, 0.045), ShipKit.at(lamp.x, lamp.y + 0.042, -0.16))
	add_child(_still(kit, "Looks"))

	var hand := WornKit.new(282)
	hand.tidy()
	hand.dial_hand(GAUGE_RADIUS)
	_needle = _still(hand, "Needle")
	_needle.position = GAUGE
	add_child(_needle)

	_hose_on = _hose("HoseOn", [HOSE_FROM, Vector3(0.4, 0.08, -0.11), Vector3(0.27, 0.2, -0.07),
		Vector3(0.22, 0.55, -0.1), Vector3(0.12, 0.7, -0.13), Vector3(0, HOSE_TO.y, HOSE_TO.z - 0.05)], ShipKit.at(HOSE_TO.x, HOSE_TO.y, HOSE_TO.z - 0.05))
	# Hung up by its end, beside the cradle's back.
	_hose_off = _hose("HoseOff", [HOSE_FROM, Vector3(0.4, 0.07, -0.11), Vector3(0.28, 0.1, -0.1),
		Vector3(0.235, 0.3, -0.13), Vector3(0.235, 0.46, -0.145)], ShipKit.at(0.235, 0.485, -0.145, Vector3(-PI / 2.0, 0, 0)))


## The filling hose along `points`, with its brass end at `end`.
func _hose(title: String, points: PackedVector3Array, end: Transform3D) -> MeshInstance3D:
	var kit := WornKit.new(283)
	kit.tidy()
	kit.tube("rubber", 0.013, points, Transform3D.IDENTITY, true, 0.72, 0.0, 8)
	kit.turned("brass", [Vector2(0, -0.03), Vector2(0.019, -0.03), Vector2(0.022, -0.02), Vector2(0.022, 0.02), Vector2(0.017, 0.045), Vector2(0, 0.045)],
		end, 0.4, 0.45, 10)
	var mesh := _still(kit, title)
	add_child(mesh)
	return mesh


func _still(kit: WornKit, title: String) -> MeshInstance3D:
	var mesh := kit.build(title)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
