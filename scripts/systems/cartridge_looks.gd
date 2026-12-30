class_name CartridgeLooks
extends RefCounted
## What a recycler cartridge looks like, built with WornKit: two eight-sided caps, a cage of
## bars and the filter behind them. Only looks: what collides is the box in the item's scene.
##
## The filter says how good it is. A fresh one glows green, so it shows in red light too. A
## spent one is black, and each good stroke of the pump cleans one of its rows, from the top
## down. A clean row is green but dull: only a fresh cartridge shines. The caps and bars say
## whose it is: the ship's are old and dark, a customer's are pale and nearly new.
##
## The scene's Band is between BAND_LOW and BAND_HIGH, right over the bottom cap. So the filter
## shows in one piece, and its upper half in the player's own hand too. Nothing here may be
## drawn over the band.

const ROWS := RecyclerCartridge.RINSES
const HALF := 0.21
const WIDE := 0.28
const BAND_LOW := -0.145
const BAND_HIGH := -0.065
const FILTER_LOW := -0.058
const FILTER_HIGH := 0.12
const FILTER_WIDE := 0.212
## How much a regular octagon's slopes take off each corner, for its width.
const CUT := 0.2929
## How bright a fresh one is, beside the brightest lamp.
const GLOW := 0.16
## A prism lies along Z, and a cartridge stands along Y.
const UP := Vector3(-PI / 2.0, 0, 0)

## The filter by how many rows are clean, and the fresh one at FRESH: the same for all of them.
const FRESH := -1
static var _filters: Dictionary[int, ArrayMesh] = {}


## The caps, the bars and what's written on them.
static func shell(item: Item, customers: bool) -> ArrayMesh:
	var kit := _kit(item, customers)
	var cap := "letters" if customers else "bone"
	var bars := "letters" if customers else "gun"
	_slab(kit, cap, WIDE, -HALF, -0.152)
	_slab(kit, "rubber", 0.276, -0.152, BAND_LOW)
	_slab(kit, "rubber", 0.276, BAND_HIGH, FILTER_LOW)
	_slab(kit, "gun", 0.25, FILTER_HIGH, 0.132)
	_slab(kit, cap, WIDE, 0.132, 0.182)
	_slab(kit, cap, 0.236, 0.182, 0.192)
	# Where the recycler's pipe goes in, under the handle.
	kit.turned("gun", [Vector2(0.046, 0.19), Vector2(0.046, 0.202), Vector2(0.034, 0.202), Vector2(0.034, 0.194), Vector2(0, 0.194)],
		ShipKit.at(0, 0, 0, UP), 0.5, 0.2, 14)
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		var at := turn * Vector3(0, 0, 0.123)
		kit.tube(bars, 0.0075, [at + Vector3.UP * (FILTER_LOW - 0.004), at + Vector3.UP * (FILTER_HIGH + 0.004)], Transform3D.IDENTITY, false, 0.5, 0.0, 6)
		if i % 2 == 0:
			kit.bolt(Transform3D(turn, turn * Vector3(0, 0.187, 0.103)) * ShipKit.at(0, 0.005, 0, UP), 0.008, 0.005)
	var worn_by := kit.wear
	kit.wear = minf(worn_by, 0.6)  # Still to be read.
	for i in 4:
		var side := Transform3D(Basis(Vector3.UP, TAU * i / 4.0), Vector3.ZERO)
		kit.stencil("DEPOT" if customers else "FILTER", side * ShipKit.at(0, -0.181, WIDE / 2.0), 0.029, "ink")
	kit.wear = worn_by
	return _mesh(kit)


static func handle(item: Item, customers: bool) -> ArrayMesh:
	var kit := _kit(item, customers)
	kit.tube("brass", 0.008, [Vector3(-0.075, 0.186, 0), Vector3(-0.07, 0.232, 0), Vector3(0.07, 0.232, 0), Vector3(0.075, 0.186, 0)],
		Transform3D.IDENTITY, false, 0.42, 0.45, 8)
	return _mesh(kit)


## The filter of a cartridge with `clean` of its ROWS clean, or of a FRESH one.
static func filter(clean: int) -> ArrayMesh:
	if not _filters.has(clean):
		var kit := WornKit.new(269)
		kit.wear = 0.0
		kit.rust = 0.0
		if clean == FRESH:
			# Four boxes across each other are an eight-sided one.
			for i in 4:
				kit.lamp("working", Vector3(FILTER_WIDE, FILTER_HIGH - FILTER_LOW, FILTER_WIDE * (1.0 - 2.0 * CUT)),
					ShipKit.at(0, (FILTER_LOW + FILTER_HIGH) / 2.0, 0, Vector3(0, PI / 4.0 * i, 0)), GLOW)
		else:
			var high := (FILTER_HIGH - FILTER_LOW) / ROWS
			for row in ROWS:
				var done := row < clean
				kit.dust = 0.0 if done else 0.6
				kit.grime = 0.2 if done else 2.0
				var top := FILTER_HIGH - row * high
				_slab(kit, "filter" if done else "soot", FILTER_WIDE, top - high + 0.002, top, 0.8)
				_slab(kit, "soot", FILTER_WIDE - 0.012, top - high, top - high + 0.002, 0.9)
		_filters[clean] = _mesh(kit)
	return _filters[clean]


## An eight-sided slab from one height to another, `wide` across its flat sides.
static func _slab(kit: WornKit, tint: String, wide: float, low: float, high: float, rough := 0.55) -> void:
	kit.prism(tint, WornKit.octagon(Vector2.ONE * wide, wide * CUT), high - low, ShipKit.at(0, (low + high) / 2.0, 0, UP), PackedVector2Array(), rough)


## Each is worn its own way, and the same way on every peer, by its name.
static func _kit(item: Item, customers: bool) -> WornKit:
	var kit := WornKit.new(absi(String(item.name).hash()) % 900 + 1)
	kit.wear = 0.35 if customers else 1.15
	kit.rust = 0.1 if customers else 0.7
	kit.dust = 0.1 if customers else 0.4
	kit.grime = 0.2 if customers else 0.9
	return kit


static func _mesh(kit: WornKit) -> ArrayMesh:
	var built := kit.build()
	var mesh: ArrayMesh = built.mesh
	built.free()
	return mesh
