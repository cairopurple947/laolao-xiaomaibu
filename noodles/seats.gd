extends Node2D
## The same two guests change pose, never duplicate them in the queue.
const Layout = preload("res://noodles/seats.json")
var enabled := true
var diners := 0

func set_mode(mode: int) -> void:
	enabled = mode != 0
	diners = 2 if mode == 2 else 0

func serve() -> void:
	if enabled: diners = mini(2, diners+1)

func display(queue: Node2D, show_desk: bool, people: bool, at_soda: bool) -> void:
	visible = enabled and show_desk
	for i in 2:
		var sitting := visible and people and diners>i and not (at_soda and i==0)
		queue.get_node("Kid%d"%int(Layout.data.guests[i])).visible = not sitting
		for part in get_child(i).get_children():
			if part.name in [&"Child",&"Meal",&"Sticks",&"Vapor"]: part.visible = sitting