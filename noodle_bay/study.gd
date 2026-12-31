extends Node2D
const Plan=preload("res://noodle_bay/display.json")
@onready var shop=$Shop
@onready var bay=$NewBay
@onready var ticket=$NewBay/Ticket
var old_ticket:Sprite2D
var before:=false
var prices:=true
var old:Array=[]

func _ready() -> void:
	shop.set_process_unhandled_key_input(false)
	shop.wind=false
	shop.apply(1)
	old=shop.shelf_items[Plan.data.id].duplicate()
	for s in shop.layers.labels.get_children():
		if s.global_position==Vector2(276,122): old_ticket=s
	assert(old.size()==5 and old_ticket!=null)
	bay.reparent(shop.layers.rack2,true)
	ticket.reparent(shop.layers.labels,true)
	assert(bay.global_position==Vector2(283,117))
	update_bay()
	if OS.get_cmdline_user_args().has("--check-bay"):verify()

func update_bay() -> void:
	for s in old:s.visible=before
	old_ticket.visible=before
	bay.visible=not before
	ticket.visible=not before and prices
	bay.set_taken(bay.taken)

func _unhandled_input(e:InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if Rect2(246,80,82,64).has_point(e.position) and not before:bay.take_one()
	if not (e is InputEventKey and e.pressed and not e.echo):return
	match e.keycode:
		KEY_1:before=true
		KEY_2:before=false
		KEY_V:before=not before
		KEY_SPACE:
			if not before:bay.take_one()
		KEY_R:bay.set_taken(0)
		KEY_P:prices=not prices
		KEY_ESCAPE:get_tree().quit()
	update_bay()

func capture(id:String) -> void:
	update_bay()
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../验收").simplify_path()
	var im:=get_viewport().get_texture().get_image()
	assert(im.get_size()==Vector2i(640,360))
	assert(im.save_png(path.path_join(id+".png"))==OK)

func verify() -> void:
	before=true
	await capture("V4")
	before=false
	for i in 9:
		if i>0:assert(bay.take_one())
		assert(bay.taken==i)
		for n in range(1,9):
			assert(bay.get_node("Packet%d"%n).visible==(n>i))
			assert(bay.get_node("Shadow%d"%n).visible==(n>i))
		await capture("V5_"+str(i))
	assert(not bay.take_one())
	bay.set_taken(0)
	await capture("refilled")
	prices=false
	await capture("no_ticket")
	before=true
	await capture("restored")
	print("PASS: one shelf, 5 original goods, 8 new goods, stock limits, 13 states, labels independent")
	get_tree().quit()