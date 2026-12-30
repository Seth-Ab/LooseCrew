class_name V2View
extends Node
## Draws only the part of the Jerry-Rig v2 that this peer's camera can see, on each peer by
## itself. Every room the camera looks into, through doors that aren't closed and through
## openings, is drawn, and so are the lamps that shine into one of those. The rest is hidden.
## It only hides: everything stays as solid as it was.
##
## Nothing here is a list by hand. The ways to look from one space into the next (Portal) come
## from the layout's doorways and ladders and from the edges the crew deck's rooms have over
## the hold, and whether a doorway is closed from its V2Door. From the camera, the view goes
## through each of them into the next room, narrowed to what fits through all of them so far.
## A lamp's light goes the same way from the lamp, as far as it reaches.
##
## A lamp in a hidden room can shine into one in view. Its light has to stop at the walls on
## the way, and only what's drawn casts a shadow, so the rooms on that way are drawn too.
##
## Lamps go on and off all the time, so their shadow maps are all one size here (SHADOW_SLOTS).
## With the usual four sizes, lamps went on taking the bigger ones from each other, and every
## frame drew shadows again in which nothing had moved.
##
## Windows are ways too: out of a room into space ("out"), and from there into the rooms behind
## the glass. So from inside, a window that shows another one shows the room there, and from
## outside (a turret, the menu) the rooms behind the windows that are in view and near enough
## are drawn. The hull and the sky are hidden while no window is in view.
##
## It answers for the main camera only. A second one in the same world needs its own answer.

const WindowFrames := preload("res://scripts/ship/v2/v2_window_frames.gd")
const SideWindow := preload("res://scripts/ship/v2/v2_side_window.gd")
## A bit of slack round every opening (m), for what's right at its edge.
const MARGIN := 0.03
## This close to an opening, the camera can be in it: nothing narrows the view there.
const IN_IT := 0.3
## The camera has to move this far (m) before the view is worked out again.
const STEP := 0.005
const RAIL_STEP := 0.5
## Each quarter of the shadow atlas in 16: 512 px a side for 32 lamps at once.
const SHADOW_SLOTS := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
## The engine room and the observation deck in it are one space.
const SAME_SPACE := {"observation": "engine"}
## Space, round the ship.
const OUT := "out"
## From outside, a window further off than this (m) shows a warm pane and not its room.
const OUT_REACH := 55.0


## A way to look out of one space into another.
class Portal:
	var to := ""
	var corners: PackedVector3Array
	var plane: Plane  # Its normal points into `to`.
	var box: AABB
	var door: V2Door  # Or null: always open.
	var turret := 0  # A gun room's opening, by side (-1, 1): shut while that turret is.


## A lamp, and the spaces its light gets to, each with those it goes through on the way.
class Lamp:
	var light: Light3D
	var space := ""
	var reach := 0.0
	var lights := {}
	## A red one (alarm_light.gd) decides itself when it's on, and this only whether it may be.
	var is_alarm := false


## Off for a look at the whole ship at once.
var enabled := true:
	set(value):
		enabled = value
		_seen_from = Vector3.INF

## The spaces the camera sees, and those that are drawn, as keys. Empty for all of them.
var seen := {}
var drawn := {}

var _portals := {}  # Space -> its portals.
var _lamps: Array[Lamp] = []
var _things := {}  # Node3D -> the spaces it's in or next to.
var _shut := {}  # V2Door -> whether it was closed when the lamps were last worked out.
var _irises := {}  # Side -> whether that turret's iris was shut when the view was last worked out.
var _seen_from := Vector3.INF
var _all := false
var _faced := Basis()
var _to_lamps := false  # While a lamp's light is being followed, which stays in the ship.
var _labels_off := false
var _exterior: Node3D
var _lift: Node
var _slots_before: Array[int] = []
# While a view is being worked out.
var _eye := Vector3.ZERO
var _reach := INF
var _found := {}


