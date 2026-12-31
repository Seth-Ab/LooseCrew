class_name ContractTerminal
extends StaticBody3D
## The contract terminal on the bridge: a cabinet whose screen shows the offers on
## the ContractBoard, one on a map or all in a list. E steps up to it. Then A/D show
## the previous or next offer, W/S go through the pages, and a tap of E steps away
## (Player reads those keys), with their view in front of the glass (TerminalView). One player uses it at a time, and everyone sees the
## same offer and page. The third page is the Shop: A/D go through what's for sale where
## the ship is, and the lever buys it.
##
## Holding E pulls the lever, which prints a paper docket for the offer into the slot.
## Clipping that to the pilot's desk is what takes the contract (Docket, DocketClip). Once
## the ship has docked, E with that docket in hand puts it back in the slot (DocketSlot),
## which pays the crew (CrewFunds), and the screen shows the payout for a while. If the
## docket got lost meanwhile, the lever prints it again.
##
## Authority: the host owns who is using it and which page shows, and sends both as
## a reliable RPC on every change and to a peer when it connects. Everything a player
## does here is a request() to the host, which ignores it unless that player is the
## user. The host also makes the user step away in an alarm, in a blackout, when they
## leave the game and when they're moved out of reach.
##
## Each peer draws the screen itself (ContractScreen) from replicated state, and only
## when something on it changes. While any ship system is down it shows the alarm.

## Host only: print a docket for this contract into the slot (scripts/main.gd does).
signal printing(contract_id: String, slot: ItemSocket)

const PAGES: Array[String] = ["map", "list", "shop"]
## How far a user's eyes may be from the middle of the screen.
const REACH := 3.0
const EYE_HEIGHT := 1.6
## The glass, in meters. Its middle bulges out this much.
const GLASS := Vector2(1.32, 0.86)
const BULGE := 0.045
## How much finer the picture is drawn for whoever has it right in front of them. From
## further off that many pixels would only shimmer.
const SHARP := 2
## How far the lever tips toward the user, when it prints and when it won't.
const PULL := 0.9
const STUCK := 0.12
## How long the screen shows a payout.
const PAID_MS := 8000

## Replicated from the host: the peer using the terminal, or 0, and the page showing.
var user := 0
var page := PAGES[0]
## Replicated too: the id of the ShopItem picked last. See goods_showing().
var picked := ""
## Whether this computer's view is at the screen (TerminalView sets it).
var sharp := false:
	set(on):
		if on != sharp:
			sharp = on
			_size_view()

var _shown := {}
# The last payout, and when this peer heard of it.
var _paid := {}
var _paid_ms := 0
var _lever: Node3D
var _lever_tween: Tween

@onready var screen: ContractScreen = $ScreenView/Screen
@onready var _view: SubViewport = $ScreenView
@onready var glass: MeshInstance3D = $Glass
@onready var slot: DocketSlot = $DocketSlot


func _ready() -> void:
	add_to_group("contract_terminal")
	_view.size_2d_override = Vector2i(ContractScreen.SIZE)
	_view.size_2d_override_stretch = true
	_size_view()
	glass.mesh = TubeScreen.make_glass(GLASS, BULGE)
	(glass.material_override as ShaderMaterial).set_shader_parameter("screen", _view.get_texture())
	add_child(_cabinet())
	_lever = _make_lever()
	add_child(_lever)
	multiplayer.peer_connected.connect(_on_peer_connected)
	Network.session_ended.connect(func(_reason: String) -> void:
		_set_state(0, PAGES[0], "")
		_paid = {})
	var money := CrewFunds.find(get_tree())
	if money:
		money.paid.connect(_on_paid)


func _size_view() -> void:
	_view.size = Vector2i(ContractScreen.SIZE) * (SHARP if sharp else 1)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


static func find(tree: SceneTree) -> ContractTerminal:
	return tree.get_first_node_in_group("contract_terminal") as ContractTerminal


## For logs, for example "user 1 page map" or "user 1 page shop at gas".
func describe() -> String:
	var it := goods_showing() if page == "shop" else null
	return "user %d page %s" % [user, page] + (" at %s" % it.id if it else "")


## What the shop page has picked, on every peer: the first thing for sale here if the one
## picked last isn't. Null if nothing is.
func goods_showing() -> ShopItem:
	var goods := Shop.find(get_tree()).goods()
	var it := Shop.item(picked)
	return it if it in goods else (goods[0] if goods else null)


# --- For the player ----------------------------------------------------------------

