extends RefCounted
# Visual feedback is driven by accepted inputs, never a second order queue.
const PARTS=preload("res://summer/syllables.json")
const RUBY=preload("res://summer/assets/ruby17.png")
const POS={"noodle":Vector2(166,255),"sausage":Vector2(214,188),"draw":Vector2(548,216),"english":Vector2(404,114),"candy":Vector2(42,222),"latiao":Vector2(115,193),"peng":Vector2(203,158),"gan":Vector2(267,124),"tang":Vector2(362,115),"bing":Vector2(467,120),"soda":Vector2(46,260),"qizi":Vector2(76,226),"empty":Vector2(54,316)}
const LABEL={"noodle":"泡面","cat":"赶猫","flag":"福娃","signal":"手势","english":"英文","draw":"抽奖","sausage":"烤肠","candy":"糖果","latiao":"辣条","peng":"膨化","gan":"干脆面","tang":"饮料","bing":"冰棍","soda":"汽水","qizi":"帮我开瓶"}
const TINT={"noodle":"ff9c65","signal":"77aa82","english":"7ac1d5","draw":"fea56f","sausage":"f3834b","candy":"ed96aa","latiao":"ff7361","peng":"ffd15b","gan":"ff993c","tang":"67ceaa","bing":"65d9ed","soda":"8d9cff","qizi":"ffab59","empty":"9eb8cb"}
var pulses:Array=[]
var done:Dictionary={}
var left:=0.0
var enabled:=true
var trail:=true
var face:=SystemFont.new()
var word_rects:Dictionary={}
var matches:Array=[]
var ink:=Color("302026")
var cream:=Color("fff5d8")
var gold:=Color("ffce65")
func _init() -> void:
	face.font_names=PackedStringArray(["Segoe UI Black","Arial Black","Segoe UI","Arial"])
	face.font_weight=900
func clear() -> void:
	pulses.clear();done.clear();left=0.
func tick(dt:float) -> void:
	for i in range(pulses.size()-1,-1,-1):
		pulses[i].age+=dt
		if pulses[i].age>=.260:pulses.remove_at(i)
	left-=dt
	if left<=0:done.clear()
func key(ch:String,wrong:bool,word:Dictionary) -> void:
	if not trail:pulses.clear()
	if enabled:
		pulses.append({"letter":ch,"wrong":wrong,"age":0.})
		if pulses.size()>4:pulses.pop_front()
	if not word.is_empty():done=word;left=.24
	elif not wrong:done.clear()
func echo(d) -> void:
	for j in pulses.size():
		var p=pulses[j];var t:float=p.age;var past=pulses.size()-1-j
		var rise=clampf(t/.053,0,1);var fall=clampf((t-.053)/.065,0,1);var fade=clampf((t-.116)/.144,0,1)
		var alpha=(1.-fade*fade)*.96*pow(.32,past)
		var z=roundi(54*(.63+.57*(1.-pow(1.-rise,3))-.2*(1.-pow(1.-fall,2))))
		var c=Color("bd3926" if p.wrong else "603120",alpha)
		var ch:String=p.letter;var w=face.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x
		var origin=Vector2(round(320.-3*past-w*.5),round(316.-10*fade-3*past+z*.25))
		var shift=z*.23 if ch in ["g","j","p","q","y"] else .03*z
		origin.y=minf(origin.y,floor(327.-shift))
		d.draw_string_outline(face,origin+Vector2(0,2),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,z,4,Color("46201a",alpha*.65))
		d.draw_string_outline(face,origin,ch,HORIZONTAL_ALIGNMENT_LEFT,-1,z,3,Color("fff6da",alpha))
		d.draw_string(face,origin,ch,HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)

# The ordered fallback is only for duplicated categories, moving actors and long shared prefixes.
func fit(pt:Vector2,sz:Vector2,used:Array,tag:bool) -> Rect2:
	var lim=Rect2(3,34,634,296)
	var shifts=[0,-23,23,-46,46,-69,69,-92,92] if tag else [0,13,26,40,55,75,-31]
	for dy in shifts:
		for dx in [0,-13,13,-26,26,-44,44,-66,66,-88,88]:
			var r=Rect2(Vector2(clampf(pt.x+dx-sz.x*.5,lim.position.x,lim.end.x-sz.x),clampf(pt.y-dy-sz.y,lim.position.y,lim.end.y-sz.y)).round(),sz)
			if used.all(func(o):return not o.intersects(r.grow(1))):return r
	for y in range(36,330-int(sz.y),8):
		for x in range(4,637-int(sz.x),12):
			var r=Rect2(x,y,sz.x,sz.y)
			if used.all(func(o):return not o.intersects(r.grow(1))):return r
	return Rect2()
func ruby(d,cx:float,y:float,s:String,n:int) -> void:
	var x=roundf(cx-(6*s.length()-1)*.5)
	for i in s.length():
		d.draw_texture_rect_region(RUBY,Rect2(x+i*6,y,5,9),Rect2((s.unicode_at(i)-97)*8,0,5,9),gold if i<n else cream)