func _ready() -> void:
	process_priority = 100  # After every player has put the camera where it belongs.
	_find_portals()
	_find_windows()
	_find_things()
	_exterior = get_node_or_null("../Exterior")
	_lift = get_node_or_null("../CargoLift")
	for door: V2Door in _shut:
		_shut[door] = door.is_shut()
	for lamp in _lamps:
		_light_up(lamp)
	for quarter in 4:
		_slots_before.append(get_viewport().get_positional_shadow_atlas_quadrant_subdiv(quarter))
		get_viewport().set_positional_shadow_atlas_quadrant_subdiv(quarter, SHADOW_SLOTS)


## Another ship has its lamps on all the time.
func _exit_tree() -> void:
	for quarter in _slots_before.size():
		get_viewport().set_positional_shadow_atlas_quadrant_subdiv(quarter, _slots_before[quarter] as Viewport.PositionalShadowAtlasQuadrantSubdiv)


## The space that a room belongs to.
static func space_of(room: String) -> String:
	return SAME_SPACE.get(room, room)


## The space that a place is in, or "" outside the ship and right between two rooms.
static func space_at(at: Vector3) -> String:
	var room := V2Layout.room_of(at)
	var blister: Dictionary = V2Layout.data.blister
	if room == "" and absf(at.z - blister.z) < blister.opening / 2.0 and absf(at.x) < blister.reaches_x and at.y < V2Layout.data.ceilings.main:
		var beside := V2Layout.outline(blister.rooms[0 if at.x < 0.0 else 1])  # In a gun's blister.
		var x := 0.0
		for point in beside:
			x += point.x / beside.size()
		room = V2Layout.room_of(Vector3(x, at.y, at.z))
	return space_of(room)


## Whether `at` is out in space. A place in a doorway, a hatch or the skin is in no room either,
## but has one right beside it.
static func is_outside(at: Vector3, beside := 0.7) -> bool:
	if LoadingBay.holds(at) or space_at(at) != "":
		return false
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		if space_at(at + way * beside) != "":
			return false
	return true


## Every space that shows from `eye` in `space`, up to `reach` away: {space: the spaces the
## view goes through on the way there, itself included, as keys}.
func seen_from(eye: Vector3, space: String, reach := INF) -> Dictionary:
	_eye = eye
	_reach = reach
	_found = {space: {space: true}}
	var way: Array[String] = [space]
	var no_planes: Array[Plane] = []
	_look_out(space, no_planes, way)
	return _found


## `planes` are the sides of what the view has been narrowed to, with the outside in front.
func _look_out(space: String, planes: Array[Plane], way: Array[String]) -> void:
	for portal: Portal in _portals.get(space, []):
		if portal.to in way or portal.door and portal.door.is_shut() or _irises.get(portal.turret, false) or _to_lamps and portal.to == OUT:
			continue
		var beyond := portal.plane.distance_to(_eye)
		var next := planes
		if absf(beyond) > IN_IT or not portal.box.grow(IN_IT).has_point(_eye):
			if beyond >= 0.0:
				continue
			if _reach < INF and _eye.distance_to(_eye.clamp(portal.box.position, portal.box.end)) > _reach:
				continue
			var shape := portal.corners
			for plane in planes:
				shape = Geometry3D.clip_polygon(shape, plane)
				if shape.size() < 3:
					break
			if shape.size() < 3:
				continue
			next = _sides_of(shape)
		way.append(portal.to)
		if not _found.has(portal.to):
			_found[portal.to] = {}
		for through in way:
			_found[portal.to][through] = true
		_look_out(portal.to, next, way)
		way.pop_back()


func _sides_of(shape: PackedVector3Array) -> Array[Plane]:
	var middle := Vector3.ZERO
	for corner in shape:
		middle += corner / shape.size()
	var out: Array[Plane] = []
	for i in shape.size():
		var across := (shape[i] - _eye).cross(shape[(i + 1) % shape.size()] - _eye)
		if across.length_squared() < 1e-10:
			continue
		var plane := Plane(across.normalized(), _eye)
		out.append(-plane if plane.is_point_over(middle) else plane)
	return out


