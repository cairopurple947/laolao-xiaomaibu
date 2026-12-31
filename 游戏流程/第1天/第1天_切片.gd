extends Node2D
## 第一天（8月2日 · 开张）：把老网页版 shift 那一套搬到 构图参考 的斜俯视美术上——
## 字挂在货架/冰柜/汽水筐上、敲到哪红到哪；边走边敲，手上排四件事；连击、飘字、敲完弹一下；
## 开门牌 → 姥姥一句一句教 → 上课/下课/放学三拨 → 收摊卡（星一颗颗亮）；八音盒和回声。
## 白天只有货架六样＋玻璃瓶汽水（拿/起子/回收空瓶），干脆面小孩拆卡、后半段火星文小孩加 QQ。
## 调试：-- --bot 自动敲完一天打印账；-- --shot 边自动敲边截图；--speed=N 加速。

const NIGHT_SCENE := "res://游戏流程/第1天/第1天_晚上电脑.tscn"
const ART := "res://素材和底层/美术_第一天/"
const PPL := "res://素材和底层/人物_缩小/"
const PPL_BIG := "res://素材和底层/人物_缩小/大店/"   # 店拉远以后人按 2/3 缩好的
const CHR := "res://素材和底层/人物_第一天/"
const FUSION := "res://素材和底层/字体/fusion.woff2"
const ShopDisplay := preload("res://游戏流程/第1天/第1天_气泡.gd")
const SndScript := preload("res://游戏流程/第1天/第1天_声音.gd")

const DAY_LEN := 150.0
const HANDS := 4
const SPEED := 150.0
const KID_SPEED := 95.0
const STRIDE := 30.0          # 我一步走多远（像素）
const KID_STRIDE := 24.0
# 店拉远了（最终_640：老构图缩到 2/3 摆在中间，四周补了墙、货架、杂物）。
# 走路、站位这些还按老构图的坐标算，画的时候整层 world 缩 2/3 挪过去；字和底栏按屏幕坐标画，不跟着缩
const CAM_S := 2.0 / 3.0
const CAM_O := Vector2(160, 35)
const HOME_X := 300.0
const STARS: Array[int] = [180, 320, 460]
const SLOT_X: Array[float] = [369.0, 287.0, 205.0, 123.0]
const DOOR := Vector2(615, 232)
const LINGER := Vector2(480, 292)
# 地上：汽水筐在左下角木箱右边。要汽水的小孩直接走到筐边等，我在筐边拿、开、递；
# 喝完的空瓶就搁筐上，敲「回收」当场收进筐里，不用再跑一趟。
# 柜台左头是杂志架堵着的，我从柜台后面顺着走过杂志架，从它左边那条缝下到地上（都是老构图坐标）
const FLOOR_Y := 385.0                     # 脚在这个高度以上算在柜台后面（老构图坐标）
const ENTRY_X := -24.0                     # 屏幕 x≈144：杂志架左边那条缝
const CORNER1 := Vector2(-24.0, 400.0)     # 屏幕 (144,302)：从缝里下来落到地上
const SODA_STAND := Vector2(-12.0, 406.5)  # 屏幕 (152,306)：站在汽水筐右前边
const SODA_SPOTS: Array[Vector2] = [Vector2(25.0, 418.0), Vector2(88.0, 424.0)]  # 要汽水的小孩站筐边：屏幕 (137,316)/(161,318)
const CRATE_BOTTLE := Vector2(-48.0, 379.0)  # 空瓶搁筐上的位置：屏幕 (128,288)
const CATS: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
const SHELF_X := {"candy": 70.0, "latiao": 135.0, "peng": 200.0, "gan": 265.0, "tang": 330.0, "bing": 372.0}
# 字牌钉在各自的货架上，饮料、起子和回收分开放；都是屏幕坐标。
const TAG_AT := {
	"candy": Vector2(55, 148), "latiao": Vector2(117, 94), "peng": Vector2(180, 135),
	"gan": Vector2(235, 72), "tang": Vector2(341, 61), "bing": Vector2(469, 93),
	"soda": Vector2(65, 221), "qizi": Vector2(138, 212), "huishou": Vector2(65, 295),
}
const SHOUTS := {
	"candy": "要能吹泡泡的", "latiao": "五毛一包的！", "peng": "要带贴纸的", "gan": "有卡的那种！",
	"bing": "热死啦——", "tang": "要冰的！", "soda": "汽水！玻璃瓶那种！",
}
const C_INK := Color("#5a2e16")
const C_RED := Color("#b8282c")
const C_GREY := Color("#8a7a60")
const C_GOLD := Color("#ffd75a")
const C_CREAM := Color("#fff3d0")
const C_BAD := Color("#ff6a5a")
const C_GREEN := Color("#2a7a3a")
const C_TEAL := Color("#6fd6c8")

# ---- 美术 ----
var tex_bg_room: Texture2D   # 分层/bg_empty.png  空屋子（墙、地、门）
var layers: Array = []       # 分层/layers.json：{tex, wall, bottom} 每件道具一张透明图
var tex_bottle: Texture2D
var tex_me: Texture2D
var tex_me_walk: Array[Texture2D] = []   # 走路循环 8 帧（3212 出的）
var tex_grandma: Texture2D
var tex_kids: Array[Texture2D] = []
var tex_faces := {}
var f_hei: Font
var f_hei_b: Font
var f_mono: Font
var f_mono_b: Font
var f_kai: Font
var display: ShopDisplay
var resting := false
var hand_anim := 0.0

var world: Node2D
var tags: Node2D
var hud: Node2D
var over: Node2D
var snd: Node

# ---- 一天的状态 ----
var phase := "card"          # card / play / result
var t := 0.0                 # 开门后过了几秒（对话时停）
var real_t := 0.0
var ev := {}                 # 时间线上已经发生过的事
var wave := "开门"
var spawn_cd := 0.0
var kid_seq := 0
var kids: Array[Dictionary] = []
var bottles: Array[Dictionary] = []     # 筐上的空瓶 {pos, claimed}
var tasks: Array[Dictionary] = []
var targets := {}            # id → {t, p, code, what, disabled, why}
var station := {}            # 货架上正挂着的词（没人要时先收着）
var used_words := {}
var buffer := ""
var pos := Vector2.ZERO       # 我的脚（老构图坐标，开张时站在柜台后）
var path: Array[Vector2] = []  # 去下一件事的拐点
var path_goal := Vector2.ZERO
var facing := 1              # 1 朝左（图本来的方向）/ -1 朝右
var walking := false
var step_phase := 0.0          # 脚步相位：跟着走过的像素走，不走不动
var carry := ""              # 手上拿的：品类 / soda / soda_open / bottles
var carry_n := 0
var soda_taught := false
var bottle_taught := false

var served := 0
var missed := 0
var sales := 0
var bottles_collected := 0
var hits := 0
var misses := 0
var combo := 0
var max_combo := 0
var money_shown := 0.0
var combo_pop := 0.0
var err_t := 0.0
var full_flash := 0.0
var why_cd := 0.0
var last_clock := -1

var floats: Array[Dictionary] = []
var ghosts: Array[Dictionary] = []
var flies: Array[Dictionary] = []
var puffs: Array[Dictionary] = []
var banner := {}

var talk := {}
var talk_queue: Array[Dictionary] = []
var talk_age := 0.0

var result := {}
var result_t := 0.0

# ---- 调试 ----
var bot := false
var shot := false
var bot_cd := 0.0
var bot_gap := 0.25         # --cps=N：bot 一秒敲几个字母
var shots_done := {}


