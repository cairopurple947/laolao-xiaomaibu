extends "res://summer/ink.gd"
const TEAL=Color("144d56")
const NIGHT=Color("112e38")
const JADE=Color("247164")
const LEMON=Color("ffd979")
const PALE=Color("ffe9b0")
const READY=Color("aff1cc")
const PINK=Color("ff9870")
const EDGE=Color("271e1a")
const HELP={
    "香芋":["第一杯 · 先取粉","看小孩头顶的单子。敲口味，店员会取杯。"],
    "冰水":["第一杯 · 倒水","这杯要冰的。敲冰水，热饮就敲热水。"],
    "珍珠":["第一杯 · 加小料","两杯共用四格小料，按客人要的来加。"],
    "封口":["第一杯 · 封口","用红色封口机，封好后自动递杯收钱。"],
    "面糊":["鸡蛋仔 · 倒面糊","先倒面糊，再敲合盖，盖好才开始计时。"],
    "合盖":["鸡蛋仔 · 合盖","烤五秒。看烤盘边的进度，期间可以接单。"],
    "开盖":["鸡蛋仔 · 开盖","熟啦！及时开盖。下一份烤久了会半价。"],
    "装袋":["鸡蛋仔 · 装袋","装进牛皮纸袋，店员会送到客人手里。"],
    "补料":["补给 · 原料见底了","敲一次补料，把粉罐、小料和甜品都补满。"]}
var host
var sim
var bubble_rects: Array=[]
var tag_rects: Array=[]

func badge(x:float,y:float,t:String,on:=false) -> void:
    var w=wide(t,12)+10
    box(x,y,w,17,LEMON if on else PAPER,INK,false);center(x+w*.5,y+13,t,12,INK)

