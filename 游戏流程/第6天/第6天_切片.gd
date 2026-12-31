extends Node2D
## 第六天（8月7日 · 停电）：昨天的照旧，可白天中段会停电——店里一暗，敲「蜡烛 lazhu」点上一支。
## 点上一支蜡烛光就回来一些（多点几支越亮）；过一阵子电自己来了，照常卖。
## 调试：-- --bot 自动敲完一天打印账；-- --shot 边自动敲边截图；--speed=N 加速。

const NIGHT_SCENE := "res://游戏流程/第6天/第6天_晚上电脑.tscn"
const ART := "res://素材和底层/美术_第一天/"
const PPL := "res://素材和底层/人物_缩小/"
const PPL_BIG := "res://素材和底层/人物_缩小/大店/"   # 店拉远以后人按 2/3 缩好的
const CHR := "res://素材和底层/人物_第一天/"
const FUSION := "res://素材和底层/字体/fusion.woff2"
const SndScript := preload("res://游戏流程/第1天/第1天_声音.gd")

const DAY_LEN := 150.0
var stall := preload("res://素材和底层/脚本/自营摊.gd").new()
var hand_limit := 4
var walk_speed := 150.0
const KID_SPEED := 95.0
const STRIDE := 30.0          # 我一步走多远（像素）
const KID_STRIDE := 24.0
# 店拉远了（最终_640：老构图缩到 2/3 摆在中间，四周补了墙、货架、杂物）。
# 走路、站位这些还按老构图的坐标算，画的时候整层 world 缩 2/3 挪过去；字和底栏按屏幕坐标画，不跟着缩
const CAM_S := 2.0 / 3.0
const CAM_O := Vector2(160, 35)
const HOME_X := 300.0
const STARS: Array[int] = [180, 320, 460]
const SLOT_X: Array[float] = [372.0, 328.0, 284.0, 240.0]
const DOOR := Vector2(615, 232)
const LINGER := Vector2(480, 292)
# 地上：汽水筐在左下角木箱右边。要汽水的小孩直接走到筐边等，我在筐边拿、开、递；
# 喝完的空瓶就搁筐上，敲「回收」当场收进筐里，不用再跑一趟。
# 柜台左头是杂志架堵着的，我从柜台后面顺着走过杂志架，从它左边那条缝下到地上（都是老构图坐标）
const FLOOR_Y := 385.0                     # 脚在这个高度以上算在柜台后面（老构图坐标）
const ENTRY_X := -24.0                     # 屏幕 x≈144：杂志架左边那条缝
const CORNER1 := Vector2(-24.0, 400.0)     # 屏幕 (144,302)：从缝里下来落到地上
const SODA_STAND := Vector2(-12.0, 406.5)  # 屏幕 (152,306)：站在汽水筐右前边
const SODA_SPOTS: Array[Vector2] = [Vector2(-34.0, 422.0), Vector2(2.0, 424.0)]  # 要汽水的小孩站筐边：屏幕 (137,316)/(161,318)
const CRATE_BOTTLE := Vector2(-48.0, 379.0)  # 空瓶搁筐上的位置：屏幕 (128,288)
const HAND_OFF := Vector2(-40.0, -4.0)     # 递汽水时我站在小孩左边这么远
const PANEL_Y := 322.0
# 第2天：烤肠机搁在柜台玻璃板上，我站在柜台后面夹肠，小孩在柜台前等
const GRILL_AT := Vector2(238.0, 252.0)    # 屏幕 (319,203)：烤肠机的脚
const GRILL_STAND := Vector2(245.0, 193.7) # 屏幕 (323,164)：我在柜台后夹肠的位置
const GRILL_X := 238.0
# 第3天：柜台上的暖壶和泡面（在烤肠机右边）
const NOODLE_AT := Vector2(272.0, 244.0)     # 暖壶泡面搁台面上的脚
const NOODLE_STAND := Vector2(276.0, 181.1)  # 我在柜台后泡面的位置
# 花猫：蹲在哪儿偷吃
const CAT_AT := Vector2(210.0, 314.0)
# 泡面的规矩（照网页版 shift.js 的 RULE）
const BOWL_N := 2                            # 能同时泡 2 碗
var water_limit := 3                           # 一壶水冲 3 碗
const R_STEEP := 7.0                         # 泡 7 秒好
const R_SOGGY := 8.0                         # 泡好后 8 秒不端就坨
const R_BOIL := 6.0                          # 烧一壶 6 秒
# 烤肠机 / 备货的规矩（照网页版 shift.js 的 RULE）
const GRILL_N := 3                         # 烤肠机上能放 3 根
const STASH_N := 4                         # 柜台上备货的小筐
const WARM_CAP := 3                        # 保温箱里能温 3 根
const R_RAW := 5.0                         # 放上去 5 秒冒烟，要翻面
const R_COOK := 5.0                        # 翻完 5 秒烤好
const BURNT_COST := 3                      # 焦一根赔 3 角
# 保温箱、备货筐搁在柜台左段（老构图坐标），在烤肠机左边
const WARM_AT := Vector2(196.0, 268.9)
const STASH_X_OLD: Array[float] = [76.0, 106.0, 136.0, 166.0]
const ROW_Y := 177.0                       # 烤肠机那一排字牌（屏幕坐标）的尖儿
const GEST_KEYS: Array[int] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const CATS: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
const SHELF_X := {"candy": 70.0, "latiao": 135.0, "peng": 200.0, "gan": 265.0, "tang": 330.0, "bing": 372.0}
# 字牌尖儿指的地方（屏幕坐标）。店拉远了货架挨得近，一高一低错开挂，不叠
const TAG_AT := {
	"candy": Vector2(80, 148), "latiao": Vector2(150, 108), "peng": Vector2(222, 140),
	"gan": Vector2(292, 100), "tang": Vector2(358, 132), "bing": Vector2(428, 96),
	"sausage": Vector2(319, 178), "noodle": Vector2(362, 166),
	"ganmao": Vector2(300, 236), "lazhu": Vector2(320, 176),
}
const PACK_COL := {
	"latiao": Color("#d83a2a"), "candy": Color("#e888c8"), "gan": Color("#f0c040"),
	"bing": Color("#58b8e8"), "peng": Color("#e8a040"), "tang": Color("#f08a30"),
	"sausage": Color("#c8452e"), "noodle": Color("#e39752"),
}
const SHOUTS := {
	"candy": "要能吹泡泡的", "latiao": "五毛一包的！", "peng": "要带贴纸的", "gan": "有卡的那种！",
	"bing": "热死啦——", "tang": "要冰的！", "sausage": "来根烤肠！", "noodle": "泡碗面！",
}
const COMMANDS := {
	"kaochang": {"t": "烤肠", "p": "kao chang", "what": "烤肠机"},
	"paomian": {"t": "泡面", "p": "pao mian", "what": "暖壶泡面"},
	"ganmao": {"t": "赶猫", "p": "gan mao", "what": "花猫进店"},
}
# 老外小孩的英文单子：显示英文，玩家照样敲中文货的拼音
const EN_PROMPT := {
	"candy": "Candy, please!", "latiao": "Spicy strips!", "peng": "Chips, please!",
	"gan": "Noodles, please!", "tang": "Juice, please!", "bing": "Ice pop, please!",
	"gan2": "Crispy noodles!", "sausage": "Sausage, please!",
}
const EN_LABEL := {
	"candy": "Candy 糖", "latiao": "Spicy strip 辣条", "peng": "Chips 膨化",
	"gan": "Crispy noodle 干脆面", "tang": "Juice 饮料", "bing": "Ice pop 冰棍",
	"sausage": "Sausage 烤肠",
}
const BAYER := "float[16](0.0,8.0,2.0,10.0,12.0,4.0,14.0,6.0,3.0,11.0,1.0,9.0,15.0,7.0,13.0,5.0)"

const C_INK := Color("#5a2e16")
const C_PAPER := Color("#f6ecd2")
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
var _me := {}                # 我这一帧的脚下/步态参数（画的时候用）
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
var sb_kid: StyleBoxFlat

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
var carry := ""              # 手上拿的：品类 / sausage
var carry_n := 0
var soda_taught := false
var bottle_taught := false

# 第2天：烤肠机（3 个位，每根有自己的火候）＋备货小筐＋保温箱
var grill: Array = [null, null, null]   # 每个位：{state, t, owner, item, word, wordKind, claimed, what}
var stash: Array = [null, null, null, null]  # 备货小筐：{shelf, state} state = coming 正拿过去 / in 放着
var warm := {"n": 0, "coming": 0}       # 保温箱：n 温着几根，coming 正拿过去
var parked := {}             # 没人要了先收起来的货架字：cat → word
var tag_at := {}             # 烤肠机那一排字牌的动态位置（屏幕坐标）
var flip_window := 7.0       # 冒烟后多久不翻就焦（电子表 +3 秒）
var ready_window := 9.0      # 烤好后多久不拿就焦（电子表 +3 秒）
var warm_cap := WARM_CAP     # 保温箱能温几根（保温箱升级 +2）
var stocked := 0             # 今天一共备了多少件（小孩自己拿走的）
var burnt_n := 0             # 烤焦了几根
var deaf_seen := 0           # 聋哑小孩来了几次（第一次姥姥翻译）
var blackout := false        # 停电中
var candles := 0             # 停电时点了几支蜡烛
var cat_active := false      # 花猫在店里偷吃
var cat_next := 34.0         # 下一只花猫几秒后溜进来
var cat_t := 0.0             # 花猫还要待几秒
# 第3天：泡面（2 个碗）＋暖壶
var bowls: Array = [null, null]       # 每个碗：{state, t, owner, item, word, claimed, what}
var kettle := {"water": water_limit, "boiling": 0.0, "word": {}, "claimed": false}  # 暖壶：还能冲几碗
var soggy_n := 0                      # 泡坨了几碗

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
	GameLedger.ensure_standalone_mock(6, 1120, 9)
	pos = Vector2(HOME_X, foot_y(HOME_X))
	if GameLedger.has_upgrade("shoes"):
		walk_speed *= 1.2
	if GameLedger.has_upgrade("notebook"):
		hand_limit += 1
	if GameLedger.has_upgrade("flask"):
		water_limit += 1
		kettle.water = water_limit
	if GameLedger.has_upgrade("watch"):
		flip_window += 3.0
		ready_window += 3.0
	if GameLedger.has_upgrade("basket"):
		warm_cap += 2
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

	sb_kid = StyleBoxFlat.new()
	sb_kid.bg_color = Color("#fffaf0")
	sb_kid.border_color = C_INK
	sb_kid.set_border_width_all(1)
	sb_kid.set_corner_radius_all(4)
	sb_kid.shadow_color = Color(0, 0, 0, 0.35)
	sb_kid.shadow_offset = Vector2(1, 1.5)
	sb_kid.shadow_size = 1

	world = _layer_node(0, _draw_world)
	world.position = CAM_O
	world.scale = Vector2(CAM_S, CAM_S)
	# dither 着色器已移除，直接点阵渲染
	tags = _layer_node(2, _draw_tags)
	hud = _layer_node(3, _draw_hud)
	over = _layer_node(4, _draw_over)

	snd = SndScript.new()
	add_child(snd)