# ============================================================
func _ready() -> void:
	GameLedger.ensure_standalone_mock(1, 20, 0)
	GameLedger.set_meta("day1_martian_qq", false)
	pos = Vector2(HOME_X, foot_y(HOME_X))
	var args := OS.get_cmdline_user_args()
	shot = "--shot" in args
	bot = shot or "--bot" in args
	for a in args:
		if a.begins_with("--cps="):
			bot_gap = 1.0 / float(a.substr(6))
		if a.begins_with("--speed="):
			Engine.time_scale = float(a.substr(8))

	tex_bg_room = load(ART + "分层/bg_empty.png")
	_load_layers()
	tex_bottle = load(CHR + "bottle_hand.png")
	tex_me = load(PPL_BIG + "me.png")
	for i in 8:
		tex_me_walk.append(load(PPL_BIG + "me_walk%d.png" % i))
	tex_grandma = load(PPL + "grandma.png")
	for i in 8:
		tex_kids.append(load(PPL_BIG + "walk%d.png" % i))
	tex_kids.append(load(PPL_BIG + "martian.png"))   # 8：火星文小孩（非主流）
	tex_faces[0] = load(PPL + "walk0_face.png")
	tex_faces[1] = load(PPL + "walk1_face.png")
	tex_faces[2] = load(PPL_BIG + "martian_face.png")

	var fusion: Font = load(FUSION)
	# 直接用像素字体 fusion，不再优先系统字体
	f_hei = fusion
	f_hei_b = _bold(fusion)
	f_mono = fusion
	f_mono_b = _bold(fusion)
	f_kai = fusion

	display = ShopDisplay.new(f_hei, f_hei_b)

	world = _layer_node(0, _draw_world)
	world.position = CAM_O
	world.scale = Vector2(CAM_S, CAM_S)
	# dither 着色器已移除，直接点阵渲染
	tags = _layer_node(2, _draw_tags)
	hud = _layer_node(3, _draw_hud)
	over = _layer_node(4, _draw_over)

	snd = SndScript.new()
	add_child(snd)
	# 从妈妈的心愿直接进第一单，F6 单跑和截图模式仍保留开门牌。
	if GameLedger.started_from_flow and not shot:
		_space()


func _bold(base: Font) -> Font:
	var v := FontVariation.new()
	v.base_font = base
	v.variation_embolden = 0.9
	return v


func _layer_node(layer: int, painter: Callable) -> Node2D:
	var n := Node2D.new()
	if layer == 0:
		add_child(n)
	else:
		var cl := CanvasLayer.new()
		cl.layer = layer
		add_child(cl)
		cl.add_child(n)
	n.draw.connect(painter)
	return n


# ============================================================
# 几何
# 我脚的线（老构图坐标）：验收图上我的脚 (363,148) 落在柜台上，顺着底图柜台斜度推出来
func foot_y(x: float) -> float:
	return 169.5 - 0.406 * (x - 304.5)


# 小孩站在柜台前地上（老构图坐标）：柜台前脸底边再往下一截
func kid_foot_y(x: float) -> float:
	return 399.3 - 0.405 * x


# 台面搁瓶子的线（老构图坐标）
func top_mid(x: float) -> float:
	return 321.3 - 0.405 * x


func slot_pos(slot: int) -> Vector2:
	return Vector2(SLOT_X[slot], kid_foot_y(SLOT_X[slot]))


func feet() -> Vector2:
	return pos


# 在柜台后面（还是站在店堂地上）
func _on_counter(p: Vector2) -> bool:
	return p.y < FLOOR_Y


# 柜台后面 ↔ 店堂地上：顺着台面走到柜台左头，绕下去（回来倒过来）
func _route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _on_counter(from) == _on_counter(to):
		out.append(to)
	elif _on_counter(from):
		out.append(Vector2(ENTRY_X, foot_y(ENTRY_X)))
		out.append(CORNER1)
		out.append(to)
	else:
		out.append(CORNER1)
		out.append(Vector2(ENTRY_X, foot_y(ENTRY_X)))
		out.append(to)
	return out


func kid_scale(k: Dictionary) -> float:
	return 0.9 + 0.1 * clampf((k.pos.y - 248.0) / 60.0, 0.0, 1.0)


# 老构图坐标 → 屏幕坐标
func scr(p: Vector2) -> Vector2:
	return CAM_O + p * CAM_S


# 缩好的图在老构图坐标里有多大（world 整层缩 2/3，按这个大小画回来正好一像素对一像素）
func big(tex: Texture2D) -> Vector2:
	return tex.get_size() / CAM_S


func _blit(c: Node2D, tex: Texture2D, pos: Vector2, mod := Color.WHITE) -> void:
	c.draw_texture_rect(tex, Rect2(pos, big(tex)), false, mod)


func kid_top(k: Dictionary) -> float:
	var tex: Texture2D = tex_kids[k.spr]
	return k.pos.y - big(tex).y * kid_scale(k)


func yuan(jiao: int) -> String:
	if jiao % 10 == 0:
		return "%d元" % (jiao / 10)
	return "%.1f元" % (jiao / 10.0)


func cat_name(cat: String) -> String:
	if cat == "soda":
		return "汽水"
	return WordData.CATEGORY_META[cat]["name"]


# ============================================================
func _process(delta: float) -> void:
	if resting:
		return
	real_t += delta
	if phase == "play":
		if talk.is_empty():
			_step(delta)
		else:
			talk_age += delta
	elif phase == "result":
		_result_tick(delta)
	_fx_tick(delta)
	if bot:
		_bot_tick(delta)
	if shot:
		_shot_check()
	world.queue_redraw()
	tags.queue_redraw()
	hud.queue_redraw()
	over.queue_redraw()





func _step(dt: float) -> void:
	t += dt
	_timeline(dt)
	_kids_tick(dt)
	_tasks_tick(dt)
	_sync()
	if t >= DAY_LEN - 5.0 and int(t) != last_clock:
		last_clock = int(t)
		snd.play("clock")
	if t >= DAY_LEN:
		_finish()


# ---------- 时间线 ----------
func _timeline(dt: float) -> void:
	if _once("teach2", t >= 7.0):
		_spawn({"cats": ["bing"], "pat": 60.0, "story": "teach"})
	if _once("wave1", t >= 15.0):
		_banner("课间十分钟，来客啦！")
	if not ev.has("soda_kid") and t >= 28.0 and _free_slot() >= 0:
		ev["soda_kid"] = true
		_spawn({"cats": ["soda"], "pat": 60.0, "story": "soda", "spr": 3})
	if not ev.has("card_kid") and t >= 44.0 and _free_slot() >= 0:
		ev["card_kid"] = true
		_spawn({"cats": ["gan"], "pat": 50.0, "story": "card", "spr": 1})
	if _once("class", t >= 62.0):
		snd.play("bell")
		_banner("叮铃铃！上课啦")
		var fled := false
		for k in kids:
			if k.phase in ["in", "wait"] and k.story != "card":
				missed += 1
				_leave(k, false)
				fled = true
		if fled:
			_float("没买上的都跑回去上课了", Vector2(470, 200), "small")
	if not ev.has("martian") and t >= 65.0 and _free_slot() >= 0:
		ev["martian"] = true
		_spawn({"cats": [CATS[randi() % CATS.size()]], "pat": 60.0, "story": "martian", "spr": 8})
	if _once("recess", t >= 77.0):
		snd.play("bell")
		_banner("下课啦，柜台前见！")
	if _once("rush", t >= 112.0):
		_banner("放学了！抓点紧")

	if t < 15.0:
		wave = "开门"
	elif t < 62.0:
		wave = "课间"
	elif t < 77.0:
		wave = "上课了"
	elif t < 112.0:
		wave = "下课"
	else:
		wave = "放学"
	snd.set_mood("rush" if t >= 77.0 else "class")

	var every := 0.0
	var cap := 0
	var soda_p := 0.0
	match wave:
		"课间":
			every = 4.5
			cap = 2
			soda_p = 0.15 if soda_taught else 0.0
		"下课":
			every = 3.2
			cap = 3
			soda_p = 0.25
		"放学":
			every = 2.4
			cap = 3
			soda_p = 0.25
	if every == 0.0 or t > DAY_LEN - 6.0:
		return
	spawn_cd -= dt
	if spawn_cd > 0.0:
		return
	var present := 0
	for k in kids:
		if k.story == "" and k.phase in ["in", "wait", "drink"]:
			present += 1
	if present >= cap or _free_slot() < 0:
		return
	spawn_cd = every
	var cats: Array = []
	if randf() < soda_p:
		cats = ["soda"]
	else:
		var pool := CATS.duplicate()
		pool.shuffle()
		cats = [pool[0]]
		if wave != "课间" and randf() < 0.3:
			cats.append(pool[1])
	var pat := 25.0 + 4.0 * cats.size() + (10.0 if "soda" in cats else 0.0)
	if wave == "放学":
		pat *= 0.85
	_spawn({"cats": cats, "pat": pat})


