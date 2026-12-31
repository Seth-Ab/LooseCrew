class_name ExtinguisherLooks
extends RefCounted
## What the fire extinguisher looks like, built with WornKit. Only looks: what collides is the
## cylinder in the item's scene, and FireBracket is shaped round it.
##
## It's a slim red bottle with a lever, a hose and a black horn, so that nobody takes it for an
## air tank, which is fat and blue. The front, with the gauge, is +Z, towards its holder, and
## the spray goes to -Z. On its bracket or loose the horn is clipped to the bottle's side. In a
## hand it points ahead. The scene's Band is low on the bottle, between BAND_LOW and
## BAND_HIGH, where neither the horn nor the hose hides it.

const RADIUS := 0.084
const HALF := 0.3
const BAND_LOW := -0.205
const BAND_HIGH := -0.115
const SIDES := 24
const GAUGE_RADIUS := 0.025
const GAUGE_AT := Vector3(0, 0.1, RADIUS - 0.008)
const LETTERS_Y := -0.035
## The horn's mouth, in a hand.
const MOUTH := Vector3(0, 0.3, -0.29)
## The lathe turns things round Z, and a bottle stands along Y.
const UP := Vector3(-PI / 2.0, 0, 0)
## A stowed horn's middle is this far from the bottle's.
const CLIPPED := 0.122


## Adds the bottle and its valve, and returns the gauge's needle, which show_charge() turns.
static func bottle(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	var up := ShipKit.at(0, 0, 0, UP)
	kit.turned("rubber", [Vector2(0, -HALF), Vector2(0.078, -HALF), Vector2(0.082, -0.292), Vector2(0.082, -0.268)], up, 0.85, 0.0, SIDES)
	kit.turned("warning", [Vector2(0.076, -0.276), Vector2(RADIUS, -0.262), Vector2(RADIUS, 0.165), Vector2(0.079, 0.194), Vector2(0.064, 0.22),
		Vector2(0.042, 0.238), Vector2(0.029, 0.246)], up, 0.4, 0.1, SIDES, true, true)
	for y: float in [BAND_LOW - 0.004, BAND_HIGH + 0.004]:
		kit.turned("rubber", [Vector2(RADIUS - 0.002, y - 0.004), Vector2(0.0905, y - 0.004), Vector2(0.0905, y + 0.004), Vector2(RADIUS - 0.002, y + 0.004)], up, 0.85, 0.0, SIDES)
	# The clip for the horn.
	kit.block("iron", Vector3(0.03, 0.02, 0.034), ShipKit.at(RADIUS + 0.008, 0.075, 0), 0.42, 0.45)
	var worn_by := kit.wear
	kit.wear = 0.6  # Still to be read.
	for turn: float in [0.0, 150.0, 220.0]:
		for i in 4:
			var at := deg_to_rad(turn) + (i - 1.5) * 0.031 / RADIUS
			kit.stencil("FIRE"[i], Transform3D(Basis(Vector3.UP, at)) * ShipKit.at(0, LETTERS_Y, RADIUS), 0.044)
	kit.wear = worn_by
	kit.dial(GAUGE_RADIUS, Transform3D(Basis.IDENTITY, GAUGE_AT), 0.0, false)
	var looks := kit.build("Looks")
	item.add_child(looks)

	var valve := _kit(item)
	valve.turned("brass", [Vector2(0.033, 0.236), Vector2(0.033, 0.256), Vector2(0.021, 0.262), Vector2(0.021, 0.285)], up, 0.4, 0.45, 12)
	valve.block("brass", Vector3(0.042, 0.042, 0.066), ShipKit.at(0, 0.3, 0), 0.4, 0.45)
	# What the hand carries it by, and the lever over it.
	valve.block("iron", Vector3(0.022, 0.01, 0.12), ShipKit.at(0, 0.297, 0.085, Vector3(0.12, 0, 0)), 0.42, 0.45)
	valve.block("gun", Vector3(0.024, 0.01, 0.14), ShipKit.at(0, 0.335, 0.075, Vector3(-0.16, 0, 0)), 0.5, 0.2)
	item.add_child(valve.build("Valve"))

	var hand := _kit(item)
	hand.dial_hand(GAUGE_RADIUS)
	var needle := hand.build("Needle")
	needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	needle.position = GAUGE_AT
	looks.add_child(needle)
	return needle


## Turns the needle of bottle() to `charge`, from 0 to 1.
static func show_charge(needle: MeshInstance3D, charge: float) -> void:
	needle.rotation.z = WornKit.dial_turn(charge)


## The hose and the horn, pointing ahead or clipped to the bottle's side.
static func horn(item: Item, aimed: bool) -> ArrayMesh:
	var kit := _kit(item)
	var place := ShipKit.at(0, MOUTH.y, -0.03, Vector3(0, PI, 0))
	var hose := PackedVector3Array([Vector3(0.018, 0.3, 0.012), Vector3(0.085, 0.285, 0.01), Vector3(0.115, 0.2, -0.03),
		Vector3(0.07, 0.17, -0.1), Vector3(0.012, 0.215, -0.11), Vector3(0, 0.29, -0.075)])
	if not aimed:
		place = ShipKit.at(CLIPPED, 0.13, 0, Vector3(PI / 2.0, 0, 0))
		hose = PackedVector3Array([Vector3(0.018, 0.3, 0), Vector3(0.075, 0.305, 0), Vector3(0.125, 0.26, 0), Vector3(CLIPPED + 0.004, 0.19, 0), Vector3(CLIPPED, 0.125, 0)])
	kit.tube("rubber", 0.0095, hose, Transform3D.IDENTITY, true, 0.8, 0.0, 8)
	kit.turned("gun", [Vector2(0, 0), Vector2(0.016, 0), Vector2(0.018, 0.012), Vector2(0.016, 0.07), Vector2(0.013, 0.078)], place, 0.6, 0.0, 12)
	kit.turned("rubber", [Vector2(0.013, 0.07), Vector2(0.018, 0.1), Vector2(0.036, 0.19 if not aimed else 0.26), Vector2(0.031, 0.19 if not aimed else 0.26), Vector2(0.01, 0.1), Vector2(0, 0.1)], place, 0.75, 0.0, 16)
	var made := kit.build("Horn")
	var mesh: ArrayMesh = made.mesh
	made.free()  # Only its mesh is wanted.
	return mesh


## Each is worn its own way, and the same way on every peer, by its name.
static func _kit(item: Item) -> WornKit:
	var kit := WornKit.new(absi(String(item.name).hash()) % 900 + 1)
	kit.wear = 0.95
	kit.rust = 0.4
	kit.dust = 0.3
	kit.grime = 0.7
	return kit