func _sys(names: Array, fallback: Font) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.fallbacks = [fallback]
	return f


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


# 烤肠机 / 备货筐 / 保温箱的位子（老构图坐标）
func _stash_pos(i: int) -> Vector2:
	var x: float = STASH_X_OLD[i]
	return Vector2(x, 348.3 - 0.405 * x)


func _stash_stand(i: int) -> Vector2:
	return Vector2(STASH_X_OLD[i], foot_y(STASH_X_OLD[i]))


func _warm_stand() -> Vector2:
	return Vector2(200.0, foot_y(200.0))


func _free_grill() -> int:
	for i in grill.size():
		if grill[i] == null:
			return i
	return -1


func _free_stash() -> int:
	for i in stash.size():
		if stash[i] == null:
			return i
	return -1


func _warm_room() -> bool:
	return int(warm.n) + int(warm.coming) < warm_cap


# 能备货吗：零食有空筐就行；烤肠要烤肠机有空位，而且没主的肠 + 保温箱里的 < 保温箱装得下
# （网页版还要等「闲的时候」，这里听用户的：不挑时候随时能备）
func can_prep(cat: String) -> bool:
	if cat == "noodle" or cat == "soda":
		return false
	if cat != "sausage":
		return _free_stash() >= 0
	var spare := 0
	for s in grill:
		if s != null and s.owner == null and s.state != "burnt":
			spare += 1
	return _free_grill() >= 0 and spare + int(warm.n) + int(warm.coming) < warm_cap


# 手上这样东西没人要了：烤肠收保温箱，零食放空筐；返回放哪（"warm" / 筐号 / null 放不下）
func _reserve_store(kind: String, shelf: String) -> Variant:
	if kind == "sausage" and _warm_room():
		warm.coming = int(warm.coming) + 1
		return "warm"
	if kind == "snack":
		var i := _free_stash()
		if i >= 0:
			stash[i] = {"shelf": shelf, "state": "coming"}
			return i
	return null


func _put_store(h: Dictionary) -> void:
	var st: Variant = h.get("store", null)
	if typeof(st) == TYPE_STRING:
		warm.coming = maxi(0, int(warm.coming) - 1)
		warm.n = int(warm.n) + 1
		_float("收进保温箱", WARM_AT + Vector2(0, -30), "small")
	else:
		var i := int(st)
		if i >= 0 and i < stash.size() and stash[i] != null:
			stash[i].state = "in"
			_float("放筐里了", _stash_pos(i) + Vector2(0, -26), "small")
	snd.play("toss")


# ============================================================
func _process(delta: float) -> void:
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
	_cook_tick(dt)
	_sync()
	if t >= DAY_LEN - 5.0 and int(t) != last_clock:
		last_clock = int(t)
		snd.play("clock")
	if t >= DAY_LEN:
		_finish()


# ---------- 时间线 ----------
func _timeline(dt: float) -> void:
	if _once("teach1", t >= 0.6):
		_spawn({"cats": ["latiao"], "pat": 55.0})
	if _once("noodle1", t >= 8.0) and _free_slot() >= 0:
		_spawn({"cats": ["noodle"], "pat": 70.0, "story": "noodle", "spr": 4})
	if _once("grill", t >= 18.0) and _free_slot() >= 0:
		_spawn({"cats": ["sausage"], "pat": 65.0, "story": "grill", "spr": 4})
	if t >= 30.0 and not ev.has("card_kid") and _free_slot() >= 0:
		ev["card_kid"] = true
		_spawn({"cats": ["gan"], "pat": 50.0, "story": "card", "spr": 2})
	if _once("math", t >= 46.0) and _free_slot() >= 0:
		_spawn({"cats": ["latiao"], "pat": 80.0, "story": "math", "spr": 3})
	if _once("foreign", t >= 60.0) and _free_slot() >= 0:
		_spawn({"cats": ["tang"], "pat": 70.0, "story": "foreign", "spr": 5})
	if _once("deaf1", t >= 78.0) and _free_slot() >= 0:
		deaf_seen = 1
		_spawn({"cats": ["bing"], "pat": 75.0, "story": "deaf", "spr": 6, "translated": true})
	if _once("deaf2", t >= 120.0) and _free_slot() >= 0:
		deaf_seen = 2
		_spawn({"cats": ["tang"], "pat": 65.0, "story": "deaf", "spr": 6, "translated": false})
	if _once("wave_noon", t >= 36.0):
		snd.play("bell")
		_banner("晌午了，日头正毒，冰棍和饮料好卖")
	if _once("wave_pm", t >= 82.0):
		snd.play("bell")
		_banner("下午了，人又上来了")
	if _once("wave_eve", t >= 126.0):
		snd.play("bell")
		_banner("傍晚了，凉快了，最后一拨")
	if _once("blackout", t >= 56.0):
		blackout = true
		candles = 0
		snd.play("bell")
		_banner("停电啦！敲「蜡烛」点一支")
	if blackout and t >= 104.0:
		blackout = false
		_banner("来电了！")

	if t < 36.0:
		wave = "上午"
	elif t < 82.0:
		wave = "晌午"
	elif t < 126.0:
		wave = "下午"
	else:
		wave = "傍晚"
	snd.set_mood("rush" if t >= 82.0 else "class")

	var every := 0.0
	var cap := 0
	match wave:
		"上午":
			every = 4.4
			cap = 2
		"晌午":
			every = 3.6
			cap = 3
		"下午":
			every = 3.2
			cap = 3
		"傍晚":
			every = 2.4
			cap = 3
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
	var pool := CATS.duplicate()
	pool.shuffle()
	var cats: Array = []
	if wave == "晌午" and randf() < 0.4:
		cats = ["bing"]
	elif randf() < 0.16:
		cats = ["sausage"]
	elif randf() < 0.14:
		cats = ["noodle"]
	else:
		cats = [pool[0]]
		if wave != "上午" and randf() < 0.25:
			cats.append(pool[1])
	var pat := 26.0 + 4.0 * cats.size()
	if wave == "傍晚":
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
	var story: String = o.get("story", "")
	var cats: Array = o.cats.duplicate()
	var items: Array[Dictionary] = []
	for c in cats:
		items.append({"cat": c, "state": "want"})
	# 老外小孩：随机挑一样货，单子写成英文
	if story == "foreign":
		var en_pool: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
		var ec: String = en_pool[randi() % en_pool.size()]
		items = [{"cat": ec, "state": "want"}]
	# 店里已经有的那张脸不再挑，人多了不会俩一模一样的挨着站
	var free_spr: Array[int] = []
	for i in range(2, 8):
		if not kids.any(func(x: Dictionary) -> bool: return x.spr == i):
			free_spr.append(i)
	var spr: int = o.get("spr", free_spr.pick_random() if not free_spr.is_empty() else 2 + randi() % 6)
	var k := {
		"id": kid_seq, "spr": spr, "pos": DOOR, "goal": slot_pos(slot), "phase": "in", "slot": slot,
		"items": items, "pat": o.pat, "pat_max": o.pat, "story": story,
		"shout": "", "shout_t": 0.0, "mad": false, "happy": false, "drink_t": 0.0,
		"linger_t": 0.0, "step": 0.0, "face": 1, "alpha": 0.0, "card": false,
		"understood": (story != "deaf" and story != "math") or bool(o.get("translated", false)),
		"math_a": 0, "math_b": 0,
		"translated": bool(o.get("translated", false)),
		"gest": [], "gest_i": 0, "gest_flash": 0.0, "en": "",
	}
	if story == "foreign":
		var ec2: String = items[0].cat
		k.en = EN_LABEL.get(ec2, "")
		k.shout = EN_PROMPT.get(ec2, "Hello!")
	if story == "math":
		k.math_a = randi_range(2, 4)
		k.math_b = randi_range(1, 4)
		k.shout = "考考你！"
	if story == "deaf":
		var seq: Array[int] = []
		for i in 3:
			seq.append(GEST_KEYS[randi() % GEST_KEYS.size()])
		k.gest = seq
	elif story == "" and randf() < 0.34:
		k.shout = SHOUTS.get(cats[0], "")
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
				if k.gest_flash > 0.0:
					k.gest_flash -= dt
				if k.shout != "" and k.shout_t > 0.0:
					k.shout_t -= dt
					if k.shout_t <= 0.0:
						_float(k.shout, Vector2(k.pos.x, kid_top(k) - 30), "small")
				# 备着的：保温箱里的烤肠、筐里的零食，小孩自己拿来就走，不用我递
				if k.understood:
					_self_serve(k)
					if k.phase != "wait":
						continue
				var frac: float = k.pat / k.pat_max
				if frac < 0.3 and not k.mad:
					k.mad = true
					snd.play("huff")
				if k.pat <= 0.0:
					missed += 1
					if k.story == "card":
						# 漏单不算营业额，但小孩会拆自己带的面，不让剧情跟着漏掉。
						k.phase = "linger"
						k.goal = LINGER
						_float("书包里还有一包！", k.pos + Vector2(0, -110), "small")
						continue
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
			"stall":
				if _walk_kid(k, dt) and stall.tick(dt):
					_leave(k, true)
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
						_float("又是李逵！武松呢？", Vector2(k.pos.x, kid_top(k) - 6), "small")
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
	match k.story:
		"grill":
			_say("grill", "姥姥", "这是烤肠机。有人要烤肠就敲「烤肠」放一根上去；冒烟了敲「翻面」，烤好了敲了递过去。放着不管就焦了。", tex_grandma, "好嘞", "hao lei")
		"foreign":
			_float("Hello!", Vector2(k.pos.x, kid_top(k) - 28), "small")
		"noodle":
			_say("noodle0", "姥姥", "有人要泡面：敲「泡面」放一碗冲水，泡开了敲字端过去；暖壶没水了要烧水。", tex_grandma, "好嘞", "hao lei")
		"math":
			_float("小朋友：考你一道题！", Vector2(k.pos.x, kid_top(k) - 28), "small")
		"deaf":
			if k.translated:
				var cname: String = cat_name(k.items[0].cat)
				_say("deaf0", "姥姥", "这孩子听不见，他打手语说：要%s。" % cname, tex_grandma, "知道了", "zhi dao le", func() -> void:
					k.understood = true
					_sync())
			else:
				_float("看不懂他比划啥……", Vector2(k.pos.x, kid_top(k) - 28), "small")


# 备着的货被小孩自己拿走：保温箱里温着的烤肠、筐里放着的零食，拿了就走
func _self_serve(k: Dictionary) -> void:
	var got := false
	for it in k.items:
		if it.state != "want" or not k.understood:
			continue
		var cat: String = it.cat
		if cat == "sausage" and int(warm.n) > 0:
			warm.n = int(warm.n) - 1
			it.state = "done"
			stocked += 1
			got = true
			flies.append({"cat": "sausage", "from": WARM_AT + Vector2(0, -16), "to": Vector2(k.pos.x, kid_top(k) + 40), "age": 0.0})
			_float("从保温箱拿啦", Vector2(k.pos.x, kid_top(k) - 12), "small")
			snd.play("toss")
		elif cat != "sausage" and cat != "noodle" and cat != "soda":
			for i in stash.size():
				if stash[i] != null and stash[i].state == "in" and stash[i].shelf == cat:
					var from := _stash_pos(i)
					stash[i] = null
					it.state = "done"
					stocked += 1
					got = true
					flies.append({"cat": cat, "from": from + Vector2(0, -8), "to": Vector2(k.pos.x, kid_top(k) + 40), "age": 0.0})
					_float("自己拿啦", Vector2(k.pos.x, kid_top(k) - 12), "small")
					snd.play("toss")
					break
	if got:
		_paid_check(k)


