extends Node2D
## 04. 复用完整的 03B；不把试装输入装进游戏。
const Plan = preload("res://soda/design.json")
const SEALED = preload("res://soda/assets/soda.png")
const OPENED = preload("res://soda/assets/open.png")
@onready var base = $Base
@onready var rack = $Station
@onready var kid = $Base/Shop/Customers/Kid4
@onready var body = $Base/Shop/Clerk/Body
var serving := false
var kid_home: Vector2
var held := Sprite2D.new()
var passed := Sprite2D.new()

func point(label: String) -> Vector2:
	var a: Array = Plan.data[label]
	return Vector2(a[0],a[1])

func _ready() -> void:
	base.set_process_unhandled_key_input(false)
	kid_home = kid.global_position
	rack.reparent(base.shop, true)
	base.shop.move_child(rack, $Base/Shop/Case.get_index())
	for sprite in [held,passed]: sprite.centered = false
	held.texture = SEALED
	passed.texture = OPENED
	body.add_child(held)
	kid.add_child(passed)
	held.position = point("clerk_grip") - Vector2(3,6)
	passed.position = point("child_grip") - Vector2(3,6)
	refresh()
	if OS.get_cmdline_user_args().has("--check-soda"): verify()

func refresh() -> void:
	var near: bool = serving and rack.visible
	base.stand(point("clerk") if near else base.home)
	kid.global_position = point("child") if near else kid_home
	$Base/Shop/Customers.queue_redraw()
	held.visible = near and rack.show_bottles and rack.hand == rack.Hand.SEALED
	passed.visible = near and rack.show_bottles and rack.hand == rack.Hand.OPEN
	rack.display()

func act(action: String) -> bool:
	if not rack.visible or not rack.act(action): return false
	serving = action != "refill"
	base.people(true)
	rack.show_bottles = true
	refresh()
	return true

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	match e.keycode:
		KEY_1: rack.visible = false
		KEY_2: rack.visible = true
		KEY_Q: act("qishui")
		KEY_O: act("qizi")
		KEY_D: act("drink")
		KEY_H: act("huishou")
		KEY_R: act("refill")
		KEY_S:
			if rack.hand == rack.Hand.NONE and rack.visible:
				serving = not serving
				base.people(true)
		KEY_P: base.people(not $Base/Shop/Clerk.visible)
		KEY_F: rack.show_fronts = not rack.show_fronts
		KEY_B: rack.show_bottles = not rack.show_bottles
		KEY_L: rack.get_node("Floor").visible = not rack.get_node("Floor").visible
		KEY_LEFT: base.box.slide(4)
		KEY_RIGHT: base.box.slide(-4)
		KEY_DOWN: base.box.slide(0)
		KEY_ESCAPE: get_tree().quit()
	refresh()

func capture(i: int) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../04_玻璃瓶汽水/验收").simplify_path()
	var im := get_viewport().get_texture().get_image()
	assert(im.get_size() == Vector2i(640,360))
	assert(im.save_png(path.path_join("soda_%02d.png"%i)) == OK)

func verify() -> void:
	assert(rack.position == point("anchor"))
	assert(rack.get_index() > $Base/Shop/Clerk.get_index() and rack.get_index() < $Base/Shop/Case.get_index())
	assert(not act("qizi") and not act("huishou") and not act("drink"))
	await capture(1)
	base.people(false)
	await capture(2)
	rack.visible = false
	base.people(true)
	refresh()
	await capture(3)
	rack.visible = true
	assert(act("qishui") and not act("qishui") and held.is_visible_in_tree())
	await capture(4)
	assert(act("qizi") and not act("qizi") and passed.is_visible_in_tree())
	await capture(5)
	assert(act("drink") and not act("drink"))
	await capture(6)
	for i in 7:
		assert(act("qishui") and not act("huishou") and act("qizi") and act("drink"))
		if i == 1: await capture(7)
	assert(rack.full == 0 and rack.empties == 8 and not act("qishui"))
	await capture(8)
	assert(act("huishou") and rack.returned == 8 and not act("huishou"))
	await capture(9)
	assert(act("refill"))
	rack.show_fronts = false
	refresh()
	await capture(10)
	rack.show_fronts = true
	rack.show_bottles = false
	refresh()
	await capture(11)
	rack.show_bottles = true
	rack.get_node("Floor").visible = false
	refresh()
	await capture(12)
	rack.get_node("Floor").visible = true
	assert(act("qishui"))
	rack.visible = false
	refresh()
	assert(not held.is_visible_in_tree() and not act("qizi"))
	await capture(13)
	rack.visible = true
	assert(act("refill"))
	await capture(14)
	print("PASS: 14 views; stock, hand-off, 8 returns, invalid actions, base-only, reset and layers")
	get_tree().quit()