extends RefCounted
# The web game's process-word pools, exported by 制作/原网页词库.py. The slot owns the food;
# the queue only owns an operation on it. No spare sausage ever enters the snack basket.
const DECK=preload("res://summer/kitchen64.json")
const LABEL={"SAUSAGE":"上烤肠","FLIP":"翻面","BURNT":"清焦","SERVE_SAUSAGE":"递烤肠","NOODLE":"冲泡面","SERVE_NOODLE":"端面","BOIL":"烧水"}
var grill
var table
var box
var active:Array=[{},{},{},{},{}]
var kettle:=false
var used={}
var words={}
var rng=RandomNumberGenerator.new()
var burnt:=0
var picked:=0
var stored:=0
var taken:=0
var seen_steps={}
var glow:=0.
# Front lane first. Neither the actor positions nor the number of visible labels
# changes these anchors. Reserve the whole footprint, including the two 1px gaps.
const TRAY=Rect2(177,182,80,56)
const LOCKED={"placing":"上烤肠","flip":"去翻面","ready":"去递出","burnt":"去清焦"}
func cell(i:int) -> Rect2:
	return Rect2(TRAY.position.x,TRAY.end.y-18-19*i,TRAY.size.x,18)
var next_station:=-1
var blocked=[]
func reset(s):
	grill=s.grill;grill.preset(false);grill.locks=true;grill.marks=true
	box=s.host.shop.art.box if 4 in s.perks else null
	s.host.shop.art.box.visible=box!=null
	if box!=null:box.reset(0);box.resize_tray(5)
	if s.third:
		table=s.desk;table.reset();table.stopped=true
		locate_counters()
	rng.seed=s.rng.seed+2364
	blocked=["qizi","qishui","huishou","chou","fuwa","chips","candy","drink"]
	for pool in s.WORDS.data.values():
		for w in pool:blocked.append(w[1])
func count() -> int:return box.stock.count(true) if box!=null else 0
func limit() -> int:return box.capacity if box!=null else 0
func available(cat:String) -> int:
	for i in (range(3) if cat=="sausage" else range(3,5)):
		if active[i].is_empty():return i
	return -1
func owner(s,id):
	if id<0:return {}
	for k in s.kids:
		if k.id==id and not k.paid and k.phase=="wait":return k
	return {}
func spare() -> int:
	var total=count()
	for i in 3:
		var a=active[i]
		if not a.is_empty() and a.state!="burnt":total+=1
	return total
func can_prep(s) -> bool:
	return box!=null and not s.opening and not s.soft_stop and available("sausage")>=0 and spare()<limit() and not (s.third and s.cat_left>0)
func put_away(s,i:int) -> bool:
	# Reserve room for cooking food as well as finished food. No keystroke or sale on transfer.
	if box==null or count()>=limit():return false
	var a=active[i]
	if a.is_empty() or a.lock or a.state!="ready":return false
	if not box.store_from(grill,i):return false
	var k=owner(s,a.owner)
	if not k.is_empty():k.erase("cooking")
	stored+=1;glow=.62;clear_slot(i);s.host.audio20.put("sausage")
	return true
func assign(s):
	if s.soft_stop:return
	for a in active:
		if not a.is_empty() and a.owner>=0 and not a.lock and owner(s,a.owner).is_empty():a.owner=-1
	if box!=null:
		for i in 3:put_away(s,i)
	for k in s.orders():
		if k.cat not in ["sausage","noodle"] or k.has("cooking"):continue
		if k.cat=="sausage" and count()>0 and box.take():
			taken+=1;k.reserved=true;k.phase="warm_take";k.take_left=.42;continue
		for a in active:
			if a.is_empty() or a.cat!=k.cat or a.owner>=0 or a.state=="burnt" or (a.lock and a.state=="ready"):continue
			a.owner=k.id;k.cooking=true;break
func clash(text:String) -> bool:
	for other in blocked:
		if text.begins_with(other) or other.begins_with(text):return true
	for w in words.values():
		if text.begins_with(w.key) or w.key.begins_with(text):return true
	return false
func pick(pool:String):
	var deck=DECK.data[pool];var start=0 if not seen_steps.has(pool) else rng.randi_range(0,deck.size()-1)
	seen_steps[pool]=true
	for pass64 in 2:
		for j in deck.size():
			var pair=deck[(start+j)%deck.size()]
			if (pass64==0 and used.has(pair[1])) or clash(pair[1]):continue
			used[pair[1]]=true;return pair
	push_error("No compatible word for "+pool);return deck[0]