# The bottom-centre is invariant for each product, even when the ruby line opens.
const SITES44={"noodle":Vector2(163,255),"sausage":Vector2(215,187),"draw":Vector2(555,226),"english":Vector2(401,115),"candy":Vector2(50,201),"latiao":Vector2(110,166),"peng":Vector2(167,131),"gan":Vector2(276,101),"tang":Vector2(353,66),"bing":Vector2(482,107),"soda":Vector2(42,270),"qizi":Vector2(73,236),"empty":Vector2(54,326)}
var fixed44:=true
func round49(d,x,y,w,h,r,c) -> void:
	var rr:int=clampi(r,0,6)
	d.rect(x,y+rr,w,h-2*rr,c)
	for i in rr:
		var pad=[0,1,1,2,3,5,6][rr-i]
		d.rect(x+pad,y+i,w-2*pad,1,c)
		d.rect(x+pad,y+h-1-i,w-2*pad,1,c)
func bubble45(d,k,used:Array) -> void:
	var chosen=k.id==d.sim.focus_item().get("id",-1)
	var ht=d.height28(k)*clampf(.78+(k.pos.y-152.)*.00185,.78,1.05)
	var anchor:Vector2=(k.pos-Vector2(0,ht+7)).round()
	var packet:Texture2D=null if d.sim.second else d.packs.orders.get(k.key)
	var w=46 if packet else 38;var h=47 if packet else 32
	var x=roundi(anchor.x-w*.5);var y=roundi(anchor.y-h)
	if k.lane==3 and k.phase=="wait":x=mini(x,265-w)
	var rr=Rect2(x,y,w,h)
	# Prefer the same counter spot after another customer passes or the clerk moves away.
	var parked=k.get("speech50",Rect2())
	if parked.size==rr.size and not used.any(func(o):return o.intersects(parked)):rr=parked
	elif used.any(func(o):return o.intersects(rr)):rr=fit(anchor,Vector2(w,h),used,false)
	if rr.has_area():k.speech50=rr
	if not rr.has_area():return
	used.append(rr);d.card_rects.append(rr)
	picture(d,rr,k.get("item",k.cat),k.pat/k.limit,chosen,anchor.x,packet)
	if k.has("cooking"):
		for j in 3:d.rect(rr.end.x-9,rr.position.y+7+j*5,3,3,Color("be6c33"))

func symbol(d,key,x,y,size=20):
	if key=="draw":
		d.box(x-11,y-9,22,18,Color("f48b38"),d.INK,false)
		for i in 12:d.rect(x-9+5*(i%4),y-7+5*floori(i/4.),3,4,Color("165754") if i%3 else Color("b32b24"))
		return
	var tex=d.asset("opener44") if key=="qizi" else (d.asset("fuwa2") if key=="flag" else d.held_texture(key))
	var span=(tex.get_size()*size/maxf(tex.get_width(),tex.get_height())).round()
	d.stamp(tex,x-floorf(span.x*.5),y-floorf(span.y*.5),span.x,span.y)

func picture(d,r,item,ratio,chosen,anchor,packet:Texture2D=null):
	var x=r.position.x;var y=r.position.y;var w=r.size.x;var h=r.size.y
	var tip=clampi(roundi(anchor),x+7,x+w-7)
	var rim=Color("402018");var fill=Color("ffe096") if chosen else Color("fff8dd")
	var bar=Color("cb3823") if ratio<.35 else Color("dc7621") if ratio<.50 else Color("368561")
	round49(d,x+1,y+2,w,h,5,Color(.14,.045,.02,.44));round49(d,x,y,w,h,5,rim)
	round49(d,x+1,y+1,w-2,h-2,4,Color("eb8829") if chosen else Color("e0b681"))
	round49(d,x+2,y+2,w-4,h-5,3,fill)
	for i in 6:
		d.rect(tip-5+i,y+h-1+i,11-2*i,1,rim)
		if i<5:d.rect(tip-4+i,y+h-2+i,9-2*i,1,fill)
	if packet:d.stamp(packet,x+6,y+3)
	else:symbol(d,item,x+w*.5,y+13)
	d.rect(x+5,y+h-7,w-10,3,Color("dbb982"));d.rect(x+5,y+h-7,ceilf((w-10)*clampf(ratio,0,1)),3,bar)
	if chosen:
		for i in 5:d.rect(x+3+i,y+8+i,1,11-i*2,Color("af451e"))

