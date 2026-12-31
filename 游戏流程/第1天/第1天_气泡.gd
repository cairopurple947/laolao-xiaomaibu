extends RefCounted
## 第一天的货签、订单与柜台。只读取当帧的订单，不保留场景或顾客引用。
## 坐标都在 640 × 360 的画面里；货签先占位，气泡再绕开货签和客人。

const INK := Color("#412419")
const CREAM := Color("#fff3cf")
const PAPER := Color("#fff4d8")
const RED := Color("#b02d20")
const GOLD := Color("#ffda70")
const BRASS := Color("#cda065")
const JADE := Color("#87e4ba")
const COLORS := {
	"candy": Color("#ac3f67"), "latiao": Color("#ab3820"), "peng": Color("#975519"),
	"gan": Color("#81442c"), "tang": Color("#116958"), "bing": Color("#286387"),
	"soda": Color("#246258"), "qizi": Color("#974415"), "huishou": Color("#355b64")
}
# 货架、顾客和拿在手里的货都使用同一套 11 像素小图。
const SPRITES := {
	"candy": ["...###...", "#.#www#.#", "###wrr###", "#r#rrr#r#", "###rrw###", "#.#rrr#.#", "...###..."],
	"latiao": [".#######.", ".#yyyyy#.", ".#rrrrr#.", ".#wwwrr#.", ".#rwwwr#.", ".#rrrwr#.", ".#ryryr#.", ".#ryryr#.", ".#rrrrr#.", ".#yyyyy#.", ".#######."],
	"peng": ["#########", "#ooooooo#", ".#yyyyy#.", ".#yrrry#.", ".#rwwwr#.", ".#yrrry#.", ".#yyowy#.", ".#yowoy#.", "#ooooooo#", "#########"],
	"gan": ["#########", "#rrrrrrr#", "#ywywywy#", "#o#ooo#o#", "#o#####o#", "#o#w#w#o#", "#ooyyyoo#", "#yyyyyyy#", "#rrrrrrr#", "#########"],
	"tang": [".#####.",".#www#.",".#gag#.","#gwagg#","#gwagg#","#wwwww#","#wrrrw#","#wwwww#","#ggggg#",".#####."],
	"bing": ["..###..",".#www#.","#waaaa#","#wawba#","#aawba#","#aawba#","#bbbbb#",".#####.","..#y#..","..#y#..","...#..."],
	"soda": ["..###..","..#y#..","..#a#..","..#g#..",".#wag#.","#gwggg#","#yrrry#","#ywwwy#","#ggggg#","#gaagg#",".#####."],
	"qizi": [".....####.","....#wwww#","....#w##a#","....#w##a#","...#waaaa#","..#wa####.",".#ra#.....","#rr#......","#r#.......","##........"],
	"huishou": ["..###..","..#a#..","..#a#..","..#a#..",".#waa#.","#waaaa#","#awaab#","#awabb#","#aaabb#","#abbbb#",".#####."]
}

var font: Font
var bold: Font
var icons := {}
var metrics := {}
var occupied: Array[Rect2] = []
var bubble_style := StyleBoxFlat.new()


func _init(normal: Font, strong: Font) -> void:
	font = normal
	bold = strong
	var palette := {"#": INK, "w": Color("#fffadf"), "r": Color("#e34229"), "g": Color("#258465"),
		"o": Color("#ef8c32"), "y": GOLD, "a": Color("#9be2dd"), "b": Color("#4d97bd")}
	for cat in SPRITES:
		var rows: Array = SPRITES[cat]
		var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var pixel: String = rows[y][x]
				if pixel != ".":
					image.set_pixel(x, y, palette[pixel])
		icons[cat] = ImageTexture.create_from_image(image)
	bubble_style.bg_color = Color("#fff9e9")
	bubble_style.border_color = INK
	bubble_style.set_border_width_all(1)
	bubble_style.set_corner_radius_all(3)
	bubble_style.shadow_color = Color(0.12, 0.06, 0.03, 0.38)
	bubble_style.shadow_offset = Vector2(1, 2)
	bubble_style.shadow_size = 1


func draw_product(c: Node2D, cat: String, center: Vector2, tint := Color.WHITE) -> void:
	var icon: Texture2D = icons[cat]
	c.draw_texture(icon, (center - icon.get_size() * 0.5).round(), tint)