func issue(s,list:Array,live:Array,token:int,pool:String,cat:String,who:int,slot:int,prep:=false):
	if not words.has(token) or words[token].pool!=pool:
		words.erase(token);var pair=pick(pool)
		words[token]={"key":pair[1],"name":pair[0],"pool":pool}
	var w=words[token];var rank=1 if pool in ["FLIP","SERVE_SAUSAGE","SERVE_NOODLE","BURNT"] else (14 if prep else 2)
	var id=who if who>=0 else -300-token
	var item={"id":id,"lane":rank,"cat":cat,"key":w.key,"name":w.name,"cook":pool,"token":token,"index":slot,"buyer":who,"prep":prep,"caption":LABEL[pool]}
	if prep:item.caption="备烤肠"
	if slot>=0 and not active[slot].is_empty() and active[slot].state=="soggy":item.caption="半价端"
	list.append(item);live.append(token)
func targets(s,prefix:String) -> Array:
	if s.soft_stop:return []
	var list=[];var live=[]
	for i in 5:
		var a=active[i]
		if a.is_empty() or a.lock:continue
		var pool=""
		match a.state:
			"flip":pool="FLIP"
			"burnt":pool="BURNT"
			"ready","soggy":
				if i>=3:pool="SERVE_NOODLE"
				elif box==null and a.owner>=0:pool="SERVE_SAUSAGE"
		if pool!="":issue(s,list,live,i,pool,a.cat,a.owner,i)
	if table!=null and table.water==0 and table.boiling<=0 and not kettle:issue(s,list,live,7,"BOIL","noodle",-1,-1)
	for cat in ["sausage","noodle"]:
		if cat=="noodle" and (table==null or table.water==0):continue
		if cat=="sausage" and box!=null and spare()>=limit():continue
		var index=available(cat)
		if index<0:continue
		if cat=="sausage" and next_station>=0 and active[next_station].is_empty():index=next_station
		var buyer=-1
		for k in s.orders():
			if k.cat==cat and not k.has("cooking"):buyer=k.id;break
		if buyer<0 and (cat!="sausage" or not can_prep(s)):continue
		if cat=="sausage":next_station=index
		issue(s,list,live,5 if cat=="sausage" else 6,cat.to_upper(),cat,buyer,index,buyer<0)
	for key in words.keys():
		if not live.has(key):words.erase(key)
	return list.filter(func(o):return o.key.begins_with(prefix))
func accept(s,w):
	var i=w.index;var pool=w.cook;var k=owner(s,w.buyer)
	words.erase(w.token)
	if pool=="BOIL":kettle=true
	elif pool in ["SAUSAGE","NOODLE"]:
		if w.prep and not can_prep(s):return
		if pool=="SAUSAGE":next_station=-1
		active[i]={"cat":w.cat,"owner":w.buyer,"lock":true,"state":"placing","secs":0.}
		if i>=3:table.water-=1
		if not k.is_empty():k.cooking=true
	else:
		active[i].lock=true
		if pool in ["SERVE_NOODLE","SERVE_SAUSAGE"] and not k.is_empty():
			k.reserved=true;k.phase="booked";k.erase("cooking")
			if i>=3:k.bowl=i-3;k.soggy=active[i].state=="soggy"
			if k.story in ["grill","bowl"]:s.opening=false
	var task={"action":w.cat,"cook":pool,"index":i,"k":k if not k.is_empty() else {"id":-500,"lane":-1,"bowl":maxi(i-3,0)}}
	s.queue.append(task)
func process_job(s,job) -> bool:
	# True continues into the normal carry and payment animation; false finishes a machine action.
	var i=job.index;var pool=job.cook
	if pool=="BOIL":
		kettle=false;table.boiling=6.;s.refills+=1;s.host.snd.play("clink");return false
	var a=active[i];a.lock=false
	match pool:
		"SAUSAGE":change(i,"raw",5.)
		"FLIP":change(i,"heating",5.)
		"NOODLE":change(i,"steep",7.)
		"BURNT":clear_slot(i)
		"SERVE_NOODLE","SERVE_SAUSAGE":
			clear_slot(i)
			if job.k.id<0:return false
			if pool=="SERVE_NOODLE" and job.k.get("soggy",false):s.soggy+=1
			picked+=1;return true
	s.host.snd.play("clink" if i>=3 else "pop");return false
func clear_slot(i):
	active[i]={}
	if i<3:grill.mode[i]="empty";grill.seconds[i]=0.;grill.display()
	else:table.bowls[i-3]="empty";table.seconds[i-3]=0.;table.refresh()
