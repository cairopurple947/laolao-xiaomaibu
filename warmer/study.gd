extends Node2D
## 07 / V4 art study only. No inventory or cash shared with the playable game.
const Data = preload("res://warmer/design.json")
@onready var scene = $Shop06
@onready var grill = scene.machine
@onready var box = $Warmer
@onready var shop = scene.stage.world.base.shop
@onready var guest = shop.get_node("Customers/Kid2")
var home: Vector2
var position_check := false

func _ready() -> void:
	scene.set_process_unhandled_key_input(false)
	home = guest.global_position
	box.reparent(shop.get_node("Case"), true)
	shop.get_node("Case").move_child(box,grill.get_index())
	reset()
	if OS.get_cmdline_user_args().has("--verify-warm"): verify()

func point(k: String) -> Vector2:
	return Vector2(Data.data[k][0],Data.data[k][1])

func reset() -> void:
	scene.reset()
	box.visible = true
	box.capacity = 3
	box.lamp = true
	box.cover = true
	box.contact = true
	box.reset(0)
	box.stock = [true,false,false,false,true]
	position_check = false
	refresh()

func refresh() -> void:
	scene.refresh()
	var near := position_check and bool(box.visible)
	guest.global_position = point("pickup") if near else home
	shop.get_node("Customers").queue_redraw()
	if near: scene.stage.world.base.stand(point("serve"),true)
	box.display()

func operate(i: int) -> bool:
	if not box.visible: return false
	if grill.mode[i] == "ready": return box.store_from(grill,i)
	return grill.press(i)

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	match e.keycode:
		KEY_A,KEY_B:
			box.visible = true
			box.style = "A" if e.keycode==KEY_A else "B"
			box.cover = true
		KEY_V:
			box.visible = not box.visible
			grill.locks = true
		KEY_R: reset()
		KEY_ESCAPE: get_tree().quit()
	if box.visible:
		match e.keycode:
			KEY_1,KEY_2,KEY_3: operate(e.keycode-KEY_1)
			KEY_W: box.store_from(grill,grill.mode.find("ready"))
			KEY_T: box.take()
			KEY_U: box.resize_tray(5 if box.capacity==3 else 3)
			KEY_N: grill.step()
			KEY_SPACE: grill.locks = not grill.locks
			KEY_E: box.reset(0)
			KEY_M: box.reset(box.capacity)
			KEY_G: box.cover = not box.cover
			KEY_H: box.lamp = not box.lamp
			KEY_L: box.contact = not box.contact
			KEY_P: scene.stage.people = not scene.stage.people
			KEY_S:
				position_check = not position_check
				scene.stage.people = true
	refresh()

func capture(i: int) -> void:
	refresh()
	await RenderingServer.frame_post_draw
	var dest := ProjectSettings.globalize_path("res://../07_烤肠保温箱/验收").simplify_path()
	var img := get_viewport().get_texture().get_image()
	assert(img.save_png(dest.path_join("view_%02d.png"%i))==OK)

func verify() -> void:
	assert(box.global_position == point("anchor") and box.get_parent() == grill.get_parent())
	assert(box.get_index() < grill.get_index() and grill.style == "B")
	for i in range(1,15):
		reset()
		box.style = "B" if i%2==0 else "A"
		if i in [3,4]: box.reset(0)
		if i in [5,6]: box.reset(3)
		if i in [7,8]:
			assert(box.resize_tray(5))
			box.reset(5)
		position_check = i in [9,10]
		box.cover = i not in [11,12]
		box.lamp = i not in [13,14]
		await capture(i)
	reset()
	box.visible=false
	assert(not box.take() and not operate(2))
	await capture(15)
	box.style="A"
	box.visible=true
	assert(not box.store_from(grill,0) and not box.store_from(grill,1))
	assert(operate(2) and grill.mode[2]=="empty" and grill.sold==0)
	assert(box.stock.count(true)==3 and box.transferred==1)
	await capture(16)
	assert(operate(1))
	grill.step()
	assert(grill.mode[1]=="ready" and not operate(1) and grill.mode[1]=="ready")
	assert(box.resize_tray(5) and operate(1) and box.stock.count(true)==4)
	assert(not box.resize_tray(3) and box.capacity==5)
	await capture(17)
	assert(box.take(1) and not box.take(1) and box.resize_tray(3))
	for i in 3: assert(box.take())
	assert(not box.take() and box.collected==4 and box.transferred==2)
	reset()
	box.contact=false
	await capture(18)
	box.contact=true
	await capture(19)
	print("PASS: 19 views, locked grill B, 3/5 channels, cooked only, overflow protection, upgrade, take, no sales on transfer")
	get_tree().quit()