@tool
extends Node2D
## 像素美术绘制器（1:1 还原 V7.1 温暖复古像素风：平行地砖、遮阳棚门、满货架零食、木纹柜台、计算器、可爱像素小人）
## 挂在「小卖部母版」里，在 Godot 编辑器里实时可见！

const INK := Color("#253c44")
const TRIM := Color("#476269")
const TEAL := Color("#167974")
const PALE := Color("#d9ebe0")
const WHITE := Color("#fff9df")
const YELLOW := Color("#ffcb52")
const RED := Color("#c4482f")
const SHADOW := Color(0.298, 0.271, 0.220, 0.20)

var show_noodle: bool = false
var show_soda: bool = false
var show_grill: bool = true
var clerk_pos: Vector2 = Vector2(304, 198)
var clerk_walking: bool = false
var anim_t: float = 0.0
var active_slots: Array = [true, true, true, true] # 编辑器预览默认显示 4 位顾客


func _box(x: float, y: float, w: float, h: float, bg: Color, edge: Color = INK, d: float = 2.0) -> void:
	draw_rect(Rect2(x, y, w, h), edge)
	draw_rect(Rect2(x + d, y + d, w - d * 2.0, h - d * 2.0), bg)


func _plus(x: float, y: float, c: Color) -> void:
	draw_rect(Rect2(x - 2, y, 5, 1), c)
	draw_rect(Rect2(x, y - 2, 1, 5), c)


func _bottle(x: float, y: float, c: Color) -> void:
	draw_rect(Rect2(x + 3, y, 6, 5), INK)
	draw_rect(Rect2(x + 4, y + 1, 4, 3), Color("#f1dfb2"))
	_box(x, y + 4, 12, 16, c, INK, 1.0)
	draw_rect(Rect2(x + 2, y + 6, 1, 10), Color(1, 1, 1, 0.6))
	draw_rect(Rect2(x + 1, y + 9, 10, 6), WHITE)
	draw_rect(Rect2(x + 4, y + 10, 4, 4), c)


func _goods(id: String, x: float, y: float) -> void:
	match id:
		"candy":
			for j: int in [-1, 1]:
				_box(x + j * 7 - 2, y - 4, 5, 8, Color("#ee797b"), INK, 1.0)
			_box(x - 5, y - 6, 11, 12, Color("#ed93b7"), INK, 1.0)
			draw_rect(Rect2(x - 3, y - 4, 3, 7), WHITE)
		"gan":
			_box(x - 8, y - 9, 16, 18, Color("#eda932"), INK, 1.0)
			draw_rect(Rect2(x - 5, y - 5, 10, 8), Color("#fff0a2"))
			draw_rect(Rect2(x - 4, y - 2, 8, 2), Color("#c63e2b"))
		"noodle":
			_box(x - 8, y - 6, 16, 14, Color("#e39752"), INK, 1.0)
			draw_rect(Rect2(x - 9, y - 8, 18, 3), INK)
			draw_rect(Rect2(x - 6, y - 3, 12, 7), WHITE)
			draw_rect(Rect2(x - 4, y, 8, 1), RED)
		"tang":
			_bottle(x - 6, y - 10, Color("#fa982e"))
		_:
			var c := Color("#e75438") if id == "latiao" else Color("#e8a325")
			draw_rect(Rect2(x - 7, y - 9, 14, 18), INK)
			draw_rect(Rect2(x - 6, y - 8, 12, 16), c)
			draw_rect(Rect2(x - 5, y - 6, 10, 1), WHITE)
			draw_rect(Rect2(x - 4, y - 3, 8, 7), WHITE)
			if id == "latiao":
				draw_rect(Rect2(x - 2, y - 1, 5, 2), RED)
			else:
				draw_rect(Rect2(x - 2, y - 2, 4, 4), YELLOW)


