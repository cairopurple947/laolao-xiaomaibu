extends RefCounted
# Sales and stock are in this simulation only. The room and HUD are views, never the source of a sale.
const D = preload("res://play/day4.json").data
const MAP = preload("res://play/map.json").data
const LANES = [Vector2(474,231),Vector2(376,302),Vector2(565,265)]
const DOOR = Vector2(605,177)
const SPEED = 151.0
const MAX_QUEUE = 4
const IRON = ["面糊","合盖","开盖","装袋"]
const REFILL = -2
const NONE = -1
var host
var customers: Array = []
var queue: Array = []
var slot_ids := [-1,-1]
var stock: Dictionary
var available: Dictionary
var cap: Dictionary
var words := {}
var next_customer := 0
var sales := 0
var served := 0
var missed := 0
var hits := 0
var errors := 0
var combo := 0
var max_combo := 0
var made := 0
var refills := 0
var time := 0.0
var age := 0.0
var heat := 0.0
var cooling := 0.0
var cooked_late := false
var oven_id := -1
var slow := false
var closed := false
var closing := false
var guide := true
var lesson_refill := false
var lesson_iron := false
var restocking := false
var typed := ""
var selected := NONE
var foot := Vector2(280,209)
var direction := 1
var stride := 0.0
var walking := false
var held := ""
var reaching := false
var rear := false
var waiting_gap := 0.0
var result := {}
var stars := 0
var first_paid := false
var visits := 0
var flash := 0.0
var sold_counts := {"tea":0,"milk":0,"tart":0,"waffle":0}
var progress := 0.0
var last_word := ""
var feedback := 0.0

func setup(owner, tutorials: bool, easy: bool) -> void:
    host = owner
    guide = tutorials
    slow = easy
    for key in D.words:
        words[key] = "".join(D.words[key])
    cap = D.limits.duplicate()
    for i in 6: cap["powder%d" % i] = 3
    for i in 4: cap["mix%d" % i] = 3
    for key in cap: cap[key] = int(cap[key])
    stock = cap.duplicate()
    available = cap.duplicate()
    spawn()

func is_tea(menu: Array) -> bool:
    return MAP.flavors.has(menu[1])

func spawn() -> void:
    if next_customer >= D.orders.size() or waiting_gap > 0 or closing: return
    var menu: Array = D.orders[next_customer]
    if menu[0] > time: return
    var lanes := [0,1,2]
    var skins := [0,1,2,3]
    var drinks := 0
    for k in customers:
        if k.status != "out" or k.pos.distance_to(LANES[k.lane]) < 32:
            lanes.erase(k.lane)
            skins.erase(k.skin)
        if k.has("seat"):skins.erase(k.skin)
        if k.status == "out": continue
        if k.kind == "tea": drinks += 1
        if k.kind == "waffle" and menu[1] == "鸡蛋仔": return
    if lanes.is_empty() or (is_tea(menu) and drinks >= 2): return
    var lane: int = lanes[0]
    var id := next_customer
    var route := [Vector2(555,212),LANES[lane]]
    if lane == 1: route = [Vector2(559,224),Vector2(478,297),LANES[lane]]
    if lane == 2: route = [Vector2(592,219),LANES[lane]]
    var kind: String = {"双皮奶":"milk","蛋挞":"tart","鸡蛋仔":"waffle"}.get(menu[1],"tea")
    var steps: Array = [menu[1]]
    var price := int(D.prices.get(menu[1],20))
    var fi := -1
    var cold := false
    var limit := 24.0
    if kind == "tea":
        fi = MAP.flavors.find(menu[1]); cold = menu[2] == "冰水"
        steps = menu.slice(1);steps.append("封口")
        price = int(D.prices["双料" if steps.size()>4 else "奶茶"])
        limit = 32.0 if steps.size()==4 else 38.0
    elif kind == "waffle":
        steps = IRON.duplicate();limit = 36.0
    var skin: int = (id*3+1)%4
    if skin not in skins:skin=skins[0]
    var k := {"id":id,"lane":lane,"skin":skin,"pos":DOOR,"route":route,"distance":0.0,"face":-1,"status":"in","settle":0.0,"kind":kind,"name":menu[1],"fi":fi,"cold":cold,"steps":steps,"at":0,"done":0,"side":-1,"toppings":[],"price":price,"left":limit,"limit":limit,"paid":false,"late":false,"carry":"","out_time":0.0}
    customers.append(k);next_customer+=1;waiting_gap=2.25
    host.snd.play("door")

func need(k: Dictionary,word: String) -> Array:
    if MAP.flavors.has(word):return ["cup","powder%d"%k.fi]
    if MAP.extras.has(word):return ["mix%d"%MAP.extras.find(word)]
    return {"冰水":["ice"],"热水":["water"],"面糊":["batter"],"装袋":["sleeve"],"双皮奶":["milk"],"蛋挞":["tart"]}.get(word,[])

