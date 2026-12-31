extends RefCounted
# One real order drives the hints. No synthetic input, no tutorial order, no second inventory.
const PANEL=Rect2(13,41,306,57)
const INPUTS={"soda":"qishui","qizi":"qizi","empty":"huishou"}
var step:=""
var owner:=-1
var finished:=false
var ready:=false
var grace:=0.
var elapsed:=0.
var focus_rect:=Rect2()
var grace_used:=0.
func set_step(next:String) -> void:
	if next==step:return
	step=next;elapsed=0.;grace=6. if step in ["soda","qizi"] else 0.
# The first ice customer really claims the prepared slot. No free item or scripted sale.
const STOCK_STEPS={"prep":0,"packing":1,"stocked":1,"take":2,"taken":2}
var stock_slot:=-1
func start_stock(s) -> void:
	if finished or s.next_story!=0:return
	set_step("prep")
	sync_stock(s)
func sync_stock(s) -> void:
	if step=="taken":
		if elapsed>=1.8:set_step("")
		return
	if stock_slot<0:
		for i in s.stock.slots.size():
			if s.stock.slots[i].get("cat","")=="bing":stock_slot=i;break
		if stock_slot<0:
			if s.stock.free_slot()<0:set_step("")
			return
	var slot:Dictionary=s.stock.slots[stock_slot]
	if slot.is_empty():set_step("taken")
	elif s.t>=13.:set_step("")
	elif not slot.ready:set_step("packing")
	elif s.next_story>0:set_step("take")
	else:set_step("stocked")
func skip() -> void:
	if step in STOCK_STEPS:
		set_step("");return
	set_step("");finished=true
func sync(s) -> void:
	if finished:return
	if s.soft_stop:skip();return
	if step in STOCK_STEPS:sync_stock(s);return
	var child={}
	for k in s.kids:
		if k.get("story","")=="bottle" and k.lane==4:child=k;break
	if owner<0:
		if child.is_empty() or child.phase!="wait" or not child.path.is_empty():return
		owner=child.id;ready=child.has("tray")
	if step=="empty" or step=="collect":
		if s.empties==0:skip()
		elif s.empty_booked:set_step("collect")
		elif not s.choices().any(func(o):return o.cat=="empty"):skip()
		return
	if child.is_empty() or child.id!=owner:skip();return
	if child.phase=="out":
		if s.has_basket():skip()
		elif child.paid and s.empties>0:set_step("empty")
		else:skip()
	elif child.phase=="drink":set_step("drink")
	elif child.reserved:set_step("pass")
	else:set_step(child.cat)
func tick(s,dt:float) -> float:
	elapsed+=dt
	# Give a new player reading time, but never block work, live movement, other customers or typing.
	if grace<=0 or s.backlog()!=0 or s.typed!="" or s.opening or s.kids.any(func(k):return k.id!=owner or not k.path.is_empty()):return dt
	var used=minf(grace,dt);grace-=used;grace_used+=used;return dt-used
func teaching(s,cat:String) -> bool:
	if step=="prep":return cat=="bing" and s.typed==""
	return step==cat and s.typed=="" and step in INPUTS
func shade(d) -> void:
	focus_rect=Rect2()
	if step=="":return
	if step=="pass" or step=="drink":return
	if step=="taken":return
	if step=="prep":focus_rect=Rect2(429,69,106,91)
	elif step in ["packing","stocked"]:focus_rect=Rect2(257,157,73,56)
	elif step=="take":focus_rect=Rect2(257,149,194,101)
	elif step=="soda":focus_rect=Rect2(4,231,100,77)
	elif step=="qizi":focus_rect=Rect2(47,200,65,77)
	else:focus_rect=Rect2(7,271,105,58)
	var word:String=d.sim.stock.shelf.bing[1] if step=="prep" else INPUTS.get(step,"-")
	var a=focus_rect;var c=Color(.09,.045,.026,.30 if word.begins_with(d.sim.typed) else .09)
	d.rect(0,34,640,a.position.y-34,c);d.rect(0,a.end.y,640,332-a.end.y,c)
	d.rect(0,a.position.y,a.position.x,a.size.y,c);d.rect(a.end.x,a.position.y,640-a.end.x,a.size.y,c)
	d.draw_rect(a,Color("ffda79"),false,1.)
