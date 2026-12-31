extends "res://summer/ink.gd"
var previous={}
var confirm:=false
var damaged:=false
func _ready():
	GameLedger.formal=false
	GameLedger.book={}
	if GameLedger.standalone:return
	previous=GameLedger.latest()
	damaged=previous.is_empty() and (FileAccess.file_exists(GameLedger.folder+"0.sav") or FileAccess.file_exists(GameLedger.folder+"1.sav"))
func _draw():
	hotspots.clear()
	rect(0,0,640,360,Color("09242d"))
	stamp(asset("aug8/wide"),0,30)
	rect(0,0,640,360,Color(.04,.07,.1,.36))
	box(155,46,330,260,PAPER,COAL)
	center(320,91,"姥姥的小卖部",29,RED)
	center(320,120,"二〇〇八年  ·  暑假",14,INK)
	if confirm:
		center(320,151,"重新开始会替换当前暑假，确定吗？",14,RED)
		button(189,174,262,37,"回车   开始新的暑假",str(KEY_ENTER),true)
		button(189,224,262,37,"Esc   取消",str(KEY_ESCAPE))
	elif not previous.is_empty():
		var part={"day":"开门","result":"收摊","night":"晚上","cinema":"开幕式","ending":"礼物","cast":"挑选主角"}[previous.phase]
		center(320,150,"8 月 %d 日  ·  %s    %s / %s 元"%[previous.day+1,part,money(previous.cash),money(previous.goal)],13,INK)
		button(189,174,262,37,"回车   继续暑假",str(KEY_ENTER),true)
		button(189,224,262,37,"N   新的暑假",str(KEY_N))
	else:
		button(189,173,262,40,"回车   开始暑假",str(KEY_ENTER),true)
		if damaged:center(320,243,"存档损坏，无法继续。",14,RED)
	center(320,286,"Esc   返回" if confirm else "Esc   退出",12,MUTED)
func _input(e):
	if e is InputEventMouseMotion:pointer=e.position;queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index==1:
		pointer=e.position;var code=hit()
		if code!="":choose(int(code))
	elif e is InputEventKey and e.pressed and not e.echo:choose(e.keycode)
func choose(k):
	if k==KEY_ESCAPE:
		if confirm:confirm=false;queue_redraw()
		else:get_tree().quit()
	elif k==KEY_N and not confirm:confirm=true;queue_redraw()
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if not confirm and not previous.is_empty():GameLedger.resume_week(previous)
		elif damaged and not confirm:confirm=true;queue_redraw()
		else:
			GameLedger.formal=not GameLedger.standalone
			GameLedger.travel(GameLedger.INTRO)