func next_word(k: Dictionary) -> String:
    if k.status!="wait" or k.at>=k.steps.size():return ""
    var word: String=k.steps[k.at]
    if word=="开盖" and (k.done<2 or heat>0):return ""
    if k.kind=="tea" and k.at==0 and not slot_ids.has(-1):return ""
    for part in need(k,word):
        if available[part]<=0:return "补料"
    return word

func candidate(k: Dictionary,w: String) -> Dictionary:
    return {"id":k.id,"kid":k,"word":w,"key":words[w]}

func options(prefix: String="") -> Array:
    var found := []
    var low := false
    var blocked := false
    for k in customers:
        var w := next_word(k)
        if w=="":continue
        if w=="补料":blocked=true;continue
        if words[w].begins_with(prefix):found.append(candidate(k,w))
    for v in available.values():
        if v<=1:low=true;break
    if (blocked or low) and not restocking and words["补料"].begins_with(prefix):
        var refill := {"id":REFILL,"word":"补料","key":words["补料"]}
        if blocked:found.push_front(refill)
        else:found.append(refill)
    return found

func lesson() -> Dictionary:
    if not guide or closing:return {}
    for k in customers:
        if k.status!="wait":continue
        var w:=next_word(k)
        if w=="补料" and not lesson_refill and not restocking:return {"word":w,"key":words[w],"id":REFILL}
        if w in ["","补料"]:continue
        if k.id==0 or (k.kind=="waffle" and not lesson_iron):return candidate(k,w)
    return {}

func focus() -> Dictionary:
    var choices:=options(typed)
    for k in choices:
        if k.id==selected:return k
    var teach:=lesson()
    for k in choices:
        if k.id==teach.get("id",NONE):return k
    return {} if choices.is_empty() else choices[0]

func cycle() -> void:
    var a:=options(typed)
    if a.is_empty():return
    var first:=focus()
    for i in a.size():
        if a[i].id==first.id:selected=a[(i+1)%a.size()].id;return

func erase(all_text: bool) -> void:
    if not typed.is_empty():host.audio20.undo()
    typed="" if all_text else typed.left(-1)
    if typed=="":selected=NONE
    flash=0.0

func letter(ch:String) -> void:
    if closed:return
    if queue.size()>=MAX_QUEUE:
        host.audio20.blocked();host.notice("手上有四件事，等店员忙完一件。",.8);return
    var choices:=options(typed+ch)
    if choices.is_empty():
        if options().is_empty():return
        errors+=1;combo=0;flash=.17;host.audio20.miss();return
    var best:=focus()
    var a:Dictionary=choices[0]
    for item in choices:
        if best.get("id",NONE)==item.id:a=item;break
    typed+=ch;selected=a.id;hits+=1;flash=0.0
    host.audio20.accepted(choices,typed.length(),combo)
    if typed!=a.key:return
    typed="";selected=NONE;combo+=1;max_combo=maxi(combo,max_combo)
    last_word=a.word;feedback=.31
    commit(a)

func lane(x:float) -> Vector2:
    var v:float=MAP.clerk[0][1]
    var u:=clampf((416.0-x)/42.0+v,MAP.clerk[1][0],MAP.clerk[0][0])
    return Vector2(416+42*(v-u),96+18*(u+v))

func station(word:String) -> Vector2:
    var i:int=MAP.flavors.find(word)
    if i>=0:
        var jar:Array=MAP.anchors["Jar%d"%i]
        return Vector2(jar[0],jar[1]-11)
    i=MAP.extras.find(word)
    if i>=0:
        var item:Array=MAP.anchors.Mix[i]
        return Vector2(item[0]-2,item[1]-6)
    return {"补料":Vector2(118,179),"冰水":Vector2(380,67),"热水":Vector2(343,81),"封口":Vector2(378,151),"双皮奶":Vector2(213,224),"蛋挞":Vector2(436,147),"面糊":Vector2(131,205),"合盖":Vector2(162,204),"开盖":Vector2(162,204),"装袋":Vector2(140,232)}[word]

func part(x:float,delay:float,event:String,back:=false) -> Dictionary:
    return {"spot":lane(x),"delay":delay,"op":event,"back":back}