func _kid_moving(k: Dictionary) -> bool:
	return k.phase in ["in", "out", "linger", "stall"] and k.pos.distance_to(k.goal) > 0.5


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
	# 人走了：烤着的、泡着的没主了（继续烤/泡，下一个人要就归他）
	for s in grill:
		if s != null and s.owner != null and int(s.owner.id) == int(k.id):
			s.owner = null
	for s in bowls:
		if s != null and s.owner != null and int(s.owner.id) == int(k.id):
			s.owner = null


func _paid_check(k: Dictionary) -> void:
	for it in k.items:
		if it.state != "done":
			return
	var price := 0
	var has_soda := false
	for it in k.items:
		var p := int(WordData.CATEGORY_META[it.cat]["price"])
		if bool(it.get("soggy", false)):
			p = int(round(p / 2.0))     # 泡坨了的泡面折半
		price += p
		has_soda = has_soda or it.cat == "soda"
	sales += price
	served += 1
	var head := Vector2(k.pos.x, kid_top(k) - 8)
	_float("+" + yuan(price), head, "gold")
	snd.play("coin")
	k.happy = true
	if has_soda:
		k.phase = "drink"
		k.drink_t = 2.2
	elif k.story == "card":
		k.phase = "linger"
		k.goal = LINGER
	elif k.story == "foreign":
		_float("Thank you!", Vector2(k.pos.x, kid_top(k) - 26), "gold")
		_leave(k, true)
	elif k.story == "deaf":
		_float("他竖起大拇指", Vector2(k.pos.x, kid_top(k) - 26), "gold")
		_leave(k, true)
	elif k.story != "" or not stall.invite(k, t):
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


# 等得最急的、要这样东西的小孩和它那一项（没有就返回 []）
func _neediest_item(cat: String) -> Array:
	var k := _neediest(cat)
	if k.is_empty():
		return []
	return [k, _item(k, cat, "want")]


# ---------- 手上的事 ----------
func _tasks_tick(dt: float) -> void:
	var goal := Vector2(-1, -1)
	var acting := false
	if not tasks.is_empty():
		var task: Dictionary = tasks[0]
		var st: Dictionary = task.steps[0]
		if st.has("resolve"):
			st.resolve.call()
		if st.get("wait", false):
			goal = pos
		else:
			var tp: Vector2 = st.to.call()
			# 哨兵是 (-1,-1)：筐边这些地儿在老构图里 x 是负数，不能拿 x 判；没地方去就原地办
			if tp.y >= 0.0:
				goal = tp
			else:
				goal = pos
			acting = true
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
			var mv := minf(dist, walk_speed * dt)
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
	if id == "stall":
		var buyer := stall.customer
		var msg := stall.sell()
		_leave(buyer, true)
		_float(msg, Vector2(517, 172), "gold", false)
		snd.play("coin")
	elif id.begins_with("shelf:"):
		_fetch(id.substr(6))
	elif id.begins_with("grill:"):
		_grill_step(int(id.substr(6)))
	elif id.begins_with("bowl:"):
		_serve_bowl(id.trim_prefix("bowl:").to_int())
	elif id == "kettle":
		_boil()
	elif id == "ganmao":
		_shoo_cat()
	elif id == "lazhu":
		_light_candle()
	_sync()


# ---------- 货架 / 烤肠机上的字敲完了：先把东西和位置占上，我再走过去办 ----------
# 有人要就现跑货架、现烤；没人要就是备货（零食放空筐，烤肠放上烤肠机）；筐里、保温箱里有的，小孩自己早拿走了
func _fetch(shelf: String) -> void:
	station.erase(shelf)
	var got := _neediest_item(shelf)
	if got.is_empty():
		if not can_prep(shelf):
			return
		if shelf == "sausage":
			_place_sausage(null, {}, "备烤肠")
			return
		var hprep: Dictionary = {"shelf": shelf, "kind": "snack", "store": _reserve_store("snack", shelf)}
		if hprep.store == null:
			return
		var task := {"label": "备" + cat_name(shelf), "h": hprep, "steps": []}
		var src: Vector2 = Vector2(SHELF_X[shelf], foot_y(SHELF_X[shelf]))
		task.steps.append({"to": func() -> Vector2: return src, "act": func() -> void:
			carry = shelf
			snd.play("toss")})
		task.steps.append(_hand_step(hprep))
		tasks.append(task)
		return
	var kid: Dictionary = got[0]
	var it: Dictionary = got[1]
	if it.cat == "sausage":
		it.state = "cook"
		_place_sausage(kid, it, "放烤肠")
		return
	if it.cat == "noodle":
		var bi := _free_bowl()
		if bi < 0 or int(kettle.water) <= 0:
			return
		it.state = "cook"
		var b := {"state": "pouring", "t": 0.0, "owner": kid, "item": it, "word": {}, "wordKind": "", "claimed": false, "what": ""}
		bowls[bi] = b
		kettle.water = int(kettle.water) - 1
		if int(kettle.water) == 0:
			kettle.word = _pick_from("boil", WordData.BOIL)
		var act := func() -> void:
			b.state = "steep"
			b.t = 0.0
			snd.play("pop")
			_puff(NOODLE_AT + Vector2(0, -20), Color(1, 0.95, 0.85, 0.75))
		tasks.append({"label": "冲泡面", "steps": [{"to": func() -> Vector2: return NOODLE_STAND, "act": act}]})
		return
	it.state = "fetch"
	var h: Dictionary = {"kid": kid, "item": it, "shelf": shelf, "kind": "snack"}
	var task2 := {"label": "拿" + cat_name(shelf), "kid": kid, "h": h, "steps": []}
	var src2: Vector2 = Vector2(SHELF_X[shelf], foot_y(SHELF_X[shelf]))
	task2.steps.append({"to": func() -> Vector2: return src2, "act": func() -> void:
		carry = shelf
		snd.play("toss")})
	task2.steps.append(_hand_step(h))
	tasks.append(task2)


func _place_sausage(owner: Variant, it: Variant, label: String) -> void:
	var i := _free_grill()
	if i < 0:
		return
	var s := {"state": "placing", "t": 0.0, "owner": owner, "item": it, "word": {}, "wordKind": "", "claimed": false, "what": ""}
	grill[i] = s
	var act := func() -> void:
		s.state = "raw"
		s.t = 0.0
		s.claimed = false
		snd.play("pop")
		_puff(GRILL_AT + Vector2(0, -18), Color(1, 0.85, 0.6, 0.75))
	tasks.append({"label": label, "steps": [{"to": func() -> Vector2: return GRILL_STAND, "act": act}]})


# 烤肠机上某根的字敲完了：冒烟了 → 翻面；焦了 → 扔掉；烤好了 → 拿起来递过去（没人要就收保温箱）
func _grill_step(i: int) -> void:
	if grill[i] == null:
		return
	var s: Dictionary = grill[i]
	s.word = {}
	s.claimed = true
	if s.state == "flip":
		var act := func() -> void:
			s.state = "cook"
			s.t = 0.0
			s.claimed = false
			snd.play("pop")
			_puff(GRILL_AT + Vector2(0, -18), Color(1, 0.9, 0.7, 0.7))
		tasks.append({"label": "翻面", "steps": [{"to": func() -> Vector2: return GRILL_STAND, "act": act}]})
		return
	if s.state == "burnt":
		var act2 := func() -> void:
			grill[i] = null
			snd.play("leave")
			_float("扔了", GRILL_AT + Vector2(0, -30), "small")
		tasks.append({"label": "扔焦的", "steps": [{"to": func() -> Vector2: return GRILL_STAND, "act": act2}]})
		return
	# ready：拿起来递给等着的人；原来那位走了就找下一个，都没人要就收保温箱
	var h: Dictionary = {"shelf": "sausage", "kind": "sausage"}
	var act3 := func() -> void:
		grill[i] = null
		h.kid = s.owner
		h.item = s.item
		carry = "sausage"
		snd.play("pop")
	tasks.append({"label": "递烤肠" if s.owner != null else "收烤肠", "steps": [
		{"to": func() -> Vector2: return GRILL_STAND, "act": act3},
		_hand_step(h)]})


func _free_bowl() -> int:
	for i in bowls.size():
		if bowls[i] == null:
			return i
	return -1


# 泡好的一碗的字敲完了：去暖壶那儿端起来递过去（原来那位走了就找下一个，都没人要就放那儿坨掉）
func _serve_bowl(i: int) -> void:
	if bowls[i] == null:
		return
	var s: Dictionary = bowls[i]
	s.word = {}
	s.claimed = true
	s.wordKind = ""
	var h: Dictionary = {"shelf": "noodle", "kind": "noodle", "soggy": s.state == "soggy"}
	var act := func() -> void:
		bowls[i] = null
		h.kid = s.owner
		h.item = s.item
		carry = "noodle"
		snd.play("pop")
	tasks.append({"label": "端泡面", "steps": [
		{"to": func() -> Vector2: return NOODLE_STAND, "act": act},
		_hand_step(h)]})


# 暖壶没水了，敲了去烧一壶（6 秒）
func _boil() -> void:
	kettle.word = {}
	kettle.claimed = true
	var act := func() -> void:
		kettle.claimed = false
		kettle.boiling = R_BOIL
		snd.play("pop")
	tasks.append({"label": "烧水", "steps": [{"to": func() -> Vector2: return NOODLE_STAND, "act": act}]})


func _light_candle() -> void:
	candles += 1
	snd.play("pop")
	_float("点上一支蜡烛！", Vector2(320, 210), "gold", false)
	if candles >= 3:
		blackout = false
		_banner("烛光把店照亮了！")


func _shoo_cat() -> void:
	if cat_active:
		cat_active = false
		snd.play("huff")
		_float("把花猫哄出去了！", CAT_AT + Vector2(0, -28), "gold")


# 拿到手的东西递出去这一步：原来那人走了就给下一个要同样东西的；都没人要就收起来（保温箱、空筐），放不下就算了
func _hand_step(h: Dictionary) -> Dictionary:
	var resolve := func() -> void:
		if h.get("store", null) != null:
			return
		var kk: Variant = h.get("kid", null)
		if kk != null and kk.phase == "wait":
			return
		var got := _neediest_item(String(h.shelf))
		if not got.is_empty():
			h.kid = got[0]
			h.item = got[1]
			got[1].state = "fetch"
		else:
			h.kid = null
			h.item = null
			h.store = _reserve_store(String(h.kind), String(h.shelf))
	var to_f := func() -> Vector2:
		var kk: Variant = h.get("kid", null)
		if kk != null and kk.phase == "wait":
			return Vector2(kk.pos.x, foot_y(kk.pos.x))
		var st: Variant = h.get("store", null)
		if typeof(st) == TYPE_STRING:
			return _warm_stand()
		if st != null:
			return _stash_stand(int(st))
		return Vector2(-1, -1)
	var act_f := func() -> void:
		carry = ""
		var kk: Variant = h.get("kid", null)
		if kk == null or kk.phase != "wait":
			h.kid = null
			if h.get("store", null) != null:
				_put_store(h)
			else:
				_float("放回去了", feet() + Vector2(0, -60), "small")
			return
		var kid: Dictionary = kk
		var it: Dictionary = h.item
		it.state = "done"
		if bool(h.get("soggy", false)):
			it["soggy"] = true
		var from := feet() + Vector2(-facing * 10, -66)
		flies.append({"cat": it.cat, "from": from, "to": Vector2(kid.pos.x, kid_top(kid) + 40), "age": 0.0})
		_paid_check(kid)
	return {"resolve": resolve, "to": to_f, "act": act_f}


