extends CanvasLayer
## In-game HUD for the local player: crosshair, what E or the grip would do,
## grip/drift/thruster status and a charge bar for pushes and throws.

@onready var _hint: Label = %Hint
@onready var _status: Label = %Status
@onready var _charge: ProgressBar = %Charge


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("local_player") as Player
	visible = player != null and Network.is_in_session()
	if not visible:
		return
	var state := player.hud_state()
	_hint.text = state.hint
	_status.text = state.status
	_charge.visible = state.charge >= 0.0
	_charge.value = maxf(state.charge, 0.0)