## Whether E steps up to it, or hands in the docket. If not, the hint says why.
func can_interact() -> bool:
	return (user == 0 or _due_docket(get_tree().get_first_node_in_group("local_player")) != null) \
		and LifeSupport.failed_systems(get_tree()).is_empty()


func interact_hint() -> String:
	if not LifeSupport.failed_systems(get_tree()).is_empty():
		return "Contract terminal: no contracts during an alarm"
	var docket := _due_docket(get_tree().get_first_node_in_group("local_player"))
	if docket:
		return slot.insert_hint(docket)
	return "use the contract terminal" if user == 0 else "%s is using the contract terminal" % Player.crew_name(user)


func interact(player: Node) -> void:
	var docket := _due_docket(player)
	if docket:
		docket.request_insert(slot)
	elif can_interact():
		request("use")


## The docket in this player's hand, if the slot would take it now and pay for it.
func _due_docket(player: Player) -> Docket:
	var docket := player.held_item() as Docket if player else null
	return docket if docket and slot.accepts(docket) and slot.shown_occupant() == null else null


## Asks the host for one thing: "use", "leave", "previous", "next", "up" or "down" (a page
## back or on), or a page from PAGES. Safe to call on any peer.
func request(what: String) -> void:
	if multiplayer.is_server():
		_rpc_request(what)
	else:
		_rpc_request.rpc_id(1, what)


## Pulls the lever for what this player is looking at: a contract, or something to buy.
func pull() -> void:
	if page != "shop":
		request_docket(ContractBoard.find(get_tree()).state.showing)
	elif goods_showing():
		request_buy(goods_showing().id)


## Pulls the lever to buy this. Safe to call on any peer.
func request_buy(id: String) -> void:
	if multiplayer.is_server():
		_rpc_buy(id)
	else:
		_rpc_buy.rpc_id(1, id)


## Pulls the lever for this contract. Safe to call on any peer.
func request_docket(contract_id: String) -> void:
	if multiplayer.is_server():
		_rpc_docket(contract_id)
	else:
		_rpc_docket.rpc_id(1, contract_id)


## Why the lever won't print a docket for this contract, or "". Every peer gets the
## same answer from replicated state.
func docket_problem(contract_id: String) -> String:
	var board := ContractBoard.find(get_tree())
	match ShipState.find(get_tree()).phase:
		ShipState.Phase.TRAVELLING:
			return "the ship is on its way"
		ShipState.Phase.ARRIVED:
			return "the ship is docking"
		ShipState.Phase.DOCKED:  # Only the finished job's, in case it got lost.
			var clip := ItemSocket.find(get_tree(), "DocketClip")
			return "take the docket off the pilot's desk first" if clip.shown_occupant() else ""
	if board.state.taken != "":
		return "take the docket off the pilot's desk first"
	if not contract_id in board.state.offers:
		return "that job isn't on offer"
	match board.check(board.contract(contract_id)).reach:
		ContractBoard.Reach.NO_THRUST:
			return "no thrust, start a thruster first"
		ContractBoard.Reach.TOO_FAR:
			return "too far for this ship"
		ContractBoard.Reach.HERE:
			return "the ship is already there"
	return ""


## What the HUD says about the lever, to whoever is using the terminal.
func lever_hint() -> String:
	if page == "shop":
		return _buy_hint()
	var problem := docket_problem(ContractBoard.find(get_tree()).state.showing)
	if problem != "":
		return "No docket: %s" % problem
	if ShipState.find(get_tree()).phase == ShipState.Phase.DOCKED:
		return "Lost the finished job's docket? Hold E to print it again"
	return "Hold E to print this job's docket"


func _buy_hint() -> String:
	var it := goods_showing()
	if it == null:
		return "Nothing is sold here"
	var shop := Shop.find(get_tree())
	var problem := shop.problem(it.id)
	if problem != "":
		return "%s: %s" % [it.title, problem]
	var price := shop.price_of(it)
	if it.kind == "paint":
		return "Hold E: paint the ship %s for %s" % [it.title.to_lower(), "%s cr" % ContractDef.money(price) if price > 0 else "free"]
	return "Hold E: %s%s for %s" % ["" if it.kind == "gas" else "buy the ", it.title.to_lower(),
		"%s cr" % ContractDef.money(price) if price > 0 else "free"]