func _width(text: String, size: int, strong := false) -> float:
	var key := "%d:%s" % [-size if strong else size, text]
	if not metrics.has(key):
		var face := bold if strong else font
		metrics[key] = ceilf(face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return metrics[key]


func _text(c: Node2D, p: Vector2, text: String, size: int, color: Color, strong := false) -> void:
	c.draw_string(bold if strong else font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _center(c: Node2D, p: Vector2, text: String, size: int, color: Color, strong := false) -> void:
	_text(c, p - Vector2(_width(text, size, strong) / 2, 0), text, size, color, strong)


func _category(id: String) -> String:
	return id.trim_prefix("shelf:")


# 优先提示开瓶，再按剩余耐心选一单；打了字母后只在匹配项里推荐，绝不锁死输入。
func _suggest(g) -> String:
	var chosen := ""
	var soonest := INF
	for id in g.targets:
		var tg: Dictionary = g.targets[id]
		if tg.disabled or not String(tg.code).begins_with(g.buffer):
			continue
		if id == "qizi":
			return id
		var kid: Dictionary = g._neediest(_category(id))
		var left := 1000.0 if kid.is_empty() else float(kid.pat)
		if left < soonest:
			chosen = id
			soonest = left
	return chosen


func draw_orders(c: Node2D, g) -> void:
	occupied.clear()
	var hint := _suggest(g)
	for id in g.targets:
		_draw_ticket(c, g, id, hint == id)
	var waiting: Array[Dictionary] = []
	for kid in g.kids:
		if kid.phase != "wait":
			continue
		waiting.append(kid)
		var head: Vector2 = g.scr(Vector2(kid.pos.x, g.kid_top(kid)))
		occupied.append(Rect2(head.x - 11, head.y + 2, 22, g.scr(kid.pos).y - head.y - 2))
	waiting.sort_custom(func(a, b): return a.pos.x > b.pos.x)
	for kid in waiting:
		_bubble(c, g, kid)


func _draw_ticket(c: Node2D, g, id: String, recommended: bool) -> void:
	var tg: Dictionary = g.targets[id]
	var cat := _category(id)
	var pin: Vector2 = g._tag_anchor(id)
	var word: String = tg.t
	var py: String = tg.p
	var typed: int = g.buffer.length() if not tg.disabled and String(tg.code).begins_with(g.buffer) else 0
	if not g.talk.is_empty() and g.talk.id == "start":
		typed = g.talk.typed.length()
	var width := maxf(59, maxf(_width(py, 11) + 14, _width(word, 13, true) + 12))
	var r := Rect2(roundf(pin.x - width / 2), pin.y - 49, width, 44)
	occupied.append(r.grow(3))
	var customer: Dictionary = g._neediest(cat)
	var urgent: bool = not customer.is_empty() and customer.pat < customer.pat_max * 0.3
	var ink: Color = COLORS[cat]
	var alpha := 0.67 if tg.disabled else 1.0
	var header := Color(RED if urgent else ink, alpha)
	var name: String = {"qizi": "开瓶", "huishou": "空瓶", "soda": "拿一瓶"}.get(id, tg.what)
	var center := Vector2(pin.x, r.position.y)
	c.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0.11, 0.05, 0.02, 0.52))
	if recommended:
		c.draw_rect(r.grow(2), GOLD)
	c.draw_rect(r, Color(PAPER, alpha))
	c.draw_rect(Rect2(r.position, Vector2(width, 13)), header)
	c.draw_rect(r, INK, false, 1)
	c.draw_colored_polygon(PackedVector2Array([pin + Vector2(-5,-5), pin + Vector2(5,-5), pin]), GOLD if recommended else INK)
	var name_width := _width(name, 10)
	draw_product(c, cat, center + Vector2(-name_width * 0.5 - 3, 6), Color(1,1,1,alpha))
	_text(c, center + Vector2(-name_width * 0.5 + 5, 10), name, 10, Color(CREAM, alpha))
	_center(c, center + Vector2(0,27), word, 13, Color(INK,alpha), true)
	# 用整串字体测量，空格只作分词；已敲部分红色，下一键加短横线。
	var base := center + Vector2(-_width(py, 11) / 2, 40)
	_pinyin(c, base, py, typed, 11, Color(INK, alpha), RED, recommended or typed > 0)


func _pinyin(c: Node2D, base: Vector2, py: String, typed: int, size: int, normal: Color, done: Color, caret: bool) -> void:
	var i := 0
	var n := 0
	while i < py.length() and (n < typed or py[i] == " "):
		if py[i] != " ":
			n += 1
		i += 1
	if i > 0:
		_text(c, base, py.left(i), size, done)
		base.x += _width(py.left(i), size)
	_text(c, base, py.substr(i), size, normal)
	if caret and i < py.length():
		c.draw_rect(Rect2(base.round() + Vector2(0, 1), Vector2(_width(py[i], size), 1)), done)


