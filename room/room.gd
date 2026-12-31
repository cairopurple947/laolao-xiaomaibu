extends Node2D
## 所有地点先用地砖坐标定位。下个阶段可复用这里的坐标变换。
const ORIGIN := Vector2(416,96)
const AXIS_U := Vector2(-42,18)
const AXIS_V := Vector2(42,18)
const BASIS := Transform2D(AXIS_U, AXIS_V, ORIGIN)
var view_id := 1
var leaf_shadows := true

static func floor_point(cell: Vector2, height_px: float = 0.) -> Vector2:
	return BASIS * cell - Vector2(0,height_px)

static func to_cell(pos: Vector2) -> Vector2:
	return BASIS.affine_inverse()*pos

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--verify-room"):
		verify_room()

func set_sample(id: int) -> void:
	view_id = id
	$Door.visible = id in [1,4]
	$Door/外开木门.visible = id == 1
	$Door/木门受光.visible = id == 1
	$Door/合拢木门.visible = id == 4
	$Street/门外树冠.visible = id != 5
	$Lighting.visible = id in [1,4]
	$Lighting/门口阳光.visible = id == 1
	$Joinery.visible = id != 5
	$Joinery/门框受光.visible = id == 1
	$Plaster/蓝灰墙裙.visible = id != 5
	$Plaster/踢脚线.visible = id != 5
	$Plan.visible = id == 3

func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if not e or not e.pressed or e.echo: return
	if e.keycode >= KEY_1 and e.keycode <= KEY_5: set_sample(e.keycode-KEY_0)
	if e.keycode == KEY_T:
		leaf_shadows = not leaf_shadows
		$Lighting/门口阳光.material.set_shader_parameter("show_leaf_shadow",leaf_shadows)
	if e.keycode == KEY_ESCAPE: get_tree().quit()

func verify_room() -> void:
	var dest := ProjectSettings.globalize_path("res://../01_空店/验收/").simplify_path()
	if not DirAccess.dir_exists_absolute(dest):
		push_error("Missing review directory")
		get_tree().quit(1)
		return
	for i in 15:
		for j in 11:
			var cell:=Vector2(i,j)
			assert(to_cell(floor_point(cell)).distance_to(cell)<.0001)
	for i in range(1,6):
		set_sample(i)
		await RenderingServer.frame_post_draw
		var capture := get_viewport().get_texture().get_image()
		assert(capture.get_size()==Vector2i(640,360))
		var error:=capture.save_png(dest.path_join("Godot_%d.png" % i))
		if error != OK:
			push_error(error_string(error))
			get_tree().quit(1)
			return
		print("Sample ",i," : ",capture.get_size())
	set_sample(1)
	$Lighting/门口阳光.material.set_shader_parameter("show_leaf_shadow",false)
	await RenderingServer.frame_post_draw
	var no_mask := get_viewport().get_texture().get_image()
	assert(no_mask.save_png(dest.path_join("Godot_6.png"))==OK)
	print("PASS: 6 rendered views, 165 grid conversions")
	get_tree().quit()