# --- Every frame ----------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# From outside, what's in view counts, so a turn of the head does too.
	if not camera.global_basis.is_equal_approx(_faced) and is_outside(camera.global_position):
		_seen_from = Vector3.INF
	_faced = camera.global_basis
	update(camera.global_position)


## What items say floats over them through every wall, which from outside is through the hull.
func _label_items(outside: bool) -> void:
	if not outside and not _labels_off:
		return
	_labels_off = outside
	for label: Node in get_tree().get_nodes_in_group("items").map(func(item: Node) -> Node: return item.get_node_or_null("StateLabel")).filter(func(node: Node) -> bool: return node != null):
		(label as Label3D).transparency = 1.0 if outside else 0.0
		(label as Label3D).outline_modulate.a = 0.0 if outside else 1.0


## Shows what can be seen from `eye`, if anything has changed since the last time.
func update(eye: Vector3) -> void:
	_label_items(enabled and is_outside(eye))
	var changed := _seen_from == Vector3.INF or _seen_from.distance_to(eye) > STEP
	for door: V2Door in _shut:
		if _shut[door] != door.is_shut():
			_shut[door] = door.is_shut()
			changed = true
			for lamp in _lamps:
				if door.distance_to(lamp.light.global_position) < lamp.reach:
					_light_up(lamp)
	for turret in get_tree().get_nodes_in_group("turrets"):
		var iris: bool = turret.has_method("is_shut") and turret.is_shut()
		if _irises.get(turret.side, false) != iris:
			_irises[turret.side] = iris
			changed = true
	if not changed:
		return
	_seen_from = eye
	var space := space_at(eye) if enabled else ""
	if space == "" and enabled and LoadingBay.holds(eye):
		seen = _seen_from_bay(eye)
	elif space == "" and enabled and is_outside(eye):
		seen = _seen_from_outside(eye)
	elif space == "":
		_show_all()
		return
	else:
		seen = seen_from(eye, space)
		var blister: Dictionary = V2Layout.data.blister
		if V2Layout.room_of(eye) == "" and absf(eye.z - blister.z) < blister.opening / 2.0 and eye.y < V2Layout.data.ceilings.main \
				and absf(eye.x) > 9.1 and absf(eye.x) < blister.reaches_x:
			seen.merge(seen_from(Vector3(eye.x + signf(eye.x) * 3.0, eye.y, eye.z), OUT, OUT_REACH))  # All glass round the gunner.
			seen[OUT] = {OUT: true}
	_show_exterior(seen.has(OUT) or LoadingBay.holds(eye) or _lift != null and _lift.mode != CargoLift.Mode.TOP)
	var before := drawn
	drawn = {}
	for one: String in seen:
		drawn[one] = true
	for lamp in _lamps:
		var on := false
		for lit: String in lamp.lights:
			if seen.has(lit):
				on = true
				drawn.merge(lamp.lights[lit])
		_set_lamp(lamp, on)
	if drawn.size() == before.size() and drawn.has_all(before.keys()):
		return
	for thing: Node3D in _things:
		_set_shown(thing, _things[thing].any(func(space: String) -> bool: return drawn.has(space)))
	_all = false


## From out in space: the rooms behind the windows that face the camera, are in its view and are
## near enough, and what shows through them.
func _seen_from_outside(eye: Vector3) -> Dictionary:
	_eye = eye
	_reach = OUT_REACH
	_found = {OUT: {OUT: true}}
	var way: Array[String] = [OUT]
	var planes: Array[Plane] = []
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(eye) < 0.01:
		planes.assign(camera.get_frustum())
	_look_out(OUT, planes, way)
	return _found


func _show_exterior(on: bool) -> void:
	if _exterior and _exterior.visible != on:
		_exterior.visible = on


