class_name ChartButton
extends PushButton
## Add or Undo beside the star chart. The hint says what a press does, or why it does
## nothing. StarChart decides that on the host, from the presses this counts.

@export_enum("add", "undo") var does := "add"


func _action_hint() -> String:
	var chart := StarChart.find(get_tree())
	var problem := chart.add_problem() if does == "add" else chart.undo_problem()
	if problem != "":
		return "%s: %s" % [title, problem]
	if does == "add":
		return "E: add the leg to %s" % ShipState.MAP.place_name(chart.target().place)
	return "E: take off the leg to %s" % ShipState.MAP.place_name(chart.next_from())
