class_name CosmeticModel
extends Node3D
## The base of every room item's model. An item's script extends this, builds its
## looks with ShipKit in _ready(), and overrides show_state() if it reacts to
## anything. CosmeticDef says what the item is.
##
## The origin is where it touches its surface, with +Z toward whoever looks at it:
## the middle of the back for a wall item, the middle of the top for one that hangs
## from the ceiling, and the middle of the base for one that stands or lies.
##
## Only furniture collides. Like the engines' models, this draws a state and never
## decides one, so it must not offer an interaction or send anything.


## Shows a state, which is a Dictionary:
##     {"gravity": the ship has gravity, "on": it's switched on, "alarm": a ship
##      system is down}
## Call it once the model is in the tree, and again on every change.
func show_state(_state: Dictionary) -> void:
	pass