func _place_bubble(head: Vector2, size: Vector2) -> Rect2:
	var best := Rect2()
	var minimum := INF
	for up in [0, 10, 23, 36, 50]:
		for dx in [0, -8, 8, -17, 17, -26, 26, -38, 38]:
			var pos := Vector2(clampf(head.x - size.x / 2 + dx, 3, 637 - size.x), head.y - size.y - 6 - up)
			var candidate := Rect2(pos.round(), size)
			var cost := 0.0
			for block in occupied:
				cost += block.intersection(candidate.grow(2)).get_area()
			if cost == 0.0:
				return candidate
			if cost < minimum:
				best = candidate
				minimum = cost
	return best


func _bubble(c: Node2D, g, k: Dictionary) -> void:
	var head: Vector2 = g.scr(Vector2(k.pos.x, g.kid_top(k))).round()
	var labels: Array[String] = []
	var width := 40.0
	for it in k.items:
		var name: String = WordData.MARTIAN_MAP[it.cat] if k.story == "martian" else g.cat_name(it.cat)
		labels.append(name)
		width = maxf(width, 20 + _width(name, 10))
	var r := _place_bubble(head, Vector2(width, 9 + 13 * labels.size()))
	occupied.append(r)
	var tail := Vector2(clampf(head.x, r.position.x + 6, r.end.x - 6), r.end.y - 1)
	if tail.distance_to(head) > 12:
		c.draw_line(tail, head - Vector2(0, 2), INK, 3)
		c.draw_line(tail, head - Vector2(0, 2), CREAM, 1)
	bubble_style.draw(c.get_canvas_item(), r)
	var tip := tail + Vector2(clampf(head.x-tail.x, -4, 4), 5)
	var points := PackedVector2Array([tail - Vector2(4,0), tip, tail + Vector2(4,0)])
	c.draw_colored_polygon(points, Color("#fff9e9"))
	c.draw_polyline(points, INK, 1)
	for i in labels.size():
		var item: Dictionary = k.items[i]
		var line := r.position + Vector2(0, i * 13)
		var color: Color = COLORS[item.cat] if k.story != "martian" else Color("#792b8d")
		if item.state != "want":
			color = Color("#71624f")
		draw_product(c, item.cat, line + Vector2(9, 8))
		_text(c, line + Vector2(16, 12), labels[i], 10, color)
		if item.state == "done":
			c.draw_line(line + Vector2(15,8), line + Vector2(width-3,8), Color("#246258"), 1)
		elif item.state == "fetch":
			c.draw_rect(Rect2(line + Vector2(16,14), Vector2((width-20) * fposmod(g.real_t, 1.0),1)), BRASS)
	var fraction := clampf(k.pat / k.pat_max, 0, 1)
	var bar := Rect2(r.position.x + 4, r.end.y - 5, width - 8, 3)
	c.draw_rect(bar, Color("#ddceb2"))
	bar.size.x = maxf(1, roundf(bar.size.x * fraction))
	c.draw_rect(bar, Color("#39805a") if fraction > 0.5 else (Color("#dc9223") if fraction > 0.3 else RED))


# 柜台木沿：时间、当前动作、建议输入、营业额。不给空任务画四个大空框。
func draw_wood(c: Node2D) -> void:
	c.draw_rect(Rect2(0, 320, 640, 40), Color("#311d17"))
	c.draw_rect(Rect2(0, 320, 640, 3), Color("#9b552c"))
	c.draw_rect(Rect2(0, 320, 640, 1), Color("#deac68"))
	c.draw_rect(Rect2(0, 323, 640, 1), Color("#1e120e"))
	for x in [112, 285, 487]:
		c.draw_rect(Rect2(x, 327, 1, 29), Color("#7d5234"))


