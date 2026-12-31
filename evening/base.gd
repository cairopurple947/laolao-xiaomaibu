extends "res://summer/ink.gd"
## A local, fictional 2008 desktop. No network or account access.
const BLUE=Color("165cbf")
const DARK=Color("163c73")
const BLACK=Color("202d44")
const WHITE=Color("fffef8")
const LINE=Color("99b6d7")
const SKY=Color("e2f2ff")
const WIN=Color("eff4fb")
const GOLD=Color("ffc851")
const UP=[
    ["小人书",1,"等久的小孩会翻书，5 秒内不掉耐心。"],
    ["回力鞋",2,"走路速度加快 20%。"],
    ["汽水提篮",2,"空瓶不过期，收摊敲一次 huishou 全退。"],
    ["收音机",2,"柜台多一台收音机，换一首夏日小曲。"]
]
const SHORT_EFFECTS=["耐心暂停 5 秒","走路快 20%","整篮退空瓶","换首背景曲"]
const EFFECTS=["等久的小孩看书，耐心停 5 秒","店员走路速度提高 20%","空瓶不过期，收摊一次全退","换一首夏日背景曲","可备 5 根，烤熟自动收进箱"]
const RESULT_KEYS=["newmine","shop","home"]
var arriving:=false
var menu55:=0
var slot55:=0
var confirm55:=false
var gain55:=0
var gain_time:=0.
const ROCKS=[[40,152,14,30],[102,130,10,50],[150,194,18,80],[185,121,12,50],[239,175,25,80],[288,119,13,50],[338,169,19,80],[405,134,15,50],[35,223,12,50],[102,228,20,80],[194,239,12,30],[303,239,15,50],[396,222,16,80]]
const KEYS=["jin","shi","wa","yu"]
var data:Dictionary={}
var app=""
var tucked=""
var unread:=true
var menu:=false
var age:=0.
var notice:=""
var delay:=0.
var stars_added:=0
var rocks:Array=[]
var elapsed:=0.
var remain:=40.
var score:=0
var turn:=0
var typed:=""
var angle:=0.
var rope:=14.
var phase:="idle"
var hauled:Array=[]
var pause_game:=false
var first_tip:=false
var echo_age:=0.
var panel_offset:=0
var saved:=false
var mines_hit:=0
var balloon_age:=0.
var draft:=""
var typo:=0.
var page:=0
func start_mine() -> void:
    gain_time=0.;rocks=ROCKS.duplicate(true);score=0;turn=0;typed="";remain=40.;elapsed=0.;angle=0.;rope=14.;phase="aim";hauled=[];pause_game=false;stars_added=0;mines_hit=0;delay=0.;snd.play("bell")
func tip() -> Vector2:return Vector2(222,47)+Vector2(sin(angle),cos(angle))*rope
func mine_key(c:String) -> void:
    if phase!="aim" or pause_game:return
    var word=KEYS[turn%KEYS.size()]
    if not word.begins_with(typed+c):snd.play("miss");return
    typed+=c;snd.key()
    if typed==word:phase="out";typed="";snd.play("toss")
func tick_mine(dt:float) -> void:
    if phase not in ["aim","out","in"]:return
    elapsed+=dt;remain-=dt;gain_time-=dt
    if remain<=0:finish_mine();return
    if phase=="aim":angle=1.22*sin(elapsed*1.33)
    elif phase=="out":
        rope+=230.*dt;var t=tip()
        for stone in rocks:
            if t.distance_to(Vector2(stone[0],stone[1]))<=stone[2]+3:
                hauled=stone;rocks.erase(stone);phase="in";snd.play("clink");break
        if t.x<5 or t.x>437 or t.y>257:phase="in"
    elif phase=="in":
        rope-=dt*(146. if not hauled.is_empty() else 280.)
        if rope<=14:
            if not hauled.is_empty():score+=int(hauled[3]);mines_hit+=1;hauled=[];snd.play("coin")
            turn+=1;rope=14;phase="aim"
            if rocks.is_empty():finish_mine()
