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
## How close to the edge everything goes at the contract terminal, whose screen fills most
## of the view.
const SCREEN_EDGE := 5.0
## All there's room for beside the screen when crewmates can't hear the player.
const SCREEN_PROBLEM := "Microphone problem"

# This computer's address, for the Captain to pass on.
var _address := ""
var _at_screen := false
var _voice_problem := false

@onready var _crosshair: Label = $Crosshair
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
	make_room(state.at_screen)
	_place_air()


## Leaves the contract terminal's screen clear while the view is there: what the keys do goes
## to the very bottom with the charge under it, the air to the top right, the voice to the top
## left with a problem in two words, and the rest is hidden.
func make_room(at_screen: bool) -> void:
	_crosshair.visible = not at_screen
	_hint.visible = not at_screen
	_captain.visible = not at_screen
	if at_screen:
		_air.text = _air.text.replace("\n", " · ")
		if _voice_problem:
			_voice.text = SCREEN_PROBLEM
	if at_screen == _at_screen:
		return
	_at_screen = at_screen
	_status.offset_bottom = -SCREEN_EDGE if at_screen else -EDGE
	_charge.anchor_top = 1.0 if at_screen else 0.5
	_charge.anchor_bottom = _charge.anchor_top
	_charge.offset_top = 1.0 - SCREEN_EDGE if at_screen else 52.0
	_charge.offset_bottom = -1.0 if at_screen else 60.0
	_place_voice()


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
	_voice_problem = is_problem
	_voice.text = text
	_voice.modulate = WARN_COLOR if is_problem else OK_COLOR


## Under the Captain's line, in lines as wide as that corner. Beside the terminal's screen it's
## one line in the other corner, because the air is in this one.
func _place_voice() -> void:
	_voice.autowrap_mode = TextServer.AUTOWRAP_OFF if _at_screen else TextServer.AUTOWRAP_WORD_SMART
	_voice.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _at_screen else HORIZONTAL_ALIGNMENT_RIGHT
	_voice.grow_horizontal = Control.GROW_DIRECTION_END if _at_screen else Control.GROW_DIRECTION_BEGIN
	_voice.anchor_left = 0.0 if _at_screen else 1.0
	_voice.anchor_right = _voice.anchor_left
	_voice.offset_left = EDGE_RIGHT if _at_screen else -420.0
	_voice.offset_right = EDGE_RIGHT if _at_screen else -EDGE_RIGHT
	_voice.offset_top = SCREEN_EDGE if _at_screen else 56.0
	_voice.offset_bottom = SCREEN_EDGE if _at_screen else 96.0


## With a big UI scale there isn't always room for the air beside the status, so
## it moves up above it.
func _place_air() -> void:
	var status := _status.get_minimum_size() if _status.text != "" else Vector2.ZERO
	var air := _air.get_minimum_size()
	if _at_screen:
		_air.offset_top = SCREEN_EDGE - get_viewport().get_visible_rect().size.y
		_air.offset_bottom = _air.offset_top + air.y
		return
	var room := (get_viewport().get_visible_rect().size.x - status.x) / 2.0
	var bottom := -EDGE
	if air.x + EDGE_RIGHT + EDGE > room:
		bottom -= status.y
	_air.offset_bottom = bottom
	_air.offset_top = bottom - air.y


static func _clock(seconds: float) -> String:
	var s := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(s / 60.0), s % 60]