# 烤肠机上的火候：放上去 5 秒冒烟（挂「翻面」的字）→ 翻完 5 秒烤好 → 放着不拿会焦
func _cook_tick(dt: float) -> void:
	for i in grill.size():
		var s: Variant = grill[i]
		if s == null or bool(s.claimed) or s.state == "placing":
			continue
		s.t = float(s.t) + dt
		if s.state == "raw" and float(s.t) >= R_RAW:
			s.state = "flip"
			s.t = 0.0
			s.word = _pick_from("flip", WordData.FLIP)
			s.wordKind = "flip"
			s.what = "烤肠·冒烟了，翻面"
			snd.play("pop")
			_puff(GRILL_AT + Vector2(0, -22), Color(0.85, 0.85, 0.85, 0.7))
		elif s.state == "flip" and float(s.t) >= flip_window:
			_burn(i)
		elif s.state == "cook" and float(s.t) >= R_COOK:
			s.state = "ready"
			s.t = 0.0
			s.word = {}
			s.wordKind = ""
			snd.play("pop")
			_puff(GRILL_AT + Vector2(0, -20), Color(1, 0.9, 0.7, 0.6))
		elif s.state == "ready" and float(s.t) >= ready_window:
			_burn(i)
	# 泡面的碗：泡 7 秒好（挂「端面」的字）→ 泡好 8 秒不端就坨（还能端，折半）
	for bi in bowls.size():
		var b: Variant = bowls[bi]
		if b == null or bool(b.claimed) or b.state == "pouring":
			continue
		b.t = float(b.t) + dt
		if b.state == "steep" and float(b.t) >= R_STEEP:
			b.state = "ready"
			b.t = 0.0
			b.word = _pick_from("serve_noodle", WordData.SERVE_NOODLE)
			b.wordKind = "serve"
			b.what = "泡面·泡好了"
			snd.play("pop")
		elif b.state == "ready" and float(b.t) >= R_SOGGY:
			b.state = "soggy"
			b.t = 0.0
			b.what = "泡面·坨了，折半"
			_float("泡坨了…", NOODLE_AT + Vector2(0, -26), "bad")
	# 暖壶：烧一壶 6 秒，烧好又能冲 3 碗
	if float(kettle.boiling) > 0.0:
		kettle.boiling = maxf(0.0, float(kettle.boiling) - dt)
		if float(kettle.boiling) <= 0.0:
			kettle.boiling = 0.0
			kettle.water = water_limit
			snd.play("pop")
			_float("水开了", NOODLE_AT + Vector2(0, -30), "small")
	_adopt()


# 烤焦了：赔 3 角，挂「扔焦的」的字，等我去扔掉；本来要它的那位重新要一根
func _burn(i: int) -> void:
	var s: Dictionary = grill[i]
	s.state = "burnt"
	s.t = 0.0
	s.word = _pick_from("burnt", WordData.BURNT)
	s.wordKind = "burnt"
	s.what = "烤肠·焦了扔掉"
	sales = maxi(0, sales - BURNT_COST)
	burnt_n += 1
	_unown(s)
	_float("烤焦了 -%d毛" % BURNT_COST, GRILL_AT + Vector2(0, -28), "bad")
	snd.play("leave")
	_puff(GRILL_AT + Vector2(0, -22), Color(0.25, 0.25, 0.25, 0.8))


func _unown(s: Dictionary) -> void:
	if s.owner == null:
		return
	var it: Variant = s.get("item", null)
	if it != null and not (it as Dictionary).is_empty():
		it.state = "want"
	s.owner = null


# 人走了留下的烤肠，给下一个要烤肠的（保温箱里有现成的，就先拿温着的，烤肠机上的留着）
func _adopt() -> void:
	for i in grill.size():
		var s: Variant = grill[i]
		if s == null or s.owner != null or s.state == "burnt":
			continue
		if int(warm.n) > 0:
			continue
		for k in kids:
			if k.phase != "wait":
				continue
			var it := _item(k, "sausage", "want")
			if it.is_empty():
				continue
			s.owner = k
			s.item = it
			it.state = "cook"
			break
	for bi in bowls.size():
		var b: Variant = bowls[bi]
		if b == null or b.owner != null:
			continue
		for k in kids:
			if k.phase != "wait":
				continue
			var it2 := _item(k, "noodle", "want")
			if it2.is_empty():
				continue
			b.owner = k
			b.item = it2
			it2.state = "cook"
			break


# ---------- 挂在东西上的字 ----------
func _sync() -> void:
	var full := tasks.size() >= hand_limit
	var live := {}
	# 货架、烤肠机上的字：有人要，或者还能备货，才挂着；没人要了摘下来收着（下回还是这句）
	var shelves: Array[String] = CATS.duplicate()
	shelves.append("sausage")
	shelves.append("noodle")
	for cat in shelves:
		var want := not _neediest(cat).is_empty()
		var show := want or can_prep(cat)
		if show and not station.has(cat):
			station[cat] = _pick_pool(cat)
			parked.erase(cat)
		elif not show and station.has(cat):
			parked[cat] = station[cat]
			station.erase(cat)
		if not station.has(cat):
			continue
		var w: Dictionary = station[cat]
		var disabled := full
		var why := "手上满了"
		var what := cat_name(cat)
		if cat == "sausage":
			what = "烤肠机" if want else "备货 烤肠"
			if _free_grill() < 0:
				disabled = true
				why = "烤肠机满了"
		elif cat == "noodle":
			what = "暖壶泡面"
			if _free_bowl() < 0 or int(kettle.water) <= 0:
				disabled = true
				why = "没空碗了" if int(kettle.water) > 0 else "暖壶没水了"
		elif not want:
			what = "备货 " + what
		live["shelf:" + cat] = _target(w.t, w.p, what, disabled, why)
		live["shelf:" + cat]["prep"] = not want
	# 烤肠机上每根的字：冒烟了要翻面、烤好了递过去 / 收保温箱、焦了扔掉
	for i in grill.size():
		var s: Variant = grill[i]
		if s == null:
			continue
		var wd: Dictionary = s.get("word", {})
		if wd.is_empty():
			continue
		live["grill:%d" % i] = _target(wd.t, wd.p, String(s.get("what", "烤肠")), full, "手上满了")
	# 烤好的肠：有主的递过去，没主的收保温箱；保温箱满了、也没人要，就只能看着它焦
	for i in grill.size():
		var s: Variant = grill[i]
		if s == null or s.state != "ready" or bool(s.claimed):
			continue
		var kind := ""
		if s.owner != null:
			kind = "serve"
		elif _warm_room() or not _neediest("sausage").is_empty():
			kind = "store"
		if kind != String(s.wordKind):
			s.wordKind = kind
			if not s.has("words"):
				s.words = {}
			if kind == "":
				s.word = {}
				s.what = "烤肠·熟了"
			else:
				if not s.words.has(kind):
					s.words[kind] = _pick_from("serve_sausage" if kind == "serve" else "store",
						WordData.SERVE_SAUSAGE if kind == "serve" else WordData.STORE)
				elif not _code_free(WordData.strip_spaces(String(s.words[kind].p))):
					s.words[kind] = _pick_from("serve_sausage" if kind == "serve" else "store",
						WordData.SERVE_SAUSAGE if kind == "serve" else WordData.STORE)
				s.word = s.words[kind]
				s.what = "烤肠·熟了" if kind == "serve" else "烤肠·收进保温箱"
	# 泡好的面、暖壶没水了、花猫溜进来了
	for bi in bowls.size():
		var b: Variant = bowls[bi]
		if b == null:
			continue
		var wb: Dictionary = b.get("word", {})
		if wb.is_empty():
			continue
		live["bowl:%d" % bi] = _target(wb.t, wb.p, String(b.get("what", "泡面")), full, "手上满了")
	var wk: Dictionary = kettle.get("word", {})
	if not wk.is_empty():
		live["kettle"] = _target(wk.t, wk.p, "暖壶没水了", full, "手上满了")
	if cat_active:
		live["ganmao"] = _target("赶猫", "gan mao", "花猫进店", full, "手上满了")
	if blackout:
		live["lazhu"] = _target("蜡烛", "la zhu", "点上蜡烛", full)
	stall.offer(live)
	targets = live
	_row_layout()
	if buffer != "":
		var ok := false
		for id in targets:
			if not targets[id].disabled and targets[id].code.begins_with(buffer):
				ok = true
		if not ok:
			buffer = ""


func _target(text: String, pinyin: String, what: String, disabled: bool, why: String = "手上满了") -> Dictionary:
	return {"t": text, "p": pinyin, "code": WordData.strip_spaces(pinyin), "what": what,
		"disabled": disabled, "why": why}


# 现在挂着的所有字（挑新词时避开跟它们撞开头）
func _live_codes() -> Array[String]:
	var out: Array[String] = ["chou", "xiaoqi", "qishui", "qizi", "huishou", "ganmao", "lazhu"]
	for c in station:
		out.append(WordData.strip_spaces(station[c].p))
	for s in grill:
		if s != null and s.word != null and not (s.word as Dictionary).is_empty():
			out.append(WordData.strip_spaces(s.word.p))
	for b in bowls:
		if b != null and b.word != null and not (b.word as Dictionary).is_empty():
			out.append(WordData.strip_spaces(b.word.p))
	var wk: Dictionary = kettle.get("word", {})
	if not wk.is_empty():
		out.append(WordData.strip_spaces(wk.p))
	return out


func _code_free(code: String) -> bool:
	for a in _live_codes():
		if WordData.conflicts(code, a):
			return false
	return true


# 从池子里挑一句：避开现在挂着的、不跟它们撞开头；一天里一句只用一次
func _pick_from(key: String, pool: Array) -> Dictionary:
	var avoid := _live_codes()
	var shuffled := pool.duplicate()
	shuffled.shuffle()
	var used: Array = used_words.get(key, [])
	var fallback := {}
	for w in shuffled:
		var code := WordData.strip_spaces(w.p)
		var clash := false
		for a in avoid:
			if WordData.conflicts(code, a):
				clash = true
				break
		if clash:
			continue
		if not used.has(w.t):
			used.append(w.t)
			used_words[key] = used
			return w
		if fallback.is_empty():
			fallback = w
	if fallback.is_empty():
		fallback = shuffled[0]
	return fallback


func _pick_word(cat: String) -> Dictionary:
	return _pick_from(cat, WordData.SHELF_WORDS[cat])