func change(i,state,seconds):
	active[i].state=state;active[i].secs=seconds
	if i<3:grill.mode[i]=state;grill.display()
	else:table.bowls[i-3]=state;table.refresh()
func burn(s,i):
	var a=active[i];var k=owner(s,a.owner)
	if not k.is_empty():k.erase("cooking")
	a.owner=-1;burnt+=1;change(i,"burnt",0.);s.host.snd.play("miss");s.host.toast("烤焦了，损失三角。",1.5)
var alarm_delay:=0.
var alarm_count:=0
func danger(a:Dictionary) -> bool:
	return not a.is_empty() and not a.lock and a.state in ["flip","ready"] and a.secs>0. and a.secs<=3.
func tick(s,dt):
	if s.soft_stop:return
	glow=maxf(0.,glow-dt);assign(s);grill.clock+=dt
	if table!=null:
		table.elapsed+=dt
		if table.boiling>0:
			table.boiling=maxf(0.,table.boiling-dt)
			if table.boiling<.00001:table.boiling=0.;table.water=3;s.host.snd.play("bell")
	for i in 5:
		var a=active[i]
		if a.is_empty() or a.lock or a.secs<=0:continue
		a.secs=maxf(0.,a.secs-dt)
		if a.secs<.00001:
			match a.state:
				"raw":change(i,"flip",7.);s.host.snd.play("bell")
				"heating":
					change(i,"ready",9.)
					if box!=null:
						if put_away(s,i):continue
						a.secs=0.
					else:s.host.snd.play("bell")
				"flip":burn(s,i)
				"ready":
					if i<3:burn(s,i)
					else:change(i,"soggy",0.)
				"steep":change(i,"ready",8.);s.host.snd.play("bell")
		if i<3:grill.seconds[i]=a.secs
		else:table.seconds[i-3]=a.secs
	# Single sound clock across all three slots; locked actions and automatic storage are safe.
	var least=INF
	for i in 3:
		if danger(active[i]):least=minf(least,active[i].secs)
	alarm_delay=maxf(0.,alarm_delay-dt)
	if least==INF:alarm_delay=0.
	elif alarm_delay==0.:
		s.host.snd.play("sizzle");alarm_count+=1
		alarm_delay=clampf(least*.26,.26,.68)
	grill.display()
	if table!=null:table.refresh()
# Only fixed sprite anchors are used; steam, customers and the selection never move a number.
var sites:Dictionary={}
const GREEN=Color("a4daa2")
const HEAT=Color("f2b76b")
const LATE=Color("ff9165")
func locate_counters():
	sites={
		"water":table.get_node("Thermos").global_position.round()+Vector2(-14,16),
		0:table.get_node("Bowl1").global_position.round()+Vector2(6,24),
		1:table.get_node("Bowl2").global_position.round()+Vector2(13,24)}
	if box!=null:sites["box"]=box.get_node("Shell").global_position.round()+Vector2(73,15)
func reserve_counters(used:Array):
	# Reserve even the empty bowls so labels do not jump when a timer starts or ends.
	var zone=Rect2(sites.water,Vector2.ZERO).expand(sites[0]).expand(sites[1])
	used.append(zone.grow(11))
	if sites.has("box"):used.append(Rect2(sites.box-Vector2(11,11),Vector2(22,22)))
func readings() -> Dictionary:
	var result={}
	if table.boiling>0:result["water"]=[table.boiling,6,HEAT,false]
	else:result["water"]=[table.water,int(table.Data.data.water),GREEN,true]
	if box!=null:result["box"]=[count(),limit(),HEAT if glow>0 else GREEN,true]
	for slot in 2:
		var a=active[slot+3]
		if a.is_empty() or a.lock:continue
		if a.state=="steep":result[slot]=[a.secs,7,HEAT,false]
		elif a.state=="ready":result[slot]=[a.secs,8,LATE if a.secs<2.5 else GREEN,false]
		elif a.state=="soggy":result[slot]=[0,8,LATE,false]
	return result
func dial(d,p:Vector2,value:float,capacity:int,tint:Color,stock:bool):
	# Inventory uses one tick per portion. A continuous arc is a running timer.
	d.draw_circle(p,10,Color("392419"))
	var arc=PI*.84;var radius=8.;var base=-arc*.5
	d.draw_arc(p,radius,base,-base,20,Color("80583f"),2.)
	if stock:
		for j in int(value):
			var start=base+j*arc/capacity
			d.draw_arc(p,radius,start+.06,start+arc/capacity-.06,6,tint,2.)
	elif value>0:
		d.draw_arc(p,radius,base,base+arc*clampf(value/capacity,0.,1.),20,tint,2.)
	d.center(p.x-1,p.y+5,str(ceili(value)),14,LATE if value==0 and not stock else d.MILK)
