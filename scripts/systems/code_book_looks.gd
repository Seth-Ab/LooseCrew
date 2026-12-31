class_name CodeBookLooks
extends RefCounted
## What the code book looks like, built with WornKit: loose pages on wire rings in a worn
## cover, with a colored tab for each part of it. It's open at a page, and CodeBook writes on
## that. Only looks: what collides is the box in the item's scene.
##
## Nothing sticks out of CodeBook.SIZE, so that on its hook it hides no more than its page. The
## rings and the tabs are in the margins (CodeBook.EDGE), clear of the writing. The scene's Band
## runs round it near the top.

const HALF := CodeBook.SIZE / 2.0
const MIDDLE := CodeBook.ABOVE - HALF.y
const FACE := CodeBook.THICK / 2.0
const PAGE_LEFT := -HALF.x + 0.0095
const PAGE_RIGHT := HALF.x - 0.012
const RINGS := 11
const RING_X := -HALF.x + 0.009
const TABS: Array[String] = ["petrol", "sand", "wool_blue", "oxide", "olive"]


static func book(item: Item) -> void:
	var seed := absi(String(item.name).hash()) % 900 + 1  # The same on every peer.
	var kit := WornKit.new(seed)
	var random := RandomNumberGenerator.new()
	random.seed = seed
	kit.rust = 0.0
	kit.dust = 0.4
	kit.grime = 0.8
	kit.wear = 1.2
	# The cover: a back, and a strip of tape where it once came apart.
	kit.block("vinyl", Vector3(CodeBook.SIZE.x - 0.006, CodeBook.SIZE.y, 0.007), ShipKit.at(0.003, MIDDLE, -FACE + 0.0035), 0.6)
	kit.block("pad_dark", Vector3(0.05, CodeBook.SIZE.y - 0.004, 0.0015), ShipKit.at(PAGE_LEFT + 0.03, MIDDLE, -FACE - 0.0004), 0.9)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			kit.block("iron", Vector3(0.024, 0.024, 0.009), ShipKit.at(0.003 + x * (HALF.x - 0.015), MIDDLE + y * (HALF.y - 0.012), -FACE + 0.0035), 0.42, 0.45)
	kit.wear = 0.6  # Still to be read.
	kit.stencil("CODE BOOK", ShipKit.at(0.02, MIDDLE + 0.05, -FACE, Vector3(0, PI, 0)), 0.032)
	# The pages, not quite in line.
	kit.wear = 0.0
	kit.dust = 0.1
	kit.grime = 0.2
	var from := -FACE + 0.007
	var sheets := 4
	var thick := (FACE - from) / sheets
	for i in sheets:
		var last := i == sheets - 1
		var off := 0.0 if last else random.randf_range(-0.002, 0.002)
		var high := CodeBook.SIZE.y - (0.012 if last else 0.008)
		kit.block("sheet", Vector3(PAGE_RIGHT - PAGE_LEFT - (0.0 if last else 0.003), high, thick * (1.0 if last else 0.8)),
			ShipKit.at((PAGE_LEFT + PAGE_RIGHT) / 2.0 + off * 0.5, MIDDLE + off, from + (i + 0.5) * thick), 0.85)
	kit.wear = 0.7
	var step := (CodeBook.SIZE.y - 0.09) / TABS.size()
	for i in TABS.size():
		kit.block(TABS[i], Vector3(0.018, step - 0.008, 0.0022), ShipKit.at(HALF.x - 0.009, CodeBook.ABOVE - 0.045 - (i + 0.5) * step, from + thick * (0.6 + i % 3)), 0.7)
	# Dark edges above and below the band.
	for y: float in [CodeBook.ABOVE - 0.019, CodeBook.ABOVE - 0.001]:
		kit.block("rubber", Vector3(CodeBook.SIZE.x - 0.001, 0.002, 0.0325), ShipKit.at(0, y, 0), 0.85)
	kit.wear = 0.8
	for i in RINGS:
		var y := lerpf(MIDDLE - HALF.y + 0.018, CodeBook.ABOVE - 0.034, float(i) / (RINGS - 1))
		var loop := PackedVector3Array()
		for k in 11:
			var way := Vector2.from_angle(TAU * k / 10.0)
			loop.append(Vector3(RING_X + way.x * 0.0072, y, way.y * (FACE + 0.0022)))
		kit.tube("bare", 0.0016, loop, Transform3D.IDENTITY, false, 0.45, 0.4, 5)
	item.add_child(kit.build("Looks"))
