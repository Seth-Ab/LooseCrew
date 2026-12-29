class_name CrewLook
extends RefCounted
## What a crew member looks like (docs/CHARACTER.md). A look is a plain
## Dictionary of string ids, so it can go in an RPC, a save file or spawn data:
## the PARTS and COLORS slots below, plus "name", "number" and "version".
##
## A look can also have a "species" (SPECIES), which is a whole other body: the suit and head
## of SuitFigure. Without one, a player has today's body. Only --look sets it so far.
##
## Never trust a look from a file or another peer: pass it through sanitize(),
## which drops unknown keys and swaps anything invalid for the default.
##
## `mine` is this player's own look. It's kept in user://crew_look.json, apart
## from a headless run (the tests), which never touches that file.

const VERSION := 1
const PATH := "user://crew_look.json"
const NAME_LENGTH := 10
const MAX_NUMBER := 99

## slot -> {id: label}, in the order the locker shows them.
const PARTS := {
	"build": {"standard": "Standard", "stout": "Stout", "lanky": "Lanky"},
	"eyes": {"round": "Round", "wide": "Wide", "sleepy": "Sleepy", "dots": "Dots", "happy": "Happy"},
	"brows": {"flat": "Flat", "worried": "Worried", "stern": "Stern", "none": "None"},
	"mouth": {"smile": "Smile", "flat": "Flat", "grin": "Grin", "oh": "Oh", "smirk": "Smirk",
		"wobble": "Wobble"},
	"beard": {"none": "None", "stubble": "Stubble", "beard": "Beard", "moustache": "Moustache"},
	"hair": {"none": "Bald", "buzz": "Buzz", "crop": "Crop", "bob": "Bob", "curls": "Curls",
		"bun": "Bun", "ponytail": "Ponytail", "braids": "Braids", "mohawk": "Mohawk"},
	"hat": {"none": "None", "cap": "Cap", "beanie": "Beanie", "hardhat": "Hard hat",
		"headset": "Headset", "goggles": "Goggles", "cone": "Safety cone"},
	"suit": {"coverall": "Coverall", "vest": "Work vest", "dungarees": "Dungarees",
		"jacket": "Jacket"},
}
const COLORS := {
	"skin": {"porcelain": "#f6d7c3", "peach": "#ecbb98", "honey": "#d9a074", "tan": "#c08455",
		"umber": "#a0683f", "chestnut": "#7d4c2e", "cocoa": "#5c3724", "espresso": "#40271c"},
	"hair_color": {"black": "#25222a", "brown": "#553522", "auburn": "#8c3f22", "ginger": "#cc6a2b",
		"blond": "#dcb064", "grey": "#a5a6aa", "teal": "#2f9a97", "pink": "#db6f9a"},
	"suit_color": {"brick": "#c4473a", "teal": "#1f8a86", "plum": "#7b4b8f", "olive": "#7b8440",
		"navy": "#34518a", "bubblegum": "#e48aa6", "bone": "#e6dfcf", "charcoal": "#4a4e57"},
	"trim_color": {"white": "#f2efe8", "ink": "#33363d", "yellow": "#f0b92b", "orange": "#e07b2c",
		"sky": "#7db7dc", "mint": "#8cc7a1", "red": "#c23c34", "lilac": "#b49ad0"},
}
## Working names. Each needs a head in SpeciesHead.make().
const SPECIES := {"moss": "Moss"}
const DEFAULT := {
	"version": VERSION, "name": "", "number": 7,
	"build": "standard", "skin": "umber",
	"eyes": "round", "brows": "flat", "mouth": "smile", "beard": "none",
	"hair": "curls", "hair_color": "black", "hat": "goggles",
	"suit": "coverall", "suit_color": "brick", "trim_color": "white",
}
## Trims that would vanish against a suit of nearly the same color.
const _SAME_COLOR := {"brick": "red", "bone": "white", "charcoal": "ink"}

## This player's look, sent to the host on joining and on every edit.
static var mine: Dictionary = DEFAULT.duplicate()
static var _from_flag := false


