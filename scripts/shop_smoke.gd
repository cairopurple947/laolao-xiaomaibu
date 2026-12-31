extends SceneTree
## godot --headless --audio-driver Dummy --path . --script res://scripts/shop_smoke.gd
## 在独立进程中用真实场景和账本重现漏单、双碗、进货、升级及武松剧情。

const START := "res://scripts/母版回归/00_开场剧情_留空可编辑.tscn"
const DT := 1.0 / 60.0
var checks := 0
var failures := 0
var ledger


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _scene(path: String):
	if change_scene_to_file(path) != OK:
		push_error(path)
		quit(1)
		return null
	await scene_changed
	current_scene.set_process(false)
	return current_scene


func _press(scene, key: int, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	event.unicode = unicode
	scene._unhandled_input(event)


func _type(scene, text: String) -> void:
	for letter in text:
		_press(scene, letter.to_upper().unicode_at(0), letter.unicode_at(0))


func _waiter(shop, item: String) -> Dictionary:
	shop._spawn({"cats": [item], "pat": 55.0})
	var kid: Dictionary = shop.kids.back()
	kid.phase = "wait"
	kid.pos = kid.goal
	shop._sync()
	return kid


func _first_order(shop) -> void:
	_check(shop.talk.id == "start" and shop.t == 0, "第一单应暂停时钟")
	_type(shop, "we")
	_press(shop, KEY_BACKSPACE)
	_type(shop, "eilong")
	_check(shop.talk.is_empty() and shop.tasks.size() == 1, "第一次敲词应直接安排拿货")
	_press(shop, KEY_SPACE)
	shop._process(0.4)
	_check(shop.resting and shop.t == 0, "暂停时仍在计时")
	_press(shop, KEY_SPACE)
	for i in 180:
		shop._tasks_tick(DT)
		if shop.carry == "latiao":
			break
	_check(shop.carry == "latiao", "没有拿到辣条")
	shop._leave(shop.kids[0], false)
	var kid := _waiter(shop, "gan")
	_type(shop, shop.targets["shelf:gan"].code)
	for i in 300:
		shop._tasks_tick(DT)
	_check(shop.tasks.is_empty() and shop.served == 1 and kid.items[0].state == "done", "已离开的顾客堵住了队列")
	var soda := _waiter(shop, "soda")
	_type(shop, "qishui")
	for i in 360:
		shop._tasks_tick(DT)
	_check(shop.targets.has("qizi"), "没有开瓶提示")
	shop._leave(soda, false)
	shop._tasks_tick(DT)
	_check(shop.carry == "" and shop.tasks.is_empty() and not shop.targets.has("qizi"), "无人认领的汽水仍在等起子")


func _two_bowls(shop, day: int) -> void:
	shop.phase = "play"
	for i in 2:
		_waiter(shop, "noodle")
		_type(shop, shop.targets["shelf:noodle"].code)
	for i in 600:
		shop._tasks_tick(DT)
		shop._cook_tick(DT)
	shop._sync()
	_check(shop.targets.has("bowl:1") and shop.targets.has("bowl:0"), "D%d 未同时泡好两碗" % day)
	_type(shop, shop.targets["bowl:1"].code)
	_check(not shop.bowls[0].claimed and shop.bowls[1].claimed, "D%d 敲第二碗却端了第一碗" % day)
	for i in 300:
		shop._tasks_tick(DT)
	if shop.targets.has("bowl:0"):
		_type(shop, shop.targets["bowl:0"].code)
	for i in 300:
		shop._tasks_tick(DT)
	_check(shop.served == 2 and shop.bowls == [null, null], "D%d 双碗没有全部送达" % day)


func _counter(shop) -> void:
	shop.phase = "play"
	shop.t = 20.0
	var balance: int = ledger.cash_jiao
	for item in ["latiao", "candy"]:
		_waiter(shop, item)
		_type(shop, shop.targets["shelf:" + item].code)
		for i in 500:
			shop._tasks_tick(DT)
			shop._kids_tick(DT)
		shop._sync()
		_check(shop.targets.has("stall"), "没有出现门口自营订单")
		_type(shop, "xiaoqi" if item == "latiao" else "chou")
		shop.t += 15.0
	_check(shop.stall.earned == 30 and ledger.flag_stock == 4 and ledger.lottery_opened.size() == 1, "库存或抽奖计数有误")
	shop._finish()
	_check(ledger.cash_jiao == balance + 30 + 30 + 4 and ledger.last_day_summary.total_jiao == 64, "自营收入多算或漏算")


func _miss_all(shop) -> void:
	shop._space()
	for i in 4000:
		if shop.phase == "result":
			break
		if not shop.talk.is_empty():
			_type(shop, shop.talk.code)
		shop._process(0.05)
	_check(shop.phase == "result" and shop.served == 0, "漏单测试未完成")
	_check(shop.wusong_shown and shop.heroes_sent == 3, "漏单不应跳过武松和三位好汉")


func _run() -> void:
	seed(42008)
	ledger = root.get_node("GameLedger")
	for i in 3:
		var intro = await _scene(START)
		_press(intro, KEY_ESCAPE)
		_press(intro, KEY_SPACE)
		intro.advance()
		_check(current_scene == intro and intro._choosing(), "心愿可以被跳过")
		if i == 1:
			intro.gift_buttons[i].pressed.emit()
		else:
			_press(intro, KEY_1 + i)
		await scene_changed
		current_scene.set_process(false)
		_check(ledger.goal_cash_jiao == [800,1200,1800][i] and ledger.goal_name == ["悠悠球","拓麻歌子","MP4"][i], "心愿与金额不匹配")
	_first_order(current_scene)
	ledger.cash_jiao = 120
	var pc = await _scene("res://scripts/母版回归/第1天/第1天_晚上电脑.tscn")
	pc._on_reply_1()
	pc._on_buy_flags_5()
	pc._on_buy_lottery()
	pc._on_buy_lottery()
	_check(ledger.flag_stock == 0 and ledger.lottery_active and ledger.cash_jiao == 80, "第一晚预算或重复扣款")
	pc = await _scene("res://scripts/母版回归/第1天/第1天_晚上电脑.tscn")
	_check(pc.replied and pc.get_node("左侧_QQ聊天/消息框").text.contains(pc.reply_option_1), "重新载入后丢失回复")
	ledger.buy_flags(5, 50)
	_counter(await _scene("res://scripts/母版回归/第2天/第2天_白天.tscn"))
	ledger.reset_new_summer()
	_check(ledger.goal_cash_jiao == 800 and ledger.qq_replies.is_empty() and not ledger.lottery_active, "重新开始未清空账本")
	for i in 3:
		ledger.record_minigame_stars(i, 3)
	for upgrade in ["shoes", "flask", "notebook"]:
		_check(ledger.buy_upgrade(upgrade), "无法购买 " + upgrade)
	_check(ledger.get_available_stars() == 2 and not ledger.buy_upgrade("shoes"), "重复购买或扣星有误")
	for day in [3,5,6,7]:
		var shop = await _scene("res://scripts/母版回归/第%d天/第%d天_白天.tscn" % [day, day])
		_check(shop.hand_limit == 5 and shop.walk_speed == 180.0 and shop.kettle.water == 4, "D%d 升级没生效" % day)
		_two_bowls(shop, day)
	var tea = await _scene("res://scripts/母版回归/第4天/第4天_白天.tscn")
	for i in 2:
		for step in tea.current_recipe.steps:
			_type(tea, step)
	_check(tea.cups_done == 2, "第二杯奶茶不应触发手势教学")
	tea._process(76.0)
	_check(ledger.last_day_summary.day == 4 and ledger.last_day_summary.total_jiao > 500, "奶茶工资有误")
	_miss_all(await _scene("res://scripts/母版回归/第7天/第7天_白天.tscn"))
	# 全速模拟最后一班后，留给音频线程一小段时间释放正在播放的音效。
	current_scene.queue_free()
	await create_timer(0.25).timeout
	print("SHOP_SMOKE checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
