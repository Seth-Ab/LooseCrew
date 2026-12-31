class_name DocketLooks
extends RefCounted
## What a docket looks like, built with WornKit: paper off the contract terminal's roll, with
## the roll's punched edges down both sides, torn off at the foot, and a stamp. Only looks: what
## collides is the box in the item's scene. Docket writes on it.
##
## Nothing sticks out of Docket.SIZE, so that a clipped one hides no more of the desk than its
## paper. The scene's Band is over its top edge.

const FACE := Docket.THICK / 2.0
const LEFT := -Docket.SIZE.x / 2.0
const FOOT := Docket.ABOVE - Docket.SIZE.y
## The strips with the holes: how wide, and how far from one hole to the next.
const STRIP := 0.009
const STEP := 0.0125
const TEAR := 0.008
## The stamp is in the corner below the writing, clear of the hand.
const STAMP := Vector2(0.079, FOOT + 0.031)
const STAMP_RADIUS := 0.02


static func paper(item: Item) -> void:
	var seed := absi(String(item.name).hash()) % 900 + 1  # The same on every peer.
	var kit := WornKit.new(seed)
	var random := RandomNumberGenerator.new()
	random.seed = seed
	kit.wear = 0.0
	kit.rust = 0.0
	kit.dust = 0.1
	kit.grime = 0.2
	var wide := Docket.SIZE.x - STRIP * 2.0
	var high := Docket.SIZE.y - TEAR
	kit.block("sheet", Vector3(wide, high, Docket.THICK), ShipKit.at(0, Docket.ABOVE - high / 2.0, 0), 0.85)
	var holes := floori(high / STEP)
	for way: float in [-1.0, 1.0]:
		# The outer half of the strip is whole, and the inner half has the holes.
		var x := way * (wide / 2.0 + STRIP / 4.0)
		kit.block("sheet", Vector3(STRIP / 2.0, high, Docket.THICK * 0.8), ShipKit.at(way * (-LEFT - STRIP / 4.0), Docket.ABOVE - high / 2.0, 0), 0.85)
		for i in holes:
			kit.block("sheet", Vector3(STRIP / 2.0, STEP * 0.56, Docket.THICK * 0.8), ShipKit.at(x, Docket.ABOVE - (i + 0.5) * STEP, 0), 0.85)
	# Torn off along the foot.
	var teeth := 12
	for i in teeth:
		var half := Docket.SIZE.x / teeth / 2.0
		var x := LEFT + half * (2 * i + 1)
		var top := FOOT + TEAR
		kit.prism("sheet", [Vector2(x + half, top), Vector2(x - half, top), Vector2(x + half * random.randf_range(-0.6, 0.6), top - TEAR * random.randf_range(0.45, 1.0))],
			Docket.THICK * 0.8, Transform3D.IDENTITY, PackedVector2Array(), 0.85)
	# A dark edge under the band.
	kit.block("rubber", Vector3(Docket.SIZE.x, 0.0025, Docket.THICK + 0.001), ShipKit.at(0, Docket.ABOVE - 0.0212, 0), 0.85)
	_stamp(kit, random.randf_range(-0.35, 0.35))
	item.add_child(kit.build("Looks"))


## Two rings and the yard's mark, pressed on crooked.
static func _stamp(kit: WornKit, turn: float) -> void:
	var on := ShipKit.at(STAMP.x, STAMP.y, FACE, Vector3(0, 0, turn))
	for ring: Array in [[1.0, 0.86], [0.78, 0.72]]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 20:
			outer.append(Vector2.from_angle(TAU * i / 20.0) * STAMP_RADIUS * float(ring[0]))
			inner.append(Vector2.from_angle(TAU * i / 20.0) * STAMP_RADIUS * float(ring[1]))
		kit.prism("warning", outer, 0.0006, on, inner, 0.8)
	kit.stencil("OK", on * ShipKit.at(0, 0, -0.002), STAMP_RADIUS * 0.72, "warning", true)
