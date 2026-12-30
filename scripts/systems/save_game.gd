class_name SaveGame
extends Node
## Saves the ship by itself, and puts it back when its Captain hosts again. It's a node in
## scenes/main.tscn, and only the host's does anything: everything it restores reaches the
## other peers through what owns it.
##
## It saves at every arrival (a tow is one too), payout and purchase, and when the Captain
## leaves with the ship at a place. Never on the way, so quitting there goes back to the last
## save. What was secured comes back where it was, and everything else goes to where it
## starts.
##
## The files are on the Captain's computer, one for each crew, in the folder of PATH. The
## start screen lists them (saves()) and hosts with one, or with a new_path(). Without it,
## --host goes on with PATH. --save=PATH (after `--`) uses that file and its folder instead.
## An empty PATH saves nothing, and so does a headless run (the tests) that isn't given one.
## They're only used when the game itself hosts (host() in scripts/main.gd), so a test that
## calls Network.host() can't touch a player's save either.
##
## The file's first line is {"version", "sha256"} and the rest is the state, as JSON. One
## that's cut off, changed or from a newer version isn't resumed, and then nothing is hosted,
## so it's never overwritten. A new one is written beside it (NEW) and checked before it
## takes the old one's place, and open() finishes that if the game stopped halfway.
##
## It holds the crew's ids, which are secrets (CrewId): never log what's in it.

const PATH := "user://saves/crew.save"
## 2 is from when the Jerry-Rig v2 became the game's ship. A file of version 1 reads the same,
## whichever ship it was saved aboard; an older game refuses a newer file.
const VERSION := 2
const NEW := ".new"
const ENDING := ".save"
const MAX_BYTES := 4194304
## The end of the year 9999, in Unix time: a later date in a file is nonsense.
const MAX_DATE := 253402300799.0
## Why a save can't be resumed, for the menu: two lines at most. %s is the file's name.
const REFUSALS := {
	"newer": "This save is from a newer version of the game. Update the game to resume it.",
	"damaged": "The save %s is damaged and can't be resumed. Make a new crew, or delete it.",
	"locked": "The save %s can't be opened. Is another program using it?",
}
## What the start screen calls the ship of a save, by its world (WORLDS in scripts/main.gd).
const SHIPS := {"jerry_rig": "Jerry-Rig", "jerry_rig_v2": "Jerry-Rig"}
const CLIP := "DocketClip"
## Where a cartridge with no place of its own goes, if no spares socket is free: the
## Marker3Ds under this node of the world.
const SPARE_SPOTS := "World/SpareSpots"

## Whether this computer has a crew's own save, which no headless run may touch. Only
## tools/v2_job_test.gd sets it, with a user folder of its own.
static var has_own_save := DisplayServer.get_name() != "headless"

## Host only: whether this session is saved.
var active := false

var _path := ""
# What open() read, until the session starts. Empty for a new crew.
var _found := {}
# Everyone who has been aboard, the Captain first: {"id", "name", "owned", "placed"}. The
# name is the last one on their suit, or "". The lists are for the crew rooms (docs/CREW_QUARTERS.md).
var _crew: Array[Dictionary] = []
var _due := ""  # Why it saves at the end of this frame.
var _phase := ShipState.Phase.PARKED
var _place := ""


func _ready() -> void:
	Network.player_joined.connect(_on_player_joined)
	Network.player_left.connect(func(_peer_id: int) -> void: _note_names())
	Network.session_ending.connect(_on_leaving)
	Network.session_ended.connect(func(_reason: String) -> void: active = false)


## Quitting. This node is the last one in the main scene, so the rest is still there.
func _exit_tree() -> void:
	_on_leaving()


# --- The file --------------------------------------------------------------------------