# --- Host --------------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _rpc_request(what: String) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	if what == "use":
		if user == 0 and _may_use(peer):
			_apply_state.rpc(peer, page, picked)
		elif user != peer:
			print("[terminal] denied %d" % peer)
		return
	if peer != user or not _may_use(peer):
		return
	match what:
		"leave":
			_apply_state.rpc(0, page, picked)
		"previous":
			_step(-1)
		"next":
			_step(1)
		"up":
			_show_page(PAGES[maxi(PAGES.find(page) - 1, 0)])
		"down":
			_show_page(PAGES[mini(PAGES.find(page) + 1, PAGES.size() - 1)])
		_:
			if what in PAGES:
				_show_page(what)


func _show_page(to: String) -> void:
	if to != page:
		_apply_state.rpc(user, to, picked)


## The next offer or the one before, or the same in the shop.
func _step(by: int) -> void:
	if page != "shop":
		ContractBoard.find(get_tree()).host_step(by)
		return
	var goods := Shop.find(get_tree()).goods()
	if goods.size() > 1:
		_apply_state.rpc(user, page, goods[posmod(goods.find(goods_showing()) + by, goods.size())].id)


@rpc("any_peer", "reliable")
func _rpc_docket(contract_id: String) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	if peer != user or not _may_use(peer):
		print("[terminal] denied %d a docket" % peer)
		return
	var problem := docket_problem(contract_id)
	_pull_lever.rpc(problem == "")
	if problem == "":
		var ship := ShipState.find(get_tree())
		printing.emit(ship.contract_id if ship.phase == ShipState.Phase.DOCKED else contract_id, slot)
	else:
		print("[terminal] no docket for %s: %s" % [contract_id, problem])


@rpc("any_peer", "reliable")
func _rpc_buy(id: String) -> void:
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	var sender := multiplayer.get_remote_sender_id()
	var peer := sender if sender != 0 else multiplayer.get_unique_id()
	if peer != user or not _may_use(peer):
		print("[terminal] denied %d a purchase" % peer)
		return
	var shop := Shop.find(get_tree())
	var problem := shop.problem(id)
	_pull_lever.rpc(shop.host_buy(id))
	if problem != "":
		print("[shop] no %s: %s" % [id, problem])


func _may_use(peer: int) -> bool:
	var player := Player.find(get_tree(), peer)
	if player == null or not LifeSupport.failed_systems(get_tree()).is_empty():
		return false
	var air := LifeSupport.find(get_tree())
	if air and air.breathing_of(peer)[0] == LifeSupport.Source.BLACKOUT:
		return false
	var eyes := player.global_position + Vector3.UP * EYE_HEIGHT
	return eyes.distance_to(glass.global_position) <= REACH


func _physics_process(_delta: float) -> void:
	if user != 0 and multiplayer.is_server() and Network.is_in_session() and not _may_use(user):
		_apply_state.rpc(0, page, picked)


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, user, page, picked)


# --- Every peer ----------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(p_user: int, p_page: String, p_picked: String) -> void:
	_set_state(p_user, p_page, p_picked)
	print("[terminal] %s" % describe())


## Only a movement, so a peer that joins later doesn't need it.
@rpc("authority", "call_local", "reliable")
func _pull_lever(printed: bool) -> void:
	if _lever_tween:
		_lever_tween.kill()
	_lever_tween = create_tween()
	_lever_tween.tween_property(_lever, "rotation:x", PULL if printed else STUCK, 0.12)
	_lever_tween.tween_property(_lever, "rotation:x", 0.0, 0.35 if printed else 0.1)


func _set_state(p_user: int, p_page: String, p_picked: String) -> void:
	user = p_user
	page = p_page
	picked = p_picked


func _on_paid(contract_id: String, amount: int, line := "") -> void:
	_paid = {"title": ContractBoard.find(get_tree()).contract(contract_id).title, "amount": amount, "line": line}
	_paid_ms = Time.get_ticks_msec()
	_pull_lever(true)


func _process(_delta: float) -> void:
	if _paid and Time.get_ticks_msec() - _paid_ms > PAID_MS:
		_paid = {}
	var now := _what_to_show()
	if now != _shown:
		_shown = now
		screen.show_state(now)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## What ContractScreen draws, from what this peer knows.
