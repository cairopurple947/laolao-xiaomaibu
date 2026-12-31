extends Node2D
## 只做比尺和站位：空店本身是一个子场景，原图不修改。
const Marks = preload("res://fixtures/marks.gd")
const Grid = preload("res://room/room.gd")
var walking := false
var walk_time := 0.0
var route := Curve2D.new()
var show_glass := true
var show_shine := true
var show_people := false
var audit := false

func _ready() -> void:
	$Room.set_process_unhandled_key_input(false)
	for point in Marks.ROUTE: route.add_point(point)
	$Clerk.draw.connect(clerk_shadow)
	$Customers.draw.connect(customer_shadows)
	sample(1)
	if OS.get_cmdline_user_args().has("--verify-fixtures"):
		audit = true
		verify()

func clerk_shadow() -> void:
	var p: Vector2 = $Clerk/Body.position
	$Clerk.draw_set_transform(p,0.,Vector2(1.0,.32))
	$Clerk.draw_circle(Vector2.ZERO,11.0,Color(.12,.05,.03,.34))
	$Clerk.draw_set_transform(Vector2.ZERO)

func customer_shadows() -> void:
	for kid in $Customers.get_children():
		$Customers.draw_set_transform(kid.position,0.,Vector2(1.,.31))
		$Customers.draw_circle(Vector2.ZERO,11.,Color(.12,.05,.03,.35))
	$Customers.draw_set_transform(Vector2.ZERO)

func place_clerk(fraction:float) -> void:
	var p := route.sample_baked(clampf(fraction,0.,1.)*route.get_baked_length()).round()
	$Clerk/Body.position = p
	$Clerk.z_index = 1 if Grid.to_cell(p).y > Marks.CASE_FRONT else 0
	$Clerk.queue_redraw()

func show_parts() -> void:
	$Case/Glass.visible = show_glass
	$Case/Shine.visible = show_glass and show_shine
	$Clerk.visible = show_people
	$Customers.visible = show_people

func sample(n:int) -> void:
	$Rack.visible = n != 5
	$Case.visible = n not in [3,5]
	$Case/Frame.visible = n != 4
	show_glass = n != 4
	show_shine = true
	show_people = n in [2,6]
	walking = n == 6
	walk_time = 0.0
	place_clerk(0.)
	show_parts()

func _process(delta:float) -> void:
	if walking and not audit:
		walk_time += delta
		place_clerk(1.0-absf(fposmod(walk_time*.22,2.)-1.))

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	if e.keycode>=KEY_1 and e.keycode<=KEY_6: sample(e.keycode-KEY_0)
	match e.keycode:
		KEY_G: show_glass = not show_glass
		KEY_H: show_shine = not show_shine
		KEY_P: show_people = not show_people
		KEY_SPACE: walking = not walking
		KEY_ESCAPE: get_tree().quit()
	show_parts()

func verify() -> void:
	var folder := ProjectSettings.globalize_path("res://../02_木货架与柜台/验收/").simplify_path()
	if not DirAccess.dir_exists_absolute(folder):
		get_tree().quit(2)
		return
	var markers := find_children("Bay*", "Marker2D",true,false)
	assert(markers.size()==23)
	var minimum := INF
	for j in 401:
		var pixel := route.sample_baked(route.get_baked_length()*j/400.).round()
		var tile := Grid.to_cell(pixel)
		for box in Marks.BOXES:
			var dx := maxf(0.,maxf(box[0]-tile.x,tile.x-box[2]))
			var dy := maxf(0.,maxf(box[1]-tile.y,tile.y-box[3]))
			minimum=minf(minimum,Vector2(dx,dy).length())
	assert(minimum>.32)
	print("Marker count ",markers.size(),"; minimum path centre clearance = ",minimum)
	for n in range(1,10):
		sample(mini(n,6))
		if n>=6: place_clerk([.36,.743,.865,1.0][n-6])
		await RenderingServer.frame_post_draw
		var im:=get_viewport().get_texture().get_image()
		assert(im.get_size()==Vector2i(640,360))
		var error:=im.save_png(folder.path_join("Godot_%d.png" % n))
		if error!=OK:
			push_error(error_string(error))
			get_tree().quit(1)
			return
		print(n," feet=",$Clerk/Body.position," depth=",$Clerk.z_index)
	print("PASS: nine frame checks")
	get_tree().quit()