func _once(key: String, cond: bool) -> bool:
	if cond and not ev.has(key):
		ev[key] = true
		return true
	return false


# ---------- 小孩 ----------
func _free_slot() -> int:
	var free: Array[int] = []
	for s in SLOT_X.size():
		var taken := false
		for k in kids:
			if k.slot == s and k.phase in ["in", "wait", "drink"]:
				taken = true
		if not taken:
			free.append(s)
	if free.is_empty():
		return -1
	return free[randi() % free.size()]


func _spawn(o: Dictionary) -> void:
	var slot := _free_slot()
	if slot < 0:
		return
	kid_seq += 1
	var items: Array[Dictionary] = []
	for c in o.cats:
		items.append({"cat": c, "state": "want"})
	# 店里已经有的那张脸不再挑，人多了不会俩一模一样的挨着站
	var free_spr: Array[int] = []
	for i in range(2, 8):
		if not kids.any(func(x: Dictionary) -> bool: return x.spr == i):
			free_spr.append(i)
	var spr: int = o.get("spr", free_spr.pick_random() if not free_spr.is_empty() else 2 + randi() % 6)
	# 要汽水的直接走到筐边等，不到柜台前排队；筐边两个位置都有人了才回柜台
	var goal: Vector2 = slot_pos(slot)
	if items.any(func(it: Dictionary) -> bool: return it.cat == "soda"):
		for sp in SODA_SPOTS:
			if not kids.any(func(x: Dictionary) -> bool: return x.goal == sp and x.phase in ["in", "wait", "drink"]):
				goal = sp
				break
	var k := {
		"id": kid_seq, "spr": spr, "pos": DOOR, "goal": goal, "phase": "in", "slot": slot,
		"items": items, "pat": o.pat, "pat_max": o.pat, "story": o.get("story", ""),
		"shout": "", "shout_t": 0.0, "mad": false, "happy": false, "drink_t": 0.0,
		"linger_t": 0.0, "step": 0.0, "face": 1, "alpha": 0.0, "card": false,
	}
	if k.story == "" and randf() < 0.34:
		k.shout = SHOUTS[o.cats[0]]
	kids.append(k)
	snd.play("door")


func _kids_tick(dt: float) -> void:
	for k in kids.duplicate():
		match k.phase:
			"in":
				if _walk_kid(k, dt):
					k.phase = "wait"
					k.shout_t = 0.7
					_arrived(k)
			"wait":
				k.pat -= dt
				if k.shout != "" and k.shout_t > 0.0:
					k.shout_t -= dt
					if k.shout_t <= 0.0:
						_float(k.shout, Vector2(538, 294), "small", false)
				var frac: float = k.pat / k.pat_max
				if frac < 0.3 and not k.mad:
					k.mad = true
					snd.play("huff")
				if k.pat <= 0.0:
					missed += 1
					if k.story == "card":
						k.phase = "linger"
						k.goal = LINGER
						_float("书包里还有一包！", k.pos + Vector2(0, -110), "small")
						continue
					if k.story == "martian":
						# 即便漏单，也要接上晚上的 QQ；不补发销售额。
						_say("martian_late", "火星文小孩", "快仩課啦！QQ 號寫紙條仩了，晚仩找莪！", tex_faces[2], "晚上见", "wan shang jian", _add_friend)
					_float("等不及，走了", Vector2(k.pos.x, kid_top(k) - 8), "bad")
					snd.play("leave")
					_leave(k, false)
			"drink":
				k.drink_t -= dt
				if k.drink_t <= 0.0:
					# 汽水就在筐边喝，空瓶顺手搁回筐上，我就在旁边不用再跑一趟
					if k.story != "martian":
						bottles.append({"pos": CRATE_BOTTLE, "claimed": false})
					snd.play("clink")
					_leave(k, true)
					_sync()
					if not bottle_taught:
						bottle_taught = true
						_say("bottle", "姥姥", "喝完的空瓶搁筐上了，敲「回收」就地收进空瓶筐，一个退一毛。", tex_grandma, "好嘞", "hao lei")
			"linger":
				if k.pos.distance_to(k.goal) > 1.0:
					_walk_kid(k, dt)
				else:
					k.linger_t += dt
					k.face = 1
					if k.linger_t > 0.6 and _once("card_open%d" % k.id, true):
						_float("撕开卡包……", Vector2(k.pos.x, kid_top(k) - 6), "small")
					if k.linger_t > 2.0 and _once("card_show%d" % k.id, true):
						k.card = true
						_float("又是鲁智深！武松呢？", Vector2(k.pos.x, kid_top(k) - 6), "small")
					if k.linger_t > 4.5:
						k.goal = DOOR
						k.phase = "out"
			"out":
				if _walk_kid(k, dt):
					kids.erase(k)
		if not _kid_moving(k):
			k.step = _settle(k.step, dt)
		# 门口淡入淡出
		var d: float = k.pos.distance_to(DOOR)
		k.alpha = clampf(d / 40.0, 0.0, 1.0) if k.phase in ["in", "out"] else 1.0


func _walk_kid(k: Dictionary, dt: float) -> bool:
	var to: Vector2 = k.goal - k.pos
	var step := minf(KID_SPEED * dt, to.length())
	k.step += step / KID_STRIDE
	if absf(to.x) > 0.5:
		k.face = 1 if to.x < 0.0 else -1
	k.pos += to.normalized() * step
	return k.pos.distance_to(k.goal) < 0.5


func _arrived(k: Dictionary) -> void:
	_sync()
	if k.story == "soda" and not soda_taught:
		soda_taught = true
		_say("soda", "姥姥", "要汽水的：先敲筐上的「汽水」拿一瓶，再敲「起子」撬开递过去。", tex_grandma, "明白", "ming bai")
	elif k.story == "martian":
		_say("martian0", "火星文小孩", WordData.MARTIAN_MAP[k.items[0].cat] + "！！", tex_faces[2], "好嘞", "hao lei")
		_say("martian1", "姥姥", "这孩子说话怎么跟电报似的……你看得懂？", tex_grandma, "看得懂", "kan de dong")


func _kid_moving(k: Dictionary) -> bool:
	return k.phase in ["in", "out", "linger"] and k.pos.distance_to(k.goal) > 0.5


