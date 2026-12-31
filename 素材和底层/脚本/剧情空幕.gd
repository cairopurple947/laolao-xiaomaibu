@tool
extends Control
## 三幕共用一份可编辑台词和翻页逻辑。开场最后一页必须由玩家明确挑选礼物。

@export var chapter_title := "姥姥的小卖部"
@export var is_opening_reset := false
@export var is_ending_vault := false
@export var mom_ending := false
@export var wish_choice := false
@export var wish_names := PackedStringArray(["悠悠球", "拓麻歌子", "MP4"])
@export var wish_prices := PackedInt32Array([800, 1200, 1800]) # 角
@export var lines := PackedStringArray()
@export_file("*.tscn") var next_scene_path: String

const SHOP := preload("res://素材和底层/美术_第一天/bg_day1.png")
const FONT := preload("res://素材和底层/字体/fusion.woff2")
const PAPER := Color("#fff1ce")
const GOLD := Color("#ffd36a")
const INK := Color("#432318")
const RED := Color("#a63424")
const SKY := Color("#89e5d0")
const FACES := [
	preload("res://素材和底层/人物_缩小/大店/martian.png"), preload("res://素材和底层/人物_缩小/大店/walk6.png"),
	preload("res://素材和底层/人物_缩小/大店/walk5.png"), preload("res://素材和底层/人物_缩小/大店/walk3.png"),
	preload("res://素材和底层/人物_缩小/大店/walk2.png"), preload("res://素材和底层/人物_缩小/大店/me.png"),
]
const GRANDMA := preload("res://素材和底层/人物_缩小/grandma.png")

var line_idx := 0
var focus := -1
var leaving := false
var elapsed := 0.0
var gift_buttons: Array[Button] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if is_opening_reset:
		GameLedger.reset_new_summer()
	elif is_ending_vault:
		GameLedger.ensure_standalone_mock(7, 1380, 9)
		if mom_ending:
			_build_mom_lines()
	if wish_choice:
		for i in mini(wish_names.size(), wish_prices.size()):
			var button := Button.new()
			button.name = "心愿%d" % (i + 1)
			button.accessibility_name = wish_names[i]
			button.flat = true
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(_pick.bind(i))
			button.mouse_entered.connect(_focus.bind(i))
			button.position = _gift_rect(i).position
			button.size = _gift_rect(i).size
			add_child(button)
			gift_buttons.append(button)
	var next := $"对话框/按钮_继续" as Button
	next.accessibility_name = "继续"
	for button in gift_buttons + [next]:
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_refresh_view()


func _build_mom_lines() -> void:
	var got := GameLedger.cash_jiao >= GameLedger.goal_cash_jiao
	var wish := GameLedger.goal_name
	lines = PackedStringArray([
		"开幕式散了，妈妈骑着车来接我。车把上挂着个小纸袋。",
		"我把存钱罐倒在桌上。数了两遍，一共 %s。" % GameLedger.format_yuan(GameLedger.cash_jiao),
		"「你自己挣的，妈妈补上。」她把硬币一枚一枚装了回去。" if got else "还差一点。妈妈却把纸袋递了过来：「剩下的，妈妈补上。」",
		"是我看了好久的%s。回家的路上，我一直紧紧抱着它。" % wish,
		"车拐过街角，我回头看。姥姥还站在小卖部的灯底下，冲我挥手。"
	])


func _choosing() -> bool:
	return wish_choice and line_idx >= lines.size() - 1


func _refresh_view() -> void:
	$"对话框/按钮_继续".visible = not _choosing()
	for button in gift_buttons:
		button.visible = _choosing()
	queue_redraw()


func _focus(i: int) -> void:
	focus = i
	queue_redraw()