func _draw_floor_and_wall() -> void:
	# 平行正交地砖（不汇聚）
	draw_rect(Rect2(0, 0, 640, 304), Color("#cfbea0"))
	for y in range(43, 304, 25):
		for x in range(-12, 640, 32):
			var alt := ((x + 12) % 64) == (((y - 43) / 25) % 2) * 32
			var tile_col := Color("#efe4c7") if alt else Color("#f6ebcf")
			draw_rect(Rect2(x, y, 31, 24), tile_col)
			draw_rect(Rect2(x, y, 31, 1), Color("#fff6df"))
			draw_rect(Rect2(x, y, 1, 24), Color("#fff6df"))

	# 浅青色墙面 + 踢脚线
	draw_rect(Rect2(0, 0, 640, 46), Color("#b7dbcb"))
	draw_rect(Rect2(0, 0, 640, 5), Color("#699d93"))
	for x in range(3, 640, 24):
		draw_rect(Rect2(x, 5, 1, 37), Color("#90c2b4"))
	draw_rect(Rect2(0, 41, 640, 8), TRIM)
	draw_rect(Rect2(0, 42, 640, 3), Color("#73a69a"))
	draw_rect(Rect2(0, 49, 640, 6), SHADOW)

	# 玻璃推拉门 + 红白遮阳棚
	var ex := 476.0
	_box(ex, 0, 96, 52, Color("#489088"), INK, 2.0)
	draw_rect(Rect2(ex + 6, 4, 84, 42), Color("#dbf2ed"))
	for j in range(2):
		var a := ex + 6.0 + j * 42.0
		draw_rect(Rect2(a, 6, 39, 36), Color("#9cd5d7"))
		for i in range(0, 18, 2):
			draw_rect(Rect2(a + 4 + i, 34 - i, 5, 2), Color("#dbf2ed"))
		draw_rect(Rect2(a + 35 - 31 * j, 22, 2, 12), TRIM)
	for i in range(10):
		var lx := 474.0 + i * 10.0
		_box(lx, 0, 10, 12, WHITE if i % 2 == 1 else Color("#e56547"), INK, 1.0)
	# 门垫
	_box(485, 55, 78, 14, Color("#4a9989"), TRIM, 1.0)
	for i in range(3):
		draw_rect(Rect2(491, 58 + i * 4, 66, 1), Color("#86c1a6"))

	# 右上角电子钟 + 小盆栽
	_box(580, 10, 50, 22, PALE, INK, 2.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(588, 25), "13:17", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	_box(601, 52, 22, 15, Color("#cc8053"), INK, 1.0)
	_box(598, 49, 28, 7, Color("#ffb570"), INK, 1.0)
	for leaf: Array in [[593, 38, TEAL], [613, 35, Color("#4b9b60")], [605, 30, Color("#46946c")], [601, 40, Color("#86b962")]]:
		_box(float(leaf[0]), float(leaf[1]), 13, 12, leaf[2], INK, 1.0)


func _draw_shelves_and_stations() -> void:
	# 上排 5 组货架：糖果 / 辣条 / 膨化 / 干脆面 / 饮料
	var shelf_specs: Array = [
		["candy", 10.0],
		["latiao", 100.0],
		["peng", 190.0],
		["gan", 280.0],
		["tang", 370.0],
	]
	for s in shelf_specs:
		var cat: String = s[0]
		var sx: float = s[1]
		draw_rect(Rect2(sx + 3, 10, 86, 62), SHADOW)
		_box(sx, 6, 86, 62, Color("#60968f"), INK, 2.0)
		draw_rect(Rect2(sx + 3, 8, 80, 5), Color("#c9ebe0"))
		draw_rect(Rect2(sx + 3, 14, 80, 50), TRIM)
		draw_rect(Rect2(sx + 2, 38, 82, 3), PALE)
		for i in range(4):
			_goods(cat, sx + 14 + i * 19, 26)
			_goods(cat, sx + 14 + i * 19, 51)

	# 左侧冰柜
	draw_rect(Rect2(13, 88, 96, 54), SHADOW)
	_box(10, 84, 96, 52, Color("#7cb4be"), INK, 2.0)
	for j in range(2):
		var fx := 14.0 + j * 45.0
		_box(fx, 88, 43, 18, Color("#c7ede9"), TRIM, 1.0)
		draw_rect(Rect2(fx + 4, 91, 24, 2), Color("#fffde4"))
		draw_rect(Rect2(fx + 35 - j * 30, 93, 3, 8), TRIM)
	for i in range(4):
		draw_rect(Rect2(16 + i * 3, 118, 1, 12), TRIM)
	_plus(96, 117, WHITE)
	_plus(91, 124, WHITE)

	# 左侧泡面与暖壶（D2 起显示）
	if show_noodle:
		_box(10, 146, 96, 40, Color("#81a49c"), INK, 2.0)
		draw_rect(Rect2(14, 150, 88, 32), Color("#bcd0b8"))
		for i in range(2):
			_goods("noodle", 26 + i * 12, 168)
		_box(60, 154, 16, 24, Color("#70a399"), INK, 1.0)
		draw_rect(Rect2(64, 151, 8, 4), TRIM)
		if show_soda:
			_box(84, 155, 12, 10, PALE, TRIM, 1.0)
			_box(87, 164, 6, 12, Color("#deb482"), TRIM, 1.0)

	# 左侧烤肠机
	if show_grill:
		draw_rect(Rect2(13, 198, 96, 54), SHADOW)
		_box(10, 194, 96, 52, Color("#ba6040"), INK, 2.0)
		_box(14, 198, 88, 20, TRIM, INK, 1.0)
		for i in range(7):
			var gx := 18.0 + i * 12.0
			draw_rect(Rect2(gx, 201, 3, 14), Color("#93a6a2"))
			draw_rect(Rect2(gx + 1, 201, 1, 14), Color("#dae0cb"))
		_box(16, 224, 8, 8, YELLOW, INK, 1.0)
		_box(16, 234, 8, 8, Color("#9f3834"), INK, 1.0)

	# 中间木纹立式柜台 + 4 个托盘 + 计算器 + 空瓶筐
	draw_rect(Rect2(338, 88, 60, 202), SHADOW)
	_box(334, 84, 60, 202, Color("#d7a368"), INK, 2.0)
	draw_rect(Rect2(337, 87, 54, 196), Color("#f1c784"))
	for i in range(8):
		draw_rect(Rect2(338, 100 + i * 24, 52, 1), Color("#e5b473"))
	draw_rect(Rect2(338, 88, 2, 194), Color("#ffdf99"))
	draw_rect(Rect2(388, 88, 2, 194), Color("#b88054"))
	for ty: float in [106.0, 156.0, 206.0, 256.0]:
		_box(349, ty - 5, 29, 15, Color("#b97c51"), Color("#905a3f"), 1.0)
		draw_rect(Rect2(352, ty - 3, 23, 8), Color("#d69961"))
	if show_soda:
		_box(332, 82, 32, 20, Color("#8eccb0"), INK, 1.0)
		for i in range(3):
			draw_rect(Rect2(338 + i * 9, 87, 3, 10), TRIM)
	# 计算器
	_box(368, 76, 28, 28, PALE, INK, 2.0)
	draw_rect(Rect2(371, 79, 22, 8), INK)
	draw_rect(Rect2(385, 82, 6, 2), Color("#bcf4a4"))
	for i in range(4):
		for j in range(2):
			draw_rect(Rect2(372 + i * 5, 90 + j * 5, 4, 4), RED if i == 3 else TRIM)


func _draw_pixel_person(x: float, y: float, style_idx: int, facing_right: bool, walking: bool) -> void:
	# 1:1 复刻 review/four.png 可爱像素小人（style_idx = -1 主角，0~3 顾客）
	var is_player: bool = style_idx == -1
	var shirt_colors: Array[Color] = [Color("#ee6743"), Color("#e697af"), Color("#70ac65"), Color("#9178bc")]
	var shirt: Color = Color("#3389b6") if is_player else shirt_colors[style_idx % 4]
	var hair: Color = Color("#884a35") if style_idx == 1 else Color("#393039")
	var step: int = int(round(sin(anim_t * 14.0) * 4.0)) if walking else 0
	var s: float = 1.0 if facing_right else -1.0

	draw_rect(Rect2(x - 11, y - 2, 22, 4), SHADOW)
	# 双腿与鞋
	for dir: int in [-1, 1]:
		var dx: float = float(dir * (4 + step)) * s
		draw_rect(Rect2(x + dx - 3, y - 10, 6, 8), INK)
		draw_rect(Rect2(x + dx - 2, y - 8, 4, 5), Color("#fac493"))
		draw_rect(Rect2(x + dx - 4, y - 4, 9, 4), INK)
		draw_rect(Rect2(x + dx - 2, y - 3, 5, 2), WHITE)
	# 身体 + 书包
	_box(x - 8, y - 18, 16, 12, shirt, INK, 1.5)
	draw_rect(Rect2(x - 6, y - 9, 12, 3), INK)
	if style_idx == 0 or style_idx == 2:
		_box(x - 11 * s - (3 if s < 0 else 0), y - 17, 6, 10, Color("#b58d57"), INK, 1.0)
	if is_player:
		draw_rect(Rect2(x - 6, y - 17, 12, 3), RED)
	# 头部 + 脸 + 头发
	if style_idx == 1 or style_idx == 3:
		_box(x - 14 * s - (4 if s < 0 else 0), y - 31, 7, 13, hair, INK, 1.0)
	_box(x - 10, y - 34, 20, 18, Color("#ffd098"), INK, 1.5)
	draw_rect(Rect2(x + 4 * s, y - 25, 2, 4), Color("#0e2330"))
	draw_rect(Rect2(x + 1 * s, y - 21, 3, 2), Color("#f39374"))
	draw_rect(Rect2(x - 10, y - 35, 20, 8), hair)
	if style_idx == 2:
		_box(x + 2 * s - (3 if s < 0 else 0), y - 27, 7, 7, Color("#648a93"), INK, 1.0)
	if is_player or style_idx == 0:
		_box(x - 10, y - 38, 20, 9, YELLOW if is_player else Color("#df5b3d"), INK, 1.5)
		draw_rect(Rect2(x - 9 + (3 if s > 0 else -5), y - 31, 22, 3), INK)
		draw_rect(Rect2(x - 8 + (3 if s > 0 else -4), y - 31, 20, 2), Color("#ffaa2e") if is_player else Color("#ff8762"))
	if style_idx == 3:
		_box(x - 5, y - 38, 10, 5, Color("#e894a2"), INK, 1.0)


func _draw() -> void:
	_draw_floor_and_wall()
	_draw_shelves_and_stations()
	_draw_pixel_person(clerk_pos.x, clerk_pos.y, -1, true, clerk_walking)
	var ys: Array[float] = [112.0, 162.0, 212.0, 262.0]
	for i in range(4):
		if active_slots[i]:
			_draw_pixel_person(436.0, ys[i], i, false, false)
