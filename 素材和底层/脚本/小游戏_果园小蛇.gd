extends Control
## 小游戏 4：果园小蛇（贪吃蛇打字导航版）
## 敲水果上的词，小蛇自动寻路拐过去吃！短词 1 分，长词 3 分。按 F6 可直接单测。

const GOALS: Array[int] = [3, 7, 12]
const POOL: Array[String] = ["li", "mitao", "tao", "putao", "ju", "caomei", "mei", "xigua", "pingguo", "mangguo"]

var time_left: float = 45.0
var score: int = 0
var lives: int = 3
var body: Array[int] = []
var route: Array[int] = []
var dir_vec: Vector2i = Vector2i(1, 0)
var foods: Array[Dictionary] = []
var step_acc: float = 0.0
var spawn_count: int = 0
var typed: String = ""
var msg: String = "敲水果上的词，小蛇自动导航！"
var done: bool = false


func _ready() -> void:
	_reset_round()


func _reset_round() -> void:
	time_left = 45.0
	score = 0
	lives = 3
	spawn_count = 0
	done = false
	_reset_snake()
	queue_redraw()


func _reset_snake() -> void:
	body = [83, 82, 81]
	route.clear()
	dir_vec = Vector2i(1, 0)
	step_acc = 0.0
	typed = ""
	foods = [
		{"p": 41, "w": "li"},
		{"p": 109, "w": "mitao"},
		{"p": 116, "w": "tao"},
	]


func _adj(p: int, dx: int, dy: int) -> int:
	var x := p % 16 + dx
	var y := p / 16 + dy
	if x < 0 or y < 0 or x >= 16 or y >= 10:
		return -1
	return y * 16 + x


func _speed() -> float:
	return minf(5.0, 1.6 + float(score) * 0.14)


func _bfs(target: int) -> Array[int]:
	var start := body[0]
	var back: Dictionary = {start: -1}
	var q: Array[int] = [start]
	var head_idx := 0
	while head_idx < q.size():
		var v := q[head_idx]
		head_idx += 1
		if v == target:
			var path: Array[int] = []
			var cur := v
			while cur != start:
				path.append(cur)
				cur = int(back[cur])
			path.reverse()
			return path
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var n: int = _adj(v, d.x, d.y)
			if n < 0 or back.has(n) or body.has(n):
				continue
			back[n] = v
			q.append(n)
	return []


func _process(delta: float) -> void:
	if done:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish("时间到")
		return
	step_acc += delta * _speed()
	if step_acc < 1.0:
		return
	step_acc -= 1.0

	var head := body[0]
	var next_p: int = int(route.pop_front()) if not route.is_empty() else _adj(head, dir_vec.x, dir_vec.y)
	if next_p < 0 or body.has(next_p):
		lives -= 1
		if lives <= 0:
			_finish("小蛇撞到了")
			return
		_reset_snake()
		msg = "撞到了！扣一颗心重新出发"
		queue_redraw()
		return

	dir_vec = Vector2i(next_p % 16 - head % 16, next_p / 16 - head / 16)
	body.push_front(next_p)
	var eaten_idx := -1
	for i in range(foods.size()):
		if int(foods[i]["p"]) == next_p:
			eaten_idx = i
			break
	if eaten_idx == -1:
		body.pop_back()
	else:
		var f: Dictionary = foods[eaten_idx]
		var gain := 3 if String(f["w"]).length() > 3 else 1
		score += gain
		msg = "吃到 %s +%d 分！" % [f["w"], gain]
		var free: Array[int] = []
		for cell in range(160):
			if not body.has(cell) and not _has_food_at(cell):
				free.append(cell)
		if free.is_empty():
			_finish("果园丰收！")
			return
		spawn_count += 1
		f["p"] = free[(spawn_count * 37 + 13) % free.size()]
		var used_words: Array[String] = []
		for fd in foods:
			used_words.append(fd["w"])
		var avail: Array[String] = []
		for w in POOL:
			if not used_words.has(w):
				avail.append(w)
		f["w"] = avail[spawn_count % avail.size()]
	queue_redraw()


