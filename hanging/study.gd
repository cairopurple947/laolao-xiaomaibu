extends "res://fixtures/fixtures.gd"
## Aisle widths are room-space distances, independent of camera foreshortening.
const Data = preload("res://hanging/data.gd")
const PARTS := ["plank2", "plank3", "shelf_lips"]
var width_id := 2
var fraction := .15
var hanging := true
var filled := true

func _ready() -> void:
	$Room.set_process_unhandled_key_input(false)
	$Clerk.draw.connect(clerk_shadow)
	$Customers.draw.connect(customer_shadows)
	sample(1)
	if OS.get_cmdline_user_args().has("--check-display"):
		audit = true
		check_display()

func set_aisle(id: int) -> void:
	width_id = id
	var shift: Vector2 = Data.OFFSETS[id]
	$Case.position = Data.CASE_HOME + shift
	$Customers.position = shift
	route.clear_points()
	for p in Data.ROUTES[id]: route.add_point(p)
	place_clerk(fraction)

func set_hanging(value: bool, stocked: bool) -> void:
	hanging = value
	filled = stocked
	$Rack/Hangers.visible = hanging
	for part in PARTS:
		var sprite := $Rack/Shelf.get_node(part) as Sprite2D
		sprite.texture = load(("res://hanging/assets/" +part+"_short.png") if hanging else ("res://fixtures/assets/"+part+".png"))
	for bag in $Rack/Hangers.find_children("Bag*", "Sprite2D", true, false): bag.visible = filled

func place_clerk(progress: float) -> void:
	fraction = clampf(progress,0.,1.)
	if route.point_count<2: return
	var p := route.sample_baked(fraction*route.get_baked_length()).round()
	$Clerk/Body.position = p
	$Clerk.z_index = 1 if Grid.to_cell(p).y > Data.FRONT[width_id] else 0
	$Clerk.queue_redraw()

func sample(n: int) -> void:
	walking = n == 6
	walk_time = .15/.22
	fraction = .15
	show_people = n in [1,2,6]
	$Rack.visible = n != 5
	$Case.visible = n not in [4,5]
	show_glass = true
	show_shine = true
	set_aisle(0 if n==2 else 2)
	set_hanging(n!=2,n!=4)
	show_parts()

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	match e.keycode:
		KEY_W: set_aisle((width_id+1)%3)
		KEY_B: set_hanging(not hanging, true)
		KEY_N: set_hanging(true,not filled)
		KEY_LEFT,KEY_RIGHT:
			walking=false
			show_people=true
			show_parts()
			place_clerk(fraction+(.05 if e.keycode==KEY_RIGHT else -.05))
		_: super._unhandled_key_input(event)

func check_display() -> void:
	var folder := ProjectSettings.globalize_path("res://../02B_宽通道与挂装零食/验收/").simplify_path()
	assert(DirAccess.dir_exists_absolute(folder))
	assert($Rack/Hangers.find_children("Bag*","Sprite2D",true,false).size()==18)
	assert($Rack/Hangers.find_children("Strip*","Marker2D",true,false).size()==5)
	assert($Rack.find_children("Bay*","Marker2D",true,false).size()==12)
	for id in [2,0,1,2]:
		set_aisle(id)
		assert($Case.position - $Customers.position == Data.CASE_HOME)
		var free := INF
		for j in 401:
			place_clerk(j/400.)
			var pos := Grid.to_cell($Clerk/Body.position)
			for k in Marks.BOXES.size():
				var box: Array=Marks.BOXES[k]
				var r:=pos
				if k == 2: r-=Grid.to_cell(Grid.ORIGIN+Data.OFFSETS[id])
				var dx := maxf(0.,maxf(box[0]-r.x,r.x-box[2]))
				var dy := maxf(0.,maxf(box[1]-r.y,r.y-box[3]))
				free=minf(free,Vector2(dx,dy).length())
		assert(free>.32)
		print("layout=",id," clearance=",free)
	for i in range(1,12):
		sample(i if i<6 else 1)
		if i==6: set_aisle(1)
		if i==7: set_hanging(false,false)
		if i in [8,9,10]: place_clerk([.75,.85,1.][i-8])
		if i==11:
			sample(2)
			place_clerk(0.)
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		var code := pic.save_png(folder.path_join("Godot_%02d.png"%i))
		assert(code==OK)
		print(i," : ", $Case.position," / ",$Clerk/Body.position," / ",$Clerk.z_index)
	print("PASS: 3 layouts, 18 bags, 11 captures")
	get_tree().quit()