## From the loading bay under the hold and on the lift down to it, all there is of the ship to see is what shows from
## the cargo lift's opening.
func _seen_from_bay(eye: Vector3) -> Dictionary:
	var lift: Dictionary = V2Layout.data.lift
	_eye = eye
	_reach = INF
	_found = {lift.room: {lift.room: true}}
	var way: Array[String] = [lift.room]
	_look_out(lift.room, _sides_of(PackedVector3Array([Vector3(lift.x0, 0, lift.z0), Vector3(lift.x1, 0, lift.z0),
		Vector3(lift.x1, 0, lift.z1), Vector3(lift.x0, 0, lift.z1)])), way)
	return _found


func _show_all() -> void:
	seen = {}
	drawn = {}
	_show_exterior(true)
	if _all:
		return
	for lamp in _lamps:
		_set_lamp(lamp, true)
	for thing: Node3D in _things:
		_set_shown(thing, true)
	_all = true


func _set_shown(node: Node3D, on: bool) -> void:
	if node.visible != on:
		node.visible = on


func _set_lamp(lamp: Lamp, on: bool) -> void:
	if lamp.is_alarm:
		lamp.light.shown = on
	else:
		_set_shown(lamp.light, on)


func _light_up(lamp: Lamp) -> void:
	_to_lamps = true
	lamp.lights = seen_from(lamp.light.global_position, lamp.space, lamp.reach)
	_to_lamps = false


# --- What there is ---------------------------------------------------------------------------

func _find_portals() -> void:
	var framed := {}
	var doors := get_node("../Doors").get_children()
	for door: V2Door in doors:
		framed[door.position] = door
		_shut[door] = true
	for data: Dictionary in V2Layout.data.doors:
		var place := V2Layout.door_place(data)
		var top: float = data.height
		if data.closes == "never":  # Up to the ceiling.
			top = minf(V2Layout.top_y(data.from), V2Layout.top_y(data.to)) - V2Layout.floor_y(data.from)
		var side: Vector3 = place.basis.x * (data.width / 2.0 + MARGIN)
		_add_portal(data.from, data.to, place.origin - side - Vector3.UP * MARGIN, place.origin + side + Vector3.UP * (top + MARGIN),
			place.basis.z, framed.get(place.origin))
	for room: V2Room in get_node("../Rooms").get_children():
		for edge in room.open_edges():
			var middle := (edge[0] + edge[1]) / 2.0
			var out := -V2Layout.inward(edge[0].direction_to(edge[1]))
			var y := V2Layout.floor_y(room.room)
			var top := V2Layout.top_y(room.room)
			var along := edge[0].direction_to(edge[1]) * MARGIN
			_add_portal(room.room, V2Layout.tall_at(middle + out * 0.05), Vector3(edge[0].x - along.x, y - MARGIN, edge[0].y - along.y),
				Vector3(edge[1].x + along.x, top + MARGIN, edge[1].y + along.y), Vector3(out.x, 0, out.y), null)
	for ladder: Dictionary in V2Layout.data.ladders.values():
		if ladder.opening != null:
			# Up to the wall's line, as V2Room cuts it.
			var more := V2Layout.HALF_WALL + MARGIN
			var y: float = V2Layout.data.floors.crew - 0.25
			_add_portal(ladder.from, ladder.to, Vector3(ladder.opening[0] - more, y, ladder.opening[2] - more),
				Vector3(ladder.opening[1] + more, y, ladder.opening[3] + more), Vector3.UP, null)