func _pick(i: int) -> void:
	if leaving or not _choosing() or i < 0 or i >= gift_buttons.size():
		return
	GameLedger.goal_name = wish_names[i]
	GameLedger.goal_cash_jiao = wish_prices[i]
	if GameLedger.formal:
		GameLedger.make_book(1,"cast",0)
		GameLedger.checkpoint()
	_leave()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or leaving or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: int = event.keycode
	if _choosing():
		if key in [KEY_LEFT, KEY_RIGHT] and not gift_buttons.is_empty():
			var step := 1 if key == KEY_RIGHT else -1
			_focus(posmod(focus + step if focus >= 0 else (0 if step > 0 else -1), gift_buttons.size()))
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			_pick(focus)
		elif KEY_1 <= key and key <= KEY_3:
			_pick(key - KEY_1)
		elif KEY_KP_1 <= key and key <= KEY_KP_3:
			_pick(key - KEY_KP_1)
	elif key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		advance()
	elif key == KEY_ESCAPE:
		if wish_choice:
			line_idx = maxi(0, lines.size() - 1)
			_refresh_view()
		else:
			_leave()


func _on_next_pressed() -> void:
	advance()


func advance() -> void:
	if leaving or _choosing():
		return
	if line_idx < lines.size() - 1:
		line_idx += 1
		_refresh_view()
	else:
		_leave()


func _leave() -> void:
	leaving = true
	GameLedger.go_to_scene(next_scene_path if next_scene_path != "" else "res://游戏流程/00_开场剧情_留空可编辑.tscn")


func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		elapsed += delta
		queue_redraw()


func _text(pos: Vector2, text: String, size_px: int, col: Color, width := -1) -> void:
	draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, size_px, col)


func _draw() -> void:
	if is_opening_reset or mom_ending:
		draw_texture(SHOP, Vector2.ZERO, Color.WHITE if is_opening_reset else Color("#716f98"))
	if _choosing():
		draw_rect(Rect2(0,0,640,360), Color(0.10,0.05,0.02,0.65))
		_text(Vector2(0,61), "我 的 暑 假 心 愿", 23, GOLD, 640)
		if not lines.is_empty():
			_text(Vector2(0,88), lines[-1], 13, PAPER, 640)
		for i in mini(wish_names.size(), wish_prices.size()):
			_draw_gift(i)
		_text(Vector2(0,314), "按 1 / 2 / 3 或点击礼物挑选", 13, PAPER, 640)
		return
	if is_opening_reset:
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(500,0),Vector2(500,360),Vector2(0,360)]),
			PackedColorArray([Color("#180c04c7"),Color.TRANSPARENT,Color.TRANSPARENT,Color("#180c04c7")]))
		_text(Vector2(32,42), "2008 年 8 月 2 日    星期六", 12, GOLD)
		draw_string_outline(FONT, Vector2(29,93), chapter_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 6, INK)
		_text(Vector2(29,93), chapter_title, 38, PAPER)
		for i in 16:
			var mote := Vector2(491 + i * 9 + 6 * sin(elapsed + i), 202 - fposmod(i * 47 + elapsed * 7, 192))
			draw_rect(Rect2(mote.round(), Vector2(2,2)), Color(1,0.92,0.62,0.36))
	else:
		_draw_night()
	var y := 234.0
	draw_rect(Rect2(0,y,640,126), Color("#231410ef"))
	draw_rect(Rect2(0,y,640,2), Color("#be884d"))
	var who := "妈妈" if is_opening_reset else ("回家的路上" if mom_ending else "小卖部门口")
	_text(Vector2(30,261), who, 14, SKY)
	if not lines.is_empty():
		var text := lines[clampi(line_idx, 0, lines.size() - 1)]
		if not Engine.is_editor_hint() and text.contains("{现金}"):
			text = text.replace("{现金}", GameLedger.format_yuan(GameLedger.cash_jiao))
		draw_multiline_string(FONT, Vector2(30,287), text, HORIZONTAL_ALIGNMENT_LEFT, 575, 15, -1, PAPER)
	var action := "下一句" if line_idx < lines.size()-1 else ("重新开始" if mom_ending else "回家")
	if wish_choice and line_idx == lines.size() - 2:
		action = "挑心愿"
	_text(Vector2(30,342), "空格 / 回车 / 点击对话框", 10, Color("#d6b98a"))
	_text(Vector2(536,342), action + "  ▶", 12, GOLD)


func _gift_rect(i: int) -> Rect2:
	return Rect2(76 + i * 168, 117, 152, 157)