## Reads the save that the next session goes on from: this one, or without a path the one
## that the flags give. Returns why it can't be resumed, or "". Without a file, or without a
## ship to save, that's "" too.
func open(path := "") -> String:
	_path = ""
	_found = {}
	if path == "":
		path = _path_to_use()
	if path == "" or ShipState.find(get_tree()) == null:
		return ""
	var got := _read_settled(path)
	if got.unfinished and got.problem == "":
		DirAccess.rename_absolute(path + NEW, path)
	if REFUSALS.has(got.problem):
		print("[save] refused, %s: %s" % [got.problem, path])
		var why: String = REFUSALS[got.problem]
		return why % path.get_file() if "%s" in why else why
	_path = path
	_found = got.state
	return ""


## read(), or if there's no such file, what the game had written of it when it stopped:
## it may have been between taking the old one away and putting the new one in its place,
## which is then "unfinished". If the new one is cut off, there has never been another.
static func _read_settled(path: String) -> Dictionary:
	var got := read(path)
	got.unfinished = got.problem == "none"
	if got.unfinished:
		got = read(path + NEW)
		got.unfinished = true
		if got.problem == "damaged":
			got.problem = "none"
	return got


static func _path_to_use() -> String:
	var path := PATH if has_own_save else ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save="):
			path = arg.trim_prefix("--save=")
	return path


## Where this computer's saves are, or "" if this run has none.
static func folder() -> String:
	var path := _path_to_use()
	if path == "":
		return ""
	return path.get_base_dir() if path.get_base_dir() != "" else "."


## A file for a new crew, which isn't there yet, or "" if this run saves nothing.
static func new_path() -> String:
	if folder() == "":
		return ""
	var stem := folder().path_join("crew-%s" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "-"))
	var path := stem + ENDING
	var number := 2
	while is_there(path):
		path = "%s-%d%s" % [stem, number, ENDING]
		number += 1
	return path


static func is_there(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + NEW)


## Every save on this computer, the newest first: {"path", "problem", "crew", "ship",
## "place", "funds", "date"}. The problem is "" or one of REFUSALS, and then only the date
## (Unix time) says anything. "crew" has everyone's name, "" for who has none, the Captain
## first. A file may hold anything, so whatever isn't what it should be is "" or 0.
static func saves() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if folder() == "" or not DirAccess.dir_exists_absolute(folder()):
		return found
	var paths := {}
	for file in DirAccess.get_files_at(folder()):
		if file.trim_suffix(NEW).ends_with(ENDING):
			paths[folder().path_join(file.trim_suffix(NEW))] = true
	for path: String in paths:
		var got := _read_settled(path)
		if got.problem != "none":
			found.append(_summary(path, got))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.date > b.date or a.date == b.date and a.path > b.path)
	return found


static func _summary(path: String, got: Dictionary) -> Dictionary:
	var state: Dictionary = got.state
	var names: Array[String] = []
	for member: Variant in _list(state, "crew"):
		if member is Dictionary:
			names.append(CrewLook.clean_name(_text(member, "name")))
	var place := _text(_dict(state, "ship"), "place")
	var funds := _number(_dict(state, "funds"), "funds")
	var date := _number(state, "saved_at")
	if date < 1.0 or date > MAX_DATE:
		date = FileAccess.get_modified_time(path + NEW if got.unfinished else path)
	return {
		"path": path,
		"problem": got.problem,
		"crew": names,
		"ship": SHIPS.get(_text(state, "world"), "Jerry-Rig"),
		"place": ShipState.MAP.place_name(place) if place in ShipState.MAP.places() else "",
		"funds": int(clampf(funds, 0.0, 1e12)),
		"date": int(date),
	}


## Deletes one of saves(), for good.
static func remove(path: String) -> Error:
	if folder() == "" or path.get_base_dir() != folder() or not path.ends_with(ENDING):
		return ERR_INVALID_PARAMETER
	# This one first: without the other, it would be taken for the save.
	if FileAccess.file_exists(path + NEW):
		var err := DirAccess.remove_absolute(path + NEW)
		if err != OK:
			return err
	return DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK


