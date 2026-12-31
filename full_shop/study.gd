extends Node2D
## 03B 只借用 02C 的通道坐标；家具全部来自 02，没有挂钩或挂袋节点。
const Aisle = preload("res://wall_snacks/data.gd")
const Grid = preload("res://room/room.gd")
const WIDE := 2
@onready var box = $IceBox
@onready var shop = $Shop
var home: Vector2
var by_box := false

func _ready() -> void:
	shop.set_process_unhandled_key_input(false)
	shop.route.clear_points()
	for p in Aisle.ROUTES[WIDE]: shop.route.add_point(p)
	shop.get_node("Case").position = Aisle.CASE_HOME + Aisle.OFFSETS[WIDE]
	shop.get_node("Customers").position = Aisle.OFFSETS[WIDE]
	shop.sample(2)
	shop.place_clerk(.15)
	home = $Shop/Clerk/Body.position
	box.skin = "B"
	box.display()
	box.reparent(shop, true)
	shop.move_child(box, $Shop/Clerk.get_index())
	visit(false)
	if OS.get_cmdline_user_args().has("--check-full"): verify()

func stand(p: Vector2, mirror := false) -> void:
	$Shop/Clerk/Body.position = p.round()
	$Shop/Clerk/Body.flip_h = mirror
	$Shop/Clerk.z_index = 1 if Grid.to_cell(p).y > Aisle.FRONT[WIDE] else 0
	$Shop/Clerk.queue_redraw()

func visit(value: bool) -> void:
	by_box = value
	stand(Grid.floor_point(Vector2(1.61, 1.49)) if by_box else home, by_box)

func people(value: bool) -> void:
	$Shop/Clerk.visible = value
	$Shop/Customers.visible = value

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo: return
	match key.keycode:
		KEY_LEFT: box.slide(4)
		KEY_RIGHT: box.slide(-4)
		KEY_DOWN: box.slide(0)
		KEY_SPACE: box.take_one()
		KEY_R: box.refill()
		KEY_S:
			people(true)
			visit(not by_box)
		KEY_P: people(not $Shop/Clerk.visible)
		KEY_V: box.visible = not box.visible
		KEY_ESCAPE: get_tree().quit()

func verify() -> void:
	var path := ProjectSettings.globalize_path("res://../04_玻璃瓶汽水/验收").simplify_path()
	assert($Shop/Rack.find_children("Bay*", "Marker2D", true, false).size() == 15)
	assert($Shop/Case.find_children("Bay*", "Marker2D", true, false).size() == 8)
	assert(find_children("Bag*", "", true, false).is_empty() and not has_node("Shop/WallHooks"))
	assert($Shop/Case.position == Vector2(205,293) and $Shop/Customers.position == Vector2(14,21))
	assert(home == Vector2(308,190) and box.skin == "B" and box.position == Vector2(459,154))
	assert($Shop/Rack.get_index() < box.get_index() and box.get_index() < $Shop/Clerk.get_index())
	assert($Shop/Clerk.get_index() < $Shop/Case.get_index())
	for n in 5:
		people(n in [0, 2])
		visit(n == 2)
		box.visible = n != 3
		box.slide(4 if n == 2 else 0, true)
		if n == 4: $Shop/Case.hide()
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		assert(image.save_png(path.path_join("base_%d.png" % n)) == OK)
	box.slide(-4, true)
	assert(box.take_one() and box.count == [6,5])
	print("PASS: 5 bays, 23 markers, no hanging layer, wide aisle, freezer B and 5 base renders")
	get_tree().quit()
