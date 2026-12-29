class_name TurnControl
extends HandControl
## A control the mouse turns while E is held: HandDial and NumberWheel. The view stays
## still meanwhile (Player). Right or up turns it up, and it clicks into place at every
## step. An alarm ends the hold, and it can't be taken hold of during one.
##
## The holder's own peer turns it with the mouse, with nothing in between. Only whole
## steps go to the host, so the other peers see it go from step to step.

## Mouse movement for one step, at a mouse sensitivity of 100%.
const PIXELS_PER_STEP := 45.0
## How far, in steps, it turns before it clicks to the next one. Over a half, so it
## doesn't click back and forth on the edge.
const CLICK := 0.6

@export_range(2, 100) var steps := 10

# The holder's own hand, in steps. It isn't wrapped, so a wheel can go round.
var _hand := 0.0
var _hand_step := 0


## Whether it goes round, from the last step to the first.
func _wraps() -> bool:
	return false


func _is_held_kind() -> bool:
	return true


func _result(to: int) -> int:
	return to if to >= 0 and to < steps else -1


func hold_hint() -> String:
	if _mine:
		return "%s: %s · move the mouse to turn it" % [title, value_text()]
	if _is_alarm():
		return "%s: not during an alarm" % title
	return super()


func _action_hint() -> String:
	return "Hold E: turn the %s (%s)" % [title.to_lower(), value_text()]


func value_text() -> String:
	return str(value)


func interact(player: Node) -> void:
	if not _is_alarm():
		_take_from(value)
		super(player)


func keeps_hold(player: Player) -> bool:
	return super(player) and not _is_alarm()


func _may_use(peer: int) -> bool:
	return super(peer) and not _is_alarm()


func _is_alarm() -> bool:
	return not LifeSupport.failed_systems(get_tree()).is_empty()


## The mouse moved this far, in pixels (Player).
func turn(moved: Vector2) -> void:
	_hand += (moved.x - moved.y) / PIXELS_PER_STEP
	if not _wraps():
		_hand = clampf(_hand, 0.0, steps - 1.0)
	if absf(_hand - _hand_step) > CLICK:
		_hand_step = roundi(_hand)
		_set_value(posmod(_hand_step, steps))
	_at = _hand
	_pose()


func _take_from(step: int) -> void:
	_hand = step
	_hand_step = step


## The host answered with something else than the hand shows: start again from that.
func _show_value(to: int) -> void:
	super(to)
	if _mine and posmod(_hand_step, steps) != to:
		_take_from(to)


func _goal() -> float:
	if _mine:
		return _hand
	if _wraps():
		return _at + wrapf(value - _at, -steps / 2.0, steps / 2.0)
	return value
