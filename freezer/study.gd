extends Node2D
const Grid = preload("res://room/room.gd")
const SERVICE = Vector2(1.61,1.49)
var serving := false
var guests := true
@onready var freezer_box = $IceBox

func _ready() -> void:
	$Shop.set_process_unhandled_key_input(false)
	# Depth order: wall hooks -> freezer -> clerk -> counter -> children.
	# Keep the counter in front of shoes even while the clerk is beside the freezer.
	freezer_box.reparent($Shop,true)
	$Shop.move_child(freezer_box,$Shop/Clerk.get_index())
	assert(freezer_box.get_index()<$Shop/Clerk.get_index() and $Shop/Clerk.get_index()<$Shop/Case.get_index())
	$Shop.sample(1)
	show_clerk(false)
	if OS.get_cmdline_user_args().has("--verify-ice"): check()

func show_clerk(by_box: bool) -> void:
	serving=by_box
	$Shop.place_clerk(.15)
	if serving: $Shop/Clerk/Body.position=Grid.floor_point(SERVICE).round()
	$Shop/Clerk.z_index = 0
	$Shop/Clerk/Body.flip_h = serving
	$Shop/Clerk.visible=guests or by_box
	$Shop/Customers.visible=guests
	$Shop/Clerk.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo: return
	var box=freezer_box
	match key.keycode:
		KEY_1, KEY_A: box.skin="A"
		KEY_2, KEY_B: box.skin="B"
		KEY_3, KEY_C: box.skin="C"
		KEY_LEFT: box.slide(4)
		KEY_RIGHT: box.slide(-4)
		KEY_DOWN,KEY_0: box.slide(0)
		KEY_SPACE: box.take_one()
		KEY_R: box.refill()
		KEY_G: box.show_glass=not box.show_glass
		KEY_H: box.show_reflection=not box.show_reflection
		KEY_T: box.show_label=not box.show_label
		KEY_V: box.visible=not box.visible
		KEY_S: show_clerk(not serving)
		KEY_P:
			guests=not guests
			show_clerk(false)
		KEY_ESCAPE: get_tree().quit()
	box.display()

func check() -> void:
	var dest:=ProjectSettings.globalize_path("res://../03_门边冰柜/验收").simplify_path()
	assert(DirAccess.dir_exists_absolute(dest))
	var box=freezer_box
	assert(not box.take_one())
	for n in range(1,14):
		box.skin=["A","B","C","B","B","B","B","B","B","B","B","B","B"][n-1]
		box.visible=n<11
		box.refill()
		box.show_glass=n!=7
		box.show_label=n!=10
		guests=n in [1,2,3,8,11,12,13]
		show_clerk(n in [8,13])
		if n==12: $Shop/Clerk.visible=false
		box.slide(4 if n in [5,8,9] else (-4 if n==6 else 0),true)
		if n==9:
			for j in 6: assert(box.take_one())
			assert(box.count==[0,6] and not box.take_one())
		await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		assert(img.get_size()==Vector2i(640,360))
		var status:=img.save_png(dest.path_join("Godot_%02d.png"%n))
		assert(status==OK)
		print(n," ",box.skin," lid=",box.stroke," inventory=",box.count," staff=",$Shop/Clerk/Body.position)
	box.refill()
	box.slide(-4)
	for t in 26: box._process(.04)
	assert(box.take_one() and box.count==[6,5])
	box.slide(0,true)
	assert(not box.take_one())
	print("PASS: 13 captures, both panes, stock limits, closed-lid lock, staff position")
	get_tree().quit()
