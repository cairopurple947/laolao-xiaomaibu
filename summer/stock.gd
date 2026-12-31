extends RefCounted
## Only an accepted prep job can reserve a space. No stock, payment or order
## queue crosses into another shift. A ticket is owned by a category, not a kid.
const ORIGIN=Vector2(268,181)
const PLACES=[Vector2(278,192),Vector2(288,188),Vector2(298,184),Vector2(308,180)]
const BASE=preload("res://summer/assets/trayBase.png")
const RIM=preload("res://summer/assets/trayRim.png")
const SHADE=preload("res://summer/assets/trayShadow.png")
const FIRST={"latiao":"weilong","gan":"xiaohuanxiong","peng":"xianbei","candy":"dabaitu","tang":"beibingyang","bing":"xiaobuding"}
var slots:Array=[{},{},{},{}]
var shelf:Dictionary={}
var bags:Dictionary={}
var rng=RandomNumberGenerator.new()
var prepared:=0
var collected:=0
func setup(words:Dictionary,seed_value:int,keep_first_latiao:=false) -> void:
	rng.seed=seed_value+1818
	for cat in FIRST:
		var pool:Array=words[cat].duplicate()
		var first:Array
		if keep_first_latiao and cat=="latiao":
			first=pool.filter(func(p):return p[1]==FIRST[cat])[0]
			pool.erase(first)
		else:
			first=pool.pop_at(rng.randi_range(0,pool.size()-1))
		shelf[cat]=first;bags[cat]=pool
func rotate(cat:String,words:Dictionary) -> void:
	var pool:Array=bags[cat]
	var new_cycle=pool.is_empty()
	if new_cycle:pool.append_array(words[cat])
	var index=rng.randi_range(0,pool.size()-1)
	if cat=="gan" and shelf[cat][1]=="xiaohuanxiong" and pool.size()==words[cat].size()-1:
		for j in pool.size():
			if pool[j][1]=="mofashi":index=j;break
	elif new_cycle and pool[index][1]==shelf[cat][1]:index=(index+1)%pool.size()
	shelf[cat]=pool.pop_at(index)
func free_slot() -> int:
	for i in slots.size():
		if slots[i].is_empty():return i
	return -1
func count(ready_only:=false) -> int:
	var total=0
	for s in slots:
		if not s.is_empty() and (not ready_only or s.ready):total+=1
	return total
func reserve(cat:String) -> int:
	var i=free_slot()
	if i>=0:slots[i]={"cat":cat,"ready":false,"owner":-1}
	return i
func claim(k:Dictionary) -> void:
	if k.reserved or k.phase in ["out","drink"] or k.has("tray"):return
	for ready in [true,false]:
		for i in slots.size():
			var s=slots[i]
			if s.is_empty() or s.owner!=-1 or s.cat!=k.cat or s.ready!=ready:continue
			s.owner=k.id;k.tray=i;k.take_left=.32
			if k.cat=="soda":
				k.cat="qizi";k.key="qizi";k.name="起子"
			else:
				k.reserved=true
				if k.phase=="wait":k.phase="booked"
			return
func release(k:Dictionary) -> void:
	if k.has("tray"):
		var s=slots[k.tray]
		if not s.is_empty() and s.owner==k.id:s.owner=-1
		k.erase("tray")
func place(i:int) -> void:
	slots[i].ready=true;prepared+=1
func consume(k:Dictionary) -> bool:
	if not k.has("tray"):return false
	var s=slots[k.tray]
	if s.is_empty() or not s.ready or s.owner!=k.id:return false
	slots[k.tray]={};k.erase("tray");collected+=1
	return true
# Back-to-front order: contact shadow, inner wall, four real items, front wicker lip.
func draw_basket(d,layer:Node2D) -> void:
	layer.draw_texture(SHADE,ORIGIN+Vector2(-3,0))
	layer.draw_texture(BASE,ORIGIN)
	for i in range(slots.size()-1,-1,-1):
		var s=slots[i]
		if s.is_empty() or not s.ready or taking(d,s):continue
		var tex:Texture2D=d.held_texture(s.cat)
		layer.draw_texture(tex,PLACES[i]-(tex.get_size()*.5).round())
	layer.draw_texture(RIM,ORIGIN+Vector2(0,1))

func taking(d,s:Dictionary) -> bool:
	if s.owner==-1 or s.cat=="soda":return false
	for k in d.sim.kids:
		if k.id==s.owner and k.phase=="booked" and k.take_left<.32:return true
	return false

func draw(d) -> void:
	# Keep the order bubbles clear even when the basket is empty.
	d.protected_rects.append(Rect2(ORIGIN-Vector2(1,10),Vector2(50,35)))
	for k in d.sim.kids:
		if not k.has("tray") or k.phase!="booked" or k.cat=="qizi":continue
		var s=slots[k.tray]
		if not s.ready or k.take_left>=.32:continue
		var t=smoothstep(0.,.95,1.-k.take_left/.32)
		var pos:Vector2=PLACES[k.tray].lerp(d.receive27(k),t)-Vector2(0,15*sin(t*PI))
		var tex=d.held_texture(s.cat)
		d.draw_texture(tex,pos.round()-(tex.get_size()*.5).round())
		d.protected_rects.append(Rect2(pos.round()-Vector2(9,10),Vector2(18,20)))