# 货架上的字：零食用货名词，烤肠用点烤肠的话
func _pick_pool(cat: String) -> Dictionary:
	if cat == "sausage":
		return _pick_from("sausage", WordData.SAUSAGE)
	if cat == "noodle":
		return _pick_from("noodle", WordData.NOODLE)
	return _pick_word(cat)


# 烤肠机那一排字牌：烤肠本身的字 + 烤肠机上各根的字，在烤肠机上方横着排开、不叠
func _tag_width(tg: Dictionary) -> float:
	var lay := _station_layout(tg.t, tg.p, 12, 8, f_hei, f_mono)
	var what: String = String(tg.what) + ("·" + String(tg.why) if tg.disabled else "")
	var ww := f_hei_b.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	return (maxf(float(lay[1]), ww) + 8.0) * (0.78 if tg.get("prep", false) else 1.0)


func _row_layout() -> void:
	tag_at = {}
	var ids: Array[String] = []
	for key in ["shelf:sausage", "grill:0", "grill:1", "grill:2", "shelf:noodle", "bowl:0", "bowl:1", "kettle"]:
		if targets.has(key):
			ids.append(key)
	if ids.size() < 2:
		return
	var total := 0.0
	for id in ids:
		total += _tag_width(targets[id]) + 4.0
	var x := 319.0 - (total - 4.0) / 2.0
	for id in ids:
		var w := _tag_width(targets[id])
		tag_at[id] = Vector2(x + w / 2.0, ROW_Y)
		x += w + 4.0


func _tag_anchor(id: String) -> Vector2:
	if id == "stall":
		return stall.PIN
	if id == "qizi":
		return scr(feet() + Vector2(0, -big(tex_me).y - 6))
	if tag_at.has(id):
		return tag_at[id]
	if id.begins_with("shelf:"):
		return TAG_AT[id.substr(6)]
	if id.begins_with("grill:"):
		return TAG_AT["sausage"]
	if id.begins_with("bowl:") or id == "kettle":
		return TAG_AT["noodle"]
	return TAG_AT[id]


# ---------- 敲字 ----------
func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_SPACE:
		_space()
	elif k.keycode == KEY_BACKSPACE:
		if phase == "play" and talk.is_empty() and buffer != "":
			buffer = buffer.substr(0, buffer.length() - 1)
	elif k.keycode == KEY_ESCAPE:
		buffer = ""
	elif k.keycode in GEST_KEYS:
		if phase == "play" and talk.is_empty():
			_gesture_key(k.keycode)
	elif k.keycode >= KEY_0 and k.keycode <= KEY_9:
		if phase == "play" and talk.is_empty():
			_math_key(k.keycode - KEY_0)
	elif k.unicode >= 97 and k.unicode <= 122:
		_key(char(k.unicode))
	elif k.unicode >= 65 and k.unicode <= 90:
		_key(char(k.unicode + 32))


# 聋哑小孩的手语：照他比的方向按方向键，按错了从头来
func _gesture_key(code: int) -> void:
	for k in kids:
		if k.story != "deaf" or k.understood or k.phase != "wait":
			continue
		if k.gest[k.gest_i] == code:
			k.gest_i += 1
			snd.key()
			if k.gest_i >= k.gest.size():
				k.understood = true
				snd.word_done(0)
				_float("看懂了！要%s" % cat_name(k.items[0].cat), Vector2(k.pos.x, kid_top(k) - 10), "gold")
				_sync()
		else:
			k.gest_i = 0
			k.gest_flash = 0.4
			snd.play("miss")
		return


# 奥数小孩：按数字键作答，答对才买；答错他再出一道
func _math_key(digit: int) -> void:
	for k in kids:
		if k.story != "math" or k.understood or k.phase != "wait":
			continue
		if digit == k.math_a + k.math_b:
			k.understood = true
			snd.word_done(0)
			_float("算对啦！明天店门口见！", Vector2(k.pos.x, kid_top(k) - 10), "gold")
			_sync()
		else:
			k.math_a = randi_range(2, 4)
			k.math_b = randi_range(1, 4)
			snd.play("miss")
			err_t = 0.28
			_float("不对，再出一道：%d+%d=?" % [k.math_a, k.math_b], Vector2(k.pos.x, kid_top(k) - 10), "bad")
		return


func _space() -> void:
	if phase == "card":
		phase = "play"
		snd.play("door")
		snd.set_music(true)
		_say("start", "姥姥", "今天白天中段会停电。店里一暗，就敲「蜡烛」点蜡烛，点上三支电就来了！", tex_grandma, "好嘞", "hao lei")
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
		snd.play("miss")
		err_t = 0.28
		return
	talk.typed += ch
	snd.key()
	if talk.typed == code:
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
	var money := sales + bottles_collected + stall.earned
	var stars := 0
	for s in STARS:
		if money >= s:
			stars += 1
	var share := int(round(sales * 0.2))
	var wages := 30 + share + bottles_collected
	var total := wages + stall.earned
	var acc := 0.0 if hits + misses == 0 else float(hits) / float(hits + misses)
	result = {"money": money, "stars": stars, "share": share, "total": total, "acc": acc,
		"stocked": stocked, "lit": 0, "sounded": false}
	GameLedger.cash_jiao += wages  # 自营收入在成交时已经入账
	GameLedger.current_day = 6
	GameLedger.last_day_summary = {
		"day": 6, "served": served, "missed": missed, "sales_jiao": sales, "wage_jiao": 30,
		"share_jiao": share, "self_jiao": stall.earned, "stocked": stocked, "total_jiao": total,
		"accuracy": acc, "max_combo": max_combo, "stars": stars,
	}
	result_t = 0.0
	if bot and not shot:
		print("DAY6 money=%d stars=%d served=%d missed=%d sales=%d stocked=%d total=%d combo=%d acc=%.2f" % [
			money, stars, served, missed, sales, stocked, total, max_combo, acc])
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
	combo_pop = maxf(0.0, combo_pop - dt)
	if phase == "play":
		if cat_active:
			cat_t -= dt
			if cat_t <= 0.0:
				cat_active = false
				sales = maxi(0, sales - 5)
				_float("花猫叼走一根烤肠 -5毛", CAT_AT + Vector2(0, -26), "bad")
				snd.play("leave")
		elif talk.is_empty():
			cat_next -= dt
			if cat_next <= 0.0 and t < DAY_LEN - 18.0 and t > 2.0:
				cat_active = true
				cat_t = 11.0
				cat_next = 38.0
				_banner("花猫溜进来了！快敲「赶猫」")
	err_t = maxf(0.0, err_t - dt)
	full_flash = maxf(0.0, full_flash - dt)
	why_cd -= dt
	var money := sales + bottles_collected + stall.earned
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
		layers.append({"tex": load(ART + "分层/" + d["file"]), "wall": bool(d["wall"]),
			"name": String(d.get("name", "")), "bottom": b})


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
		# 烤肠机、保温箱、备货筐搁在柜台上，跟柜台一起画（压住柜台后面的人）
		if String(floor_layers[i].get("name", "")) == "counter":
			_draw_stash(c)
			_draw_warm(c)
			_draw_grill(c)
			_draw_noodle_station(c)
	if cat_active:
		_draw_cat(c)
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
	if blackout and phase == "play":
		var dark := clampf(0.72 - 0.18 * float(candles), 0.12, 0.72)
		c.draw_rect(Rect2(0, 0, 640, PANEL_Y), Color(0.02, 0.02, 0.08, dark))
		for i in candles:
			var cx := 240.0 + i * 70.0
			c.draw_circle(Vector2(cx, 200), 90.0, Color(1.0, 0.8, 0.4, 0.08))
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
	if cat == "noodle":
		var nr := Rect2(p - Vector2(5, 6), Vector2(10, 12))
		c.draw_rect(nr, Color("#f2ead8"))
		c.draw_rect(Rect2(nr.position, Vector2(10, 3)), Color("#e8a040"))
		c.draw_rect(nr, Color("#7a3a1a"), false, 1.0)
		return
	if cat == "sausage":
		var sr := Rect2(p - Vector2(3, 7), Vector2(6, 14))
		c.draw_rect(sr, Color("#c8452e"))
		c.draw_rect(Rect2(sr.position, Vector2(6, 2)), Color("#e88a6a"))
		c.draw_rect(sr, Color("#7a1e14"), false, 1.0)
		return
	var col: Color = PACK_COL.get(cat, Color.WHITE)
	var r := Rect2(p - Vector2(4, 6), Vector2(8, 11))
	c.draw_rect(r, col)
	c.draw_rect(Rect2(r.position + Vector2(1, 3), Vector2(6, 2)), Color(1, 1, 1, 0.75))
	c.draw_rect(r, col.darkened(0.55), false, 1.0)


# 柜台上的烤肠机（老构图坐标，跟柜台一起画）：3 个位，每根按火候画（生 / 冒烟 / 烤着 / 好了 / 焦了）
func _draw_grill(c: Node2D) -> void:
	var base := GRILL_AT
	var w := 56.0
	var h := 34.0
	var r := Rect2(base.x - w / 2.0, base.y - h, w, h)
	c.draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size), Color(0, 0, 0, 0.35))
	c.draw_rect(r, Color("#4a3a2a"))
	c.draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size - Vector2(4, 4)), Color("#b8b0a2"))
	# 加热滚筒
	c.draw_rect(Rect2(r.position + Vector2(3.0, 2.0), Vector2(w - 6.0, 12.0)), Color("#3a2218"))
	c.draw_rect(Rect2(r.position.x + 5.0, r.position.y + 16.0, w - 10.0, 6.0), Color("#6a6258"))
	c.draw_rect(Rect2(r.position.x + 7.0, r.position.y + 18.0, 10.0, 2.0), Color("#2a2a2a"))
	var on := 0.5 + 0.5 * sin(real_t * 3.0)
	c.draw_circle(Vector2(r.position.x + w - 9.0, r.position.y + 6.0), 2.0,
		Color(1.0, 0.35, 0.15, 0.55 + 0.45 * on))
	# 3 个位子上的烤肠
	for i in grill.size():
		var s: Variant = grill[i]
		if s == null:
			continue
		var cx: float = r.position.x + 11.0 + i * 17.0
		var cy: float = r.position.y + 9.0
		match String(s.state):
			"placing", "raw":
				# 生的：粉红
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#e8a090"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#8a4a3a"), false, 1.0)
			"flip":
				# 冒烟了：深红 + 烟
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#b83a22"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#5a1a10"), false, 1.0)
				var blink := 0.5 + 0.5 * sin(real_t * 14.0)
				for j in 2:
					var py := cy - 6.0 - fmod(real_t * 16.0 + j * 6.0 + i * 3.0, 10.0)
					c.draw_circle(Vector2(cx - 2.0 + j * 4.0, py), 1.6, Color(0.95, 0.95, 0.95, 0.35 + 0.4 * blink))
			"cook":
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#c8452e"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 1.5), Color("#e88a6a"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#7a1e14"), false, 1.0)
			"ready":
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#d84a2a"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 1.5), Color("#ffb07a"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#7a1e14"), false, 1.0)
				if bool(s.owner != null):
					# 有主的：上面一个小感叹，等人敲字来拿
					c.draw_circle(Vector2(cx, cy - 7.0), 1.8, Color(1.0, 0.85, 0.3, 0.6 + 0.4 * on))
			"burnt":
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#2a2420"))
				c.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color("#000000"), false, 1.0)


