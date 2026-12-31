class_name HoseLooks
extends RefCounted
## What the end of a fuel hose looks like, built with WornKit: a coupling with a locking ring
## that goes into a port or a reel at -Z, a sleeve to hold it by, and the start of the hose at
## +Z. Only looks: what collides is the box in the item's scene. The scene's Band is behind the
## locking ring, at BAND_Z. FuelHose moves all of it, and draws the rest of the hose.

const BAND_Z := -0.03
const BAND_HALF := 0.015
const SLEEVE := 0.063
const LUGS := 8


static func coupling(item: Item) -> MeshInstance3D:
	var kit := _kit(item)
	var place := Transform3D.IDENTITY
	# Backwards, so that the profile runs from the port to the hose.
	kit.turned("brass", [Vector2(0.034, -0.12), Vector2(0.034, -0.142), Vector2(0.046, -0.142), Vector2(0.05, -0.136), Vector2(0.05, -0.106)], place, 0.4, 0.45, 18)
	kit.turned("soot", [Vector2(0, -0.12), Vector2(0.034, -0.12)], place, 0.9, 0.0, 18)
	kit.turned("iron", [Vector2(0.048, -0.108), Vector2(0.068, -0.108), Vector2(0.072, -0.102), Vector2(0.072, -0.06), Vector2(0.066, -0.054), Vector2(0.066, 0.004), Vector2(0.05, 0.004)], place, 0.42, 0.45, 20)
	for i in LUGS:  # What a glove turns it by.
		kit.block("iron", Vector3(0.018, 0.011, 0.034), Transform3D(Basis(Vector3.BACK, TAU * i / LUGS), Vector3.ZERO) * ShipKit.at(0, 0.0725, -0.081), 0.42, 0.45)
	for z: float in [BAND_Z - BAND_HALF - 0.0035, BAND_Z + BAND_HALF + 0.0035]:
		kit.turned("rubber", [Vector2(0.065, z - 0.0035), Vector2(0.0735, z - 0.0035), Vector2(0.0735, z + 0.0035), Vector2(0.065, z + 0.0035)], place, 0.85, 0.0, 20)
	# Where the sleeve ends, the hose is crimped on.
	kit.turned("gun", [Vector2(SLEEVE - 0.004, 0.088), Vector2(0.071, 0.09), Vector2(0.071, 0.1), Vector2(0.056, 0.104)], place, 0.5, 0.2, 20)
	kit.turned("bare", [Vector2(0.054, 0.104), Vector2(0.061, 0.106), Vector2(0.061, 0.128), Vector2(0.054, 0.13)], place, 0.45, 0.4, 18)
	kit.turned("rubber", [Vector2(FuelHose.LINE_RADIUS, 0.1), Vector2(FuelHose.LINE_RADIUS, 0.18), Vector2(0, 0.18)], place, 0.85, 0.0, 18)
	var looks := kit.build("Looks")
	item.add_child(looks)

	# The sleeve is yellow, because it's there to be held.
	var grip := _kit(item)
	grip.wear = 0.6
	grip.turned("rubber", [Vector2(SLEEVE - 0.004, 0.0), Vector2(SLEEVE - 0.004, 0.092)], place, 0.9, 0.0, 20)
	for i in 4:
		var z := 0.006 + i * 0.021
		grip.turned("grip", [Vector2(SLEEVE - 0.005, z), Vector2(SLEEVE, z + 0.002), Vector2(SLEEVE, z + 0.015), Vector2(SLEEVE - 0.005, z + 0.017)], place, 0.75, 0.0, 20)
	looks.add_child(grip.build("Grip"))
	return looks


## Each is worn its own way, and the same way on every peer, by its name.
static func _kit(item: Item) -> WornKit:
	var kit := WornKit.new(absi(String(item.name).hash()) % 900 + 1)
	kit.wear = 1.0
	kit.rust = 0.4
	kit.dust = 0.3
	kit.grime = 0.9
	return kit
