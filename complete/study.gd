extends Node2D
const Plan = preload("res://complete/plan.json")
const Wind = preload("res://complete/wind.gdshader")
@onready var art = $Base
@onready var shop = art.shop
@onready var station = art.scene.stage
@onready var base = station.world.base
@onready var soda = station.world.rack
@onready var room = shop.get_node("Room")
var layers := {}
var shelf_items := {}
var rotor: Sprite2D
var sun: ShaderMaterial
var clock := 0.0
var layout := 0
var people := true
var playing := false
var wind := true
var filled := true
var lamp := true

func _ready() -> void:
	art.set_process_unhandled_key_input(false)
	var light = room.get_node("Lighting/门口阳光")
	var mask = light.material.get_shader_parameter("leaf_mask")
	sun = ShaderMaterial.new()
	sun.shader = Wind
	sun.set_shader_parameter("leaf_mask",mask)
	light.material = sun
	for row in Plan.data.parts:
		var tag: String = row.group
		if not layers.has(tag):
			var node := Node2D.new()
			node.name = tag
			var target = shop
			if tag.begins_with("rack"): target = shop.get_node("Rack/Shelf/Goods"+tag.right(1))
			elif tag.begins_with("counter"): target = shop.get_node("Case/Counter/Goods"+tag.right(1))
			elif tag=="labels": target=shop.get_node("Rack/Shelf")
			elif tag=="wall": target=room
			elif tag in ["surface","basket","till"]: target=shop.get_node("Case")
			elif tag in ["fair","flags","prize","ceiling"]: target=self
			target.add_child(node)
			layers[tag]=node
		var part := Sprite2D.new()
		part.texture=load("res://complete/assets/"+row.key+".png")
		part.centered=row.pivot
		part.name=row.key
		layers[tag].add_child(part,true)
		part.global_position=Vector2(row.xy[0],row.xy[1])
		if row.key=="Rotor": rotor=part
		if row.kind!="":
			if not shelf_items.has(row.kind):shelf_items[row.kind]=[]
			shelf_items[row.kind].append(part)
	apply(0)
	if OS.get_cmdline_user_args().has("--verify-store"):verify()

func apply(day:int) -> void:
	layout=day
	var full := day==0
	station.people=people
	station.pose=0
	station.seats.set_mode(2 if full else 1)
	art.grill.style="B"
	art.grill.visible=full or day>=2
	art.box.style="A"
	art.box.visible=full or day>=3
	art.position_check=false
	art.scene.day_two=day==2
	art.refresh()
	if day==1:
		station.desk.visible=false
		station.refresh()
	layers.basket.visible=day==1
	layers.till.visible=day in [1,2]
	layers.prize.visible=full
	layers.flags.visible=full
	for tag in layers:
		if tag.begins_with("rack") or tag.begins_with("counter") or tag in ["labels","surface"]:layers[tag].visible=filled
	if playing:shop.get_node("Customers").hide()

func _process(dt:float) -> void:
	if not wind:return
	clock+=dt
	rotor.rotation=clock*5.7
	if sun.shader==Wind:sun.set_shader_parameter("clock",clock)

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if playing or not e or not e.pressed or e.echo:return
	match e.keycode:
		KEY_0,KEY_1,KEY_2,KEY_3:layout=e.keycode-KEY_0
		KEY_P:people=not people
		KEY_F:filled=not filled
		KEY_L:wind=not wind
		KEY_ESCAPE:get_tree().quit()
	apply(layout)

func verify() -> void:
	assert(shelf_items.size()==23)
	wind=false
	for j in 5:
		people=j<4
		apply(j%4)
		await RenderingServer.frame_post_draw
		var pic:=get_viewport().get_texture().get_image()
		assert(pic.save_png(ProjectSettings.globalize_path("res://../08_整店/验收/shop_%d.png"%j).simplify_path())==OK)
	print("PASS: full display, 23 merchandise bays, 5 renders")
	get_tree().quit()