func _has_food_at(cell: int) -> bool:
	for f in foods:
		if int(f["p"]) == cell:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_ESCAPE:
		_return_to_pc()
		return
	if done:
		if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_return_to_pc()
		return
	if k.keycode == KEY_BACKSPACE:
		typed = typed.substr(0, maxi(0, typed.length() - 1))
		queue_redraw()
		return
	var ch := ""
	if k.unicode >= 97 and k.unicode <= 122:
		ch = char(k.unicode)
	elif k.unicode >= 65 and k.unicode <= 90:
		ch = char(k.unicode + 32)
	if ch.is_empty():
		return
	var next := typed + ch
	for f in foods:
		var w: String = f["w"]
		if w.begins_with(next):
			typed = next
			if typed == w:
				typed = ""
				var path := _bfs(int(f["p"]))
				if path.is_empty():
					msg = "路堵住了，换个水果！"
				else:
					route = path
					msg = "导航目标：" + w
			break
	queue_redraw()


func _calc_stars() -> int:
	if lives <= 0:
		return 0
	var s := 0
	for g in GOALS:
		if score >= g:
			s += 1
	return s


func _finish(reason: String) -> void:
	done = true
	var gained := GameLedger.record_minigame_stars(3, _calc_stars())
	msg = "%s！本局 %d ★（新获得 +%d ★）按回车返回" % [reason, _calc_stars(), gained]
	queue_redraw()


func _return_to_pc() -> void:
	if not GameLedger.return_to_scene.is_empty():
		GameLedger.go_to_scene(GameLedger.return_to_scene)
	else:
		_reset_round()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.14, 0.21))
	draw_rect(Rect2(12, 46, 400, 252), Color(0.09, 0.19, 0.27))
	draw_rect(Rect2(424, 46, 204, 252), Color(0.11, 0.24, 0.32))
	draw_string(font, Vector2(16, 30), "果园小蛇", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.94, 0.88))
	draw_string(font, Vector2(320, 30), "剩余 %d 秒" % int(ceil(time_left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.82, 0.42))

	# 16x10 网格
	for cell in range(160):
		var gx := 18 + (cell % 16) * 24
		var gy := 52 + (cell / 16) * 24
		draw_rect(Rect2(gx, gy, 22, 22), Color(0.12, 0.25, 0.33))

	# 路线点
	for cell in route:
		var gx := 18 + (cell % 16) * 24 + 11
		var gy := 52 + (cell / 16) * 24 + 11
		draw_circle(Vector2(gx, gy), 3.0, Color(0.58, 0.85, 0.95))

	# 蛇身
	for i in range(body.size()):
		var cell := body[i]
		var gx := 18 + (cell % 16) * 24
		var gy := 52 + (cell / 16) * 24
		draw_rect(Rect2(gx + 2, gy + 2, 18, 18), Color(0.98, 0.82, 0.32) if i == 0 else Color(0.45, 0.88, 0.72))

	# 水果与词条
	for f in foods:
		var cell: int = f["p"]
		var gx := 18 + (cell % 16) * 24
		var gy := 52 + (cell / 16) * 24
		draw_circle(Vector2(gx + 11, gy + 11), 8.0, Color(0.95, 0.52, 0.42) if String(f["w"]).length() > 3 else Color(0.98, 0.84, 0.4))
		draw_string(font, Vector2(gx - 4, gy + 16), f["w"], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))

	draw_string(font, Vector2(450, 88), "得分  %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	var st := "★".repeat(_calc_stars()) + "☆".repeat(3 - _calc_stars())
	draw_string(font, Vector2(464, 120), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	draw_string(font, Vector2(440, 152), "目标 3 / 7 / 12 分", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.92, 0.94))
	draw_string(font, Vector2(440, 188), "心 %d  |  %.1f 格/秒" % [lives, _speed()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.55, 0.92, 0.88))
	draw_string(font, Vector2(436, 224), msg, HORIZONTAL_ALIGNMENT_LEFT, 184, 12, Color(0.95, 0.92, 0.85))

	draw_rect(Rect2(12, 310, 616, 38), Color(0.09, 0.19, 0.27))
	var wlist := ""
	for f in foods:
		wlist += f["w"] + "  "
	draw_string(font, Vector2(24, 334), "水果：%s | 输入：%s" % [wlist, typed], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.88, 0.48))
	draw_string(font, Vector2(510, 334), "Esc 返回", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.85, 0.88))