# 柜台左段的保温箱：温着几根烤肠（小人正拿过去的画个虚的）
func _draw_warm(c: Node2D) -> void:
	var p := WARM_AT
	var r := Rect2(p.x - 11.0, p.y - 17.0, 22.0, 15.0)
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.3))
	c.draw_rect(r, Color("#e8dcc0"))
	c.draw_rect(Rect2(r.position.x - 1.0, r.position.y - 3.0, r.size.x + 2.0, 4.0), Color("#b8282c"))
	c.draw_rect(r, Color("#5a3a20"), false, 1.0)
	var n: int = int(warm.n) + int(warm.coming)
	for i in mini(n, 5):
		var sx: float = r.position.x + 4.0 + i * 4.0
		c.draw_rect(Rect2(sx, r.position.y + 5.0, 3.0, 7.0), Color("#c8452e") if i < int(warm.n) else Color(0.78, 0.27, 0.18, 0.45))


# 柜台左段的 4 个备货小筐：放着的画一包货，正搬来的画虚的
func _draw_stash(c: Node2D) -> void:
	for i in stash.size():
		var p := _stash_pos(i)
		var r := Rect2(p.x - 8.0, p.y - 9.0, 16.0, 9.0)
		c.draw_rect(Rect2(r.position + Vector2(1.0, 1.0), r.size), Color(0, 0, 0, 0.25))
		c.draw_rect(r, Color("#a8783a"))
		c.draw_rect(Rect2(r.position.x, r.position.y + 3.0, r.size.x, 1.0), Color("#6a4a20"))
		c.draw_rect(Rect2(r.position.x, r.position.y + 6.0, r.size.x, 1.0), Color("#6a4a20"))
		c.draw_rect(r, Color("#4a2e14"), false, 1.0)
		var s: Variant = stash[i]
		if s == null:
			continue
		var col: Color = PACK_COL.get(String(s.shelf), Color.WHITE)
		if String(s.state) == "in":
			c.draw_rect(Rect2(p.x - 4.0, p.y - 15.0, 8.0, 7.0), col)
			c.draw_rect(Rect2(p.x - 3.0, p.y - 13.0, 6.0, 1.5), Color(1, 1, 1, 0.7))
		else:
			c.draw_rect(Rect2(p.x - 4.0, p.y - 15.0, 8.0, 7.0), Color(col, 0.35))


# 烤肠机 / 泡面位上每根的火候小条（屏幕坐标）：冒烟、快焦的时候变红
func _draw_cook_bars(c: Node2D) -> void:
	for i in grill.size():
		var s: Variant = grill[i]
		if s == null or bool(s.claimed) or s.state == "placing":
			continue
		var frac := 1.0
		var urgent := false
		if s.state == "raw":
			frac = float(s.t) / R_RAW
		elif s.state == "flip":
			frac = 1.0 - float(s.t) / flip_window
			urgent = true
		elif s.state == "cook":
			frac = float(s.t) / R_COOK
		elif s.state == "ready":
			frac = 1.0 - float(s.t) / ready_window
			urgent = true
		else:
			continue
		var bx := 319.0 + (i - 1) * 11.0 - 5.0
		var by := 181.0
		c.draw_rect(Rect2(bx, by, 10.0, 3.0), Color(0, 0, 0, 0.55))
		var col := Color("#e8b040")
		if urgent:
			col = Color("#e04a30") if frac < 0.35 else Color("#e8a030")
		c.draw_rect(Rect2(bx, by, 10.0 * clampf(frac, 0.0, 1.0), 3.0), col)
	# 泡面的碗：泡着 / 快坨了
	for bi in bowls.size():
		var b: Variant = bowls[bi]
		if b == null or bool(b.claimed) or b.state in ["pouring", "soggy"]:
			continue
		var bfrac := 1.0
		var burgent := false
		if b.state == "steep":
			bfrac = float(b.t) / R_STEEP
		elif b.state == "ready":
			bfrac = 1.0 - float(b.t) / R_SOGGY
			burgent = true
		var bbx := 341.0 + bi * 14.0 - 5.0
		var bby := 181.0
		c.draw_rect(Rect2(bbx, bby, 10.0, 3.0), Color(0, 0, 0, 0.55))
		var bcol := Color("#e8b040")
		if burgent:
			bcol = Color("#e04a30") if bfrac < 0.35 else Color("#e8a030")
		c.draw_rect(Rect2(bbx, bby, 10.0 * clampf(bfrac, 0.0, 1.0), 3.0), bcol)


# 柜台上的暖壶和泡面碗
func _draw_noodle_station(c: Node2D) -> void:
	var b := NOODLE_AT
	# 暖壶
	c.draw_rect(Rect2(b.x - 16, b.y - 28, 14, 28), Color("#c8402a"))
	c.draw_rect(Rect2(b.x - 14, b.y - 33, 10, 6), Color("#e0b880"))
	c.draw_rect(Rect2(b.x - 16, b.y - 28, 14, 28), Color("#5a1a10"), false, 1.0)
	# 水位：3 格小窗（烧水中三格都亮，冒白汽）
	for i in water_limit:
		var on := i < int(kettle.water) or float(kettle.boiling) > 0.0
		c.draw_rect(Rect2(b.x - 14 + i * 3, b.y - 20, 2, 5), Color("#f0d8a0") if on else Color(0.3, 0.12, 0.08, 0.8))
	if float(kettle.boiling) > 0.0:
		for i in 3:
			var bb := fmod(real_t * 9.0 + i * 1.7, 2.0)
			c.draw_circle(Vector2(b.x - 13 + i * 3, b.y - 35 - bb * 4.0), 1.2, Color(1, 1, 1, 0.7))
	# 两个碗：空的叠着放，泡着的冒热气，泡好的发黄，坨了发暗
	for i in bowls.size():
		var s: Variant = bowls[i]
		var bx: float = b.x + 4 + i * 11.0
		var by: float = b.y - 1
		if s == null:
			c.draw_rect(Rect2(bx, by - 4, 9, 4), Color("#f2ead8"))
			c.draw_rect(Rect2(bx, by - 4, 9, 4), Color("#7a5a3a"), false, 1.0)
			continue
		var col := Color("#f6e8c8")
		if s.state == "ready":
			col = Color("#ffe9a0")
		elif s.state == "soggy":
			col = Color("#d8c8a0")
		c.draw_rect(Rect2(bx, by - 9, 9, 9), col)
		c.draw_rect(Rect2(bx, by - 10, 9, 2), Color("#e8a040"))
		c.draw_rect(Rect2(bx, by - 9, 9, 9), Color("#7a3a1a"), false, 1.0)
		if s.state == "steep":
			for j in 2:
				var py := by - 12.0 - fmod(real_t * 12.0 + j * 4.0 + i * 2.0, 8.0)
				c.draw_circle(Vector2(bx + 2.0 + j * 4.0, py), 1.4, Color(1, 1, 1, 0.45))
		if bool(s.claimed):
			c.draw_rect(Rect2(bx, by - 9, 9, 9), Color(0, 0, 0, 0.25))


# 花猫：蹲在地上偷吃
func _draw_cat(c: Node2D) -> void:
	var p := CAT_AT
	var bob := absf(sin(real_t * 5.0)) * 1.5
	var col := Color("#d8863a")
	c.draw_rect(Rect2(p.x - 6, p.y + 6, 24, 5), Color(0, 0, 0, 0.22))
	c.draw_set_transform(Vector2(p.x, p.y - bob), 0.0, Vector2.ONE)
	c.draw_rect(Rect2(-11, -13, 20, 11), col)          # 身子
	c.draw_rect(Rect2(-12, -24, 11, 11), col)          # 头
	c.draw_rect(Rect2(-12, -28, 4, 5), col)            # 耳朵
	c.draw_rect(Rect2(-6, -28, 4, 5), col)
	c.draw_rect(Rect2(-10, -20, 2, 2), Color("#2a1a0e"))
	c.draw_rect(Rect2(-5, -20, 2, 2), Color("#2a1a0e"))
	c.draw_rect(Rect2(9, -12, 9, 3), col)              # 尾巴
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bottle(c: Node2D, bottom: Vector2) -> void:
	var bs := big(tex_bottle)
	_blit(c, tex_bottle, bottom - Vector2(bs.x / 2.0, bs.y))


func _draw_panel(c: Node2D) -> void:
	var y := PANEL_Y
	c.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(640, y), Vector2(640, 360), Vector2(0, 360)]),
		PackedColorArray([Color("#5a3018"), Color("#5a3018"), Color("#2e160a"), Color("#2e160a")]))
	var x := 9.0
	while x < 640.0:
		c.draw_line(Vector2(x, y), Vector2(x, 360), Color(0, 0, 0, 0.25), 1.0)
		x += 18.0
	c.draw_rect(Rect2(0, y, 640, 2), Color("#9a6a32"))
	c.draw_rect(Rect2(0, y + 2, 640, 1), Color("#1a0a04"))


# ============================================================
# 画：挂着的字和小孩头上的单子（不过抖动，字要清楚）
func _draw_tags() -> void:
	var c := tags
	if phase != "play":
		return
	# 先画货架上的备货字，再画小孩头上的单子：小孩的单子压在上头，别被货架字遮住
	var ids := targets.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _tag_anchor(a).y < _tag_anchor(b).y)
	for id in ids:
		_draw_station_tag(c, id, targets[id])
	_draw_cook_bars(c)
	for k in kids:
		if k.phase == "wait":
			if k.story == "deaf" and not k.understood:
				_draw_gesture(c, k)
			elif k.story == "math" and not k.understood:
				_draw_math_tag(c, k)
			else:
				_draw_kid_tag(c, k)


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