func finish_mine() -> void:
    if phase=="done":return
    phase="done";var total=int(score>=60)+int(score>=150)+int(score>=260);stars_added=maxi(0,total-int(data.mine_stars));data.mine_stars+=stars_added;data.mine_best=maxi(int(data.mine_best),score);data.games+=1;saved=false;snd.result(total)
    menu55=1
    if data.has("played"):data.played[0]=true
    persist()

func win(x,y,w,h,title:String) -> void:
    rect(x+2,y+4,w+4,h+4,Color(.07,.12,.21,.21))
    box(x-2,y-2,w+4,h+5,BLUE,DARK);rect(x,y,w,h,WIN)
    for n in 22:
        var t=float(n)/21.
        rect(x,y+n,w,1,Color("479cff").lerp(Color("0957c8"),pow(t,.64)))
    rect(x+2,y+1,w-4,1,Color("92ccff"));rect(x,y+21,w,2,Color("073eaa"))
    var i=APPS.find(app)
    if i>=0:program_icon(i,x+5,y+3,17)
    elif app=="cards":icon(8,x+5,y+3,17)
    var fs=13 if wide(title,13)<=w-74 else 11
    txt(x+27,y+17,title,fs,DARK);txt(x+26,y+16,title,fs,WHITE)
    xp(x+w-43,y+3,18,17,"_","min",true);xp(x+w-22,y+3,18,17,"×","home",false,true)
func xp(x,y,w,h,text,action,blue=false,red=false) -> void:
    var hover=hot(x,y+panel_offset,w,h,action);var fill=Color("d54b33") if red else (Color("2876ce") if blue else Color("e9f2fe"));box(x,y,w,h,fill,WHITE if red else (Color("eaab3e") if hover else Color("4278b5")),false);rect(x+1,y+1,w-2,1,Color("a6cdf4") if blue else WHITE);center(x+w/2.,y+h/2.+4,text,12,WHITE if blue or red else DARK)
func ore55(p:Vector2,r:float,worth:int) -> void:
    var size=roundi(r*2+2);var x=roundi(p.x-size*.5);var y=roundi(p.y-size*.5)
    stamp(asset("ore55_"+str(worth)),x,y,size,size)
    var label=str(worth)
    rect(p.x-7,p.y-5,15,12,Color(.12,.06,.1,.65))
    for off in [Vector2(1,1),Vector2(-1,0),Vector2(0,-1),Vector2(1,0),Vector2(0,1)]:center(p.x+off.x,p.y+5+off.y,label,11,Color("291c26"))
    center(p.x,p.y+5,label,11,WHITE)
    if worth!=30 and sin(age*3.5+p.x*.9)>.83:
        rect(x+size*.26,y+size*.22-3,1,7,WHITE);rect(x+size*.26-3,y+size*.22,7,1,WHITE)

func pit_hud55() -> void:
    var hot_time=remain<10 and phase in ["aim","in","out"]
    center(40,19,"时间",11,PAPER);center(40,38,"%02d 秒"%ceili(maxf(0,remain)),15,Color("ff8161") if hot_time else MILK)
    center(123,19,"得分",11,PAPER);center(123,38,str(score),16,AMBER)
    for i in 3:
        var x=298+i*52;var goal=[60,150,260][i]
        if score>=goal:stamp(asset("star55"),x-8,8,16,16)
        else:draw_texture_rect(asset("star55"),Rect2(x-8,8,16,16),false,Color(.57,.61,.72,.73))
        center(x,38,str(goal),12,AMBER if score>=goal else MILK)
    if phase in ["done","intro"]:center(222,29,"星石矿场",17,INK);return
    if phase=="aim":
        var word=KEYS[turn%4];var x=222-wide(word,22)*.5
        txt(x,31,word,22,COAL);txt(x,31,typed,22,RED)
        if typed!="":rect(x,34,wide(typed,22),2,RED)
    else:center(222,29,"放钩中" if phase=="out" else "收钩中",15,INK)

