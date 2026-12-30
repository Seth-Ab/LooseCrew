class_name TankLooks
extends RefCounted
## What the two kinds of tank look like, built with WornKit. An item's dress() calls one of
## these. Only looks: what collides is the CollisionShape3D in the item's scene, a cylinder
## RADIUS wide from -HALF to HALF, and the racks in SparesSocket are shaped round it.
##
## The front, with the gauge, is +Z: towards whoever holds the tank, and away from the back
## of whoever wears it. Between BAND_LOW and BAND_HIGH is the scene's Band, which sticks out
## further than the bottle, so nothing here may be drawn over it.

const RADIUS := 0.14
const HALF := 0.3
const BAND_LOW := -0.01
const BAND_HIGH := 0.11
const SIDES := 28
## The lathe turns things round Z, and a tank stands along Y.
const UP := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3.ZERO)
## The same, with the seam in the paint at the back.
const BODY := Transform3D(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3.ZERO)
const MARK_Y := -0.082
const GAUGE_RADIUS := 0.034
## How deep the gauge's back is in the bottle: its rim then sticks out 2 cm.
const GAUGE_AT := Vector3(0, MARK_Y, RADIUS - 0.01)


## A bottle to breathe from: the only thing aboard in "air" blue, with a domed shoulder, two
## straps, a brass valve, a gauge and O2 on it. Returns the gauge's needle, which show_air()
## turns.
static func air_tank(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	# The foot and the round base sink into the rubber of a workshop rack.
	kit.turned("gun", [Vector2(0, -HALF), Vector2(0.099, -HALF), Vector2(0.105, -0.293), Vector2(0.105, -0.262)], UP, 0.5, 0.2, SIDES)
	kit.turned("air", [Vector2(0.09, -0.274), Vector2(0.112, -0.262), Vector2(0.127, -0.236), Vector2(0.136, -0.212), Vector2(RADIUS, -0.188),
		Vector2(RADIUS, 0.19), Vector2(0.136, 0.213), Vector2(0.124, 0.238), Vector2(0.104, 0.26), Vector2(0.078, 0.277),
		Vector2(0.05, 0.289), Vector2(0.037, 0.298), Vector2(0.037, 0.312)], BODY, 0.45, 0.0, SIDES, true, true)
	for y: float in [-0.172, 0.19]:
		_strap(kit, y)
	_band_rims(kit)
	# One of the three is in sight from every side, and the first is beside the gauge.
	for turn: float in [-48.0, 72.0, 192.0]:
		_write_round(kit, "O2", deg_to_rad(turn), 0.066, 0.052)
	kit.dial(GAUGE_RADIUS, Transform3D(Basis.IDENTITY, GAUGE_AT), 0.0, false)
	var looks := kit.build("Looks")
	item.add_child(looks)

	var valve := _kit(item)
	valve.turned("brass", [Vector2(0.034, 0.3), Vector2(0.034, 0.32), Vector2(0.023, 0.326), Vector2(0.023, 0.362), Vector2(0.012, 0.368), Vector2(0.012, 0.386)], UP, 0.4, 0.45, 12)
	valve.turned("brass", [Vector2(0.013, 0.0), Vector2(0.013, 0.038), Vector2(0.018, 0.04), Vector2(0.018, 0.054), Vector2(0, 0.054)],
		ShipKit.at(0, 0.344, 0, Vector3(0, PI, 0)), 0.4, 0.45, 10)
	valve.turned("gun", [Vector2(0, 0.38), Vector2(0.038, 0.38), Vector2(0.041, 0.385), Vector2(0.041, 0.393), Vector2(0.036, 0.398), Vector2(0, 0.398)], UP, 0.5, 0.0, 14)
	item.add_child(valve.build("Valve"))

	var hand := _kit(item)
	hand.dial_hand(GAUGE_RADIUS)
	var needle := hand.build("Needle")
	needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	needle.position = GAUGE_AT
	looks.add_child(needle)
	return needle


## Turns the needle of air_tank() to `air`, from 0 to 1.
static func show_air(needle: MeshInstance3D, air: float) -> void:
	needle.rotation.z = WornKit.dial_turn(air)


## The same family, but plainly not for breathing: olive, blunt, with a guard round its valve
## and no gauge.
static func plain_tank(item: Item) -> void:
	var kit := _kit(item)
	kit.turned("olive", [Vector2(0, -HALF), Vector2(0.131, -HALF), Vector2(RADIUS, -0.288), Vector2(RADIUS, 0.215), Vector2(0.133, 0.238),
		Vector2(0.112, 0.252), Vector2(0.03, 0.262)], BODY, 0.5, 0.0, SIDES)
	# Rolled into the sheet, where the bottle has its straps.
	for y: float in [-0.185, 0.212]:
		kit.turned("olive", [Vector2(RADIUS - 0.001, y - 0.012), Vector2(0.1445, y - 0.004), Vector2(0.1445, y + 0.004), Vector2(RADIUS - 0.001, y + 0.012)], UP, 0.5, 0.0, SIDES)
	kit.turned("gun", [Vector2(0.09, 0.25), Vector2(0.09, 0.322), Vector2(0.081, 0.322), Vector2(0.081, 0.25)], UP, 0.5, 0.2, SIDES)
	_band_rims(kit)
	for turn: float in [0.0, 120.0, 240.0]:
		_write_round(kit, "TANK", deg_to_rad(turn), 0.05, 0.042)
	item.add_child(kit.build("Looks"))
	var valve := _kit(item)
	valve.turned("iron", [Vector2(0.03, 0.255), Vector2(0.03, 0.29), Vector2(0.018, 0.296), Vector2(0.018, 0.335), Vector2(0, 0.335)], UP, 0.5, 0.3, 12)
	valve.block("gun", Vector3(0.09, 0.016, 0.02), ShipKit.at(0, 0.343, 0, Vector3(0, 0.6, 0)))
	item.add_child(valve.build("Valve"))


## Each tank is worn its own way, and the same way on every peer, by its name.
static func _kit(item: Item) -> WornKit:
	var kit := WornKit.new(absi(String(item.name).hash()) % 900 + 1)
	kit.wear = 1.05
	kit.rust = 0.45
	kit.dust = 0.3
	kit.grime = 0.8
	return kit


static func _strap(kit: WornKit, y: float) -> void:
	kit.turned("rubber", [Vector2(RADIUS - 0.004, y - 0.016), Vector2(0.1445, y - 0.014), Vector2(0.1445, y + 0.014), Vector2(RADIUS - 0.004, y + 0.016)], UP, 0.85, 0.0, SIDES)
	kit.block("iron", Vector3(0.036, 0.036, 0.008), Transform3D(Basis(Vector3.UP, deg_to_rad(135.0))) * ShipKit.at(0, y, 0.144), 0.42, 0.45)


## A dark edge above and below the band, so that it reads as a lamp let into the tank.
static func _band_rims(kit: WornKit) -> void:
	for y: float in [BAND_LOW - 0.004, BAND_HIGH + 0.004]:
		kit.turned("rubber", [Vector2(RADIUS - 0.002, y - 0.004), Vector2(0.1465, y - 0.004), Vector2(0.1465, y + 0.004), Vector2(RADIUS - 0.002, y + 0.004)], UP, 0.85, 0.0, SIDES)


## Sprayed on round the tank, a letter at a time, or its ends would float off the curve.
static func _write_round(kit: WornKit, text: String, turn: float, height: float, apart: float) -> void:
	var worn_by := kit.wear
	kit.wear = 0.6  # Still to be read.
	for i in text.length():
		var at := turn + (i - (text.length() - 1) / 2.0) * apart / RADIUS
		kit.stencil(text[i], Transform3D(Basis(Vector3.UP, at)) * ShipKit.at(0, MARK_Y, RADIUS), height)
	kit.wear = worn_by
