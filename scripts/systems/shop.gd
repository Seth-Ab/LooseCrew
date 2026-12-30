class_name Shop
extends Node
## What the crew can buy where the ship is parked: gas at every place with fuel, and parts
## at the places in each ShopItem. The contract terminal's third page shows it, and its
## lever buys.
##
## A crew is never stuck for lack of money. It pays for gas and tows with what it has, and
## the rest is on the house (CrewFunds.host_charge()). So every place with fuel fills the
## tank, a stranded ship always gets its tow, and a trip's fuel stops can be counted on.
## Parts cost their full price, and no part ever leaves the ship with a shorter reach on
## its thriftiest thruster (EngineSystem.bay_for()).
##
## Authority: the host sells. host_buy() checks everything, takes the money and fits the
## part in one go, so two buyers can't spend the same money. Nothing of its own is
## replicated: the funds, the upgrades, the engines and the ship's place already are, so
## every peer works out the same goods, prices and reasons.

## A ship with a HullPaint is also sold paint. A paint the crew has can go on wherever the
## ship is parked, for nothing.
##
## Fuel cells also come with an engine preset, so the engines know how many there are.
const CELLS := {"fuel_cell_2": 2, "fuel_cell_3": 3}

## Host only: someone bought this, and it's fitted.
signal sold(id: String)

static var _catalog: Array[ShopItem] = []


func _enter_tree() -> void:
	add_to_group("shop")


static func find(tree: SceneTree) -> Shop:
	return tree.get_first_node_in_group("shop") as Shop


static func catalog() -> Array[ShopItem]:
	if _catalog.is_empty():
		_catalog = ShopItem.load_catalog()
	return _catalog


## The item with this id, or null.
static func item(id: String) -> ShopItem:
	for each in catalog():
		if each.id == id:
			return each
	return null


## Everything for sale where the ship is, gas first and paints last. Nothing on the way.
func goods() -> Array[ShopItem]:
	var place := ShipState.find(get_tree()).place
	var found := catalog().filter(func(each: ShopItem) -> bool:
		return each.kind == "gas" and ShipState.MAP.has_fuel(place) or each.kind != "paint" and place in each.places)
	found.append_array(_paints(place))
	return found


## The paints sold here and, once there's another one to go back from, the crew's own.
func _paints(place: String) -> Array[ShopItem]:
	var paint := HullPaint.find(get_tree())
	if paint == null or place == "":
		return []
	var sold := catalog().filter(func(each: ShopItem) -> bool: return each.kind == "paint" and place in each.places)
	if sold.is_empty() and paint.owned.is_empty():
		return []
	return catalog().filter(func(each: ShopItem) -> bool: return each.kind == "paint" and (paint.has(each.id) or each in sold))


## What the crew would pay for it now. Filling the tank never costs more than it has.
func price_of(each: ShopItem) -> int:
	if each.kind == "gas":
		return CrewFunds.find(get_tree()).can_pay(EngineSystem.find(get_tree()).fill_price())
	if each.kind == "paint" and HullPaint.find(get_tree()) and HullPaint.find(get_tree()).has(each.id):
		return 0
	return each.price


## Why the crew can't buy this now, or "". Every peer gets the same answer from
## replicated state.
func problem(id: String) -> String:
	match ShipState.find(get_tree()).phase:
		ShipState.Phase.TRAVELLING:
			return "the ship is on its way"
		ShipState.Phase.ARRIVED:
			return "the ship is docking"
		ShipState.Phase.DOCKED:
			return "hand in the docket first"
	var it := item(id)
	if it == null or not it in goods():
		return "it isn't sold here"
	var engines := EngineSystem.find(get_tree())
	var upgrades := ShipUpgrades.find(get_tree())
	match it.kind:
		"gas":
			return "the tank is full" if engines.state.fuel >= engines.capacity() else ""
		"upgrade":
			if _has(it.part):
				return "already fitted"
			if it.needs != "" and not _has(it.needs):
				return "the %s comes first" % _title_of(it.needs)
		"thruster":
			var why := engines.fit_problem(it.part)
			if why != "":
				return why
		"paint":
			var paint := HullPaint.find(get_tree())
			if paint.has(it.id):
				return "it's on the ship" if paint.on == it.id else ""
	var funds := CrewFunds.find(get_tree()).funds
	if it.price > funds:
		return "it costs %s cr and the crew has %s" % [ContractDef.money(it.price), ContractDef.money(funds)]
	return ""


func _has(upgrade: String) -> bool:
	return ShipUpgrades.find(get_tree()).has(upgrade) \
		or CELLS.has(upgrade) and EngineSystem.find(get_tree()).state.cells >= CELLS[upgrade]


func _title_of(upgrade: String) -> String:
	for each in catalog():
		if each.kind == "upgrade" and each.part == upgrade:
			return each.title.to_lower()
	return upgrade


## Host only. Buys it: takes the money and fits it at once. False, with nothing changed,
## if problem() has something against it. Players ask for it at the terminal.
func host_buy(id: String) -> bool:
	if not multiplayer.is_server() or not Network.is_in_session() or problem(id) != "":
		return false
	var it := item(id)
	print("[shop] sold %s for %d cr" % [id, price_of(it)])
	match it.kind:
		"gas":
			EngineSystem.find(get_tree()).host_refuel()
		"upgrade":
			if CrewFunds.find(get_tree()).host_spend(it.price):
				ShipUpgrades.find(get_tree()).host_fit(it.part)
		"thruster":
			if CrewFunds.find(get_tree()).host_spend(it.price):
				EngineSystem.find(get_tree()).host_fit_thruster(it.part)
		"paint":
			var paint := HullPaint.find(get_tree())
			if paint.has(it.id):
				paint.host_paint(it.id)
			elif CrewFunds.find(get_tree()).host_spend(it.price):
				paint.host_add(it.id)
	sold.emit(id)
	return true