## Out of every window into space: the rooms' side windows, the bridge's glass nose, and the
## gunners' blisters.
func _find_windows() -> void:
	for room: V2Room in get_node("../Rooms").get_children():
		for window: Dictionary in room.windows:
			var spot := WindowFrames.place(room.room, window)
			var half: Vector3 = spot.right * (spot.size.x / 2.0 + MARGIN) + Vector3.UP * (spot.size.y / 2.0 + MARGIN)
			var middle: Vector3 = spot.middle
			_add_portal(room.room, OUT, middle - half, middle + half, -(spot.into as Vector3), null)
	for pane: Array in V2Room.nose_panes():
		_add_opening(V2Layout.data.nose.room, OUT, pane[0], -(pane[1] as Vector3), null)
	var blister: Dictionary = V2Layout.data.blister
	for room: String in blister.rooms:
		var side := signf(V2Layout.outline(room)[0].x)
		var corners := PackedVector3Array()
		for point: Vector2 in SideWindow.opening_points():
			corners.append(Vector3(side * (9.1 + V2Layout.HALF_WALL), point.y, point.x))
		_add_opening(room, OUT, corners, Vector3(side, 0, 0), null, int(side))


## Both ways through a flat opening between two opposite corners, across `out`, which points from the
## first space into the second.
func _add_portal(from: String, to: String, a: Vector3, b: Vector3, out: Vector3, door: V2Door) -> void:
	if space_of(from) == space_of(to):
		return
	var corners := PackedVector3Array([a, Vector3(b.x, a.y, b.z), b, Vector3(a.x, b.y, a.z)])
	if absf(out.y) > 0.5:
		corners = PackedVector3Array([a, Vector3(b.x, a.y, a.z), b, Vector3(a.x, a.y, b.z)])
	_add_opening(from, to, corners, out, door)


## The same, for an opening with these corners in order.
func _add_opening(from: String, to: String, corners: PackedVector3Array, out: Vector3, door: V2Door, turret := 0) -> void:
	var box := AABB(corners[0], Vector3.ZERO)
	for corner in corners:
		box = box.expand(corner)
	for way: Array in [[from, to, out], [to, from, -out]]:
		var portal := Portal.new()
		portal.to = space_of(way[1])
		portal.corners = corners
		portal.plane = Plane(way[2], corners[0])
		portal.box = box
		portal.door = door
		portal.turret = turret
		var own := space_of(way[0])
		if not _portals.has(own):
			_portals[own] = []
		_portals[own].append(portal)


func _find_things() -> void:
	for room: V2Room in get_node("../Rooms").get_children():
		_things[room] = [space_of(room.room)]
		for light: Light3D in room.find_children("*", "Light3D"):
			var lamp := Lamp.new()
			lamp.light = light
			lamp.space = space_at(light.global_position)
			lamp.is_alarm = "shown" in light
			lamp.reach = light.omni_range if light is OmniLight3D else light.spot_range if light is SpotLight3D else INF
			_lamps.append(lamp)
	for door: V2Door in get_node("../Doors").get_children():
		_things[door] = [space_of(door.from), space_of(door.to)]
	for rail: GripRail in get_node("../Rails").get_children():
		if not rail.visible:
			continue  # Only for hands, like the one between a ladder's uprights.
		var places := PackedVector3Array()
		if rail.ring_radius > 0.0:
			for i in 8:
				places.append(rail.to_global(Vector3(rail.ring_radius, 0, 0).rotated(Vector3.UP, i * TAU / 8.0)))
		else:
			var steps := ceili(rail.length / RAIL_STEP)
			for i in steps + 1:
				places.append(rail.to_global(Vector3(0, rail.length * (float(i) / steps - 0.5), 0)))
		_things[rail] = _spaces_round(places)
	for thing: Node3D in get_parent().get_children().filter(func(node: Node) -> bool: return node is CollisionObject3D):
		_things[thing] = _spaces_round(PackedVector3Array([thing.global_position]))


## The spaces that these places are in, or right beside.
func _spaces_round(places: PackedVector3Array) -> Array:
	var out := {}
	for at in places:
		for aside: Vector3 in [Vector3.ZERO, Vector3(0.1, 0, 0.1), Vector3(-0.1, 0, 0.1), Vector3(0.1, 0, -0.1), Vector3(-0.1, 0, -0.1)]:
			var space := space_at(at + aside)
			if space != "":
				out[space] = true
	return out.keys()