func _draw_station_tag(c: Node2D, id: String, tg: Dictionary) -> void:
	var anchor := _tag_anchor(id)
	# 备货字牌（没人要、只是还能备）：缩小、淡色、虚线边，不跟「有人要」的牌抢眼
	var prep: bool = tg.get("prep", false)
	var sc := 0.78 if prep else 1.0
	if prep:
		c.draw_set_transform(anchor * (1.0 - sc), 0.0, Vector2(sc, sc))
	var lay := _station_layout(tg.t, tg.p, 12, 8, f_hei, f_mono)
	var cols: Array = lay[0]
	var inner: float = lay[1]
	var what: String = tg.what + ("·" + tg.why if tg.disabled else "")
	var ww := f_hei_b.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var w := maxf(inner, ww) + 8.0
	var h := 37.0
	var r := Rect2(anchor.x - w / 2.0, anchor.y - 5.0 - h, w, h)
	var a := 0.38 if tg.disabled else 1.0
	if prep:
		a *= 0.62
	var bg := C_PAPER
	var urgent := false
	if id.begins_with("shelf:") or id == "soda":
		var cat := "soda" if id == "soda" else id.substr(6)
		var nk := _neediest(cat)
		urgent = not nk.is_empty() and nk.pat / nk.pat_max < 0.3
	if urgent and fmod(real_t, 0.5) < 0.25:
		bg = Color("#ffe0b0")
	if id == "qizi":
		bg = Color("#fff6c8")
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.5 * a))
	c.draw_rect(r, Color(bg, a))
	if prep:
		var bc := Color(C_INK, a)
		c.draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), bc, 1.2, 3.0)
		c.draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, bc, 1.2, 3.0)
		c.draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), bc, 1.2, 3.0)
		c.draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, bc, 1.2, 3.0)
	else:
		c.draw_rect(r, Color(C_INK, a), false, 1.5)
	var tip := PackedVector2Array([Vector2(anchor.x - 4, r.end.y), Vector2(anchor.x + 4, r.end.y), Vector2(anchor.x, anchor.y)])
	c.draw_colored_polygon(tip, Color(C_INK, a))
	c.draw_string(f_hei_b, Vector2(r.position.x + 4, r.position.y + 10), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(C_RED, a))
	var typed := 0
	if not tg.disabled and buffer != "" and String(tg.code).begins_with(buffer):
		typed = buffer.length()
	var x := anchor.x - inner / 2.0
	var done_letters := 0
	for col in cols:
		var sy: String = col.py
		var cw: float = col.w
		var full := typed >= done_letters + sy.length()
		var hc := C_RED if full else Color("#2a1a0e")
		var hw := f_hei.get_string_size(col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		c.draw_string(f_hei, Vector2(x + (cw - hw) / 2.0, r.position.y + 23), col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(hc, a))
		var pw := f_mono.get_string_size(sy, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var lx := x + (cw - pw) / 2.0
		for i in sy.length():
			var lc := C_RED if done_letters + i < typed else C_GREY
			c.draw_string(f_mono_b if done_letters + i < typed else f_mono, Vector2(lx, r.position.y + 33), sy[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(lc, a))
			lx += pw / sy.length()
		done_letters += sy.length()
		x += cw + 2.0
	if prep:
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# 聋哑小孩还没看懂时，头上挂着他比的三下方向
func _draw_gesture(c: Node2D, k: Dictionary) -> void:
	var head := scr(Vector2(k.pos.x, kid_top(k)))
	var n: int = k.gest.size()
	var pw := 16.0 * n + 8.0 * (n - 1) + 12.0
	var h := 26.0
	var bottom := head.y - 4.0 - float(k.slot % 2) * 15.0
	var r := Rect2(head.x - pw / 2.0, bottom - h, pw, h)
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.5))
	c.draw_rect(r, Color("#fffaf0"))
	c.draw_rect(r, C_INK, false, 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y - 1), Vector2(head.x + 3, r.end.y - 1), Vector2(head.x, r.end.y + 4)]), Color("#fffaf0"))
	c.draw_polyline(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x, r.end.y + 4), Vector2(head.x + 3, r.end.y)]), C_INK, 1.0)
	var flash: bool = k.gest_flash > 0.0 and fmod(real_t, 0.12) < 0.06
	for i in n:
		var bx: float = r.position.x + 6.0 + i * 24.0
		var br := Rect2(bx, r.position.y + 4.0, 16.0, 16.0)
		var done: bool = i < k.gest_i
		var col := C_GREEN if done else Color("#2a1a0e")
		var bg := Color("#d8f0d0") if done else Color("#f0e6cc")
		if i == k.gest_i:
			bg = Color("#fff2b0")
		if flash:
			bg = Color("#ffb0a0")
		c.draw_rect(br, bg)
		c.draw_rect(br, col if done else C_INK, false, 1.0)
		_draw_arrow(c, br.get_center(), k.gest[i], col)
	var frac := clampf(k.pat / k.pat_max, 0.0, 1.0)
	var bc := Color("#3a9a4a") if frac >= 0.6 else (Color("#d8a020") if frac >= 0.3 else Color("#d83a2a"))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, pw - 8, 3.0), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, (pw - 8) * frac, 3.0), bc)


# 奥数小孩头上的题：a + b = ?
func _draw_math_tag(c: Node2D, k: Dictionary) -> void:
	var head := scr(Vector2(k.pos.x, kid_top(k)))
	var txt := "%d + %d = ?" % [k.math_a, k.math_b]
	var w := 80.0
	var h := 32.0
	var bottom := head.y - 4.0 - float(k.slot % 2) * 15.0
	var r := Rect2(head.x - w / 2.0, bottom - h, w, h)
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.5))
	c.draw_rect(r, Color("#fff6d8"))
	c.draw_rect(r, C_INK, false, 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y - 1), Vector2(head.x + 3, r.end.y - 1), Vector2(head.x, r.end.y + 4)]), Color("#fff6d8"))
	c.draw_polyline(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x, r.end.y + 4), Vector2(head.x + 3, r.end.y)]), C_INK, 1.0)
	c.draw_string(f_hei_b, Vector2(r.position.x + 5, r.position.y + 11), "奥数", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, C_RED)
	c.draw_string(f_hei_b, Vector2(r.position.x + 5, r.position.y + 26), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2a1a0e"))
	var frac := clampf(k.pat / k.pat_max, 0.0, 1.0)
	var bc := Color("#3a9a4a") if frac >= 0.6 else (Color("#d8a020") if frac >= 0.3 else Color("#d83a2a"))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, w - 8, 3.0), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, (w - 8) * frac, 3.0), bc)


func _draw_arrow(c: Node2D, center: Vector2, code: int, col: Color) -> void:
	var s := 4.2
	match code:
		KEY_UP:
			c.draw_line(center + Vector2(0, s), center + Vector2(0, -s), col, 2.0)
			c.draw_line(center + Vector2(0, -s), center + Vector2(-s * 0.8, -s * 0.2), col, 2.0)
			c.draw_line(center + Vector2(0, -s), center + Vector2(s * 0.8, -s * 0.2), col, 2.0)
		KEY_DOWN:
			c.draw_line(center + Vector2(0, -s), center + Vector2(0, s), col, 2.0)
			c.draw_line(center + Vector2(0, s), center + Vector2(-s * 0.8, s * 0.2), col, 2.0)
			c.draw_line(center + Vector2(0, s), center + Vector2(s * 0.8, s * 0.2), col, 2.0)
		KEY_LEFT:
			c.draw_line(center + Vector2(s, 0), center + Vector2(-s, 0), col, 2.0)
			c.draw_line(center + Vector2(-s, 0), center + Vector2(-s * 0.2, -s * 0.8), col, 2.0)
			c.draw_line(center + Vector2(-s, 0), center + Vector2(-s * 0.2, s * 0.8), col, 2.0)
		KEY_RIGHT:
			c.draw_line(center + Vector2(-s, 0), center + Vector2(s, 0), col, 2.0)
			c.draw_line(center + Vector2(s, 0), center + Vector2(s * 0.2, -s * 0.8), col, 2.0)
			c.draw_line(center + Vector2(s, 0), center + Vector2(s * 0.2, s * 0.8), col, 2.0)


func _draw_kid_tag(c: Node2D, k: Dictionary) -> void:
	var parts: Array = []
	for it in k.items:
		var label: String = cat_name(it.cat)
		if k.story == "foreign":
			label = String(k.en)
		elif k.story == "martian":
			label = WordData.MARTIAN_MAP[it.cat]
		if it.state == "fetch" or it.state == "cook":
			label += "…"
		parts.append({"text": label, "state": it.state})
	var w := 0.0
	for p in parts:
		p.w = f_hei.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		w += p.w + 5.0
	w = w - 5.0 + 10.0
	var h := 20.0
	var head := scr(Vector2(k.pos.x, kid_top(k)))
	var bottom := head.y - 4.0 - float(k.slot % 2) * 15.0
	var r := Rect2(head.x - w / 2.0, bottom - h, w, h)
	sb_kid.draw(c.get_canvas_item(), r)
	c.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y - 1), Vector2(head.x + 3, r.end.y - 1), Vector2(head.x, r.end.y + 4)]), Color("#fffaf0"))
	c.draw_polyline(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x, r.end.y + 4), Vector2(head.x + 3, r.end.y)]), C_INK, 1.0)
	var x := r.position.x + 5.0
	for p in parts:
		var col := C_GREEN if p.state == "done" else (Color("#7a2a90") if k.story == "martian" else Color("#2a1a0e"))
		c.draw_string(f_hei, Vector2(x, r.position.y + 12), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		if p.state == "done":
			c.draw_line(Vector2(x, r.position.y + 8), Vector2(x + p.w, r.position.y + 8), C_GREEN, 1.0)
		x += p.w + 5.0
	var frac := clampf(k.pat / k.pat_max, 0.0, 1.0)
	var bc := Color("#3a9a4a") if frac >= 0.6 else (Color("#d8a020") if frac >= 0.3 else Color("#d83a2a"))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 5.5, w - 8, 3.5), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 5.5, (w - 8) * frac, 3.5), bc)


