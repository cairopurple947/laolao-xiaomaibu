extends RefCounted
# The fourth evening disc. A turn only resolves on the last letter, never when the file is merely opened.
const FOES=["松果精","石灯灵","云团王"]
const FOE_HP=[8,13,19]
const MOVES=[[2,5,2],[3,6,3],[4,7,4,7]]
const SPELLS=["yun","dun","yao"]
const SKILLS=["鼓云","格挡","用药"]
const INK=Color("14243c")
const BONE=Color("fff0bb")
const GOLD=Color("ffca64")
const TEAL=Color("82eed2")
var stage:=0
var turn:=0
var hp:=16
var enemy:=8
var state:="intro"
var paused:=false
var left:=60.
var typing:=""
var status:=""
var fx:=0.
var cmd:=""
var mistake:=0.
var points:=0
var gain:=0
var stars:=0
var stamp:=0.
var hurt:=0
var hit:=0
var events:=0
func start(n):
    state="play";stage=0;turn=0;hp=16;enemy=8;left=60.;paused=false;typing="";fx=0.;cmd="";mistake=0.;gain=0;stars=0;hurt=0;hit=0;points=0;events=0
    status="看对面下一招。重击用格挡，反弹全部伤害。"
    n.snd.play("bell");n.delay=0.
func intent() -> int:
    var moves:Array=MOVES[mini(stage,2)]
    return moves[turn%moves.size()]
func tick(n,dt):
    if paused:return
    stamp+=dt;fx=maxf(0,fx-dt);mistake=maxf(0,mistake-dt)
    if state!="play":return
    left=maxf(0,left-dt)
    if left<=0:finish(n,"天色已晚，明日再战",false)
func key(n,code):
    if state=="intro":
        if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:start(n)
        return
    if state=="done":
        if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:n.tap("home")
        if code==KEY_R:start(n)
        if code==KEY_4:n.tap("shop")
        return
    if code in [KEY_SPACE,KEY_P]:paused=not paused;return
    if paused:
        if code in [KEY_ENTER,KEY_KP_ENTER]:paused=false
        return
    if code==KEY_BACKSPACE:typing=typing.left(-1);return
    var c=n.keychar(code)
    if c=="":return
    for word in SPELLS:
        if word.begins_with(typing+c):
            typing+=c;mistake=0.;n.snd.key()
            if word==typing:typing="";act(n,word)
            return
    mistake=.22;n.snd.play("miss")
func act(n,action:String):
    if state!="play" or paused:return
    var damage:=intent();cmd=action;fx=.35;events+=1
    var guard:=action=="dun"
    hit=(damage if damage>=5 else 1) if guard else (5 if action=="yun" else 0)
    if action=="yao":hp=mini(16,hp+8)
    enemy=maxi(0,enemy-hit);turn+=1;hurt=0
    n.snd.play("clink" if guard else ("pop" if action=="yao" else "toss"))
    if enemy==0:
        stage+=1
        if stage==3:finish(n,"三关全过！",false);return
        hp=mini(16,hp+4);enemy=FOE_HP[stage];turn=0;fx=0.;status="过关！体力恢复 4 点。前方是"+str(FOES[stage])+"。";n.snd.star(stage);return
    hurt=0 if guard else damage
    hp=maxi(0,hp-hurt)
    if guard:status="重击反弹 %d 点！"%hit if damage>=5 else "挡住轻击，反弹 1 点。"
    elif action=="yao":status="先恢复体力，再承受 %d 点伤害。"%damage
    else:status="鼓云打出 5 点，自己受伤 %d 点。"%damage
    if hp==0:finish(n,"体力耗尽，退回山脚",true)
func finish(n,reason:String,failed:bool):
    if state!="play":return
    state="done";typing="";paused=false;status=reason;fx=0.
    stars=0 if failed else stage
    gain=maxi(0,stars-int(n.data.ridge_stars))
    n.data.ridge_stars+=gain;n.data.ridge_rounds+=1;n.data.games+=1
    n.data.ridge_best=maxi(n.data.ridge_best,stage);n.data.ridge_last=reason;n.data.ridge_played=true
    if n.data.has("played"):n.data.played[2]=true
    n.snd.result(stars);n.persist()
func plate(n,x,y,w,h,c):
    n.box(x,y,w,h,c,Color("c19c60"),false)
func meter(n,x,y,val,cap,c):
    n.rect(x,y,115,6,Color("11172c"));n.rect(x+1,y+1,113.*val/cap,4,c)