func draw_counters(d):
	var values=readings()
	for key in values:
		var v=values[key];dial(d,sites[key],v[0],v[1],v[2],v[3])
# Keep each Chinese grill label anchored. If the next roller is occupied, tuck
# its spelling alongside this row instead of covering or shuffling another word.
var readings_ui:Dictionary={}
var grill_words=[null,null,null]
var prefix_ui:=""
func plan_labels(s,choices,used):
	grill_words=[null,null,null]
	prefix_ui=s.prior_text if s.lesson_active() else s.typed
	var last=readings_ui;readings_ui={}
	for w in choices:
		if w.cat=="sausage":grill_words[w.index]=w
	if prefix_ui=="":return
	for i in 3:
		var w=grill_words[i]
		if w==null or not w.key.begins_with(prefix_ui):continue
		var r=cell(i)
		var free=i==2 or (grill_words[i+1]==null and active[i+1].is_empty())
		var tab=Rect2(r.position-Vector2(0,12),Vector2(80,12))
		if not free or (last.has(w.id) and last[w.id].end.x==r.position.x):
			tab=Rect2(r.position-Vector2(68,0),Vector2(68,18))
		readings_ui[w.id]=tab;used.append(tab)
func reading_width(parts:Array) -> int:
	var width=0
	for part in parts:width+=maxi(15,part.length()*6+2)
	return width
# Reuse the shelf's pixel glyphs, typed-letter colour and per-character completion.
func draw_word(d,r:Rect2,item,tab:Rect2) -> void:
	var parts:Array=d.feedback.PARTS.data[item.key]
	var typing=tab.has_area();var entered=prefix_ui.length() if typing else 0
	var span=reading_width(parts) if typing else 15*parts.size()
	var x=floorf(r.get_center().x-span*.5);var y=r.position.y
	var rx=roundf(tab.get_center().x-span*.5)
	for j in parts.size():
		var part:String=parts[j];var w=maxi(15,part.length()*6+2) if typing else 15
		var left=x+roundf((w-14)*.5)
		if typing:d.feedback.ruby(d,rx+roundf(w*.5),tab.position.y+floorf((tab.size.y-9)*.5),part,entered)
		entered-=part.length()
		if entered>=0:d.rect(left,y+2,14,14,d.AMBER)
		d.txt(left,y+14,item.name[j],14,d.COAL if entered>=0 else d.MILK)
		x+=w;rx+=w
func tag(d,k,used):
	var current=prefix_ui!="" and k.key.begins_with(prefix_ui)
	if current:d.feedback.matches.append(k.id)
	if k.cat=="sausage":
		d.feedback.word_rects[k.id]=cell(k.index);return
	# Reserve the expanded footprint before drawing even a compact, idle label.
	var full=reading_width(d.feedback.PARTS.data[k.key])+10
	var at=Vector2(130,287) if k.cook=="BOIL" else Vector2(240+full*.5,271 if k.index==3 else 304)
	var area=d.feedback.fit(at,Vector2(full,31),used,true)
	if not area.has_area():return
	used.append(area)
	var width=full if current else k.name.length()*15+10
	var r=Rect2(roundf(area.get_center().x-width*.5),area.end.y-19,width,19)
	var tab=Rect2()
	if current:
		tab=Rect2(area.position,Vector2(full,12));readings_ui[k.id]=tab
	var shown=area if current else r
	d.feedback.word_rects[k.id]=shown
	d.box(shown.position.x,shown.position.y,shown.size.x,shown.size.y,d.COAL,d.AMBER if current else Color("bd965f"),false)
	draw_word(d,r,k,tab)