# A typed command reserves its materials immediately; the room changes only once the clerk arrives.
func commit(a:Dictionary) -> void:
    var word:String=a.word
    var k:Dictionary=a.get("kid",{})
    var plan:=[]
    if word=="补料":
        available=cap.duplicate();restocking=true;lesson_refill=true
        plan=[part(193,.65,"restock",true)]
    else:
        for item in need(k,word):
            assert(available[item]>0)
            available[item]-=1
        k.at+=1
        var x:float=station(word).x
        if MAP.flavors.has(word):
            k.side=slot_ids.find(-1);assert(k.side>=0);slot_ids[k.side]=k.id
            plan=[part(x+42,.23,"powder",true),part(264+26*k.side,.23,"set_cup")]
        elif word in ["冰水","热水"]:
            plan=[part(x+41,.23,"water",true),part(264+26*k.side,.34,"pour")]
        elif MAP.extras.has(word):
            plan=[part(x-50,.22,"scoop"),part(264+26*k.side,.18,"mix")]
        elif word=="封口":
            plan=[part(264+26*k.side,.13,"lift"),part(328,.24,"load"),part(328,.50,"press"),part(328,.22,"sealed"),part(361,.28,"pickup"),part(361,.18,"pay")]
        elif word in IRON:
            plan=[part(202,.30,"bake")]
            if word=="装袋":
                lesson_iron=true;plan.append(part(359,.18,"pay"))
        else:
            plan=[part(x-58,.25,"dessert"),part(359,.14,"pay")]
    queue.append({"kid":k,"word":word,"plan":plan,"index":0,"wait":-1.0})

func on_spot(job: Dictionary,op: String) -> void:
    var k:Dictionary=job.kid
    var word:String=job.word
    if job.index==0 and op!="restock":
        for part_id in need(k,word):
            assert(stock[part_id]>0)
            stock[part_id]-=1
        host.refresh_stock()
    if op=="restock":
        stock=cap.duplicate();restocking=false;refills+=1;host.refresh_stock();host.notice("粉罐、小料和柜台都补满了。",1.55);host.audio20.put("other");return
    var side: String="left" if k.side==0 else "right"
    match op:
        "powder":
            held="tin%d"%k.fi;host.audio20.put("soda")
        "set_cup":
            held="";host.cups.set_cup(side,-2,false);host.dose(k.side,k.fi)
        "water":held="ice" if k.cold else "water";host.snd.play("clink")
        "pour":
            held="";host.dose(k.side,-1);host.cups.set_cup(side,k.fi,k.cold);host.snd.play("pop")
        "scoop":held="mix%d"%MAP.extras.find(word)
        "mix":
            held="";k.toppings.append(MAP.extras.find(word));host.cups.set_cup(side,k.fi,k.cold,k.toppings);host.snd.play("pop")
        "lift":held="cup%d"%k.fi;host.cups.take_cup(side)
        "load":held="";host.press.set_sealer("loaded",k.fi);host.snd.play("clink")
        "press":host.press.set_sealer("press",k.fi);host.audio20.cue("wrap",true)
        "sealed":host.press.set_sealer("sealed",k.fi);host.snd.play("pop")
        "pickup":host.press.set_sealer("idle");host.press.set_pickup(k.fi,k.toppings)
        "dessert":held=k.kind;host.audio20.put("other")
        "bake":
            match word:
                "面糊":oven_id=k.id;host.room.set_iron("poured");host.audio20.put("other")
                "合盖":host.room.set_iron("closed");host.snd.play("sizzle")
                "开盖":host.room.set_iron("ready");host.snd.play("clink")
                "装袋":host.room.set_iron("bagged");host.audio20.cue("wrap",true)
        "pay":host.handoff(k)

func finish_part(job:Dictionary,op:String) -> void:
    var k:Dictionary=job.kid
    if op=="bake" and job.word=="合盖":heat=D.bake;cooling=8.;cooked_late=false
    if op=="bake" and job.word=="装袋":held="wrap";host.room.set_iron("open");oven_id=-1
    if op=="pay":
        held=""
        if k.kind=="tea":host.press.set_pickup(-1);slot_ids[k.side]=-1;made+=1
        k.carry="cup%d"%k.fi if k.kind=="tea" else ("wrap" if k.kind=="waffle" else k.kind)
        leave(k,true)
    job.index+=1;job.wait=-1.0
    if job.index==job.plan.size():
        if not k.is_empty():k.done+=1
        queue.pop_front()

func work(dt:float) -> void:
    walking=false;reaching=false;rear=false
    if queue.is_empty():return
    var j:Dictionary=queue[0];var stage:Dictionary=j.plan[j.index]
    var gap:Vector2=stage.spot-foot
    if gap.length()>.01:
        var prev:=foot
        foot=foot.move_toward(stage.spot,dt*(SPEED+18*mini(2,queue.size()-1)))
        direction=1 if gap.x>0 else -1;walking=true;stride+=prev.distance_to(foot);rear=direction>0
        return
    reaching=true;rear=stage.back;direction=-1 if rear else 1
    if j.wait<0:
        j.wait=stage.delay;on_spot(j,stage.op)
    j.wait-=dt
    if j.wait<=0:finish_part(j,stage.op)