func draw(n):
    n.win(101,27,438,257,"云岭三关   /   光盘版      空格暂停  ·  Esc 返回")
    var i=mini(stage,2);var t=stamp
    n.stamp(n.image("res://evening/ridge%d.png"%i),103,50)
    n.rect(103,227,434,55,INK)
    var bob=roundi(2.*sin(t*3.4));var force=sin(clampf(fx/.35,0.,1.)*PI)
    var step=1+floori(t*7)%8 if state=="intro" else (3 if fx>.1 else 0)
    var hero=n.image("res://evening/"+("g6.png" if n.data.cast23==0 else "g2.png"))
    var hero_x=186+roundi(force*17 if cmd=="yun" else -force*3)
    n.draw_set_transform(Vector2(hero_x,208),0.,Vector2(-1,1));n.draw_texture_rect_region(hero,Rect2(-36,-93,72,94),Rect2(step*120,0,120,156));n.draw_set_transform_matrix(Transform2D.IDENTITY)
    var foe_x=443+roundi(5*force);var foe_y=177+bob
    n.draw_set_transform(Vector2(foe_x,211),0.,Vector2(1.,.2));n.draw_circle(Vector2.ZERO,32,Color(.02,.04,.11,.6));n.draw_set_transform_matrix(Transform2D.IDENTITY)
    var enemy_tex=n.image("res://evening/"+str(["pine","lamp","cloud"][i])+".png")
    n.stamp(enemy_tex,foe_x-enemy_tex.get_width()*.5,foe_y-32)
    for j in 14:
        var xx=118+fposmod(37*j+13*t,378);var yy=180-42*sin(j*1.9+.8*t)
        n.rect(xx,yy,2,1,Color(1.,.85,.57,.65))
    if fx>0 and state=="play":
        var c=TEAL if cmd=="yao" else GOLD
        if cmd=="yun":
            for j in 3:
                var x=214+(1.-fx/.35)*195+j*9
                n.line(x,162+j*8,x-37,169+j*8,BONE,2)
        elif cmd=="dun":n.draw_arc(Vector2(189,169),40,-1.25,1.25,20,TEAL,3)
        else:n.center(190,122,"+8",17,c)
        if hit>0:n.center(441,133-force*9,"-%d"%hit,17,BONE)
        if hurt>0:n.center(209,143-force*11,"-%d"%hurt,14,Color("ff8971"))
    if state=="intro":
        n.rect(103,50,434,177,Color(.04,.1,.20,.15));n.center(320,86,"云 岭 三 关",27,INK);n.center(319,84,"云 岭 三 关",27,BONE)
        n.center(320,106,"松  林    ·    石  径    ·    云  海",12,BONE)
        plate(n,231,140,178,60,Color("182843ed"));n.center(320,160,"60 秒打字闯三关",14,BONE)
        n.center(320,182,"玩完一局就能睡，输赢都算。" if n.data.day==4 else "再闯三关，试试能拿几颗星。",12,TEAL)
        n.xp(223,235,194,26,"回车    ·    进入松林","begin",true);n.center(320,276,"三招：yun 攻击   dun 格挡   yao 回血",12,BONE)
        return
    if state=="done":
        n.rect(103,50,434,232,Color(.04,.06,.15,.62));plate(n,153,72,334,165,INK)
        n.center(320,101,status,19,GOLD)
        for z in 3:n.draw_texture_rect(n.asset("star55"),Rect2(272+z*34,114,27,27),false,Color.WHITE if z<stars else Color(.38,.43,.54))
        n.center(320,161,"过了 %d 关    本局 %d 星    新增 %d 星"%[stage,stars,gain],13,BONE)
        n.center(320,182,"今晚已玩过，可以关机睡觉了。" if n.data.day==4 else "已记下成绩。下次再来过招！",13,TEAL)
        n.xp(169,199,139,26,"R    再闯一次","begin");n.xp(319,199,150,26,"回车   回桌面","home",true)
        n.center(320,262,"4  星星兑换屋     ·     只奖励超过历史最高的部分",12,BONE);return
    n.rect(103,50,434,51,Color("11253ae9"));n.txt(117,68,"我   %d / 16"%hp,13,BONE);n.txt(389,68,"%s   %d / %d"%[FOES[i],enemy,FOE_HP[i]],13,BONE)
    meter(n,117,77,hp,16,TEAL);meter(n,389,77,enemy,FOE_HP[i],Color("ff8c65"))
    n.center(316,69,"第 %d 关"%(i+1),14,GOLD);n.center(316,88,"%d 秒"%ceili(left),13,BONE if left>10 else Color("ff7153"))
    plate(n,259,112,120,44,INK);n.center(319,129,"对方下一招",11,BONE);n.center(319,148,("重击  -%d" if intent()>=5 else "轻击  -%d")%intent(),15,Color("ff9671") if intent()>=5 else TEAL)
    n.rect(104,209,432,18,Color("132437ea"));n.center(320,222,status,12,BONE)
    for j in 3:
        var x=109+143*j;var on=typing!="" and SPELLS[j].begins_with(typing)
        plate(n,x,231,135,46,Color("733530") if mistake>0 and on else (Color("226254") if on else Color("233856")))
        n.txt(x+13,250,SKILLS[j],14,BONE);n.txt(x+69,250,SPELLS[j],16,GOLD)
        if on:n.txt(x+69,250,typing,16,TEAL)
        n.center(x+67,268,["造成 5 点伤害","免伤，重击全反弹","回 8 点再挨招"][j],11,TEAL)
    if paused:
        n.rect(103,50,434,232,Color(.01,.03,.09,.6));n.xp(228,151,184,33,"空格  继续闯关","pause",true)