## What's in a file: {"problem", "state"}. The problem is "", "none" (no file) or one of
## REFUSALS.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"problem": "none", "state": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"problem": "locked", "state": {}}
	var damaged := {"problem": "damaged", "state": {}}
	if file.get_length() > MAX_BYTES:
		return damaged
	var bytes := file.get_buffer(file.get_length())
	var end := bytes.find(10)
	if end < 0:
		return damaged
	var head := bytes.slice(0, end)
	for byte in head:  # Decoding anything but plain ASCII logs engine errors.
		if byte < 32 or byte > 126:
			return damaged
	var json := JSON.new()
	if json.parse(head.get_string_from_ascii()) != OK or not json.data is Dictionary:
		return damaged
	var header: Dictionary = json.data
	var version: Variant = header.get("version")
	if not version is float or version < 1.0:
		return damaged
	if version > VERSION:
		return {"problem": "newer", "state": {}}
	var body := bytes.slice(end + 1)
	if not header.get("sha256") is String or header.sha256 != _sum(int(version), body) \
			or json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return damaged
	return {"problem": "", "state": json.data}


## Puts a state in a file. Whatever goes wrong, the old file or the whole new one is there.
static func write(path: String, state: Dictionary) -> Error:
	var body := JSON.stringify(state, "", true, true).to_utf8_buffer()
	if path.get_base_dir() != "":
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path + NEW, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": VERSION, "sha256": _sum(VERSION, body)}) + "\n")
	file.store_buffer(body)
	file.close()
	if read(path + NEW).problem != "":  # A full disk, say.
		return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(path + NEW, path)