# 停下来时把这一步走完，脚落了地再站住
func _settle(ph: float, dt: float) -> float:
	if fposmod(ph, 1.0) < 0.001:
		return ph
	return minf(ceilf(ph), ph + dt * 5.0)


# 一张站着的图走起来：一步一起一落、身子左右换着歪一点、落地压一下；站着就慢慢喘气
# 返回 y（往上为负）、rot（弧度）、sx、sy
func _gait(ph: float, lift: float, lean: float, breath: float) -> Dictionary:
	var f := fposmod(ph, 1.0)
	var up := sin(f * PI)
	var side := 1.0 if fposmod(ph, 2.0) < 1.0 else -1.0
	if f < 0.001:
		var b := sin(breath) if breath != 0.0 else 0.0
		return {"y": 0.0, "rot": 0.0, "sx": 1.0 - b * 0.006, "sy": 1.0 + b * 0.012}
	return {"y": -up * lift, "rot": side * up * lean, "sx": 1.0 + (1.0 - up) * 0.02, "sy": 1.0 + up * 0.03 - (1.0 - up) * 0.02}


func _leave(k: Dictionary, happy: bool) -> void:
	k.happy = happy
	k.phase = "out"
	k.goal = DOOR


func _add_friend() -> void:
	GameLedger.set_meta("day1_martian_qq", true)
	snd.play("message")
	_banner("QQ 好友  +1    晚上见！")


func _paid_check(k: Dictionary) -> void:
	for it in k.items:
		if it.state != "done":
			return
	var price := 0
	var has_soda := false
	for it in k.items:
		price += int(WordData.CATEGORY_META[it.cat]["price"])
		has_soda = has_soda or it.cat == "soda"
	sales += price
	served += 1
	var receipt := scr(k.pos) + Vector2(0, 4)
	_float("+" + yuan(price), receipt, "gold", false)
	snd.play("coin")
	k.happy = true
	if has_soda:
		k.phase = "drink"
		k.drink_t = 2.2
	elif k.story == "card":
		k.phase = "linger"
		k.goal = LINGER
	elif k.story == "martian":
		k.phase = "drink"
		k.drink_t = 99.0
		var added := func() -> void:
			_add_friend()
			_leave(k, true)
		_say("martian2", "火星文小孩", "伱嫃看嘚慬？莪們癍嘟這庅咑芓，這叫吙煋玟！", tex_faces[2], "火星文", "huo xing wen")
		_say("martian3", "火星文小孩", "伱昰姥姥傢嘚外孫吧？莪兲兲茬對媔仩暑期癍。", tex_faces[2], "对呀", "dui ya")
		_say("martian4", "火星文小孩", "伱洧QQ嗎？莪空間裏洧閃閃嘚芓，伱徕看！", tex_faces[2], "有啊", "you a")
		_say("martian5", "火星文小孩", "晚仩伽莪，莪敎伱咑吙煋玟！886～", tex_faces[2], "晚上见", "wan shang jian", added)
	else:
		_leave(k, true)


func _item(k: Dictionary, cat: String, state: String) -> Dictionary:
	for it in k.items:
		if it.cat == cat and it.state == state:
			return it
	return {}


func _neediest(cat: String, state: String = "want") -> Dictionary:
	var best := {}
	for k in kids:
		if k.phase != "wait" or _item(k, cat, state).is_empty():
			continue
		if best.is_empty() or k.pat < best.pat:
			best = k
	return best


# ---------- 手上的事 ----------
func _tasks_tick(dt: float) -> void:
	var goal := Vector2(-1, -1)
	var acting := false
	if not tasks.is_empty():
		var task: Dictionary = tasks[0]
		var st: Dictionary = task.steps[0]
		if st.get("wait", false):
			# 上课铃响，等开瓶的孩子也可能已走。别让无人认领的起子堵住整条队。
			if task.order.kid.phase != "wait" and _neediest("soda").is_empty():
				tasks.pop_front()
				carry = ""
				_sync()
			goal = pos
		else:
			var tp: Vector2 = st.to.call()
			# 哨兵是 (-1,-1)：筐边这些地儿在老构图里 x 是负数，不能拿 x 判
			if tp.y >= 0.0:
				goal = tp
				acting = true
			else:
				goal = pos
	if not acting:
		path.clear()
	elif path.is_empty() or path_goal.distance_to(goal) > 2.0:
		if pos.distance_to(goal) > 1.0:
			path = _route(pos, goal)
			path_goal = goal
		else:
			path.clear()
	walking = not path.is_empty()
	if walking:
		var wp: Vector2 = path[0]
		var d := wp - pos
		var dist := d.length()
		if dist <= 1.0:
			pos = wp
			path.pop_front()
		else:
			if absf(d.x) > 0.5:
				facing = 1 if d.x < 0.0 else -1
			var mv := minf(dist, SPEED * dt)
			pos += d / dist * mv
			step_phase += mv / STRIDE
	else:
		step_phase = _settle(step_phase, dt)
	if not walking and acting and pos.distance_to(goal) <= 1.0:
		var task: Dictionary = tasks[0]
		var st: Dictionary = task.steps.pop_front()
		path.clear()
		st.act.call()
		if task.steps.is_empty():
			tasks.pop_front()
		_sync()
	elif not walking and tasks.is_empty():
		facing = 1


func _complete(id: String) -> void:
	var tg: Dictionary = targets[id]
	combo += 1
	max_combo = maxi(max_combo, combo)
	combo_pop = 0.2
	ghosts.append({"t": tg.t, "pos": _tag_anchor(id), "age": 0.0})
	buffer = ""
	snd.word_done(combo)
	if id.begins_with("shelf:"):
		var cat := id.substr(6)
		station.erase(cat)
		_fetch_task(cat, "拿" + cat_name(cat))
	elif id == "soda":
		_fetch_task("soda", "汽水")
	elif id == "qizi":
		var task: Dictionary = tasks[0]
		task.steps.pop_front()
		carry = "soda_open"
		snd.play("pop")
		_puff(feet() + Vector2(-facing * 12, -70), Color(1, 1, 1, 0.8))
	elif id == "huishou":
		_bottle_task()
	_sync()


func _fetch_task(cat: String, label: String) -> void:
	var kid := _neediest(cat)
	if kid.is_empty():
		return
	_item(kid, cat, "want").state = "fetch"
	# 交付闭包只引用可转单的收件信息，不能引用包含闭包自身的任务。
	var order := {"kid": kid}
	var task := {"label": label, "order": order, "steps": []}
	var src: Vector2 = SODA_STAND if cat == "soda" else Vector2(SHELF_X[cat], foot_y(SHELF_X[cat]))
	var pick := func() -> void:
		carry = cat
		hand_anim = 0.2
		snd.play("toss")
	task.steps.append({"to": func() -> Vector2: return src, "act": pick})
	if cat == "soda":
		task.steps.append({"wait": true})
	task.steps.append({"to": func() -> Vector2: return _hand_at(order, cat), "act": func() -> void: _hand(order, cat)})
	tasks.append(task)


func _hand_at(order: Dictionary, cat: String) -> Vector2:
	var kid: Dictionary = order.kid
	if cat == "soda" and kid.phase == "wait" and kid.goal in SODA_SPOTS:
		return SODA_STAND
	if kid.phase == "wait" and not _item(kid, cat, "fetch").is_empty():
		return Vector2(kid.pos.x, foot_y(kid.pos.x))
	var other := _neediest(cat, "want")
	if other.is_empty():
		return pos  # 顾客走了且没人接单：原地完成交付步骤，放回商品并让出队列。
	_item(other, cat, "want").state = "fetch"
	order.kid = other
	if cat == "soda" and other.goal in SODA_SPOTS:
		return SODA_STAND
	return Vector2(other.pos.x, foot_y(other.pos.x))