# ============================================================
# 画：底下一条（日子/手上/敲的字/进账/连击）、飘字、弹一下
func _draw_hud() -> void:
	var c := hud
	if phase == "card":
		return
	var y := PANEL_Y
	# 左：日子和钟
	_box(c, Rect2(6, y + 3, 144, 32))
	c.draw_string(f_kai, Vector2(11, y + 16), "8月7日", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_GOLD)
	c.draw_string(f_hei, Vector2(60, y + 15), wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e8c890"))
	var mins := 10 + int(floor(minf(t, DAY_LEN) / DAY_LEN * 50.0))
	c.draw_string(f_mono_b, Vector2(112, y + 16), "%d:%02d" % [11 + mins / 60, mins % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CREAM)
	c.draw_dashed_line(Vector2(11, y + 27), Vector2(145, y + 27), Color(1, 1, 1, 0.2), 2.0, 3.0)
	c.draw_line(Vector2(11, y + 27), Vector2(11 + 134 * clampf(t / DAY_LEN, 0, 1), y + 27), C_GOLD, 2.0)
	# 中：手上的事
	c.draw_string(f_hei_b, Vector2(158, y + 13), "手上", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e8c890"))
	for i in hand_limit:
		var r := Rect2(182 + i * 62, y + 2, 58, 14)
		var bg := Color(0, 0, 0, 0.35)
		if full_flash > 0.0 and tasks.size() >= hand_limit:
			bg = Color(0.75, 0.12, 0.1, 0.8)
		elif i == 0 and not tasks.is_empty():
			bg = Color("#8a3a1a")
		c.draw_rect(r, bg)
		c.draw_rect(r, C_GOLD if i == 0 and not tasks.is_empty() else Color("#7a4a22"), false, 1.0)
		var label := "·"
		if i < tasks.size():
			label = tasks[i].label
			if i == 0 and tasks[0].steps[0].get("wait", false):
				label += "·等起子"
		c.draw_string(f_hei, Vector2(r.position.x, r.position.y + 11), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, C_CREAM if i < tasks.size() else Color(1, 1, 1, 0.3))
	# 中：正在敲的
	var shown := buffer if buffer != "" else ("_" if fmod(real_t, 1.0) < 0.5 else " ")
	var tw := maxf(70.0, f_mono_b.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0)
	var shake := sin(real_t * 70.0) * 2.0 if err_t > 0.0 else 0.0
	var tr := Rect2(320 - tw / 2.0 + shake, y + 19, tw, 15)
	c.draw_rect(tr, Color(0.55, 0.08, 0.06, 0.9) if err_t > 0.0 else Color(20 / 255.0, 10 / 255.0, 4 / 255.0, 0.8))
	c.draw_rect(tr, Color("#8a5a2a"), false, 1.0)
	c.draw_string(f_mono_b, Vector2(tr.position.x, tr.position.y + 12), shown, HORIZONTAL_ALIGNMENT_CENTER, tw, 12, C_GOLD)
	# 右：进账和星
	_box(c, Rect2(490, y + 3, 144, 32))
	c.draw_string(f_hei, Vector2(495, y + 15), "进账", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e8c890"))
	c.draw_string(f_mono_b, Vector2(520, y + 16), yuan(int(money_shown)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_GOLD)
	var bar := Rect2(495, y + 24, 134, 5)
	var top_money := STARS[2] * 1.15
	c.draw_rect(bar, Color(0, 0, 0, 0.45))
	c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(money_shown / top_money, 0, 1), bar.size.y)), Color("#e0a030"))
	for s in STARS:
		var sx := bar.position.x + bar.size.x * s / top_money
		var lit := money_shown >= s
		c.draw_string_outline(f_hei_b, Vector2(sx - 5, y + 31), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 2, Color(0, 0, 0, 0.7))
		c.draw_string(f_hei_b, Vector2(sx - 5, y + 31), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, C_GOLD if lit else Color(0.45, 0.4, 0.35))
	# 连击
	if combo >= 2 and phase == "play":
		var cs := 1.0 + combo_pop / 0.2 * 0.3
		var txt := "连击 ×%d" % combo
		c.draw_set_transform(Vector2(630, 314), 0.0, Vector2(cs, cs))
		var cw := f_hei_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		c.draw_string_outline(f_hei_b, Vector2(-cw, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		c.draw_string(f_hei_b, Vector2(-cw, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_GOLD)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 敲完弹一下
	for g in ghosts:
		var u: float = g.age / 0.4
		var gs := 1.0 + 0.25 * u
		var gw := f_hei_b.get_string_size(g.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0
		var gp: Vector2 = g.pos + Vector2(0, -22 - 1.25 * 30.0 * u)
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
	# 上课/下课/放学
	if not banner.is_empty():
		var u: float = banner.age / 2.2
		var ba := clampf(minf(banner.age / 0.2, (2.2 - banner.age) / 0.4), 0.0, 1.0)
		var bw := f_kai.get_string_size(banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
		var br := Rect2(320 - bw / 2.0, 30 - u * 4.0, bw, 30)
		c.draw_rect(br, Color(0.1, 0.05, 0.02, 0.75 * ba))
		c.draw_rect(br, Color(C_GOLD, ba), false, 1.0)
		c.draw_string(f_kai, Vector2(br.position.x, br.position.y + 22), banner.text, HORIZONTAL_ALIGNMENT_CENTER, bw, 20, Color(C_GOLD, ba))


func _box(c: Node2D, r: Rect2) -> void:
	c.draw_rect(r, Color(0, 0, 0, 0.35))
	c.draw_rect(r, Color("#7a4a22"), false, 1.0)


# ============================================================
# 画：开门牌 / 说话 / 收摊卡
func _draw_over() -> void:
	var c := over
	if phase == "card":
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
	var r := Rect2(90, 34, 460, 292)
	_frame(c, r)
	var x := r.position.x + 24
	var w := r.size.x - 48
	c.draw_string(f_kai, Vector2(r.position.x, r.position.y + 40), "第6天 · 停电", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, C_INK)
	c.draw_string(f_hei, Vector2(r.position.x, r.position.y + 62), "8月7日 星期四 · 上午 · 姥姥的小卖部", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color("#7a5a3a"))
	c.draw_line(Vector2(x, r.position.y + 72), Vector2(x + w, r.position.y + 72), Color("#c8a878"), 1.0)
	c.draw_multiline_string(f_kai, Vector2(x, r.position.y + 94), "姥姥说：今天白天要停电，店里一暗就点蜡烛。", HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1, Color("#7a5a8a"))
	var lines := [
		"货架上的字照样敲，备好的货小孩来了自己拿",
		"有人要泡面就敲「泡面」，花猫来了敲「赶猫」",
		"白天中段停电：画面一暗，敲「蜡烛」点一支",
		"点上 3 支蜡烛电就来了；撑过这一阵就照常卖",
		"奥数、聋哑、老外小孩照旧，明天就是开幕式",
	]
	var yy := r.position.y + 126
	for l in lines:
		c.draw_string(f_hei_b, Vector2(x, yy), "·", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_RED)
		c.draw_multiline_string(f_hei, Vector2(x + 10, yy), l, HORIZONTAL_ALIGNMENT_LEFT, w - 10, 12, -1, Color("#3a2414"))
		yy += 32 if f_hei.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > w - 10 else 20
	c.draw_string(f_hei, Vector2(x, yy + 6), "进账到 %s / %s / %s 各亮一颗 ★" % [yuan(STARS[0]), yuan(STARS[1]), yuan(STARS[2])], HORIZONTAL_ALIGNMENT_LEFT, w, 11, Color("#8a5a2a"))
	c.draw_string(f_hei, Vector2(r.position.x, r.end.y - 38), "敲拼音。敲错不用删，接着敲对的就行；退格删一个，Esc 全清", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#7a6a50"))
	if fmod(real_t, 1.0) < 0.65:
		c.draw_string(f_hei_b, Vector2(r.position.x, r.end.y - 16), "按 空格 开门", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, C_RED)


func _draw_talk(c: Node2D) -> void:
	var top := 360.0 * 0.45
	c.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(640, top), Vector2(640, 360), Vector2(0, 360)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.04, 0.02, 0.01, 0.92), Color(0.04, 0.02, 0.01, 0.92)]))
	var pt: Texture2D = talk.portrait
	var slide := clampf(talk_age / 0.2, 0.0, 1.0)
	c.draw_texture(pt, Vector2(8 - (1.0 - slide) * 30.0, 360 - pt.get_height()), Color(1, 1, 1, slide))
	var x := 200.0
	c.draw_string(f_hei_b, Vector2(x, 248), talk.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C_TEAL)
	c.draw_multiline_string(f_hei_b, Vector2(x, 274), talk.line, HORIZONTAL_ALIGNMENT_LEFT, 420, 17, -1, C_CREAM)
	# 回话框
	var lay := _station_layout(talk.t, talk.p, 20, 11, f_hei_b, f_mono)
	var cols: Array = lay[0]
	var inner: float = lay[1]
	var w := inner + 60.0
	var r := Rect2(620 - w, 314, w, 40)
	c.draw_rect(r, Color("#f4ead0"))
	c.draw_rect(r, C_GOLD, false, 2.0)
	c.draw_string(f_hei, Vector2(r.position.x + 6, r.position.y + 14), "回：", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8a6a4a"))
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
	var r := Rect2(110, 40, 420, 280)
	_frame(c, r)
	c.draw_string(f_kai, Vector2(r.position.x, r.position.y + 38), "8月7日 · 收摊了", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, C_INK)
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
		["准确率", "%d%%" % int(round(result.acc * 100.0))], ["卖了", yuan(sales)], ["备了货", "%d 件" % int(result.stocked)],
	]
	for i in stats.size():
		var col := i % 3
		var row := i / 3
		var sx := r.position.x + 30 + col * 125.0
		var sy := r.position.y + 152 + row * 36.0
		c.draw_string(f_hei, Vector2(sx, sy), stats[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8a6a4a"))
		c.draw_string(f_hei_b, Vector2(sx, sy + 17), stats[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#3a2414"))
	c.draw_line(Vector2(r.position.x + 24, r.position.y + 226), Vector2(r.end.x - 24, r.position.y + 226), Color("#c8a878"), 1.0)
	c.draw_string(f_hei_b, Vector2(r.position.x, r.position.y + 246), "存钱罐 +%s（工钱 3元 + 两成 %s + 自营 %s）" % [yuan(result.total), yuan(result.share), yuan(stall.earned)], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, C_INK)
	if result_t > 2.4 and fmod(real_t, 1.0) < 0.65:
		c.draw_string(f_hei_b, Vector2(r.position.x, r.end.y - 12), "按 空格 收摊回家", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, C_RED)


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
	# 聋哑小孩的手势：跟着按方向键
	for k in kids:
		if k.story == "deaf" and not k.understood and k.phase == "wait":
			_gesture_key(k.gest[k.gest_i])
			return
	for k in kids:
		if k.story == "math" and not k.understood and k.phase == "wait":
			_math_key(k.math_a + k.math_b)
			return
	var goal := ""
	if targets.has("lazhu") and not targets.lazhu.disabled:
		goal = "lazhu"
	if goal == "" and targets.has("ganmao") and not targets.ganmao.disabled:
		goal = "ganmao"
	# 烤肠机上冒烟 / 快焦 / 焦了的先办：挑最急的那根
	if goal == "":
		var best_t := 1e9
		for id in targets:
			if not String(id).begins_with("grill:") or targets[id].disabled:
				continue
			var gs: Variant = grill[int(String(id).substr(6))]
			if gs == null:
				continue
			var left := 0.5
			if gs.state == "flip":
				left = flip_window - float(gs.t)
			elif gs.state == "ready":
				left = ready_window - float(gs.t)
			elif gs.state == "burnt":
				left = 0.0
			if left < best_t:
				best_t = left
				goal = id
	if goal == "" and targets.has("kettle") and not targets.kettle.disabled:
		goal = "kettle"
	if goal == "":
		for id in targets:
			if String(id).begins_with("bowl:") and not targets[id].disabled:
				goal = id
				break
	if goal == "" and targets.has("stall"):
		goal = "stall"
	if goal == "":
		var best := -1.0
		for id in targets:
			if not String(id).begins_with("shelf:") or targets[id].disabled:
				continue
			var cat: String = String(id).substr(6)
			var nk := _neediest(cat)
			var score := 2.0
			if not nk.is_empty():
				score = 20.0 + (1.0 - nk.pat / nk.pat_max) * 10.0
			if score > best:
				best = score
				goal = id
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
		want = {"start": "02_姥姥", "grill": "04_烤肠", "deaf0": "06_聋哑翻译", "noodle0": "05_泡面"}.get(talk.id, "")
	elif phase == "play" and talk.is_empty():
		if t > 6.5 and not targets.is_empty():
			want = "03_备货"
		if targets.has("shelf:sausage"):
			want = "05_烤肠机"
		for id in targets:
			if String(id).begins_with("grill:"):
				want = "05_烤肠机"
				break
		for k in kids:
			if k.phase == "wait" and k.story == "foreign":
				want = "07_老外"
			if k.phase == "wait" and k.story == "deaf" and not k.understood and not k.translated:
				want = "08_聋哑手语"
			if k.phase == "wait" and k.story == "math" and not k.understood:
				want = "12_奥数"
			if k.phase == "linger" and k.card:
				want = "09_干脆面"
		if blackout:
			want = "14_停电"
		if cat_active:
			want = "13_花猫"
		if t > DAY_LEN - 18.0:
			want = "10_傍晚"
	elif phase == "result" and result_t > 3.0:
		want = "11_收摊"
	if want == "" or shots_done.has(want):
		return
	shots_done[want] = true
	_snap(want)


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("user://d6_%s.png" % name)