static func color(slot: String, id: String) -> Color:
	return Color(COLORS[slot].get(id, COLORS[slot][DEFAULT[slot]]))


static func sanitize(raw: Variant) -> Dictionary:
	var look := DEFAULT.duplicate()
	if not raw is Dictionary:
		return look
	for options: Dictionary in [PARTS, COLORS]:
		for slot: String in options:
			var id: Variant = raw.get(slot)
			if (id is String or id is StringName) and options[slot].has(String(id)):
				look[slot] = String(id)
	var species: Variant = raw.get("species")
	if (species is String or species is StringName) and SPECIES.has(String(species)):
		look.species = String(species)
	var number: Variant = raw.get("number")
	if number is int or (number is float and is_finite(number)):
		look.number = clampi(roundi(clampf(number, 0.0, MAX_NUMBER)), 0, MAX_NUMBER)
	if raw.get("name") is String:
		look.name = clean_name(raw.name)
	return look


## Drops control and invisible formatting characters, which could break a line
## or reverse the text of a label, and cuts the name to length.
static func clean_name(text: String) -> String:
	var out := ""
	for c in text.left(NAME_LENGTH * 8):
		var code := c.unicode_at(0)
		var hidden := code < 0x20 or (code >= 0x7f and code < 0xa0) \
			or (code >= 0x200b and code <= 0x200f) or (code >= 0x2028 and code <= 0x202e) \
			or (code >= 0x2060 and code <= 0x206f) or code == 0xfeff
		if not hidden:
			out += c
	return out.strip_edges().left(NAME_LENGTH)


## `look` with its suit color swapped for the first free one if `taken` has it.
static func with_free_suit(look: Dictionary, taken: Array) -> Dictionary:
	if not taken.has(look.suit_color):
		return look
	var out := look.duplicate()
	for id: String in COLORS.suit_color:
		if not taken.has(id):
			out.suit_color = id
			break
	return out


## A random look that keeps `base`'s name and avoids the suit colors in `taken`.
static func random(base: Dictionary, taken: Array = []) -> Dictionary:
	var look := base.duplicate()
	for slot: String in PARTS:
		look[slot] = PARTS[slot].keys().pick_random()
	if randf() < 0.5:
		look.beard = "none"
	for slot: String in COLORS:
		look[slot] = COLORS[slot].keys().filter(func(id: String) -> bool:
			return slot != "suit_color" or not taken.has(id)).pick_random()
	while _SAME_COLOR.get(look.suit_color) == look.trim_color:
		look.trim_color = COLORS.trim_color.keys().pick_random()
	look.number = randi_range(0, MAX_NUMBER)
	return look


static func _uses_file() -> bool:
	return DisplayServer.get_name() != "headless"


## Reads this player's saved look. The first time, it makes up a random one.
static func load_mine() -> void:
	if not _uses_file():
		return
	if FileAccess.file_exists(PATH):
		mine = sanitize(JSON.parse_string(FileAccess.get_file_as_string(PATH)))
	else:
		mine = random(DEFAULT)
		save_mine()


static func save_mine() -> void:
	if _from_flag or not _uses_file():
		return
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the look: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(mine, "  ", false))


## Plays with the --look flag's look, "slot:id,slot:id" over the default one,
## and leaves the saved one alone. It's left unchecked on purpose, so tests can
## send the host a bad look.
static func use_flag(text: String) -> void:
	_from_flag = true
	var look := DEFAULT.duplicate()
	for pair in text.split(",", false):
		var parts := pair.split(":", true, 1)
		var value := parts[1] if parts.size() > 1 else ""
		look[parts[0]] = value.to_int() if value.is_valid_int() else value
	mine = look


## One line for logs.
static func describe(look: Dictionary) -> String:
	var parts := PackedStringArray()
	for key: String in DEFAULT:
		if key != "version":
			parts.append("%s:%s" % [key, look.get(key)])
	if look.has("species"):
		parts.append("species:%s" % look.species)
	return ",".join(parts)