func _hand(order: Dictionary, cat: String) -> void:
	var kid: Dictionary = order.kid
	var it := _item(kid, cat, "fetch")
	var from := feet() + Vector2(-facing * 10, -66)
	carry = ""
	if kid.phase != "wait" or it.is_empty():
		_float("没人要了，放回去", from + Vector2(0, -20), "small")
		return
	it.state = "done"
	hand_anim = 0.2
	flies.append({"cat": cat, "from": from, "to": Vector2(kid.pos.x, kid_top(kid) + 40), "age": 0.0})
	_paid_check(kid)


func _bottle_task() -> void:
	var list: Array[Dictionary] = []
	for b in bottles:
		if not b.claimed:
			b.claimed = true
			list.append(b)
	if list.is_empty():
		return
	var task := {"label": "回收", "steps": []}
	var grab := func() -> void:
		for b in list:
			bottles.erase(b)
		carry = "bottles"
		carry_n += list.size()
		snd.play("clink")
		_float("+%d毛" % list.size(), CRATE_BOTTLE + Vector2(0, -40), "small")
	var drop := func() -> void:
		bottles_collected += carry_n
		carry_n = 0
		carry = ""
		snd.play("clink")
		_puff(SODA_STAND + Vector2(-10, -22), Color(0.9, 0.95, 1, 0.7))
	# 空瓶都搁在筐上：走到筐边一次收完，不用掉头跑
	task.steps.append({"to": func() -> Vector2: return SODA_STAND, "act": grab})
	task.steps.append({"to": func() -> Vector2: return SODA_STAND, "act": drop})
	tasks.append(task)


# ---------- 挂在东西上的字 ----------
func _sync() -> void:
	var full := tasks.size() >= HANDS
	var live := {}
	for cat in CATS:
		if _neediest(cat).is_empty():
			continue
		if not station.has(cat):
			station[cat] = _pick_word(cat)
		var w: Dictionary = station[cat]
		live["shelf:" + cat] = _target(w.t, w.p, cat_name(cat), full)
	if not _neediest("soda").is_empty():
		live["soda"] = _target("汽水", "qi shui", "汽水", full)
	if not tasks.is_empty() and tasks[0].steps[0].get("wait", false):
		live["qizi"] = _target("起子", "qi zi", "撬开", false)
	for b in bottles:
		if not b.claimed:
			live["huishou"] = _target("回收", "hui shou", "空瓶", full)
			break
	targets = live
	if buffer != "":
		var ok := false
		for id in targets:
			if not targets[id].disabled and targets[id].code.begins_with(buffer):
				ok = true
		if not ok:
			buffer = ""


func _target(text: String, pinyin: String, what: String, disabled: bool) -> Dictionary:
	return {"t": text, "p": pinyin, "code": WordData.strip_spaces(pinyin), "what": what,
		"disabled": disabled, "why": "手上满了"}


func _pick_word(cat: String) -> Dictionary:
	var avoid: Array[String] = ["qishui", "qizi", "huishou"]
	for c in station:
		avoid.append(WordData.strip_spaces(station[c].p))
	var pool: Array = WordData.SHELF_WORDS[cat].duplicate()
	pool.shuffle()
	var used: Array = used_words.get(cat, [])
	var fallback := {}
	for w in pool:
		var code := WordData.strip_spaces(w.p)
		var clash := false
		for a in avoid:
			if WordData.conflicts(code, a):
				clash = true
		if clash:
			continue
		if not used.has(w.t):
			used.append(w.t)
			used_words[cat] = used
			return w
		if fallback.is_empty():
			fallback = w
	if fallback.is_empty():
		fallback = pool[0]
	return fallback


func _tag_anchor(id: String) -> Vector2:
	if id.begins_with("shelf:"):
		return TAG_AT[id.substr(6)]
	return TAG_AT[id]


# ---------- 敲字 ----------
func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_SPACE and phase == "play" and talk.is_empty():
		resting = not resting
		snd.set_music(not resting)
		over.queue_redraw()
		return
	if resting:
		return
	if k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_space()
	elif k.keycode == KEY_BACKSPACE:
		if not talk.is_empty():
			talk.typed = String(talk.typed).left(-1)
		elif phase == "play" and buffer != "":
			buffer = buffer.left(-1)
	elif k.keycode == KEY_ESCAPE:
		if not talk.is_empty():
			talk.typed = ""
		else:
			buffer = ""
	elif k.unicode >= 97 and k.unicode <= 122:
		_key(char(k.unicode))
	elif k.unicode >= 65 and k.unicode <= 90:
		_key(char(k.unicode + 32))


func _space() -> void:
	if phase == "card":
		phase = "play"
		snd.play("door")
		snd.set_music(true)
		# 第一单先让孩子到柜台，再教玩家看同色的商品牌。教学时不扣耐心。
		_spawn({"cats": ["latiao"], "pat": 60.0, "story": "teach", "spr": 0})
		var first: Dictionary = kids.back()
		first.slot = 1
		first.pos = slot_pos(1)
		first.goal = first.pos
		first.phase = "wait"
		first.alpha = 1.0
		station["latiao"] = WordData.SHELF_WORDS["latiao"][0]
		used_words["latiao"] = [station.latiao.t]
		_sync()
		var first_word: Dictionary = station.latiao
		_say("start", "姥姥", "头一单来啦！他要辣条，咱家卖的是%s。\n照着牌子敲拼音，你去拿，我来收钱。" % first_word.t, tex_grandma, first_word.t, first_word.p, func() -> void:
			_complete("shelf:latiao"))
	elif phase == "result" and result_t > 2.4:
		if bot and not shot:
			return
		GameLedger.go_to_scene(NIGHT_SCENE)


func _key(ch: String) -> void:
	if phase != "play":
		return
	if not talk.is_empty():
		_talk_key(ch)
		return
	# 排满时不是打错，不扣准确率也不断连击。起子始终可以敲。
	if tasks.size() >= HANDS and not targets.has("qizi"):
		full_flash = 0.5
		return
	var cand := buffer + ch
	var hit := false
	var done_id := ""
	for id in targets:
		var tg: Dictionary = targets[id]
		if tg.disabled or not tg.code.begins_with(cand):
			continue
		hit = true
		if tg.code == cand:
			done_id = id
	if not hit:
		_miss(cand)
		return
	hits += 1
	buffer = cand
	snd.key()
	if done_id != "":
		_complete(done_id)


func _miss(cand: String) -> void:
	misses += 1
	snd.play("miss")
	err_t = 0.28
	for id in targets:
		var tg: Dictionary = targets[id]
		if tg.disabled and tg.code.begins_with(cand):
			full_flash = 0.4
			if why_cd <= 0.0:
				why_cd = 0.9
				_float(tg.why, Vector2(320, 306), "bad", false)
			break
	if combo >= 3:
		_float("连击断了（×%d）" % combo, Vector2(560, 300), "bad", false)
		snd.play("combo_break")
	combo = 0


# ---------- 姥姥说话 ----------
func _say(id: String, who: String, line: String, portrait: Texture2D, reply: String, pinyin: String, done: Callable = Callable()) -> void:
	var item := {"id": id, "who": who, "line": line, "portrait": portrait, "t": reply, "p": pinyin,
		"code": WordData.strip_spaces(pinyin), "typed": "", "done": done}
	if talk.is_empty():
		talk = item
		talk_age = 0.0
	else:
		talk_queue.append(item)