func tag(d,k,used:Array,completed:bool) -> void:
	if k.cat=="cat":
		var typing=d.sim.typed!="" and k.key.begins_with(d.sim.typed)
		var height=32 if typing else 20
		var pos=d.sim.cat.position().round()
		var x=clampf(pos.x-17,3,603);var y=pos.y-45
		var cue=Rect2(x,y-height,34,height)
		var tab=Rect2(cue.position,Vector2(34,12)) if typing else Rect2()
		word_rects[k.id]=cue;used.append(cue)
		if typing:matches.append(k.id)
		var left=d.sim.cat.WINDOW if d.sim.cat.phase=="in" else d.sim.cat_left;var tint=Color("ff9165") if left<=2.5 else gold
		d.box(x,cue.position.y,34,height,ink,tint if typing else Color("bd965f"),false)
		d.sim.stove.draw_word(d,Rect2(x,y-20,34,20),k,tab)
		d.rect(x+2,y-3,30*left/d.sim.cat.WINDOW,2,tint)
		return
	if k.cat in ["draw","flag"]:
		var ticket=d.sim.bubble_rect(d);word_rects[k.id]=ticket;used.append(ticket);return
	if k.cat=="english":
		var phrase:String=k.key;var plate=Rect2(347,109,75,22)
		word_rects[k.id]=plate;used.append(plate);d.box(347,109,75,22,d.COAL,d.AMBER,false)
		d.center(384,125,phrase,14,d.MILK)
		if phrase.begins_with(d.sim.typed):d.txt(384-d.wide(phrase,14)*.5,125,d.sim.typed,14,d.AMBER)
		return
	var prefix:String=k.key if completed else d.sim.typed
	var preview=(d.lesson36.teaching(d.sim,k.cat) or (d.sim.opening and k.cat==("noodle" if d.sim.third else "sausage") and prefix=="")) and not completed
	var active=preview or (prefix!="" and k.key.begins_with(prefix))
	var typing_now=prefix!="" and k.key.begins_with(prefix) and not completed
	var packet:Texture2D=null if d.sim.second else d.packs.hand.get(k.key)
	var parts:Array=PARTS.data[k.key];var w:int=14+12*k.name.length()
	if active:
		w=16 if typing_now else 12
		for part in parts:w+=maxi(18 if typing_now else 15,part.length()*(7 if typing_now else 6)+2)
	if packet:w+=12
	var pos:Vector2=POS[k.cat];var sz=Vector2(w,(38 if typing_now else 32) if active else 19)
	var base_pt:Vector2=SITES44[k.cat]-Vector2(0,4 if typing_now else 0)
	var rr=Rect2((base_pt-Vector2(w*.5,sz.y)).round(),sz) if fixed44 else fit(pos+Vector2(0,10),sz,used,true)
	if not rr.has_area():return
	if packet or typing_now:rr.position.x=clampf(rr.position.x,3,637-w)
	used.append(rr)
	if not completed:
		word_rects[k.id]=rr
		if active and not preview:matches.append(k.id)
	var x=rr.position.x;var y=rr.position.y;var h=rr.size.y
	var quiet=k.get("prep",false) and not active
	var selected=active or (prefix=="" and k.id==d.sim.selected)
	var rim=Color("fb8067") if active and d.error_age>0 else (gold if selected else Color("bd965f"))
	if quiet and not selected:rim=Color("806046")
	if packet and not active:rim=Color("ffc661")
	if k.cat=="empty" and not active:
		var pulse:=0.5+0.5*sin(d.age*10.0)
		rim=Color("ff6c4a").lerp(Color("ffd966"),pulse)
	if typing_now:
		d.box(x-2,y-2,w+4,h+4,Color("5c321e"),Color("ffe27a"),false)
	d.box(x,y,w,h,Color("493329") if quiet else ink,rim,false)
	if packet:
		d.stamp(packet,x+3,y+int((h-14)/2))
		x+=12;w-=12
	else:d.rect(x+2,y+3,4,h-6,Color(TINT[k.cat]).darkened(.35 if quiet else 0.))
	if not active:d.center(x+w*.5+2,y+14,k.name,12,Color("d5ad80") if quiet and not selected else cream);return
	var u=x+(10 if typing_now else 8);var count=prefix.length()
	for j in parts.size():
		var s:String=parts[j];var span=maxi(18 if typing_now else 15,s.length()*(7 if typing_now else 6)+2);var cx=roundf(u+span*.5)
		ruby(d,cx,y+(4 if typing_now else 3),s,count)
		if count>=s.length():d.rect(cx-(8 if typing_now else 7),y+(17 if typing_now else 15),16 if typing_now else 14,17 if typing_now else 14,gold)
		d.center(cx,y+(31 if typing_now else (27 if fixed44 else 26)),k.name[j],15 if typing_now else 12,ink if count>=s.length() else cream)
		count-=s.length();u+=span
func render(d,orders:Array) -> void:
	word_rects.clear();matches.clear()
	var used=d.protected_rects.duplicate()
	for k in orders:
		if k.has("cook"):continue
		var finished=not done.is_empty() and done.cat==k.cat and k.get("prep",false) and d.sim.typed==""
		if finished:
			tag(d,done,used,true);word_rects[k.id]=used.back()
		else:tag(d,k,used,false)
	for k in orders:
		if k.has("cook"):d.sim.stove.tag(d,k,used)
	d.protected_rects=used.duplicate()
	for child in d.sim.orders():
		bubble45(d,child,used)
	d.sim.checkout.draw(d,used)
	echo(d)
