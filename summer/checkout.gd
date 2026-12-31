extends RefCounted
## 两步卖货收银独立插件（超市模拟器毛角价码流）
## 第 1 步：货架敲拼音拿货；第 2 步：货递到顾客面前后，顾客头顶变毛角价码（如 1.5），
## 敲对应数字+小数点收钱，头顶变笑脸出门。与货架 a-z 拼音输入完全隔离、零撞键。

var typed := ""
var error_age := 0.0


static func price_code(jiao: int) -> String:
	return "%.1f" % (float(jiao) / 10.0)


func reset() -> void:
	typed = ""
	error_age = 0.0


func tick(sim, dt: float) -> void:
	if error_age > 0.0:
		error_age = maxf(0.0, error_age - dt)
	for k in sim.kids:
		if k.get("smile", 0.0) > 0.0:
			k.smile = maxf(0.0, k.smile - dt)
	if typed != "" and matching_payers(sim, typed).is_empty():
		typed = ""


func begin_pay(sim, k: Dictionary, product: String) -> void:
	if k.paid:
		return
	var jiao: int = 25 if k.get("soggy", false) else int(sim.PRICES.get(product, 10))
	k.phase = "pay"
	k.reserved = true
	k.pay_product = product
	k.pay_jiao = jiao
	k.pay_code = price_code(jiao)
	var min_pat: float = 14.0 if sim.second else float(sim.pacing.cfg().收钱阶段最少耐心_秒)
	k.pat = maxf(float(k.pat), min_pat)
	k.limit = maxf(float(k.limit), min_pat)
	if sim.host and sim.host.has_node("../Sound"):
		sim.host.snd.play("pop")


func payers(sim) -> Array:
	var out: Array = []
	for k in sim.kids:
		if k.phase == "pay":
			out.append(k)
	out.sort_custom(func(a, b): return a.pat < b.pat if a.pat != b.pat else a.id < b.id)
	return out


func matching_payers(sim, prefix: String) -> Array:
	var out: Array = []
	for k in payers(sim):
		if String(k.get("pay_code", "")).begins_with(prefix):
			out.append(k)
	return out


func _key_to_char(code: int) -> String:
	if code >= KEY_0 and code <= KEY_9:
		return str(code - KEY_0)
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return str(code - KEY_KP_0)
	if code == KEY_PERIOD or code == KEY_KP_PERIOD:
		return "."
	return ""


func input_key(sim, code: int) -> bool:
	var list := payers(sim)
	if list.is_empty():
		return false
	if code == KEY_ESCAPE and typed != "":
		typed = ""
		error_age = 0.0
		return true
	if code == KEY_BACKSPACE and typed != "":
		typed = typed.left(-1)
		error_age = 0.0
		return true
	var ch := _key_to_char(code)
	if ch == "":
		return false
	var next := typed + ch
	var found := matching_payers(sim, next)
	if found.is_empty():
		# 允许直接重新起手敲另一位客人的首位数字，避免卡死
		var restart := matching_payers(sim, ch)
		if not restart.is_empty():
			next = ch
			found = restart
		else:
			error_age = 0.22
			sim.errors += 1
			sim.combo = 0
			if sim.host.audio20.modern:
				sim.host.audio20.miss()
			else:
				sim.host.snd.play("miss")
			return true
	typed = next
	error_age = 0.0
	sim.hits += 1
	sim.host.snd.key()
	var target: Dictionary = found[0]
	if String(target.pay_code) == typed:
		typed = ""
		target.smile = 0.85
		sim.combo += 1
		sim.max_combo = maxi(sim.combo, sim.max_combo)
		sim.sell(target, String(target.pay_product))
	return true


func draw(d, used: Array) -> void:
	for k in payers(d.sim):
		_draw_price_bubble(d, k, used)
	for k in d.sim.kids:
		if k.get("smile", 0.0) > 0.0:
			_draw_smile(d, k)