func _talk_key(ch: String) -> void:
	var code: String = talk.code
	var n: int = talk.typed.length()
	if code[n] != ch:
		if talk.id == "start":
			misses += 1
		snd.play("miss")
		err_t = 0.28
		return
	if talk.id == "start":
		hits += 1
	talk.typed += ch
	snd.key()
	if talk.typed == code:
		if talk.id != "start":
			snd.word_done(0)
		var done: Callable = talk.done
		talk = {}
		if not talk_queue.is_empty():
			talk = talk_queue.pop_front()
			talk_age = 0.0
		if done.is_valid():
			done.call()


# ---------- 收摊 ----------
func _finish() -> void:
	phase = "result"
	talk = {}
	snd.set_music(false)
	snd.play("timeout")
	var money := sales + bottles_collected
	var stars := 0
	for s in STARS:
		if money >= s:
			stars += 1
	var share := int(round(sales * 0.2))
	var total := 30 + share + bottles_collected
	var acc := 0.0 if hits + misses == 0 else float(hits) / float(hits + misses)
	result = {"money": money, "stars": stars, "share": share, "total": total, "acc": acc, "lit": 0, "sounded": false}
	GameLedger.cash_jiao += total
	GameLedger.current_day = 1
	GameLedger.last_day_summary = {
		"day": 1, "served": served, "missed": missed, "sales_jiao": sales, "wage_jiao": 30,
		"share_jiao": share, "bottles": bottles_collected, "total_jiao": total,
		"accuracy": acc, "max_combo": max_combo, "stars": stars,
	}
	result_t = 0.0
	if bot and not shot:
		print("DAY1 money=%d stars=%d served=%d missed=%d sales=%d bottles=%d total=%d combo=%d acc=%.2f" % [
			money, stars, served, missed, sales, bottles_collected, total, max_combo, acc])
		get_tree().quit()


func _result_tick(dt: float) -> void:
	result_t += dt
	for i in 3:
		if result_t >= 1.0 + i * 0.38 and result.lit <= i:
			result.lit = i + 1
			if i < result.stars:
				snd.star(i + 1)
	if result_t >= 1.0 + 3 * 0.38 + 0.1 and not result.sounded:
		result.sounded = true
		snd.result(result.stars)


# ---------- 飘字、弹一下、飞过去、冒烟 ----------
# pos 默认是老构图坐标（跟着人走的），底栏旁边那几句传 in_world=false 直接用屏幕坐标
func _float(text: String, pos: Vector2, kind: String, in_world := true) -> void:
	floats.append({"text": text, "pos": scr(pos) if in_world else pos, "kind": kind, "age": 0.0})


func _banner(text: String) -> void:
	banner = {"text": text, "age": 0.0}


func _puff(pos: Vector2, col: Color) -> void:
	puffs.append({"pos": pos, "col": col, "age": 0.0})


func _fx_tick(dt: float) -> void:
	for f in floats.duplicate():
		f.age += dt
		if f.age > 1.1:
			floats.erase(f)
	for g in ghosts.duplicate():
		g.age += dt
		if g.age > 0.4:
			ghosts.erase(g)
	for f in flies.duplicate():
		f.age += dt
		if f.age > 0.3:
			flies.erase(f)
	for p in puffs.duplicate():
		p.age += dt
		if p.age > 0.45:
			puffs.erase(p)
	if not banner.is_empty():
		banner.age += dt
		if banner.age > 2.2:
			banner = {}
	hand_anim = maxf(0.0, hand_anim - dt)
	combo_pop = maxf(0.0, combo_pop - dt)
	err_t = maxf(0.0, err_t - dt)
	full_flash = maxf(0.0, full_flash - dt)
	why_cd -= dt
	var money := sales + bottles_collected
	if money_shown < money:
		money_shown = minf(money, money_shown + ceilf((money - money_shown) / 6.0))


# ============================================================
# 画：屋子（这一层整个过抖动）
func _load_layers() -> void:
	var f := FileAccess.open(ART + "分层/layers.json", FileAccess.READ)
	if f == null:
		push_error("分层/layers.json 读不到")
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	for d in data["layers"]:
		var raw: Array = d["bottom"]
		var b := PackedInt32Array()
		b.resize(raw.size())
		for i in raw.size():
			b[i] = int(raw[i])
		layers.append({"tex": load(ART + "分层/" + d["file"]), "wall": bool(d["wall"]), "bottom": b})