func draw(d) -> void:
	if step=="":return
	if step in STOCK_STEPS:compact44(d,STOCK_STEPS[step]);return
	var index=0 if step=="soda" else 2 if step in ["empty","collect"] else 1
	if d.feedback.fixed44:compact44(d,index);return
	var text="从红箱拿一瓶汽水。"
	match step:
		"qizi":text="汽水已备好，用箱边的起子开盖。" if ready else "用红箱旁的起子撬开瓶盖。"
		"pass":text="开好瓶，店员会递给小朋友。"
		"drink":text="等她喝完，空瓶会放进蓝箱。"
		"empty":text="每瓶限时 %d 秒，一次退一瓶。"%int(d.sim.WINDOW56)
		"collect":text="正在退瓶，一只空瓶退一角。"
	var x=PANEL.position.x;var y=PANEL.position.y
	d.box(x,y,306,57,d.PAPER,d.COAL)
	for i in 3:
		var at=x+8+i*76
		if i==index:d.rect(at,y+5,67,18,d.COAL)
		d.center(at+33,y+18,["1  拿汽水","2  用起子","3  退空瓶"][i],12,d.AMBER if i==index else d.INK)
		if i<2:d.center(at+71,y+18,">",12,d.MUTED)
	d.txt(x+245,y+18,"F3 跳过",11,d.MUTED)
	d.line(x+8,y+27,x+297,y+27,Color("c6a376"));d.txt(x+10,y+46,text,12,d.INK)
	if step in INPUTS:
		var key:String=INPUTS[step];var good=key.begins_with(d.sim.typed)
		d.box(x+222,y+31,76,21,d.COAL,d.MUTED,false)
		var start=x+260-d.wide(key,13)*.5;d.txt(start,y+46,key,13,d.MILK)
		if good:d.txt(start,y+46,d.sim.typed,13,d.AMBER)
	if step=="drink":d.center(x+260,y+46,"喝完再收",12,d.RED)


func compact44(d,index:int) -> void:
	var x=PANEL.position.x;var y=PANEL.position.y
	var tabs=["敲暗签","放进筐","来取货"] if step in STOCK_STEPS else ["拿汽水","用起子","退空瓶"]
	d.box(x,y,205,57,d.PAPER,d.COAL)
	for i in 3:
		var at=x+5+i*51
		if i==index:d.rect(at,y+5,48,18,d.COAL)
		d.center(at+24,y+18,tabs[i],12,d.AMBER if i==index else d.INK)
	d.txt(x+158,y+18,"F3 跳过",10,d.MUTED);d.line(x+6,y+27,x+198,y+27,Color("c6a376"))
	var note={"soda":"从红箱拿汽水","qizi":"用箱边起子开盖","empty":"%d 秒内退一瓶"%int(d.sim.WINDOW56),"pass":"开好瓶，店员会递给小朋友。","drink":"喝完放进提篮，收摊时一起退。" if d.sim.has_basket() else "等她喝完，再收蓝箱里的空瓶。","collect":"正在退瓶，一只空瓶退一角。"}
	if step in STOCK_STEPS:
		note={"prep":"先备一根小布丁","packing":"店员会把小布丁放进备货筐。","stocked":"备好了！小筐能放四份。","take":"买冰棍的客人会自己拿。","taken":"客人拿走了，钱也收到了！"}
	d.txt(x+9,y+46,note[step],12,d.INK)
	if step in INPUTS or step=="prep":
		var key:String=d.sim.stock.shelf.bing[1] if step=="prep" else INPUTS[step]
		var start=x+157-d.wide(key,13)*.5
		d.box(x+116,y+31,82,21,d.COAL,d.MUTED,false);d.txt(start,y+46,key,13,d.MILK)
		if key.begins_with(d.sim.typed):d.txt(start,y+46,d.sim.typed,13,d.AMBER)