func shadow_text(x:float,y:float,s:String,size:int,c:Color) -> void:
    draw_string_outline(FONT,Vector2(roundf(x),roundf(y)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,EDGE)
    txt(x,y,s,size,c)

func frame(x:float,y:float,w:float,h:float) -> void:
    box(x,y,w,h,PAPER,EDGE);rect(x+2,y+2,w-4,3,Color("b44d2d"));rect(x+2,y+h-5,w-4,3,Color("d4ad75"))

func _draw() -> void:
    bubble_rects.clear();tag_rects.clear()
    if host==null:return
    sim=host.sim
    if host.mode=="intro" or sim==null:
        intro();return
    if host.mode=="end":
        finish();return
    var f:Dictionary=sim.focus()
    var teaching:Dictionary=sim.lesson()
    hud()
    host.cash.draw(self)
    for k in sim.customers:
        if k.status=="wait":bubble(k,f)
    timer()
    labels(f)
    if not teaching.is_empty() and teaching.id==f.get("id",-99):
        lesson(teaching)
    elif host.notice_time>0:
        var w:=wide(host.notices,12)+20
        box(8,304,w,21,NIGHT,Color("b59260"),false);txt(18,319,host.notices,12,PAPER)
    footer(f)
    if host.panel!="":modal()

func intro() -> void:
    var x:=357
    frame(x,166,272,177)
    txt(x+16,190,"8 月 5 日    /    第四天",12,MUTED)
    txt(x+16,218,"满满奶茶",23,TEAL)
    rect(x+125,200,3,19,RED);txt(x+138,216,"隔壁代班",14,RED)
    txt(x+16,241,"同学把店交给你了。先给我来杯香芋！",12,INK)
    line(x+16,252,x+254,252,Color("d1ab70"))
    txt(x+16,271,"Tab  换主角 · "+("男生" if host.actor==0 else "女生"),12,INK)
    txt(x+158,271,"0  节奏 · "+("舒缓" if host.easy else "正常"),12,INK)
    box(x+15,282,242,29,TEAL,INK,false);center(x+136,302,"回车开店   ·   跟着做第一杯",14,MILK)
    center(x+136,328,"Esc  回电脑    F3  免教学    F4  "+("开声音" if host.muted else "静音"),12,MUTED)

func hud() -> void:
    stamp(asset("hud48_ledger"),449,5,187,49)
    txt(460,24,"营业额",12,PAPER);host.cash.ledger(self);txt(532,24,"元",12,PAPER)
    txt(460,41,"连击",12,PAPER);txt(501,41,"× %d"%sim.combo,13,READY)
    for i in 3:stamp(asset("hud48_ink"+str(i) if i<sim.stars else "hud48_blank"),558+i*21,[18,17,18][i],21,21)
    box(6,6,165,38,NIGHT,Color("bb905a"),false);rect(8,8,161,34,TEAL);rect(88,11,1,27,Color("82aaa4"))
    for side in 2:
        var x:=14+side*81
        txt(x,22,"左杯" if side==0 else "右杯",12,PALE)
        var item:Dictionary={}
        for k in sim.customers:
            if k.id==sim.slot_ids[side]:item=k
        if item.is_empty():txt(x,37,"空位",12,Color("acc8bf"))
        else:
            txt(x,37,item.name,12,MILK)
            host.draw_item(self,"cup%d"%item.fi,Vector2(x+52,24),23)
            for n in item.steps.size():rect(x+43+n*4,38,3,2,LEMON if n<item.done else Color("568e86"))
    box(252,5,136,22,Color("152f34e9"),Color("bf9d68"),false)
    var minutes:=480+floori(sim.time*600./sim.D.length)
    center(320,21,"8月5日   %02d:%02d"%[floori(minutes/60.),minutes%60],13,PAPER)
    rect(254,26,132*(sim.time/sim.D.length),2,LEMON)

func bubble(k:Dictionary,focus:Dictionary) -> void:
    var active:bool=k.id==focus.get("id",-3)
    var title:String=k.name
    var sub:=""
    if k.kind=="tea":
        title=("冰 · " if k.cold else "热 · ")+k.name+"奶茶"
        sub="＋"+"、".join(k.steps.slice(2,k.steps.size()-1))
    if k.at==k.steps.size():sub="正在递送"
    elif k.kind=="waffle" and k.done==2:sub="等出炉" if sim.heat>0 else "烤好了！"
    elif sim.next_word(k)=="补料":sub="等补料"
    var h:=44 if sub!="" else 29
    var w:=maxf(66,maxf(wide(title),wide(sub))+18)
    var x:=roundf(clampf(k.pos.x-w*.5,3,637-w));var height:=roundf([69.,68.,72.,71.5][k.skin]*clampf(.78+(k.pos.y-152)*.00185,.78,1.05));var y:float=k.pos.y-height-h-10
    bubble_rects.append(Rect2(x,y,w,h))
    var edge:=JADE if active else INK
    box(x,y,w,h,Color("fff7d7") if active else PAPER,edge)
    if active:draw_rect(Rect2(x-1,y-1,w+2,h+2),LEMON,false,1)
    var tail:float=k.pos.x
    for j in 6:
        rect(tail-5+j,y+h+j-1,11-2*j,1,edge)
        if j<4:rect(tail-4+j,y+h+j-1,9-2*j,1,PAPER)
    center(x+w*.5,y+16,title,12,TEAL if k.cold else INK)
    if sub!="":center(x+w*.5,y+31,sub,12,RED if k.at!=k.steps.size() else JADE)
    var patience:float=k.left/k.limit
    rect(x+4,y+h-7,w-8,3,Color("d7bd8b"));rect(x+4,y+h-7,(w-8)*patience,3,JADE if patience>.36 else RED)

func marker(at:Vector2) -> void:
    var p:=at.round();var c:=LEMON
    for sx in [-1,1]:
        for sy in [-1,1]:
            var v:=p+Vector2(sx*13,sy*12)
            for pair in [Vector2(-sx*6,0),Vector2(0,-sy*5)]:
                draw_line(v,v+pair,EDGE,3);draw_line(v,v+pair,c,1)

func labels(f:Dictionary) -> void:
    var choices:Array=sim.options();var seen:={};var target:String=f.get("word","")
    # Anchors are tied to physical stations, never to NPC movement.
    if not f.is_empty():choices.push_front(f)
    for opt in choices:
        var w:String=opt.word
        if seen.has(w):continue
        seen[w]=true
        var on:=w==target
        var at:Vector2=sim.station(w)
        var text:String=w
        var py:bool=on and sim.typed!=""
        var width:=maxf(wide(text,13)+14,wide(opt.key,12)+13 if py else 0.)
        var ht:=34 if py else 20
        var anchor:=Vector2(at.x,at.y-24)
        if w in sim.MAP.extras:anchor=Vector2(at.x,at.y+36)
        if w in sim.IRON:anchor=Vector2(156,264)
        if w in ["双皮奶","蛋挞"]:anchor=Vector2(212,183) if w=="双皮奶" else Vector2(438,92)
        if w=="封口":anchor=Vector2(383,92)
        if w=="补料":anchor=Vector2(116,145)
        if w=="热水":anchor=Vector2(339,47)
        if w=="冰水":anchor=Vector2(395,46)
        var bounds:=Rect2(roundf(anchor.x-width*.5),roundf(maxf(32,anchor.y-ht*.5)),width,ht)
        for n in 5:
            if not tag_rects.any(func(r):return r.grow(1).intersects(bounds)):break
            bounds.position.y+=22
        tag_rects.append(bounds)
        var x:=bounds.position.x;var y:=bounds.position.y
        if on:marker(at)
        var color:=Color("fdf3cf") if on else Color("fce4b1")
        if w=="补料" and not on:color=Color("e9c8a0")
        var bg:=TEAL if on else Color("492e21ed")
        if on and sim.flash>0:bg=RED
        box(x,y,width,ht,bg,LEMON if on else Color("c29759"),false)
        center(x+width*.5,y+15,text,13,color)
        if py:
            var px:=x+(width-wide(opt.key,12))*.5
            txt(px,y+29,opt.key,12,Color("b5bdb9"));txt(px,y+29,sim.typed,12,LEMON)

func timer() -> void:
    if sim.oven_id<0:return
    for k in sim.customers:
        if k.id==sim.oven_id and k.at==2 and k.done==2:
            var left:float=sim.heat if sim.heat>0 else sim.cooling
            var ratio:float=sim.heat/sim.D.bake if sim.heat>0 else sim.cooling/8.
            box(120,229,78,21,COAL,AMBER,false);center(159,243,("烘烤 %.1fs" if sim.heat>0 else "出炉 %.1fs")%left,12,LEMON if sim.heat>0 else PINK)
            rect(122,246,74*ratio,2,AMBER if sim.heat>0 else PINK)

func lesson(t:Dictionary) -> void:
    var tip:Array=HELP[t.word]
    var x:=8;var y:=245;var w:=278
    if t.word in sim.IRON:y=46
    elif t.word=="补料":y=58
    frame(x,y,w,81)
    txt(x+11,y+20,tip[0],13,TEAL);txt(x+176,y+20,"停表 · F3 跳过",11,MUTED)
    txt(x+11,y+40,tip[1],12,INK)
    box(x+10,y+48,w-20,24,TEAL,INK,false)
    txt(x+21,y+65,"敲  "+t.word,13,MILK)
    txt(x+108,y+65,t.key,15,Color("b5cfc6"));txt(x+108,y+65,sim.typed,15,LEMON)

func footer(f:Dictionary) -> void:
    rect(0,332,640,28,Color("2d1f1c"));rect(0,333,640,1,Color("ffc574"));rect(0,334,640,1,Color("99613b"))
    if f.is_empty():txt(10,352,"正在忙…" if not sim.queue.is_empty() else "等客人站稳点单",12,PAPER)
    else:
        var title:String="接着敲  "+f.word
        if f.id==-2 and not sim.customers.any(func(k):return sim.next_word(k)=="补料"):title="可提前补料"
        txt(10,352,title,13,PAPER)
        if sim.typed!="":
            txt(129,352,f.key,13,Color("c2ac91"));txt(129,352,sim.typed,13,LEMON)
        elif sim.flash>0:txt(128,352,"再试试",12,PINK)
    if sim.queue.size()>0:
        for j in 4:rect(207+7*j,343,5,8,LEMON if j<sim.queue.size() else Color("765940"))
    for i in 3:
        var xx=[246,321,400][i];var key=["Tab","空格","F1"][i];badge(xx,338,key);txt(xx+wide(key)+15,352,["换单","暂停","帮助"][i],12,PALE)
    txt(480,352,"已接待 %d"%sim.served,12,PAPER)
    txt(558,352,"收尾中" if sim.closing else ("舒缓" if sim.slow else "剩余")+"%d秒"%ceili(sim.D.length-sim.time),12,AMBER)

func modal() -> void:
    rect(0,0,640,360,Color(0.04,.08,.1,.54))
    if host.panel=="pause":
        frame(152,107,336,146);center(320,145,"休息一下",19,TEAL)
        center(320,174,"营业、耐心和烤盘计时都已暂停。",13,INK)
        center(320,201,"空格继续     F1 帮助     R 主菜单",12,INK)
        center(320,229,"0 切节奏     F4 "+("开声音" if host.muted else "静音"),12,MUTED)
    else:
        frame(54,23,532,314);txt(75,52,"奶茶店 · 操作手册",17,TEAL);txt(455,51,"F1 / Esc 返回",12,MUTED)
        var lines=["看头顶点单，敲柜台上的中文全拼，打完一个词就执行。","口味 → 冰水 / 热水 → 小料 → 封口。店员自动取杯、送单、收钱。","两杯能交替做；Tab 换单，打对别单的词也会自动切换。","一次最多排四步。退格删一字母，Esc 清空。敲错保留已打字母。","料少可敲补料。蛋挞、双皮奶直接敲名字，鸡蛋仔要看烤盘。","面糊 → 合盖 → 等五秒 → 开盖 → 装袋。熟后八秒没开盖，半价。"]
        for i in lines.size():txt(75,80+i*19,lines[i],12,INK)
        line(75,187,562,187,Color("c7a56b"))
        var j:=0
        for w in sim.words:
            var x:=75+(j%4)*125;var y:=206+floori(j/4.)*19
            txt(x,y,w,12,TEAL);txt(x+42,y,sim.words[w],12,MUTED);j+=1
        txt(75,317,"0 舒缓 / 正常    F3 跳过教学    F4 声音    空格暂停    代班费 50 元 + 两成",12,RED)

func finish() -> void:
    var a:Dictionary=sim.result
    rect(0,0,640,360,Color(.05,.07,.08,.48));frame(135,36,370,289)
    center(320,74,"满满奶茶 · 收摊啦",21,TEAL)
    for i in 3:stamp(asset("hud48_ink"+str(i) if i<a.stars else "hud48_blank"),274+32*i,85,28,28)
    center(320,135,"奶茶 %d 杯   甜品 %d 份    漏单 %d"%[sim.made,a.served-sim.made,a.missed],14,INK)
    center(320,159,"准确率 %d%%     最高连击 %d     补料 %d 次"%[a.accuracy,a.combo,sim.refills],12,MUTED)
    line(159,173,481,173,Color("c29761"));center(320,195,"营业额 %s 元   ×   两成分成"%money(a.sales_jiao),14,INK)
    center(320,218,"保底 %s 元  ＋  分成 %s 元"%[money(a.wage_jiao),money(a.share)],14,INK)
    center(320,251,"今天挣了 %s 元"%money(a.total_jiao),19,RED)
    box(171,269,298,32,TEAL,INK,false);center(320,290,"回车    ·    结算工钱，去开电脑",13,MILK)
