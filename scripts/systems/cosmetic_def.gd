class_name CosmeticDef
extends Resource
## One decoration a crew member can put in their room. Each is a .tres file in
## CATALOG_DIR, named after its id, and a new one needs no registering.
## docs/ROOM_ITEMS.md lists them all, built or not, with the rules for making one.
##
## This says what an item is. Nothing here says who owns one or where it stands.

const CATALOG_DIR := "res://assets/cosmetics/"
## What an item can go on. A "top" is a shelf, a desk or the locker's top.
const SURFACES: Array[String] = ["wall", "floor", "ceiling", "top", "bedding", "furniture"]
## Where an item comes from: brought from home, or a ContractDef's reward_pool.
const POOLS: Array[String] = ["Home", "General", "Depot", "Rescue", "Shipyard", "Colony", "Deep survey",
	"Story trophy"]

@export var id := ""
@export var name := ""
## The line about it, from docs/ROOM_ITEMS.md.
@export var note := ""
## One of SURFACES.
@export var surface := ""
## One of POOLS.
@export var pool := ""
## Width, height and depth in meters, as it hangs or stands. The model fits inside.
@export var size := Vector3.ZERO
## It moves when gravity fails.
@export var floats := false
## Someone can switch it or play it.
@export var usable := false
## A scene with a CosmeticModel at its root.
@export var model: PackedScene


## Every item in CATALOG_DIR, by file name.
static func load_catalog() -> Array[CosmeticDef]:
	var defs: Array[CosmeticDef] = []
	var files := ResourceLoader.list_directory(CATALOG_DIR)
	files.sort()
	for file in files:
		var def := load(CATALOG_DIR + file) as CosmeticDef
		if def:
			defs.append(def)
		else:
			push_error("%s isn't a room item" % file)
	return defs


## The space it takes up, measured from its model's origin (see CosmeticModel).
func bounds() -> AABB:
	var corner := Vector3(-size.x / 2.0, 0.0, -size.z / 2.0)
	match surface:
		"wall":
			corner = Vector3(-size.x / 2.0, -size.y / 2.0, 0.0)
		"ceiling":
			corner.y = -size.y
	return AABB(corner, size)


## What's wrong with this item, apart from its model's looks, which
## tools/cosmetics_test.sh checks. Empty when it's fine.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	for field: String in ["id", "name", "note", "surface", "pool"]:
		if get(field).strip_edges() == "":
			found.append("no %s" % field)
	if surface != "" and surface not in SURFACES:
		found.append("unknown surface '%s'" % surface)
	if pool != "" and pool not in POOLS:
		found.append("unknown pool '%s'" % pool)
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		found.append("size is %s" % size)
	if model == null:
		found.append("no model")
	var file := resource_path.get_file().get_basename()
	if file != "" and file != id:
		found.append("its file is called '%s', not '%s'" % [file, id])
	return found