func mine() -> void:
    var active=phase in ["aim","out","in"]
    win(94,22,452,288,"星石矿场    ·    末字母放钩    空格暂停    Esc 返回" if active else "星石矿场  ·  左右选择   回车确认   4 商店   Esc 返回")
    draw_set_transform(Vector2(98,46));stamp(asset("pit55"),0,0)
    # Gentle lantern glows and falling dust stay behind all of the playable targets.
    for x in [52,392]:
        for r in [8,14,21]:draw_circle(Vector2(x,121),r,Color(1,.55,.12,.05+.02*cos(6*age+x)))
    for i in 26:
        var y=64+fmod(i*71+age*(3+i%7),190)
        rect(20+(i*97)%400+sin(.8*age+i)*3,y,1,1,Color(1,.84,.50,.4+.32*sin(age*2+i)))
    if active:
        for stone in rocks:ore55(Vector2(stone[0],stone[1]),stone[2],stone[3])
    pit_hud55()
    if active:
        var anchor=Vector2(222,47);var unit=Vector2(sin(angle),cos(angle))
        if phase=="aim":
            draw_dashed_line(anchor+unit*16,anchor+unit*minf(203./unit.y,213./maxf(.01,absf(unit.x))),Color(1,.95,.73,.79),1.,4.)
            if turn==0 and data.games==0:
                box(74,61,106,22,Color("192235"),AMBER,false);center(127,76,"先打 ji" if typed.length()<2 else "瞄准后敲 n",12,PAPER)
        var end=tip().clamp(Vector2(9,58),Vector2(434,251))
        draw_line(anchor,end,Color("42252a"),4);draw_line(anchor,end,Color("f7c975"),2)
        draw_circle(anchor,7,COAL);draw_circle(anchor,5,AMBER);draw_circle(anchor,3,INK)
        if not hauled.is_empty():ore55(end,hauled[2],hauled[3])
        else:
            draw_set_transform(Vector2(98,46)+end,-angle);stamp(asset("claw55"),-11,-9);draw_set_transform(Vector2(98,46))
        if gain_time>0:center(124,69-10*(1-gain_time),"+%d"%gain55,14,AMBER)
        if pause_game:box(152,102,140,46,COAL,AMBER);center(222,129,"空格　继续",15,MILK)
    else:
        rect(0,49,444,214,Color(.03,.04,.08,.34));stamp(asset("board55"),49,53,346,196)
        if phase=="intro":
            for i in 3:
                var pts=[30,50,80][i];stamp(asset("ore55_"+str(pts)),91+i*93,63,32,32)
                txt(129+i*93,85,"%d 分"%pts,14,MILK)
            center(222,131,"先敲 ji，瞄准矿石，敲 n 放钩。",15,AMBER)
            center(222,155,"每次看新拼音，最后一键放钩。40 秒一局。",12,MILK)
            center(222,180,"60 / 150 / 260 分得 1 / 2 / 3 星，可换道具。",12,PAPER)
        else:
            center(222,88,"本局 %d 分   新得 %d 星"%[score,stars_added],19,AMBER)
            center(222,132,"最高 %d 分　　可用 %d 星"%[data.mine_best,stars()],14,MILK)
            var hint="60 分拿第 1 颗星，换小人书。"
            if stars()>=2:hint="可以换回力鞋、汽水提篮或收音机！"
            elif stars()==1:hint="1 星可换小人书，也可以先攒着。"
            elif data.mine_stars>0:hint="星星已兑换，去商店试试书包里的道具吧。"
            center(222,156,hint,13,AMBER)
            center(222,179,"回车去兑换　·　重玩只补星级差额",11,PAPER)
    draw_set_transform(Vector2.ZERO)
    if not active:
        var labels=["开始" if phase=="intro" else "再玩一局","星星兑换屋","回桌面"]
        for i in 3:
            var bx=167+i*105;var on=menu55==i;var over=hot(bx,242,97,31,RESULT_KEYS[i])
            box(bx,242,97,31,Color("ffcf64") if on else Color("214451"),MILK if on or over else Color("587689"),false)
            center(bx+48,262,("▶ " if on else "")+labels[i],13,INK if on else MILK)