func _draw_gift(i: int) -> void:
	var r := _gift_rect(i)
	if focus == i:
		r.position.y -= 4
		draw_rect(r.grow(3), GOLD)
	draw_rect(r, PAPER)
	draw_rect(r.grow(-4), Color("#cca06d"), false, 1)
	draw_rect(Rect2(r.position + Vector2(11,11), Vector2(19,19)), RED)
	_text(r.position + Vector2(11,26), str(i+1), 13, PAPER, 19)
	var center := r.position + Vector2(76,57)
	_gift_icon(center, i)
	_text(r.position + Vector2(0,115), wish_names[i], 17, INK, 152)
	_text(r.position + Vector2(0,139), "%d 元" % (wish_prices[i] / 10), 14, RED, 152)


func _gift_icon(p: Vector2, i: int) -> void:
	# 低分辨率的玩具图标。结尾用同一个图标，跟开场挑选的礼物对应。
	draw_set_transform(p, 0.0, Vector2(2,2))
	match i:
		0:
			draw_polyline(PackedVector2Array([Vector2(9,0),Vector2(15,6),Vector2(15,12),Vector2(9,15),Vector2(0,14),Vector2(-2,17),Vector2(3,17)]), INK, 1)
			for x in [2,-3]:
				draw_circle(Vector2(x,-1),12, INK)
				draw_circle(Vector2(x,-1),10.5, Color("#b52921") if x>0 else Color("#f25430"))
			draw_circle(Vector2(-3,-1),8, Color("#9d2c25"))
			_text(Vector2(-9,3), "★", 11, GOLD)
			draw_rect(Rect2(-8,-10,6,1), PAPER)
		1:
			draw_circle(Vector2(3,-14),4,INK,false,1)
			draw_circle(Vector2(0,3),12,INK)
			draw_circle(Vector2(0,-4),10,INK)
			draw_circle(Vector2(0,3),11,Color("#39998d"))
			draw_circle(Vector2(0,-4),9,Color("#39998d"))
			draw_rect(Rect2(-8,-6,16,13),INK)
			draw_rect(Rect2(-7,-5,14,11),Color("#ccdd90"))
			for x in [-3,2]: draw_rect(Rect2(x,-2,1,2),INK)
			draw_rect(Rect2(-1,1,3,1),INK)
			for x in [-5,0,5]: draw_circle(Vector2(x,10),1.5,GOLD)
		2:
			draw_rect(Rect2(-12,-16,24,32), INK)
			draw_rect(Rect2(-11,-15,22,30), Color("#6783a0"))
			draw_rect(Rect2(-10,-14,20,29), Color("#c6d5d9"))
			draw_rect(Rect2(-9,-13,18,15), Color("#273f68"))
			_text(Vector2(-5,-2), "♪", 10, SKY)
			draw_circle(Vector2(0,8),5, Color("#faf6e3"))
			draw_circle(Vector2(0,8),2.5, Color("#6783a0"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_night() -> void:
	if not mom_ending:
		_draw_alley()
	else:
		draw_rect(Rect2(0,0,640,234), Color("#100f364f"))
	_text(Vector2(24,34), chapter_title, 15, GOLD)
	if mom_ending:
		var gift := maxi(0, wish_names.find(GameLedger.goal_name)) if not Engine.is_editor_hint() else 0
		draw_rect(Rect2(245,67,150,132), PAPER)
		draw_rect(Rect2(250,72,140,122), Color("#cca06d"), false, 1)
		if line_idx < 3:
			# 先数钱，妈妈递过纸袋后再揭晓礼物。
			_text(Vector2(245,106), "我的存钱罐", 14, INK, 150)
			var amount := GameLedger.format_yuan(GameLedger.cash_jiao) if not Engine.is_editor_hint() else "¥0.0"
			_text(Vector2(245,143), amount, 22, RED, 150)
			_text(Vector2(245,175), "8 月 2 日 — 8 月 8 日", 11, INK, 150)
		else:
			_gift_icon(Vector2(320,122), gift)
			_text(Vector2(245,178), wish_names[gift], 15, INK, 150)
		return
	# 老彩电的蓝光、屏幕里的烟花和挤在柜台前的朋友们。
	for x in [265, 370]:
		draw_rect(Rect2(x,163,8,32), Color("#321d1b"))
	draw_rect(Rect2(244,156,152,9), Color("#5c3427"))
	draw_rect(Rect2(244,156,152,3), Color("#b1734d"))
	for x in [291, 344]:
		draw_line(Vector2(318,68),Vector2(x,44),Color("#171722"),3)
		draw_line(Vector2(318,68),Vector2(x,44),Color("#ccab8b"),1)
	draw_rect(Rect2(251,66,138,92), INK)
	draw_rect(Rect2(255,70,130,84), Color("#976341"))
	draw_rect(Rect2(260,75,103,74), Color("#131e44"))
	for y in [86,102]:
		draw_circle(Vector2(374,y),5,INK)
		draw_line(Vector2(372,y+2),Vector2(376,y-2),PAPER)
	for y in range(118,141,4):
		draw_rect(Rect2(368,y,12,2),INK)
	for y in range(78,149,3):
		draw_rect(Rect2(260,y,103,1), Color("#81bdff19"))
	for i in 3:
		var phase := fmod(elapsed * 0.7 + i * 0.31, 1.0)
		var base := Vector2(283 + i * 28, 102 + i%2 * 14)
		for j in 12:
			var spark := base + Vector2.from_angle(TAU * j / 12) * (3 + phase*17)
			draw_rect(Rect2(spark.round(),Vector2(2,2)), Color([SKY,GOLD,PAPER][i],1.0-phase))
	for i in FACES.size():
		var tex: Texture2D = FACES[i]
		var x := 150 + 40*i + (140 if i >= 3 else 0)
		var y := 203 + 7 * (i % 3 if i < 3 else 5 - i)
		draw_set_transform(Vector2(x,y),0,Vector2(1,0.26))
		draw_circle(Vector2.ZERO,18, Color("#1112209d"))
		draw_set_transform(Vector2(x,y),0,Vector2(-1 if i<3 else 1,1))
		draw_texture(tex, Vector2(-tex.get_width()/2.0,-tex.get_height()))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_set_transform(Vector2(649,64),0,Vector2(-1,1))
	draw_texture(GRANDMA, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func _draw_alley() -> void:
	# 傍晚的巷子：远处亮灯的窗、檐下的电线、店外的砖地。只在开幕式画。
	for i in 32:
		var sky := Color("#151737").lerp(Color("#5867a1"), i/32.0)
		draw_rect(Rect2(0,i*4,640,4), sky)
	for i in 40:
		var star := Vector2((i * 173) % 640, (i * 89) % 77)
		draw_rect(Rect2(star, Vector2(1,1)), Color(PAPER,0.65+0.3*sin(i+elapsed)))
	for i in 17:
		var x := i * 40
		var y := 114 - (i*71) % 42
		draw_rect(Rect2(x,y,40,156-y),Color("#282943"))
		draw_rect(Rect2(x-3,y,46,4),Color("#171c32"))
		for j in 3:
			var lit := (i * 3 + j) % 5 == 1
			draw_rect(Rect2(x+5+j*11,y+10,7,9), Color("#efbf72") if lit else Color("#444362"))
	for x in [81, 535]:
		draw_rect(Rect2(x,49,5,110),Color("#191e32"))
		draw_rect(Rect2(x-7,52,19,3),Color("#191e32"))
	for i in 32:
		var a := Vector2(i*20,47+20*sin(i*0.22))
		var b := Vector2(i*20+20,47+20*sin((i+1)*0.22))
		draw_line(a,b,Color("#14192d"),1)
	draw_rect(Rect2(0,145,640,90), Color("#48445b"))
	for i in 5:
		var y := 146 + 12*i + 2*i*i
		draw_rect(Rect2(0,y,640,1),Color("#34344c"))
		for j in 12:
			draw_rect(Rect2(30*(i%2)+60*j,y,1,14+4*i), Color("#34344c"))
	for i in 7:
		draw_circle(Vector2(320,145), 180-i*19, Color(0.3,0.7,1.0,0.032))