func _what_to_show() -> Dictionary:
	var alarms := LifeSupport.failed_systems(get_tree()).map(func(system: Node) -> Array:
		return [system.system_name, system.compartment, system.fault])
	var board := ContractBoard.find(get_tree())
	var engines := EngineSystem.find(get_tree())
	var money := CrewFunds.find(get_tree())
	var offers: Array[ContractDef] = board.offers() if board else ([] as Array[ContractDef])
	return {
		"page": page,
		"alarms": alarms,
		"offers": offers,
		"checks": offers.map(func(def: ContractDef) -> Dictionary: return _rounded(board.check(def))),
		"showing": board.state.showing if board else "",
		"taken": board.state.taken if board else "",
		"fuel": floorf(engines.state.fuel) if engines else 0.0,
		"funds": money.funds if money else 0,
		"paid": _paid,
		"shop": _shop_page() if page == "shop" else {},
	}


## What's for sale here, for the screen: a row for each, and the one that's picked.
func _shop_page() -> Dictionary:
	var shop := Shop.find(get_tree())
	var engines := EngineSystem.find(get_tree())
	var place := ShipState.find(get_tree()).place
	var rows := shop.goods().map(func(it: ShopItem) -> Dictionary:
		var bay := engines.bay_for(it.part) if it.kind == "thruster" else -1
		var goes := ""
		if bay >= 0:
			goes = "Goes in bay %d" % (bay + 1)
			if engines.has_thruster(bay):
				goes += ", in place of the %s one" % engines.state.bays[bay].type
		var paint := HullPaint.find(get_tree()) if it.kind == "paint" else null
		return {"title": "Paint: %s" % it.title if paint else it.title, "line": it.line, "price": shop.price_of(it), "goes": goes,
			"on": paint != null and paint.on == it.id,
			"verb": "Hold E to paint the ship" if paint and paint.has(it.id) else "Hold E to buy",
			"problem": shop.problem(it.id), "picked": it == goods_showing()})
	return {"place": ShipState.MAP.place_name(place) if place else "On the way", "rows": rows}


## A trip in the whole numbers the screen shows, so it isn't drawn again every frame
## while they change on the way.
static func _rounded(trip: Dictionary) -> Dictionary:
	return trip.merged({"parsecs": roundf(trip.parsecs), "gas": ceilf(trip.gas),
		"flying": roundf(trip.flying), "minutes": roundf(trip.minutes)}, true)


# --- Looks -----------------------------------------------------------------------------

## The cabinet, in the terminal's own coordinates: X along the wall, +Z into the room,
## standing on the floor. It has to stay inside the shapes in the scene.
func _cabinet() -> Node3D:
	var middle := glass.position.y
	var kit := ShipKit.new()
	kit.block("frame", Vector3(1.1, 0.86, 0.4), ShipKit.at(0, 0.43, 0.21))
	kit.block("dark", Vector3(1.16, 0.1, 0.44), ShipKit.at(0, 0.05, 0.22), 0.02)
	kit.block("bone", Vector3(1.5, 1.24, 0.46), ShipKit.at(0, 1.53, 0.23), 0.07)
	kit.block("dark", Vector3(1.43, 0.97, 0.09), ShipKit.at(0, middle, 0.45), 0.04)
	for i in 9:
		kit.block("frame", Vector3(0.035, 0.05, 0.02), ShipKit.at(0.3 + i * 0.045, 2.095, 0.456), 0.005)
	# The console: buttons, the paper slot and the lever, tipped toward the user.
	kit.block("bone", Vector3(1.5, 0.12, 0.7), ShipKit.at(0, 0.92, 0.36), 0.05)
	var top := ShipKit.at(0, 0.98, 0.6)
	for x: float in [-0.6, -0.44, -0.28]:
		kit.block("dark", Vector3(0.12, 0.05, 0.1), top * ShipKit.at(x, 0.01, 0), 0.02)
	kit.block("dark", Vector3(0.42, 0.024, 0.09), top * ShipKit.at(0.12, 0, 0), 0.01)
	kit.block("ink", Vector3(0.34, 0.03, 0.022), top * ShipKit.at(0.12, 0, 0), 0.005)
	kit.block("dark", Vector3(0.12, 0.03, 0.16), top * ShipKit.at(0.58, 0, 0), 0.012)
	return kit.build("Cabinet")


## The lever, turning about its foot.
func _make_lever() -> Node3D:
	var kit := ShipKit.new()
	kit.cylinder("steel", 0.014, 0.13, ShipKit.at(0, 0.065, 0))
	kit.capsule("grip", 0.026, 0.1, ShipKit.at(0, 0.14, 0, Vector3(0, 0, PI / 2.0)))
	var lever := kit.build("Lever")
	lever.position = Vector3(0.58, 0.98, 0.6)
	return lever
