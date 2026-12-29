class_name TickSmoother
extends RefCounted
## Draws something that moves in _physics_process() smoothly on a display that
## isn't running at the physics rate (60 ticks a second). Call tick() with the
## new transform at the end of each physics tick, and draw at shown() in
## _process(): it blends from the last tick to this one, so what's drawn runs up
## to one tick (17 ms) behind.
##
## Only what's drawn may use shown(). Rays, reach and network state use the real
## transform.
##
## A teleport doesn't slide and needs no call: a tick that moved further than
## SNAP_DISTANCE, or a transform changed between ticks, is shown at once.

## Per tick, so 30 m/s. Nothing aboard moves that fast.
const SNAP_DISTANCE := 0.5

var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _started := false


func tick(at: Transform3D) -> void:
	var snap := not _started or _to.origin.distance_to(at.origin) > SNAP_DISTANCE
	_from = at if snap else _to
	_to = at
	_started = true


## Where to draw it this frame. `now` is its real transform.
func shown(now: Transform3D) -> Transform3D:
	if not _started or not now.is_equal_approx(_to):
		_from = now
		_to = now
		_started = true
	if _from.is_equal_approx(_to):
		return now
	return _from.interpolate_with(_to, Engine.get_physics_interpolation_fraction())
