class_name CodeBook
extends Item
## The book with the headings for the star chart (StarChart). It hangs on its hook on the
## bridge's port wall (BookHook). It's open at the page for where the next leg starts: the
## ship's place, and then wherever the course has got to. So it lists what to set next,
## and one player can plot a whole course without turning pages.
##
## There's only one, so it can't stay lost: one that's loose for LOST_S goes back to its
## hook. The host decides that. Which page it's open at isn't sent, because every peer has
## the course.
##
## It's held near the foot, so the page stands up in the hand and faces its holder.

const SIZE := Vector2(0.26, 0.32)
## How far the page reaches above the item's origin.
const ABOVE := 0.21
const THICK := 0.03
const EDGE := 0.018
const HOOK := "CodeBookHook"
## How long it may drift or lie about.
const LOST_S := 15.0

## The place its page is for.
var page := ""

var _loose_s := 0.0  # Host only.
var _lines: Array[Label3D] = []


func _ready() -> void:
	var kit := ShipKit.new()
	var middle := ABOVE - SIZE.y / 2.0
	kit.block("brick", Vector3(SIZE.x, SIZE.y, THICK * 0.6), ShipKit.at(0, middle, -THICK * 0.2), 0.006)
	kit.block("pale", Vector3(SIZE.x - 0.012, SIZE.y - 0.012, THICK * 0.5), ShipKit.at(0, middle, THICK * 0.25), 0.003)
	add_child(kit.build("Book"))
	super()


func pickup_hint() -> String:
	return "take the code book"


## The foot of the book is in the fist, as with the docket.
func palm_offset() -> Vector3:
	return Vector3(0, ABOVE - SIZE.y - 0.01, 0)


func hold_hint() -> String:
	return "E hang it up or hand it over · G release"


## What its page says: [name, heading] for each place a lane goes to.
static func entries(from: String) -> Array:
	return StarChart.next_places(from).map(func(id: String) -> Array:
		return [ShipState.MAP.place_name(id), "%03d" % StarChart.heading_to(from, id)])


## The page as one line, for tests.
func text() -> String:
	return " | ".join(_lines.map(func(line: Label3D) -> String: return line.text))


# --- Host ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server() or not Network.is_in_session():
		return
	_loose_s = _loose_s + delta if net_state == State.LOOSE else 0.0
	if _loose_s >= LOST_S:
		var hook := ItemSocket.find(get_tree(), HOOK)
		if hook and hook.host_occupant() == null:
			print("[book] lost, back to its hook")
			host_secure(hook)


# --- Every peer ------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	# On the hook it speaks for itself.
	_label.visible = _label.visible and state() != State.SECURED
	var chart := StarChart.find(get_tree())
	if chart and chart.next_from() != page:
		open_at(chart.next_from())


func open_at(place: String) -> void:
	page = place
	for line in _lines:
		line.free()
	_lines.clear()
	var y := ABOVE - 0.03  # Below the band.
	_write("Code book: headings from", y, 0.016, 500)
	y = _write(ShipState.MAP.place_name(place), y - 0.018, 0.034, 900) - 0.012
	for entry: Array in entries(place):
		_write(entry[0], y - 0.007, 0.019, 700)
		y = _write(entry[1], y, 0.034, 900, true) - 0.006


## Writes one line at most `high` meters high, down from `y`, on the left or the right of
## the page. Returns where the next one can go.
func _write(text_: String, y: float, high: float, weight: int, right := false) -> float:
	var label := ShipKit.lettering(text_, ShipKit.at((SIZE.x / 2.0 - EDGE) * (1.0 if right else -1.0), y, THICK / 2.0 + 0.001),
		Vector2(SIZE.x - EDGE * 2.0, high), "ink", weight)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(label)
	_lines.append(label)
	return y - high