func draw_status(c: Node2D, g) -> void:
	var mins := 10 + int(floor(minf(g.t, g.DAY_LEN) / g.DAY_LEN * 50.0))
	_text(c, Vector2(9, 338), "8月2日", 11, GOLD, true)
	_text(c, Vector2(63, 338), "%d:%02d" % [11 + mins / 60, mins % 60], 11, CREAM)
	_text(c, Vector2(9, 352), g.wave, 10, CREAM)
	_text(c, Vector2(62, 352), "空格暂停", 9, BRASS)
	c.draw_rect(Rect2(0,320,640 * minf(g.t / g.DAY_LEN, 1),2), GOLD)
	var pending: int = g.tasks.size()
	var full: bool = pending >= g.HANDS
	var hint := _suggest(g)
	_text(c, Vector2(122, 338), "手上 %d/%d" % [pending, g.HANDS], 10, GOLD if full else BRASS)
	if pending == 0:
		_text(c, Vector2(122, 353), "接待了 %d 位客人" % g.served, 11, CREAM)
	else:
		_text(c, Vector2(181, 338), "开瓶中" if g.targets.has("qizi") else g.tasks[0].label, 11, CREAM, true)
		var queue := PackedStringArray()
		for i in range(1, pending):
			queue.append(g.tasks[i].label)
		var todo := " › ".join(queue) if not queue.is_empty() else "还可以接下一单"
		_text(c, Vector2(122, 353), todo, 10, BRASS)
	var bg := Color("#5b261f") if g.err_t > 0 or g.full_flash > 0 else Color("#192e29")
	c.draw_rect(Rect2(291, 326, 190, 31), bg)
	c.draw_rect(Rect2(291, 326, 190, 31), Color("#b69a65"), false, 1)
	if hint != "":
		var tg: Dictionary = g.targets[hint]
		var prompt: String = tg.t if tg.t == tg.what else "%s · %s" % [tg.what, tg.t]
		if g.err_t > 0:
			prompt = "敲错了，接着打"
		_center(c, Vector2(386,338), prompt, 10, CREAM)
		_pinyin(c, Vector2(386 - _width(tg.p, 13) / 2, 353), tg.p, g.buffer.length(), 13, CREAM, JADE, true)
	else:
		var msg := "等下一位客人" if pending == 0 else "正在送货…"
		if full:
			msg = "手上满啦，等一等"
		_center(c, Vector2(386, 346), msg, 11, GOLD if full else CREAM)
	_text(c, Vector2(497,338), "进账", 10, BRASS)
	_text(c, Vector2(526,339), g.yuan(int(g.money_shown)), 13, GOLD, true)
	for i in 3:
		_text(c, Vector2(590 + i * 14,338), "★", 11, GOLD if g.money_shown >= g.STARS[i] else Color("#927759"))
	if g.combo >= 2:
		_text(c, Vector2(497,353), "连击 ×%d" % g.combo, 11, GOLD if g.combo_pop > 0 else JADE, true)
	else:
		_text(c, Vector2(497,353), "接待 %d 人" % g.served, 10, CREAM)
	_text(c, Vector2(574,353), "空瓶 %d" % g.bottles_collected, 10, BRASS)


func draw_banner(c: Node2D, text: String, age: float) -> void:
	# 公告在门口上方，不占用货签和顾客的位置。
	var alpha := clampf(minf(age / 0.16, (2.2 - age) / 0.3), 0, 1)
	var width := _width(text, 12) + 20
	var r := Rect2(632 - width, roundf(8 - 4 * (1 - alpha)), width, 23)
	c.draw_rect(r, Color(INK, 0.92 * alpha))
	c.draw_rect(r, Color(GOLD, alpha), false, 1)
	_center(c, r.get_center() + Vector2(0,4), text, 12, Color(GOLD, alpha))


func draw_start(c: Node2D, goal: String, price: String) -> void:
	c.draw_rect(Rect2(0,0,640,360), Color(0.12,0.05,0.01,0.2))
	c.draw_rect(Rect2(0,232,640,128), Color(0.13,0.06,0.02,0.93))
	c.draw_rect(Rect2(0,232,640,2), BRASS)
	_text(c, Vector2(32,260), "2008 年 8 月 2 日    星期六     距离开幕式还有 6 天", 12, GOLD)
	_text(c, Vector2(32,297), "第一天　开张啦！", 24, CREAM, true)
	_text(c, Vector2(32,329), "我的心愿：%s  /  %s" % [goal, price], 12, JADE)
	_text(c, Vector2(472,329), "按空格开门  ▶", 14, GOLD)


func draw_pause(c: Node2D) -> void:
	c.draw_rect(Rect2(0,0,640,360), Color(0.1,0.05,0.01,0.62))
	var r := Rect2(154,105,332,150)
	c.draw_rect(r, PAPER)
	c.draw_rect(r, INK, false, 2)
	c.draw_rect(r.grow(-5), BRASS, false, 1)
	_center(c, Vector2(320,140), "歇会儿", 20, INK, true)
	_center(c, Vector2(320,166), "看货签敲拼音，敲完自动送货。", 12, INK)
	_center(c, Vector2(320,186), "退格删一字母，Esc 清空。", 12, INK)
	_center(c, Vector2(320,228), "按空格继续看店  ▶", 13, RED, true)