func _draw_world() -> void:
	var c := world
	_screen_space(c)
	c.draw_texture(tex_bg_room, Vector2.ZERO)             # 空屋子
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 墙挂类（货架/挂历/电话/灯泡…）永远在人后面
	_screen_space(c)
	for L in layers:
		if L.wall:
			c.draw_texture(L.tex, Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 地面道具 + 人：按屏幕脚的远近排；道具某列最低的不透明像素（前沿）比人脚更靠下 = 道具挡人
	var floor_layers: Array = []
	for L in layers:
		if not L.wall:
			floor_layers.append(L)
	var chars: Array = []
	chars.append({"me": true, "p": scr(pos)})
	for k in kids:
		chars.append({"k": k, "p": scr(k.pos)})
	chars.sort_custom(func(a, b): return a.p.y < b.p.y)
	var buckets: Array = []
	for i in floor_layers.size() + 1:
		buckets.append([])
	for ch in chars:
		var idx := floor_layers.size()
		var bx := int(round(ch.p.x))
		for i in floor_layers.size():
			if bx >= 0 and bx < 640:
				var by: int = floor_layers[i].bottom[bx]
				if by >= 0 and by > int(ch.p.y) + 2:
					idx = i
					break
		buckets[idx].append(ch)
	for i in floor_layers.size():
		for ch in buckets[i]:
			_draw_char(c, ch)
		_screen_space(c)
		c.draw_texture(floor_layers[i].tex, Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for ch in buckets[floor_layers.size()]:
		_draw_char(c, ch)
	# 筐上的空瓶
	var f := feet()
	var g := _gait(step_phase, 3.0, 0.035, 0.0)
	var bob: float = g.y
	var bi := 0
	for b in bottles:
		_draw_bottle(c, b.pos + Vector2((bi % 3) * 5.0, 0))
		bi += 1
	# 手上拿的
	if carry != "":
		var hand := Vector2(f.x - facing * 12.0, f.y + bob - 64.0)
		if carry == "bottles":
			for i in carry_n:
				_draw_bottle(c, hand + Vector2(i * 6 - (carry_n - 1) * 3, 10))
		else:
			_draw_item(c, carry, hand)
	for fl in flies:
		var u: float = fl.age / 0.3
		var p: Vector2 = fl.from.lerp(fl.to, u) + Vector2(0, -sin(u * PI) * 18.0)
		_draw_item(c, fl.cat, p)
	for pf in puffs:
		var u: float = pf.age / 0.45
		var col: Color = pf.col
		col.a *= 1.0 - u
		for i in 5:
			var a := i * TAU / 5.0
			c.draw_circle(pf.pos + Vector2(cos(a), sin(a) * 0.6) * (4.0 + u * 10.0), 2.5 * (1.0 - u) + 1.0, col)
	_screen_space(c)
	_draw_panel(c)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# world 整层缩了 2/3，底图、柜台、底栏这些按屏幕坐标画的先抵回去
func _screen_space(c: Node2D) -> void:
	c.draw_set_transform(-CAM_O / CAM_S, 0.0, Vector2.ONE / CAM_S)


func _draw_char(c: Node2D, ch: Dictionary) -> void:
	if ch.has("me"):
		_draw_me(c)
	else:
		_draw_kid(c, ch.k)


func _draw_me(c: Node2D) -> void:
	var f := feet()
	var tex := tex_me
	var bob := 0.0
	var rot := 0.0
	var sx := 1.0
	var sy := 1.0
	if walking and tex_me_walk.size() == 8:
		# 一步（STRIDE 像素）走半个循环，8 帧摊到两步上
		tex = tex_me_walk[int(step_phase * 4.0) % 8]
	else:
		var g := _gait(step_phase, 3.0, 0.035, 0.0)
		bob = g.y
		rot = g.rot
		sx = g.sx
		sy = g.sy
	var reach := sin(PI * hand_anim / 0.2)
	rot += 0.085 * reach
	sy -= 0.05 * reach
	var me := big(tex)
	c.draw_set_transform(Vector2(f.x, f.y + bob), rot * facing, Vector2(facing * sx, sy))
	_blit(c, tex, Vector2(-me.x / 2.0, -me.y))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_kid(c: Node2D, k: Dictionary) -> void:
	var tex: Texture2D = tex_kids[k.spr]
	var s := kid_scale(k)
	var p: Vector2 = k.pos
	var hop := 4.0 if k.happy and k.phase == "out" else 2.5
	var g := _gait(k.step, hop, 0.06, real_t * 2.4 + k.id)
	var y_off: float = g.y
	var x_off := 0.0
	var mod := Color(1, 1, 1, k.alpha)
	var frac: float = k.pat / k.pat_max
	var angry: bool = k.phase == "wait" and frac < 0.3
	if angry:
		mod = Color(1.0, 0.72, 0.68, k.alpha)
		x_off = sin(real_t * 40.0) * 0.8
	# 影子（脚抬起来影子缩一点）
	c.draw_set_transform(p, 0.0, Vector2(1, 0.35))
	c.draw_circle(Vector2.ZERO, 12.0 * s * (1.0 + y_off * 0.03), Color(0, 0, 0, 0.28 * k.alpha))
	c.draw_set_transform(p + Vector2(x_off, y_off), g.rot * k.face, Vector2(s * k.face * g.sx, s * g.sy))
	var ts := big(tex)
	_blit(c, tex, Vector2(-ts.x / 2.0, -ts.y), mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var top := kid_top(k)
	if angry:
		c.draw_string_outline(f_hei_b, Vector2(p.x + 10, top + 8), "井", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(1, 1, 1, k.alpha))
		c.draw_string(f_hei_b, Vector2(p.x + 10, top + 8), "井", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.1, 0.1, k.alpha))
	if k.happy and k.phase == "out":
		var ny := top - 4 - absf(sin(real_t * 5.0)) * 4.0
		c.draw_string_outline(f_hei_b, Vector2(p.x + 8, ny), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.6 * k.alpha))
		c.draw_string(f_hei_b, Vector2(p.x + 8, ny), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.4, k.alpha))
	if k.phase == "drink" and k.story != "martian":
		_draw_bottle(c, Vector2(p.x - 9, top + 52))
	if k.phase == "linger" and k.linger_t > 0.6:
		var cp := Vector2(p.x - 14, top + 44)
		if k.card:
			c.draw_rect(Rect2(cp - Vector2(1, 9), Vector2(10, 14)), Color("#f3e2b0"))
			c.draw_rect(Rect2(cp - Vector2(1, 9), Vector2(10, 14)), Color("#8a2a1a"), false, 1.0)
			c.draw_rect(Rect2(cp + Vector2(1, -7), Vector2(6, 6)), Color("#3a4a6a"))
		else:
			_draw_item(c, "gan", cp)


func _draw_item(c: Node2D, cat: String, p: Vector2) -> void:
	if cat == "soda" or cat == "soda_open":
		_draw_bottle(c, p + Vector2(0, 10))
		return
	display.draw_product(c, cat, p.round())


func _draw_bottle(c: Node2D, bottom: Vector2) -> void:
	var bs := big(tex_bottle)
	_blit(c, tex_bottle, bottom - Vector2(bs.x / 2.0, bs.y))


func _draw_panel(c: Node2D) -> void:
	if phase == "play" and talk.is_empty():
		display.draw_wood(c)


func _draw_tags() -> void:
	if phase == "play" and (talk.is_empty() or talk.id == "start"):
		display.draw_orders(tags, self)


func _station_layout(text: String, pinyin: String, han: int, py: int, fh: Font, fp: Font) -> Array:
	var syl := pinyin.split(" ")
	var cols: Array = []
	var w := 0.0
	var n := mini(text.length(), syl.size())
	for i in n:
		var cw := maxf(fh.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, han).x,
			fp.get_string_size(syl[i], HORIZONTAL_ALIGNMENT_LEFT, -1, py).x)
		cols.append({"ch": text[i], "py": syl[i], "w": cw})
		w += cw + 2.0
	return [cols, w - 2.0]


func _draw_hud() -> void:
	if phase != "play" or not talk.is_empty():
		return
	var c := hud
	display.draw_status(c, self)
	# 敲完弹一下
	for g in ghosts:
		var u: float = g.age / 0.4
		var gs := 1.0 + 0.25 * u
		var gw := f_hei_b.get_string_size(g.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0
		var gp: Vector2 = g.pos + Vector2(0, -20 - 20 * u)
		c.draw_set_transform(gp, 0.0, Vector2(gs, gs))
		var gr := Rect2(-gw / 2.0, -10, gw, 18)
		c.draw_rect(gr, Color(1, 0.965, 0.784, 1.0 - u))
		c.draw_rect(gr, Color(C_GOLD, 1.0 - u), false, 1.5)
		c.draw_string(f_hei_b, Vector2(-gw / 2.0, 4), g.t, HORIZONTAL_ALIGNMENT_CENTER, gw, 12, Color(C_RED, 1.0 - u))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 飘字
	for f in floats:
		var u: float = f.age / 1.1
		var size := 11 if f.kind == "small" else 15
		var col := C_GOLD
		if f.kind == "bad":
			col = C_BAD
		elif f.kind == "small":
			col = C_CREAM
		col.a = 1.0 - u * u
		var fp: Vector2 = f.pos + Vector2(0, -2.6 * size * u)
		var fw := f_hei_b.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		fp.x = clampf(fp.x, fw / 2.0 + 4, 636 - fw / 2.0)
		c.draw_string_outline(f_hei_b, fp - Vector2(fw / 2.0, 0), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, col.a * 0.85))
		c.draw_string(f_hei_b, fp - Vector2(fw / 2.0, 0), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	if not banner.is_empty():
		display.draw_banner(c, banner.text, banner.age)


# ============================================================
# 画：开门牌 / 说话 / 收摊卡
func _draw_over() -> void:
	var c := over
	if resting:
		display.draw_pause(c)
	elif phase == "card":
		_draw_day_card(c)
	elif phase == "result":
		_draw_result(c)
	elif not talk.is_empty():
		_draw_talk(c)


func _frame(c: Node2D, r: Rect2) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.03, 0.02, 0.55))
	c.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.5))
	c.draw_rect(r, Color("#f3e6c4"))
	c.draw_rect(r, C_INK, false, 2.0)
	c.draw_rect(r.grow(-4), Color("#b08850"), false, 1.0)


func _draw_day_card(c: Node2D) -> void:
	display.draw_start(c, GameLedger.goal_name, yuan(GameLedger.goal_cash_jiao))


