class_name ContractDef
extends Resource
## One contract the crew can be offered. Each is a .tres file in CATALOG_DIR, and
## ContractBoard offers a few of them at a time. Everything here is the same for
## every ship. What this ship can do with it (gas, range, minutes) is
## ContractBoard.check(). Text and numbers are placeholders.

const CATALOG_DIR := "res://assets/contracts/"
## For pay, danger or awkwardness the client won't or can't tell.
const UNKNOWN := -1
## The highest danger that still counts as a gentle contract.
const GENTLE_DANGER := 2
## Every place a contract can go to, by id.
const PLACES := {
	"depot": "Halfway Depot",
	"relay": "Old Relay",
	"beacon": "Beacon 12",
	"yard": "Morrow Yard",
	"colony": "Tin Harbor",
	"survey": "The Far Survey",
}

@export var id := ""
@export var kind := ""
@export var title := ""
@export var client_line := ""
## An id from PLACES.
@export var place := ""
@export var parsecs := 0.0
## In crew funds, or UNKNOWN. Contracts that pay nothing or don't say need a pay_note.
@export var pay := 0
@export var pay_note := ""
## 1 to 5, or UNKNOWN.
@export var danger := 0
## 1 to 5, or UNKNOWN.
@export var awkwardness := 0
## Loading and trouble, on top of the trip itself.
@export var handling_minutes := 0.0
@export var cargo := ""
@export var rule := ""
## Which room items it can pay.
@export var reward_pool := ""
## How many times it allows refuelling on the way.
@export var fuel_stops := 0


## Every contract in CATALOG_DIR, by file name.
static func load_catalog() -> Array[ContractDef]:
	var defs: Array[ContractDef] = []
	var files := ResourceLoader.list_directory(CATALOG_DIR)
	files.sort()
	for file in files:
		var def := load(CATALOG_DIR + file) as ContractDef
		if def:
			defs.append(def)
		else:
			push_error("%s isn't a contract" % file)
	return defs


func place_name() -> String:
	return PLACES.get(place, place)


## 1100 as "1,100".
static func money(value: int) -> String:
	if value == UNKNOWN:
		return "?"
	return "%d,%03d" % [value / 1000, value % 1000] if value >= 1000 else str(value)


## The pay for a line of text, for example "950 cr, plus a tip, maybe".
func pay_text() -> String:
	if pay <= 0:
		return pay_note.left(1).to_upper() + pay_note.substr(1)
	return "%s cr" % money(pay) + (", " + pay_note if pay_note != "" else "")


func is_gentle() -> bool:
	return danger != UNKNOWN and danger <= GENTLE_DANGER


## What's wrong with this contract. Empty when it's fine.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	for field: String in ["id", "kind", "title", "client_line", "cargo", "rule", "reward_pool"]:
		if get(field).strip_edges() == "":
			found.append("no %s" % field)
	if not PLACES.has(place):
		found.append("unknown place '%s'" % place)
	if parsecs <= 0.0:
		found.append("parsecs is %s" % parsecs)
	if pay < UNKNOWN:
		found.append("pay is %d" % pay)
	elif pay <= 0 and pay_note == "":
		found.append("no pay and no pay_note")
	for field: String in ["danger", "awkwardness"]:
		var value: int = get(field)
		if value != UNKNOWN and (value < 1 or value > 5):
			found.append("%s is %d" % [field, value])
	if handling_minutes <= 0.0:
		found.append("handling_minutes is %s" % handling_minutes)
	if fuel_stops < 0:
		found.append("fuel_stops is %d" % fuel_stops)
	return found
