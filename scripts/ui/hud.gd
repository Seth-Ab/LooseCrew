extends CanvasLayer
## In-game HUD for the local player: crosshair, what E or the grip would do,
## grip/drift/thruster status, a charge bar for pushes and throws, what the
## player is breathing and how long it lasts, the blackout fade, and whether crewmates
## can hear the player (Voice).

const OK_COLOR := Color(0.75, 0.95, 1.0)
const WARN_COLOR := Color(1.0, 0.75, 0.2)
const DANGER_COLOR := Color(1.0, 0.3, 0.25)
## The air text's distance from the bottom and right of the screen.
const EDGE := 16.0
const EDGE_RIGHT := 20.0

# This computer's address, for the Captain to pass on.
var _address := ""

@onready var _captain: Label = %Captain
@onready var _hint: Label = %Hint
@onready var _status: Label = %Status
@onready var _charge: ProgressBar = %Charge
@onready var _air: Label = %Air
@onready var _voice: Label = %Voice
@onready var _fade: ColorRect = %Fade
@onready var _fade_text: Label = %FadeText


func _ready() -> void:
	Network.session_started.connect(func() -> void: _address = Network.own_address())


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
	_fade.color.a = state.blackout
	_fade.visible = state.blackout > 0.0
	_fade_text.visible = state.blackout > 0.5
	_captain.text = captain_text(player.peer_id(), get_tree().get_node_count_in_group("players"), _address)
	show_voice(Voice.status(), Voice.problem() != "")
	_show_air(player)
	_place_air()


## Who the Captain is. Alone aboard, they're also told where the crew can join.
static func captain_text(me: int, aboard: int, address: String) -> String:
	if me != Player.CAPTAIN:
		return "Captain: %s" % Player.crew_name(Player.CAPTAIN)
	if aboard > 1 or address == "":
		return "You're the Captain"
	return "You're the Captain\nCrewmates on your network join at %s" % address


func _show_air(player: Player) -> void:
	var air := LifeSupport.find(get_tree())
	_air.visible = air != null
	if air:
		_fade_text.text = "You ran out of air and blacked out.\nWaking up %s..." % air.wake_place
	if air == null:
		return
	var status := air.breathing_of(player.peer_id())
	var cabin := air.cabin_air_now()
	var worn := player.worn_item() as AirTank
	var text := ""
	var color := OK_COLOR
	match status[0]:
		LifeSupport.Source.TANK:
			text = "AIR: TANK %d%%  %s" % [roundi(worn.air * 100.0) if worn else 0, _clock(status[1])]
			color = WARN_COLOR
		LifeSupport.Source.HOLDING:
			text = "NO AIR: HOLDING BREATH %ds\n%s" % [ceili(status[1]),
				"Your tank is empty: swap it for a full one" if worn else "Put on an air tank"]
			color = DANGER_COLOR
		LifeSupport.Source.BLACKOUT:
			text = ""
		_:
			text = "AIR: CABIN %d%%" % floori(cabin * 100.0)
			if cabin < 0.5:
				color = WARN_COLOR
			if worn:
				text += "\nTank on back: %d%%" % roundi(worn.air * 100.0)
	_air.text = text
	_air.modulate = color


func show_voice(text: String, is_problem: bool) -> void:
	_voice.text = text
	_voice.modulate = WARN_COLOR if is_problem else OK_COLOR


## With a big UI scale there isn't always room for the air beside the status, so
## it moves up above it.
func _place_air() -> void:
	var status := _status.get_minimum_size() if _status.text != "" else Vector2.ZERO
	var air := _air.get_minimum_size()
	var room := (get_viewport().get_visible_rect().size.x - status.x) / 2.0
	var bottom := -EDGE
	if air.x + EDGE_RIGHT + EDGE > room:
		bottom -= status.y
	_air.offset_bottom = bottom
	_air.offset_top = bottom - air.y


static func _clock(seconds: float) -> String:
	var s := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(s / 60.0), s % 60]