var card_seen:=false
func leave(k:Dictionary,paid:bool) -> void:
    if k.skin==0 and not card_seen:
        card_seen=true
        host.notice("小胖：拆了包干脆面，又是鲁智深！就差武松啦。",4.5)
    if k.status=="out":return
    k.paid=paid;k.status="out";k.route=[Vector2(525,222),Vector2(563,158)];k.out_time=0.0
    if k.lane==2:k.route=[Vector2(578,222),Vector2(563,158)]
    if k.lane==1:k.route.push_front(Vector2(459,271))
    if paid:
        var gain:int=k.price if not k.late else roundi(k.price*.5)
        sales+=gain;served+=1;sold_counts[k.kind]+=1;first_paid=true
        if k.kind=="waffle":heat=0.;cooling=0.;cooked_late=false
        if k.skin==1 and k.kind=="tea" and not closing and time < D.length-13:
            # Walk round the customer side of the counter, not through the griddle or the cabinet.
            k.seat=visits%2;visits+=1
            var xy:Array=MAP.nook.seats[k.seat]
            k.route=[Vector2(313,303),Vector2(225,322),Vector2(163,309),Vector2(xy[0],xy[1])]
            if k.lane!=1:k.route.push_front(Vector2(455,276))
        host.cash.accept(host,k.pos,gain)
        while stars<3 and sales>=D.stars[stars]:stars+=1;host.snd.star(stars)
    else:
        missed+=1;combo=0;host.snd.play("leave")
        if k.side>=0:
            slot_ids[k.side]=-1;host.dose(k.side,-1);host.cups.take_cup("left" if k.side==0 else "right")
        if k.id==oven_id:
            oven_id=-1;heat=0.;cooling=0.;cooked_late=false;host.room.set_iron("open")
        if selected==k.id:typed="";selected=NONE

func tick(dt:float) -> void:
    if closed:return
    age+=dt;flash=maxf(0,flash-dt);feedback=maxf(0,feedback-dt)
    var frozen:=not lesson().is_empty()
    var clock:=dt*(.70 if slow else 1.) if not frozen else 0.0
    if guide and not first_paid and missed==0:clock=0.
    time=minf(D.length,time+clock);waiting_gap-=dt if not frozen else 0.0
    if time>=D.length and not closing:
        closing=true;host.notice("打烊了，把店里这几单送完。",2.);host.snd.play("bell")
    if not closing and not frozen:spawn()
    if not frozen and heat>0.:
        heat=maxf(0.,heat-dt)
        if heat<=0:host.snd.play("bell");host.notice("鸡蛋仔熟了，敲「开盖」。",1.6)
    elif not frozen and oven_id!=-1 and cooling>0 and heat<=0:
        for w in customers:
            if w.id==oven_id and w.at==2 and w.done==2:
                cooling=maxf(0.,cooling-clock)
                if cooling<=0:w.late=true;cooked_late=true;host.notice("这份烤久了，按半价卖。",2.)
    for k in customers.duplicate():
        if k.has("sit"):
            k.sit-=dt
            if k.sit<=0.:
                k.erase("sit");k.route=[Vector2(162,310),Vector2(228,325),Vector2(330,317),Vector2(471,276),Vector2(556,200),Vector2(560,159)]
                k.carry=""
            continue
        if k.status=="out":k.out_time+=dt
        if not k.route.is_empty():
            var old:Vector2=k.pos
            var speed:float=104. if k.status=="out" else 94.
            k.pos=old.move_toward(k.route[0],speed*dt)
            k.distance+=k.pos.distance_to(old)
            if absf(k.pos.x-old.x)>.04:k.face=1 if k.pos.x>old.x else -1
            if k.pos.distance_to(k.route[0])<.01:k.route.pop_front()
            if k.route.is_empty() and k.status=="out":
                if k.has("seat") and k.carry!="":k.sit=5.6
                else:customers.erase(k)
        elif k.status=="in":
            k.settle+=dt
            if k.settle>=.16:
                k.status="wait";k.face=-1;host.snd.play("message")
        elif k.status=="wait" and k.at==k.done and (k.id!=0 or not guide):
            k.left-=clock
            if k.left<=0:leave(k,false)
    work(dt)
    if typed!="" and options(typed).is_empty():typed="";selected=NONE
    if not closing and next_customer==D.orders.size() and customers.all(func(k):return k.status=="out"):
        closing=true;time=D.length
    if closing and queue.is_empty() and customers.is_empty() and host.cash.receipts.is_empty():
        closed=true;var wage:=int(D.base);var share:=roundi(sales*float(D.rate)/100.)
        result={"day":4,"served":served,"missed":missed,"sales_jiao":sales,"wage_jiao":wage,"share":share,"total_jiao":wage+share,"stars":stars,"accuracy":roundi(hits*100./maxi(1,hits+errors)),"combo":max_combo}
        host.snd.result(stars)