func draw_row(d,i:int,item,prefix:String) -> void:
	var a=active[i]
	if item==null and a.is_empty():return
	var pos=cell(i).position;var x=pos.x;var y=pos.y
	var current=item!=null and prefix!="" and item.key.begins_with(prefix)
	d.rect(x,y,80,18,Color("972a17") if danger(a) else (Color("442b1c") if current else Color("312017")))
	d.rect(x,y,80,1,Color("b9814c"));d.rect(x,y+17,80,1,Color("23160e"))
	var seconds=0. if a.is_empty() else a.secs
	var tint=d.AMBER
	var duration=5.
	if item!=null:
		if seconds>0 and seconds<2.5:tint=Color("ff9769")
		var tab:Rect2=readings_ui.get(item.id,Rect2())
		if current:
			d.draw_rect(tab,Color("442b1c"))
			d.rect(tab.position.x,tab.position.y,tab.size.x,1,Color("b9814c"))
		draw_word(d,cell(i),item,tab)
		duration=7. if item.cook=="FLIP" else 9.
	elif a.lock:
		d.txt(x+2,y+13,LOCKED.get(a.state,"处理中"),12,d.PAPER)
		return
	else:
		var status={"raw":"正面烤","heating":"反面烤","ready":"已烤好"}
		d.txt(x+2,y+13,status[a.state],12,d.PAPER)
		if seconds>0:d.txt(x+54,y+13,"%d秒"%ceili(seconds),12,tint)
		if a.state=="ready":duration=9.
	if seconds>0:
		var urgent=danger(a)
		var pulse=.5+.5*cos(seconds*TAU*2.)
		if urgent:
			tint=Color("ff5432").lerp(Color("ffdf68"),pulse)
			d.draw_rect(Rect2(x,y,80,18),tint,false,1.)
			d.box(x+80,y,26,18,Color("a42b19"),tint,false)
			d.center(x+93,y+13,"!%d秒"%ceili(seconds),11,d.MILK)
		elif a.state in ["raw","heating"]:tint=Color("7ce5bd")
		d.rect(x+1,y+15,78,3,Color("724434"))
		d.rect(x+1,y+15,ceilf(78*clampf(seconds/duration,0.,1.)),3,tint)
func heat_alert(s,d):
	if s.lesson_active():return
	var slot=-1;var least=INF
	for i in 3:
		if danger(active[i]) and active[i].secs<least and grill_words[i]!=null:
			slot=i;least=active[i].secs
	if slot<0:return
	var word=grill_words[slot]
	var tip="快翻面" if word.cook=="FLIP" else "快递出"
	var glow=.5+.5*cos(least*TAU*2.)
	var gold=Color("ff9f46").lerp(Color("ffe983"),glow)
	d.box(194,6,229,32,Color("762019"),gold,false)
	d.stamp(d.asset("sausage61"),200,10,22,22)
	d.txt(229,27,tip+"！敲",14,d.PAPER);d.center(340,27,word.name,15,gold)
	d.box(377,9,42,24,gold,d.COAL,false);d.center(398,26,"%d秒"%ceili(least),14,d.COAL)
	d.rect(196,35,ceilf(225.*least/3.),2,gold)
func draw(s,d):
	if s.soft_stop:return
	heat_alert(s,d)
	var c=Color("39261c")
	for i in 3:draw_row(d,i,grill_words[i],prefix_ui)
	if table!=null:draw_counters(d)
	if s.opening:
		var a=active[3 if s.third else 0]
		if not s.third:
			for slot in active:
				if not slot.is_empty() and slot.owner>=0:a=slot;break
		var step=0;var tip="敲首字母，看拼音冲面。" if s.third else "敲首字母，看拼音上肠。"
		if not a.is_empty():
			match a.state:
				"placing":tip="店员正在过去。"
				"raw":tip="先烤 5 秒，等冒烟。"
				"flip":step=1;tip="敲翻面词，7 秒不翻会焦。"
				"heating":step=1;tip="另一面再烤 5 秒。"
				"steep":step=1;tip="碗旁倒数 7 秒，等端面词。"
				"ready":step=2;tip="打字端面，8 秒后会坨。" if s.third else "敲递烤肠的词，9 秒后会焦。"
				"soggy":step=2;tip="面坨了，敲端面词半价卖。"
				"burnt":step=0;tip="打字清掉焦肠，再烤一根。"
		var labels=["冲面","焖面","端面"] if s.third else ["放肠","翻面","递出"]
		var top=45
		d.box(10,top,204,53,d.PAPER,d.COAL)
		for j in 3:
			if j==step:d.rect(16+j*62,top+4,58,19,c)
			d.center(45+j*62,top+18,labels[j],12,d.AMBER if j==step else d.INK)
		d.txt(20,top+42,tip,12,d.INK)
		if s.third:d.draw_rect(Rect2(161,258,77,66),d.AMBER,false,1.)
		else:d.draw_rect(Rect2(177,189,81,61),d.AMBER,false,1.)
	for k in s.kids:
		if k.phase=="warm_take":
			var u=1.-k.take_left/.42;var p=Vector2(256,190).lerp(d.receive27(k),u)-Vector2(0,12*sin(PI*u));d.product("sausage",p.x,p.y)
