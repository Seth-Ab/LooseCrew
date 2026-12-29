class_name Wheelhouse
## The shape of the bridge window, in the ship's own meters: five tall panes that wrap
## the bow and lean forward at the top. It's one window seen from two sides, so the hull
## (jerry_rig_hull.gd), the bridge (bridge_room.gd) and the picture in it
## (window_view.gd) all take it from here. From windowParts('wheel') in
## docs/design/jerry-rig-exterior/hull.js.
##
## The glass and the picture are the same faces, seen from opposite sides, and each
## side's frames stop at them. So nothing of the hull shows from inside.
##
## Players and items stop at the bridge's front wall (WindowStop in jerry_rig.tscn), so
## nobody gets into the bulge.

const BOW := -14.5  # The hull's front face, which the glass bulges out of.
const WALL := -13.85  # The inside of the bridge's front wall.
## The opening in both: x and y.
const OPENING := Rect2(-4.1, 0.93, 8.2, 1.94)
## The panes' edges, and how far each is out from BOW at the bottom.
const ACROSS: Array[float] = [-4.1, -2.55, -0.9, 0.9, 2.55, 4.1]
const OUT: Array[float] = [0.0, 0.75, 1.0, 1.0, 0.75, 0.0]
## At the top they're further out by this, and all of them by TOP_OUT.
const LEAN := 1.38
const TOP_OUT := 0.02

const LOW_BAR := 0.15
const HIGH_BAR := 0.17
const UPRIGHT := 0.13
## A frame goes this far past the glass, into its other half, so there's no gap where
## two panes meet at an angle.
const OVERLAP := 0.02


## The panes' bottom corners, from port to starboard.
static func low() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in ACROSS.size():
		out.append(Vector3(ACROSS[i], OPENING.position.y, BOW - OUT[i]))
	return out


## Their top corners.
static func high() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in ACROSS.size():
		out.append(Vector3(ACROSS[i], OPENING.end.y, BOW - OUT[i] * LEAN - TOP_OUT))
	return out


## Pane `i`'s two triangles, counterclockwise as seen from the bridge.
static func pane(i: int) -> PackedVector3Array:
	var bottom := low()
	var top := high()
	return [bottom[i], bottom[i + 1], top[i + 1], bottom[i], top[i + 1], top[i]]


## The way out through pane `i`.
static func pane_out(i: int) -> Vector3:
	var corners := pane(i)
	return (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()


## The half of the frames outside the glass (`side` 1) or inside it (-1).
static func frames(kit: ShipKit, tint: String, side: float, material: Material = ShipKit.MATTE) -> void:
	var bottom := low()
	var top := high()
	for i in ACROSS.size() - 1:
		_bar(kit, tint, bottom[i], bottom[i + 1], LOW_BAR, pane_out(i) * side, material)
		_bar(kit, tint, top[i], top[i + 1], HIGH_BAR, pane_out(i) * side, material)
	for i in ACROSS.size():
		var out := pane_out(maxi(i - 1, 0)) + pane_out(mini(i, ACROSS.size() - 2))
		_bar(kit, tint, bottom[i], top[i], UPRIGHT, out.normalized() * side, material)


## Half of a square bar from `from` to `to`: the half on the side `out` points to.
static func _bar(kit: ShipKit, tint: String, from: Vector3, to: Vector3, width: float, out: Vector3, material: Material) -> void:
	var along := (to - from).normalized()
	out = out.slide(along).normalized()
	var depth := width / 2.0 + OVERLAP
	var middle := (from + to) / 2.0 + out * (depth / 2.0 - OVERLAP)
	kit.block(tint, Vector3(width, from.distance_to(to) + 0.04, depth),
		Transform3D(Basis(along.cross(out), along, out), middle), 0.012, material)