func portrait(tex,x,y,side):
    box(x-1,y-1,side+2,side+2,WHITE,LINE,false)
    var w=mini(tex.get_width(),tex.get_height())
    draw_texture_rect_region(tex,Rect2(x,y,side,side),Rect2(0,0,w,w))
func showcase(tex,y,tint,label):
    box(441,y,94,81,WHITE,LINE,false)
    for j in 8:rect(443,y+2+j*9,90,9,tint.lerp(WHITE,j/9.))
    rect(443,y+68,90,11,tint);rect(467,y+67,43,3,Color(.2,.27,.48,.22))
    for dot in [[11,30],[74,13],[79,45],[19,51]]:
        var x=443+dot[0];var top=y+dot[1];rect(x-2,top,5,1,WHITE);rect(x,top-2,1,5,WHITE)
    var width=roundi(66.*tex.get_width()/tex.get_height());stamp(tex,488-width*.5,y+3,width,66)
    center(488,y+79,label,10,DARK)
func chat_frame(who:String):
    var id={"小宇°":8,"Ben":7,"小禾":6,"小满":5}[who]
    var mood={8:"莪嘀丗堺，伱懂吥懂？",7:"Summer in China!",6:"手会说话，心也会。",5:"今天也要解开一道题。"}
    var friend_tex=asset("steps34/%d/idle"%id)
    win(98,25,444,258,"腾讯 QQ 2008    ·    与 "+who+" 聊天中")
    for i in 30:rect(100,48+i,440,1,Color("b9dfff").lerp(Color("eff8ff"),i/29.))
    portrait(asset("martian_face") if id==8 else friend_tex,107,51,24)
    draw_circle(Vector2(132,73),4,Color("53c642"));txt(142,68,who,14,DARK);txt(194,67,mood[id],11,BLUE)
    rect(104,79,332,201,WHITE);rect(104,178,332,19,SKY);rect(104,178,332,1,LINE)
    txt(113,192,"A",14,DARK);draw_circle(Vector2(142,187),7,GOLD)
    for x in [139,144]:rect(x,184,2,2,INK)
    line(139,189,142,191,INK);line(142,191,145,189,INK)
    txt(160,192,"表情   |   字体   |   发送图片",11,BLUE)
    center(488,69,"QQ 秀",12,DARK);showcase(friend_tex,80,Color("aedaff"),who)
    showcase(asset("summer26/"+("M3" if data.cast23==0 else "F2")+"_0"),163,Color("ffd7ae"),"我")

const APPS=["qq","ridge","supply","shop","journal","off","pit","fruit"]
const NAMES=["腾讯 QQ","云岭三关","网上进货","星星兑换屋","我的电脑","关闭电脑","星石矿场","泡泡果园"]
const PICTURES=[0,8,2,9,4,10,1,1]
@onready var snd = $Sound
func program_icon(i:int,x:int,y:int,sz:int):
    if i==1:stamp(preload("res://evening/disc.png"),x,y,sz,sz)
    elif i==5:stamp(preload("res://evening/power.png"),x,y,sz,sz)
    elif i==7:stamp(asset("fruit61"),x,y,sz,sz)
    else:icon(PICTURES[i],x,y,sz)
func stars() -> int:
    var total=int(data.mine_stars)+int(data.fruit_stars)+int(data.ridge_stars)
    for j in data.upgrades:total-=1 if int(j)==0 else 2
    return total
func persist() -> bool:return false
