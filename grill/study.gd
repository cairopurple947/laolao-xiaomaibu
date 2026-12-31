extends Node2D
## Only the new appliance is attached to the original glass case. No gameplay state.
@onready var stage = $Shop05
@onready var machine = $Grill
var visiting := false
var day_two := false

func _ready() -> void:
	stage.set_process_unhandled_key_input(false)
	machine.reparent(stage.world.base.shop.get_node("Case"),true)
	refresh()
	if OS.get_cmdline_user_args().has("--verify-grill"): verify()

func refresh() -> void:
	stage.desk.visible = not (day_two and machine.visible)
	stage.refresh()
	if visiting and machine.visible:
		var at: Array = machine.Spec.data.service
		stage.world.base.stand(Vector2(at[0],at[1]),true)
	machine.display()

func reset() -> void:
	stage.reset()
	day_two = false
	visiting = false
	machine.visible = true
	machine.style = "B"
	machine.glass = true
	machine.marks = true
	machine.shadows = true
	machine.preset(true)
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	match e.keycode:
		KEY_V: machine.visible = not machine.visible
		KEY_A, KEY_B:
			machine.visible = true
			machine.style = "A" if e.keycode == KEY_A else "B"
			machine.glass = true
			machine.marks = true
		KEY_P: stage.people = not stage.people
		KEY_C:
			stage.seats.set_mode(2 if stage.seats.diners==0 else 1)
			stage.people = true
		KEY_R: reset()
		KEY_ESCAPE: get_tree().quit()
	if machine.visible:
		match e.keycode:
			KEY_1, KEY_2, KEY_3: machine.press(e.keycode-KEY_1)
			KEY_N: machine.step()
			KEY_SPACE: machine.locks = not machine.locks
			KEY_E: machine.preset(false)
			KEY_D: day_two = not day_two
			KEY_F: machine.food = not machine.food
			KEY_S:
				stage.people = true
				visiting = not visiting
			KEY_G: machine.glass = not machine.glass
			KEY_T: machine.marks = not machine.marks
			KEY_L: machine.shadows = not machine.shadows
	refresh()

func capture(i: int) -> void:
	refresh()
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../06_柜台烤肠机/验收").simplify_path()
	var im := get_viewport().get_texture().get_image()
	assert(im.get_size()==Vector2i(640,360))
	assert(im.save_png(path.path_join("view_%02d.png"%i))==OK)

func verify() -> void:
	assert(machine.global_position == Vector2(216,239))
	assert(machine.get_parent() == stage.world.base.shop.get_node("Case"))
	for n in range(1,13):
		reset()
		machine.style = "A" if n in [1,4,6,10] else "B"
		machine.visible = n!=3
		machine.food = n not in [4,5]
		visiting = n in [6,7]
		machine.marks = n!=8
		machine.glass = n!=9
		stage.people = n not in [10,11]
		if n==12: stage.seats.set_mode(2)
		await capture(n)
	reset()
	assert(not machine.press(0) and machine.press(1) and machine.press(2))
	assert(machine.mode == ["raw","heating","empty"] and machine.sold==1)
	machine.step()
	assert(machine.mode == ["flip","ready","empty"])
	await capture(13)
	machine.step()
	assert(machine.mode == ["flip","burnt","empty"])
	await capture(14)
	assert(machine.press(1) and machine.sold==1)
	machine.preset(false)
	machine.locks = true
	await capture(15)
	for i in 3: assert(machine.press(i) and not machine.press(i))
	machine.advance(5.0)
	for i in 3: assert(machine.press(i))
	machine.advance(5.0)
	assert(machine.mode==["ready","ready","ready"])
	await capture(16)
	assert(machine.press(1) and machine.mode==["ready","empty","ready"])
	machine.advance(9.0)
	assert(machine.mode==["burnt","empty","burnt"])
	machine.preset(false)
	machine.locks = true
	assert(machine.press(1))
	machine.advance(5.)
	assert(machine.press(1))
	machine.advance(15.)
	assert(machine.mode[1]=="burnt")
	reset()
	await capture(17)
	day_two = true
	await capture(18)
	assert(not stage.desk.visible and not stage.seats.visible)
	print("PASS: 18 states, day 2, three independent grooves, service, 05, seating, lock, turn, timeout, no sale for charred food")
	get_tree().quit()