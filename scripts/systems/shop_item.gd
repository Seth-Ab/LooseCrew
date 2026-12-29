class_name ShopItem
extends Resource
## One thing the crew's funds pay for. Each is a .tres file in CATALOG_DIR, named after its
## id, and Shop sells them. Everything here is the same for every ship. Text and prices are
## placeholders.

const CATALOG_DIR := "res://assets/shop/"
## An "upgrade" is one of ShipUpgrades.IDS and a "thruster" one of EngineSystem.THRUSTERS.
## "gas" fills the tank and is priced by the unit, wherever there's fuel. A "tow" is only
## a price: the flight lever calls one (ShipState).
const KINDS: Array[String] = ["upgrade", "thruster", "gas", "tow"]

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
	if price <= 0:
		found.append("price is %d" % price)
	if kind == "upgrade" and not part in ShipUpgrades.IDS or kind == "thruster" and not EngineSystem.THRUSTERS.has(part):
		found.append("unknown part '%s'" % part)
	if is_part() == places.is_empty():
		found.append("sold nowhere" if is_part() else "it has places")
	for place in places:
		if not place in ShipState.MAP.places():
			found.append("unknown place '%s'" % place)
	if needs != "" and not needs in ShipUpgrades.IDS:
		found.append("needs unknown upgrade '%s'" % needs)
	return found
