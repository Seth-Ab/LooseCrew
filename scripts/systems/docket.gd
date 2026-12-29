class_name Docket
extends Item
## The paper a contract is taken with. The contract terminal prints it into its slot,
## and the crew is on the contract while it's on the clip on the pilot's desk
## (DocketClip). Once the ship has docked at the job's place, taking it off is no longer
## giving the job up: it's what the crew hands in at the terminal's slot (DocketSlot) to
## get paid (CrewFunds), and the terminal then keeps it. There's one at a time: printing another removes it (scripts/main.gd).
##
## `contract_id` never changes, so it travels only in the spawn state. The host takes
## the contract and gives it up as part of moving the docket, so the two always agree.
##
## It's held near the foot, so the paper stands up in the hand and faces its holder.

const SIZE := Vector2(0.24, 0.3)
## How far the paper reaches above the item's origin.
const ABOVE := 0.2
const THICK := 0.006
const EDGE := 0.014
## How long a docket that was paid for stays in the slot, for everyone to see.
const PAID_S := 1.0

var contract_id := ""

var _logged_epoch := -1


func _ready() -> void:
	_print_paper()
	super()


func contract() -> ContractDef:
	var board := ContractBoard.find(get_tree())
	return board.contract(contract_id) if board else null


func detail() -> String:
	var def := contract()
	return def.title if def else contract_id


func pickup_hint() -> String:
	var socket := ItemSocket.find(get_tree(), socket_name())
	return socket.take_hint(self) if socket is DocketClip else "take the docket for \"%s\"" % detail()


## The foot of the paper is in the fist. From the side, the fingers went through it.
func palm_offset() -> Vector3:
	return Vector3(0, ABOVE - SIZE.y - 0.01, 0)


func hold_hint() -> String:
	if _is_due():
		return "E put it in the contract terminal to get paid, or hand it over · G release"
	return "E clip it to the pilot's desk or hand it over · G release"


## Whether it's for the job the ship has docked with, so it can be handed in.
func _is_due() -> bool:
	var ship := ShipState.find(get_tree())
	return ship != null and ship.phase == ShipState.Phase.DOCKED and ship.contract_id == contract_id


# --- Host ----------------------------------------------------------------------------

func _host_change(p_state: State, p_holder: int, p_socket: String, pos: Vector3,
		rot: Quaternion, velocity: Vector3, requester: int) -> void:
	var was_clipped := is_clipped()
	super(p_state, p_holder, p_socket, pos, rot, velocity, requester)
	var board := ContractBoard.find(get_tree())
	if is_clipped() and not was_clipped:
		board.host_take(contract_id)
	elif was_clipped and not is_clipped() and not _is_due():
		board.host_give_up()
	elif ItemSocket.find(get_tree(), net_socket) is DocketSlot and CrewFunds.find(get_tree()).host_pay_out(contract_id):
		get_tree().create_timer(PAID_S).timeout.connect(queue_free)


## Whether the host has it on the pilot's desk.
func is_clipped() -> bool:
	return ItemSocket.find(get_tree(), net_socket) is DocketClip


# --- Every peer ------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	# On the desk or in the slot the paper says it all, and a label would be in the
	# way of the screens.
	_label.visible = _label.visible and state() != State.SECURED
	if net_epoch != _logged_epoch:
		_logged_epoch = net_epoch
		print("[docket] %s for %s %s%s" % [name, contract_id, STATE_NAMES[net_state], _state_suffix()])


func _exit_tree() -> void:
	print("[docket] %s gone" % name)


func _print_paper() -> void:
	var kit := ShipKit.new()
	kit.block("pale", Vector3(SIZE.x, SIZE.y, THICK), ShipKit.at(0, ABOVE - SIZE.y / 2.0, 0), 0.002)
	add_child(kit.build("Paper"))
	var def := contract()
	if def == null:
		return
	var y := ABOVE - 0.024  # Below the band.
	y = _write("Kind", "Docket: %s" % def.kind, y, 0.018, 500)
	y = _write("Title", def.title, y, 0.034, 900)
	y = _write("Place", "To %s" % def.place_name(), y - 0.003, 0.024, 600)
	y = _write("Pay", def.pay_text(), y - 0.002, 0.024, 900)
	y = _write("Rule", "Rule: %s" % def.rule, y - 0.003, 0.02, 500)
	_write("Foot", "Clip this to the pilot's desk to take the job", y - 0.006, 0.019, 800)


## Writes lines at most as wide as the paper, `line` meters high each, down from `y`.
## Returns where the next thing below can go.
func _write(part: String, text: String, y: float, line: float, weight: int) -> float:
	var label := ShipKit.lettering(text, ShipKit.at(EDGE - SIZE.x / 2.0, y, THICK / 2.0 + 0.001), Vector2(100, line), "ink", weight)
	label.name = part
	label.pixel_size = line / label.font.get_height(label.font_size)
	label.width = (SIZE.x - EDGE * 2.0) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.line_spacing = 0.0
	add_child(label)
	return y - label.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, label.width,
		label.font_size).y * label.pixel_size