func _draw_talk(c: Node2D) -> void:
	var top := 187.0
	c.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(640, top), Vector2(640, 360), Vector2(0, 360)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.04, 0.02, 0.01, 0.92), Color(0.04, 0.02, 0.01, 0.92)]))
	var pt: Texture2D = talk.portrait
	var slide := clampf(talk_age / 0.2, 0.0, 1.0)
	c.draw_texture(pt, Vector2(8 - (1.0 - slide) * 30.0, 360 - pt.get_height()), Color(1, 1, 1, slide))
	var x := 182.0
	c.draw_rect(Rect2(x, 220, 30, 2), C_GOLD)
	c.draw_string(f_hei_b, Vector2(x, 242), talk.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C_TEAL)
	c.draw_multiline_string(f_hei_b, Vector2(x, 265), talk.line, HORIZONTAL_ALIGNMENT_LEFT, 438, 15, -1, C_CREAM)
	# 回话框
	var lay := _station_layout(talk.t, talk.p, 20, 11, f_hei_b, f_mono)
	var cols: Array = lay[0]
	var inner: float = lay[1]
	var w := inner + 66.0
	var r := Rect2(620 - w, 314, w, 40)
	c.draw_rect(r, Color("#f4ead0"))
	c.draw_rect(r, C_GOLD, false, 2.0)
	c.draw_string(f_hei, Vector2(r.position.x + 6, r.position.y + 14), "拿货" if talk.id == "start" else "回复", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8a6a4a"))
	c.draw_string(f_hei, Vector2(x, 338), "敲拼音拿货，不用按空格" if talk.id == "start" else "照着拼音打字回复，不用按空格", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CREAM)
	var typed: int = talk.typed.length()
	var xx := r.position.x + 40
	var n := 0
	for col in cols:
		var sy: String = col.py
		var cw: float = col.w
		var full := typed >= n + sy.length()
		var hw := f_hei_b.get_string_size(col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string(f_hei_b, Vector2(xx + (cw - hw) / 2.0, r.position.y + 22), col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, C_RED if full else Color("#2a1a0e"))
		var pw := f_mono.get_string_size(sy, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var lx := xx + (cw - pw) / 2.0
		for i in sy.length():
			c.draw_string(f_mono_b, Vector2(lx, r.position.y + 35), sy[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_RED if n + i < typed else C_GREY)
			lx += pw / sy.length()
		n += sy.length()
		xx += cw + 2.0
	if err_t > 0.0:
		c.draw_rect(r.grow(1), Color(0.85, 0.1, 0.1, err_t / 0.28), false, 2.0)


func _draw_result(c: Node2D) -> void:
	var r := Rect2(110, 28, 420, 304)
	_frame(c, r)
	c.draw_string(f_kai, Vector2(r.position.x, r.position.y + 38), "8月2日 · 收摊了", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, C_INK)
	for i in 3:
		var sx := 320.0 + (i - 1) * 46.0
		var lit: bool = result.lit > i and i < result.stars
		var pop := 1.0
		if result.lit > i:
			pop = 1.0 + 0.4 * maxf(0.0, 1.0 - (result_t - 1.0 - i * 0.38) / 0.25)
		c.draw_set_transform(Vector2(sx, r.position.y + 78), 0.0, Vector2(pop, pop))
		c.draw_string_outline(f_hei_b, Vector2(-15, 12), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 3, C_INK)
		c.draw_string(f_hei_b, Vector2(-15, 12), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, C_GOLD if lit else Color("#c8b898"))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var u := clampf(result_t / 0.9, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	c.draw_string(f_hei_b, Vector2(r.position.x, r.position.y + 124), "今天进账 " + yuan(int(round(result.money * e))), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, C_RED)
	var stats := [
		["接待了", "%d 个" % served], ["等急走了", "%d 个" % missed], ["最长连击", "×%d" % max_combo],
		["准确率", "%d%%" % int(round(result.acc * 100.0))], ["卖了", yuan(sales)], ["收空瓶", "%d 个" % bottles_collected],
	]
	for i in stats.size():
		var col := i % 3
		var row := i / 3
		var sx := r.position.x + 30 + col * 125.0
		var sy := r.position.y + 152 + row * 36.0
		c.draw_string(f_hei, Vector2(sx, sy), stats[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8a6a4a"))
		c.draw_string(f_hei_b, Vector2(sx, sy + 17), stats[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#3a2414"))
	c.draw_line(Vector2(r.position.x + 24, r.position.y + 226), Vector2(r.end.x - 24, r.position.y + 226), Color("#c8a878"), 1.0)
	c.draw_string(f_hei_b, Vector2(r.position.x, r.position.y + 246), "存钱罐 +%s（工钱 3元 + 卖的两成 + 空瓶）" % yuan(result.total), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, C_INK)
	var balance := "%s  ·  已攒 %s / %s" % [GameLedger.goal_name, yuan(GameLedger.cash_jiao), yuan(GameLedger.goal_cash_jiao)]
	c.draw_string(f_hei, Vector2(r.position.x, r.position.y + 266), balance, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, C_GREEN)
	if result_t > 2.4:
		c.draw_string(f_hei_b, Vector2(r.position.x, r.end.y - 12), "按空格回家上 QQ  ▶", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, C_RED)


# ============================================================
# 自动敲（--bot / --shot）：大约一秒四个字母，挑最急的
func _bot_tick(dt: float) -> void:
	bot_cd -= dt
	if bot_cd > 0.0:
		return
	bot_cd = bot_gap
	if phase == "card":
		if real_t > 1.6:
			_space()
		return
	if phase == "result":
		if shot and result_t > 3.5:
			get_tree().quit()
		return
	if not talk.is_empty():
		if talk_age > 1.2:
			_key(talk.code[talk.typed.length()])
		return
	var goal := ""
	if targets.has("qizi"):
		goal = "qizi"
	elif targets.has("huishou") and not targets.huishou.disabled:
		# 筐上有空瓶就先收，反正就在脚边
		goal = "huishou"
	else:
		var best := 999.0
		for id in targets:
			if targets[id].disabled or not (id.begins_with("shelf:") or id == "soda"):
				continue
			var cat: String = "soda" if id == "soda" else id.substr(6)
			var k := _neediest(cat)
			if not k.is_empty() and k.pat < best:
				best = k.pat
				goal = id
		if goal == "" and targets.has("huishou") and not targets.huishou.disabled:
			goal = "huishou"
	if goal == "":
		return
	var code: String = targets[goal].code
	if not code.begins_with(buffer):
		buffer = ""
	_key(code[buffer.length()])


func _shot_check() -> void:
	# --film：开门后头几秒每隔几帧拍一张，看走路
	if "--film" in OS.get_cmdline_user_args() and phase == "play" and t > 0.8 and t < 4.0 and Engine.get_frames_drawn() % 3 == 0:
		_snap("film_%04d" % Engine.get_frames_drawn())
	var want := ""
	if phase == "card" and real_t > 0.8:
		want = "01_开门牌"
	elif phase == "play" and not talk.is_empty() and talk_age > 0.5:
		want = {"start": "02_姥姥", "soda": "05_姥姥汽水", "bottle": "07_空瓶",
			"martian1": "08_火星文", "martian2": "09_火星文QQ", "martian3": "09_火星文QQ",
			"martian4": "09_火星文QQ", "martian5": "09_火星文QQ"}.get(talk.id, "")
	elif phase == "play" and talk.is_empty():
		if t > 6.5 and not targets.is_empty():
			want = "03_敲字"
		if targets.has("qizi"):
			want = "04_汽水起子"
		for k in kids:
			if k.phase == "linger" and k.card:
				want = "06_干脆面"
		if t > DAY_LEN - 18.0:
			want = "10_放学"
	elif phase == "result" and result_t > 3.0:
		want = "11_收摊"
	if want == "" or shots_done.has(want):
		return
	shots_done[want] = true
	_snap(want)


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("user://d1_%s.png" % name)
