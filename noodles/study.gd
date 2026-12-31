extends Node2D
const Data = preload("res://noodles/design.json")
@onready var world = $World
@onready var desk = $Table
@onready var seats = $Dining
var original: Vector2
var shifted := true
var pose := 0
var people := true

func vec(key: String) -> Vector2:
	return Vector2(Data.data[key][0],Data.data[key][1])

func _ready() -> void:
	world.set_process_unhandled_key_input(false)
	original = world.rack.position
	var shop = world.base.shop
	# The older four-standing-guest sample draws shadows even for hidden sprites.
	var queue = shop.get_node("Customers")
	queue.draw.disconnect(shop.customer_shadows)
	queue.draw.connect(draw_standing_shadows)
	desk.reparent(shop,true)
	shop.move_child(desk,shop.get_node("Customers").get_index())
	refresh()
	if OS.get_cmdline_user_args().has("--check-noodles"): verify()

func draw_standing_shadows() -> void:
	var queue = world.base.shop.get_node("Customers")
	for kid in queue.get_children():
		if not kid.visible: continue
		queue.draw_set_transform(kid.position,0.,Vector2(1.,.31))
		queue.draw_circle(Vector2.ZERO,11.,Color(.12,.05,.03,.35))
	queue.draw_set_transform(Vector2.ZERO)

func refresh() -> void:
	var shift := vec("soda_shift") if shifted and desk.visible else Vector2.ZERO
	world.rack.position = original + shift
	world.base.people(people)
	world.serving = pose == 2 and desk.visible
	world.refresh()
	if pose == 1 and desk.visible: world.base.stand(vec("serve"),true)
	if world.serving:
		world.base.stand(world.body.global_position + shift)
		world.kid.global_position += shift
		world.base.shop.get_node("Customers").queue_redraw()
	seats.display(world.base.shop.get_node("Customers"),desk.visible,people,world.serving)
	world.base.shop.get_node("Customers").queue_redraw()
	desk.refresh()

func reset() -> void:
	shifted = true
	pose = 0
	people = true
	desk.visible = true
	seats.set_mode(1)
	desk.reset()
	refresh()

func use(i: int) -> bool:
	var serving: bool = desk.bowls[i] in ["ready", "soggy"]
	if not desk.use_bowl(i): return false
	if serving: seats.serve()
	pose = 1
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	match e.keycode:
		KEY_V: desk.visible = not desk.visible
		KEY_R: reset()
		KEY_P: people = not people
		KEY_ESCAPE: get_tree().quit()
	if not desk.visible:
		refresh()
		return
	match e.keycode:
		KEY_1, KEY_2:
			use(e.keycode-KEY_1)
		KEY_C:
			seats.set_mode(1 if not seats.enabled else (2 if seats.diners < 2 else 0))
			people = true
			pose = 0
		KEY_B: desk.boil()
		KEY_N: desk.next_event()
		KEY_SPACE: desk.stopped = not desk.stopped
		KEY_M: shifted = not shifted
		KEY_S:
			pose = (pose+1)%3
			people = true
		KEY_F: desk.supplies = not desk.supplies
		KEY_L: desk.ground = not desk.ground
		KEY_T: desk.show_steam = not desk.show_steam
	refresh()

func capture(n: int) -> void:
	refresh()
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../05_泡面备货桌/验收").simplify_path()
	var im := get_viewport().get_texture().get_image()
	assert(im.get_size() == Vector2i(640,360))
	assert(im.save_png(path.path_join("view_%02d.png"%n)) == OK)

func verify() -> void:
	var shop = world.base.shop
	assert(desk.position == vec("anchor") and desk.get_child_count() == 32)
	assert(shop.get_node("Case").get_index()<desk.get_index() and desk.get_index()<shop.get_node("Customers").get_index())
	assert(not desk.boil())
	await capture(1)
	shifted = false
	await capture(2)
	desk.visible = false
	await capture(3)
	reset()
	pose = 2
	await capture(4)
	pose = 1
	desk.stopped = true
	assert(desk.use_bowl(0) and not desk.use_bowl(0))
	await capture(5)
	desk.tick(3.0)
	assert(desk.use_bowl(1) and desk.water == 1)
	desk.next_event()
	assert(desk.bowls == ["ready","steep"] and desk.seconds == [8.0,3.0])
	await capture(6)
	desk.next_event()
	assert(desk.bowls == ["ready","ready"])
	await capture(7)
	assert(desk.use_bowl(1) and desk.bowls == ["ready","empty"])
	await capture(8)
	assert(desk.use_bowl(1) and desk.water == 0)
	desk.next_event()
	assert(desk.bowls == ["soggy","steep"])
	await capture(9)
	assert(desk.use_bowl(0) and not desk.use_bowl(0))
	assert(desk.boil() and not desk.boil())
	desk.tick(5.0)
	assert(not desk.use_bowl(0))
	desk.tick(1.0)
	assert(desk.water == 3 and desk.bowls[1]=="ready")
	assert(desk.use_bowl(1))
	await capture(10)
	reset()
	people = false
	desk.supplies = false
	await capture(11)
	desk.ground = false
	await capture(12)
	reset()
	people = false
	await capture(13)
	reset()
	await capture(14)
	seats.set_mode(2)
	await capture(15)
	assert(not world.kid.visible and not world.base.shop.get_node("Customers/Kid1").visible)
	assert($Dining/Stool1/Child.is_visible_in_tree() and $Dining/Stool2/Child.is_visible_in_tree())
	seats.set_mode(0)
	await capture(16)
	assert(world.kid.visible and not seats.visible)
	reset()
	desk.stopped = true
	assert(use(0) and use(1))
	desk.tick(7.0)
	assert(use(1) and seats.diners==1)
	await capture(17)
	assert(not world.kid.visible and world.base.shop.get_node("Customers/Kid1").visible)
	assert(use(0) and seats.diners==2)
	await capture(18)
	pose = 2
	await capture(19)
	assert(world.kid.visible and not $Dining/Stool1/Child.is_visible_in_tree())
	print("PASS: 19 views / 2 diners / no duplicates / both placements / original 04 / two timers / serve second first / 3 portions / boil / reset")
	get_tree().quit()