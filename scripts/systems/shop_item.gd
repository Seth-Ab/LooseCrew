class_name ShopItem
extends Resource
## One thing the crew's funds pay for. Each is a .tres file in CATALOG_DIR, named after its
## id, and Shop sells them. Everything here is the same for every ship. Text and prices are
## placeholders.

const CATALOG_DIR := "res://assets/shop/"
## An "upgrade" is one of ShipUpgrades.IDS and a "thruster" one of EngineSystem.THRUSTERS.
## "gas" fills the tank and is priced by the unit, wherever there's fuel. A "tow" is only
## a price: the flight lever calls one (ShipState). A "paint" is for the outside of a ship
## that has a HullPaint, and the one without a price is what the ship starts with.
const KINDS: Array[String] = ["upgrade", "thruster", "gas", "tow", "paint"]
## What a paint names a color for, of the parts in V2Hull.paint. The rest keep their color
## in any paint: rails, rings and marks mean something.
const PAINT_PARTS: Array[String] = ["skin", "patch", "odd", "low", "accent", "trim", "dark", "name", "bare"]

@export var id := ""
@export var kind := ""
@export var title := ""
## What it does, for the terminal's screen.
@export var line := ""
## The id of the upgrade, or the kind of thruster.
@export var part := ""
## In crew funds.
@export var price := 0
## The places on the star map that sell it. Gas and tows have none.
@export var places: Array[String] = []
## The upgrade the ship must have first, or "".
@export var needs := ""
## A paint's colors, a Color for each of PAINT_PARTS. None for the one the ship starts with.
@export var colors: Dictionary = {}


## Everything in CATALOG_DIR, the cheapest first.
static func load_catalog() -> Array[ShopItem]:
	var items: Array[ShopItem] = []
	for file in ResourceLoader.list_directory(CATALOG_DIR):
		var item := load(CATALOG_DIR + file) as ShopItem
		if item:
			items.append(item)
		else:
			push_error("%s isn't something to sell" % file)
	items.sort_custom(func(a: ShopItem, b: ShopItem) -> bool: return [a.price, a.id] < [b.price, b.id])
	return items


## Whether it's something that gets fitted.
func is_part() -> bool:
	return kind == "upgrade" or kind == "thruster"


## What's wrong with it. Empty when it's fine.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	for field: String in ["id", "title", "line"]:
		if get(field).strip_edges() == "":
			found.append("no %s" % field)
	if not kind in KINDS:
		found.append("unknown kind '%s'" % kind)
	var free_paint := kind == "paint" and price == 0
	if price <= 0 and not free_paint:
		found.append("price is %d" % price)
	if kind == "upgrade" and not part in ShipUpgrades.IDS or kind == "thruster" and not EngineSystem.THRUSTERS.has(part):
		found.append("unknown part '%s'" % part)
	var placed := is_part() or kind == "paint" and not free_paint
	if placed == places.is_empty():
		found.append("sold nowhere" if placed else "it has places")
	if colors.keys().any(func(part_name: Variant) -> bool: return not part_name in PAINT_PARTS or not colors[part_name] is Color):
		found.append("a color for something that isn't painted")
	if colors.size() != (PAINT_PARTS.size() if kind == "paint" and not free_paint else 0):
		found.append("%d colors" % colors.size())
	for place in places:
		if not place in ShipState.MAP.places():
			found.append("unknown place '%s'" % place)
	if needs != "" and not needs in ShipUpgrades.IDS:
		found.append("needs unknown upgrade '%s'" % needs)
	return found
