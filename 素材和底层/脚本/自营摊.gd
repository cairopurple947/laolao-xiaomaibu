extends RefCounted
## 普通顾客付款后，偶尔在门边停下加买一面小旗或抽一次奖。
## 这笔钱全归玩家，成交时入账，不再参与收摊的两成分成。

const SPOT := Vector2(525, 310)
const PIN := Vector2(536, 105)
const WAIT := 13.0
var customer: Dictionary = {}
var flag := false
var elapsed := 0.0
var next_time := 10.0
var earned := 0


func invite(k: Dictionary, clock: float) -> bool:
	if not customer.is_empty() or clock < next_time or clock > 138.0:
		return false
	if GameLedger.flag_stock <= 0 and not GameLedger.lottery_active:
		return false
	flag = GameLedger.flag_stock > 0 and (not GameLedger.lottery_active or not flag)
	customer = k
	k.phase = "stall"
	k.goal = SPOT
	elapsed = 0.0
	next_time = clock + 10.0
	return true


func tick(dt: float) -> bool:
	elapsed += dt
	if elapsed < WAIT:
		return false
	customer = {}
	return true


func offer(live: Dictionary) -> void:
	if customer.is_empty() or elapsed == 0.0:
		return
	var word := "小旗" if flag else "抽"
	var py := "xiao qi" if flag else "chou"
	var label := "买小旗" if flag else "抽奖板"
	live["stall"] = {"t": word, "p": py, "code": WordData.strip_spaces(py), "disabled": false,
		"what": "%s %d秒" % [label, ceili(WAIT - elapsed)], "why": ""}


func sell() -> String:
	if customer.is_empty() or elapsed == 0.0:
		return ""
	customer = {}
	if flag:
		if GameLedger.flag_stock <= 0:
			return ""
		GameLedger.flag_stock -= 1
		GameLedger.cash_jiao += 20
		earned += 20
		return "小旗 +2元"
	var free: Array[int] = []
	for i in range(1, 13):
		if i not in GameLedger.lottery_opened:
			free.append(i)
	if free.is_empty():
		return ""
	var draw := GameLedger.open_lottery_cell(free.pick_random())
	if not draw.ok:
		return ""
	earned += 10
	return "抽中了！+1元" if draw.hit else "抽奖 +1元"