func _draw_price_bubble(d, k: Dictionary, used: Array) -> void:
	var code: String = String(k.get("pay_code", "1.0"))
	var active := typed != "" and code.begins_with(typed)
	var first_waiting: bool = payers(d.sim)[0].id == k.id
	var scale_up: bool = active or (typed == "" and first_waiting)
	var w := 64 if active else (56 if scale_up else 48)
	var h := 34 if active else (29 if scale_up else 26)
	var ht: float = d.height28(k) * clampf(0.78 + (k.pos.y - 152.0) * 0.00185, 0.78, 1.05)
	var lift := 4.0 if active else (2.0 * sin(d.age * 7.0) if scale_up else 0.0)
	var anchor: Vector2 = (k.pos - Vector2(0, ht + 8.0 + lift)).round()
	var x := clampi(roundi(anchor.x - w * 0.5), 4, 636 - w)
	var y := clampi(roundi(anchor.y - h), 36, 326 - h)
	var rr := Rect2(x, y, w, h)
	used.append(rr)
	d.card_rects.append(rr)

	var rim := Color("ff6c52") if (active and error_age > 0.0) else (Color("ffd15b") if active else (Color("f09a36") if scale_up else Color("402018")))
	var fill := Color("3b241d") if active else Color("fff4d4")
	var ratio := clampf(float(k.pat) / maxf(1.0, float(k.limit)), 0.0, 1.0)
	var bar_col := Color("cb3823") if ratio < 0.35 else (Color("dc7621") if ratio < 0.55 else Color("368561"))

	d.feedback.round49(d, x + 1, y + 2, w, h, 5, Color(0.12, 0.04, 0.02, 0.45))
	d.feedback.round49(d, x, y, w, h, 5, rim)
	d.feedback.round49(d, x + 2, y + 2, w - 4, h - 4, 3, fill)

	# 气泡尖角指向顾客
	var tip := clampi(roundi(anchor.x), x + 8, x + w - 8)
	for i in 5:
		d.rect(tip - 4 + i, y + h - 1 + i, 9 - 2 * i, 1, rim)
		if i < 4:
			d.rect(tip - 3 + i, y + h - 2 + i, 7 - 2 * i, 1, fill)

	var fsize := 18 if active else (15 if scale_up else 14)
	var label := "¥" + code
	var start_x := roundf(x + (w - d.wide(label, fsize)) * 0.5)
	var base_y := y + (22 if active else (19 if scale_up else 17))
	var yen_col := Color("ffce65") if active else Color("c04826")
	d.txt(start_x, base_y, "¥", fsize, yen_col)
	var cx: float = start_x + float(d.wide("¥", fsize))
	for i in code.length():
		var ch := code[i]
		var done_ch := active and i < typed.length()
		var col := Color("ffda6b") if done_ch else (Color("fff8e5") if active else Color("302026"))
		if done_ch:
			d.rect(cx - 1, base_y - fsize + 4, d.wide(ch, fsize) + 2, fsize - 2, Color("6c4223"))
		d.txt(cx, base_y, ch, fsize, col)
		cx += d.wide(ch, fsize)

	# 底部耐心条
	d.rect(x + 5, y + h - 6, w - 10, 3, Color("6a4e3f") if active else Color("dbb982"))
	d.rect(x + 5, y + h - 6, ceilf((w - 10) * ratio), 3, bar_col)


func _draw_smile(d, k: Dictionary) -> void:
	var t_left: float = k.smile
	var pop := smoothstep(0.0, 0.16, 0.85 - t_left)
	var fade := clampf(t_left / 0.22, 0.0, 1.0)
	var ht: float = d.height28(k) * clampf(0.78 + (k.pos.y - 152.0) * 0.00185, 0.78, 1.05)
	var p: Vector2 = k.pos - Vector2(0, ht + 16.0 + (1.0 - t_left / 0.85) * 8.0)
	var x := roundf(p.x)
	var y := roundf(p.y - absf(sin(pop * PI)) * 3.0)
	var coal := Color(0.18, 0.12, 0.14, fade)
	var gold := Color(1.0, 0.84, 0.34, fade)
	var blush := Color(0.95, 0.48, 0.42, fade * 0.85)
	d.feedback.round49(d, x - 13, y - 12, 26, 24, 6, coal)
	d.feedback.round49(d, x - 12, y - 11, 24, 22, 5, gold)
	# 弯弯笑眼 ^ ^
	for side in [-1, 1]:
		var ex: float = x + float(side) * 5.0
		d.rect(ex - 2, y - 2, 2, 2, coal)
		d.rect(ex, y - 4, 2, 2, coal)
		d.rect(ex + 2, y - 2, 2, 2, coal)
		d.rect(ex - 1, y + 1, 3, 2, blush)
	# 开心大笑嘴 ◡
	d.rect(x - 4, y + 2, 2, 2, coal)
	d.rect(x - 2, y + 4, 5, 2, coal)
	d.rect(x + 3, y + 2, 2, 2, coal)
