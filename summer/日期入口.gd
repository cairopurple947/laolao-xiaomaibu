extends Node2D
@export_range(1,7) var date:=1
@export_enum("day","night","cinema","ending","cast") var part:="day"
@export var game:=""
@export var 节奏配置:PacingConfig=preload("res://summer/节奏手感配置.tres")
func _ready():
	var d=$Day
	if d.testing:return
	if part=="cast":d.choose23();return
	GameLedger.prepare(date,part)
	var b=GameLedger.book
	d.actor23=b.cast23;d.muted=b.muted;d.wish=d.ITEMS.find(b.wish)
	d.audio20.level=b.settings.get("volume",0)
	for k in ["fast41"]:
		if b.settings.has(k):d.set(k,b.settings[k])
	for k in ["enabled","trail","fixed44"]:
		if b.settings.has(k):d.feedback.set(k,b.settings[k])
	if part in ["cinema","ending"]:
		d.curtain.start(d,b)
		d.curtain.page=b.page
		return
	if part=="night":
		d.enter_night(b)
		if b.asleep:$Night.app="end"
		if game!="":$Night.tap(game)
		return
	if b.phase=="result":
		d.mode="result";d.sim.ledger=GameLedger.last_day_summary;d.snd.set_music(false);return
	match date:
		1:d.begin(d.wish)
		2:d.start_august(b)
		3:d.start_third(b)
		6,7:d.start_late(date,b)
	if not b.goods.is_empty():
		# 仅承接货架及词袋。托盘、热食和当班预约不跨夜。
		d.sim.stock.shelf=b.goods.shelf.duplicate(true)
		d.sim.stock.bags=b.goods.bags.duplicate(true)