static func _sum(version: int, body: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(("%d\n" % version).to_ascii_buffer())
	if body:
		hashing.update(body)
	return hashing.finish().hex_encode()


# --- When it saves -----------------------------------------------------------------------

func _on_player_joined(peer_id: int) -> void:
	var id := Network.crew_id_of(peer_id)
	if active and not _crew.any(func(member: Dictionary) -> bool: return member.id == id):
		_crew.append({"id": id, "name": "", "owned": [], "placed": []})


## Keeps the name of everyone aboard. Who has none keeps the one they had.
func _note_names() -> void:
	if not active:
		return
	for player: Player in get_tree().get_nodes_in_group("players"):
		for member in _crew:
			if member.id == Network.crew_id_of(player.peer_id()) and player.look.name != "":
				member.name = player.look.name


## It has arrived, or a tow has put it at another place.
func _on_ship_changed() -> void:
	var ship := ShipState.find(get_tree())
	if ship.phase == ShipState.Phase.ARRIVED and _phase != ship.phase:
		_save_soon("arrival")
	elif ship.phase == ShipState.Phase.PARKED and ship.place != _place:
		_save_soon("tow")
	_phase = ship.phase
	_place = ship.place


## At the end of the frame, when everything that comes with it has been done too.
func _save_soon(why: String) -> void:
	if active and _due == "":
		_due = why
		_save_due.call_deferred()


func _save_due() -> void:
	var why := _due
	_due = ""
	_save(why)


func _on_leaving() -> void:
	_save("leaving")


func _save(why: String) -> void:
	if not active or not Network.is_in_session() or ShipState.find(get_tree()).is_travelling():
		return
	_note_names()
	var err := write(_path, _state())
	if err == OK:
		print("[save] saved: %s" % why)
	else:
		push_warning("Couldn't save the ship: %s" % error_string(err))


func _state() -> Dictionary:
	var state := {
		"crew": _crew,
		"saved_at": int(Time.get_unix_time_from_system()),
		"world": Network.world,
		"funds": CrewFunds.find(get_tree()).saved_state(),
		"upgrades": ShipUpgrades.find(get_tree()).saved_state(),
		"engines": EngineSystem.find(get_tree()).saved_state(),
		"levers": EngineSystem.find(get_tree()).saved_levers(),
		"ship": ShipState.find(get_tree()).saved_state(),
		"board": ContractBoard.find(get_tree()).saved_state(),
		"events": ContractEvents.find(get_tree()).saved_state(),
		"chart": StarChart.find(get_tree()).saved_state(),
		"items": _saved_items(),
		"docket": _saved_docket(),
	}
	var paint := HullPaint.find(get_tree())
	if paint:
		state.paint = paint.saved_state()
	return state


## Every item but the docket, which is printed again.
func _saved_items() -> Array:
	var all := []
	for item: Item in get_tree().get_nodes_in_group("items"):
		if item is Docket:
			continue
		var one := {"name": String(item.name), "type": String(item.item_type)}
		if item.net_state == Item.State.SECURED:
			one.socket = item.net_socket
		all.append(one.merged(item.saved_state()))
	return all


## The job of a docket that hasn't been paid for, or "".
func _saved_docket() -> String:
	for item in get_tree().get_nodes_in_group("items"):
		if item is Docket and item.contract_id in ContractBoard.find(get_tree()).state.offers:
			return item.contract_id
	return ""


# --- Resuming ------------------------------------------------------------------------------

## Host only, once the session has everything it starts with: puts back what open() read,
## and saves from now on. Whatever this version doesn't know is left out.
func host_start() -> void:
	active = false  # Restoring must not save.
	_crew.clear()
	if _path == "" or not multiplayer.is_server() or not Network.is_in_session():
		return
	if _found:
		_restore(_found)
		print("[save] resumed: %s, %s, %s, %s" % [ShipState.find(get_tree()).describe(),
			CrewFunds.find(get_tree()).saved_state(), ShipUpgrades.find(get_tree()).describe(),
			EngineSystem.find(get_tree()).describe()])
	else:
		print("[save] a new crew")
	_found = {}
	var ship := ShipState.find(get_tree())
	_phase = ship.phase
	_place = ship.place
	active = true
	# The world may be another one than last time.
	if not ship.changed.is_connected(_on_ship_changed):
		ship.changed.connect(_on_ship_changed)
		CrewFunds.find(get_tree()).paid.connect(
			func(_id: String, _amount: int, _line: String) -> void: _save_soon("payout"))
		Shop.find(get_tree()).sold.connect(func(_id: String) -> void: _save_soon("purchase"))


func _restore(saved: Dictionary) -> void:
	for member: Variant in _list(saved, "crew"):
		if member is Dictionary and member.get("id") is String and CrewId.from_bytes(member.id.to_utf8_buffer()) != "":
			_crew.append({"id": member.id, "name": CrewLook.clean_name(_text(member, "name")), "owned": _list(member, "owned"), "placed": _list(member, "placed")})
	CrewFunds.find(get_tree()).host_restore(_dict(saved, "funds"))
	if HullPaint.find(get_tree()):
		HullPaint.find(get_tree()).host_restore(_dict(saved, "paint"))
	ShipUpgrades.find(get_tree()).host_restore({"upgrades": _list(_dict(saved, "upgrades"), "upgrades").filter(
		func(id: Variant) -> bool: return id is String and id in ShipUpgrades.IDS)})
	var engines := EngineSystem.find(get_tree())
	var had := _dict(saved, "engines")
	engines.host_restore({"fuel": had.get("fuel"), "thrusters": _list(had, "thrusters").map(
		func(type: Variant) -> String: return type if EngineSystem.THRUSTERS.has(type) else "")})
	# The board goes by where the ship is, and puts the job's cargo aboard.
	ShipState.find(get_tree()).host_restore(_dict(saved, "ship"))
	var board := ContractBoard.find(get_tree())
	board.host_restore(_dict(saved, "board"))
	ContractEvents.find(get_tree()).host_restore(_dict(saved, "events"))
	StarChart.find(get_tree()).host_restore(_dict(saved, "chart"))
	_restore_items(_list(saved, "items"))
	engines.host_set_levers(_list(saved, "levers"))
	var terminal := ContractTerminal.find(get_tree())
	var docket := _text(saved, "docket")
	if board.state.taken != "":
		terminal.printing.emit(board.state.taken, ItemSocket.find(get_tree(), CLIP))
	elif docket in board.state.offers:
		terminal.printing.emit(docket, terminal.slot)


## What was in a socket goes back into it, if this ship has that socket. The rest is where the
## session started it, and a cartridge with no such place, or with another one in it, goes in
## a free spares socket or else on the spares spots. So a save from aboard the other ship
## loses nothing and puts nothing in a wall.
func _restore_items(saved: Array) -> void:
	var sockets := {}  # Item to the ItemSocket it was in.
	var known := {}
	var spares: Array[Item] = []
	for one: Variant in saved:
		if not one is Dictionary:
			continue
		var item := _item_for(one, known)
		if item == null:
			# The crew keeps a cartridge that it paid a customer for.
			if _text(one, "type") != "recycler_cartridge" or _is_on(one, "customers"):
				print("[save] left out an unknown item")
				continue
			# It's placed below. Until then, clear of where any other cartridge starts.
			var waiting := _spare_spot(get_parent().get_node(SPARE_SPOTS).get_child_count() - 1)
			ContractEvents.find(get_tree()).loading.emit("Cartridge", "SpareCartridge", waiting,
				func(spare: Item) -> void: spares.append(spare))
			item = spares[-1]
		known[item] = true
		item.host_restore(one)
		var socket := ItemSocket.find(get_tree(), _text(one, "socket"))
		if socket and socket.accepts(item) and not socket in sockets.values():
			sockets[item] = socket
	var shelved := 0
	for item: Item in get_tree().get_nodes_in_group("items"):
		if sockets.has(item):
			continue
		if item is FuelHose:
			item.host_drop()  # Which winds it back onto its reel.
			continue
		var home := ItemSocket.find(get_tree(), item.net_socket)
		if home in sockets.values() or item in spares:
			var free := _free_spares_socket(item, sockets)
			if free:
				sockets[item] = free
			else:
				shelved += 1
				item.host_place(_spare_spot(shelved))
	for item: Item in sockets:
		if item.net_socket != sockets[item].name:
			item.host_secure(sockets[item])


## The item aboard that a saved one is, or null. A customer's are named anew each time.
func _item_for(one: Dictionary, known: Dictionary) -> Item:
	for item: Item in get_tree().get_nodes_in_group("items"):
		if known.has(item) or String(item.item_type) != _text(one, "type"):
			continue
		var cargo: bool = item is Crate or item is RecyclerCartridge and item.customers
		if cargo and (item is Crate or _is_on(one, "customers")) or not cargo and String(item.name) == _text(one, "name"):
			return item
	return null


## A rack on the spares shelves that takes the item and that nothing restored is going into.
func _free_spares_socket(item: Item, taken: Dictionary) -> ItemSocket:
	for socket: ItemSocket in get_tree().get_nodes_in_group("sockets"):
		if socket is SparesSocket and socket.accepts(item) and not socket in taken.values() \
				and socket.host_occupant() == null:
			return socket
	return null


func _spare_spot(number: int) -> Transform3D:
	var spots := get_parent().get_node(SPARE_SPOTS).get_children()
	return (spots[number % spots.size()] as Marker3D).global_transform


# What's under a key, if it's what it should be. Comparing two different types is an error.

static func _text(from: Dictionary, key: String) -> String:
	var value: Variant = from.get(key)
	return value if value is String else ""


static func _number(from: Dictionary, key: String) -> float:
	var value: Variant = from.get(key)
	return float(value) if value is float and is_finite(value) else 0.0


static func _is_on(from: Dictionary, key: String) -> bool:
	var value: Variant = from.get(key)
	return value is bool and value


static func _dict(from: Dictionary, key: String) -> Dictionary:
	var value: Variant = from.get(key)
	return value if value is Dictionary else {}


static func _list(from: Dictionary, key: String) -> Array:
	var value: Variant = from.get(key)
	return value if value is Array else []
