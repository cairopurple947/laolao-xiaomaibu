extends "res://evening/base.gd"
const Ridge = preload("res://evening/ridge.gd")
const Orchard = preload("res://evening/orchard.gd")
const Book = preload("res://evening/book.gd")
const GREEN=Color("13724c")
@export_range(4,5) var date:=4
@export var game:=""
var PEOPLE=["Ben","小满","小禾","小宇°"]
var CHAT=[
    ["Thanks for the milk tea!","明天我还想去你店里买东西。",["See you tomorrow!","seeyoutomorrow","Come earlier tomorrow!","comeearliertomorrow"],["OK! I will bring my friends.","Deal! 我去门口等你。"]],
    ["妈妈说你比我封口封得还快。","工钱收到了吧？下次换我请你。",["请我吃鸡蛋仔","jidanzi","那我要双皮奶","shuangpinai"],["给你烤边上脆脆的那一份！","好！我给你藏一碗在冷柜后面。"]],
    ["你表哥也有那张《云岭三关》的光盘？","看见重击就敲 dun，能把伤害弹回去。",["我试试格挡","gedang","先记住怎么回血","huixue"],["还记得咱们的手势吗？挡住！","敲 yao 就行，记得留点时间呀。"]],
    ["喂，武林高手，在不在呀？","闯完三关要是能去江湖里开间客栈就好了。",["我当掌柜","zhanggui","我去跑堂","paotang"],["好，那我来白吃一碗面，哈哈。","小二！来碗热腾腾的阳春面！"]]]
const COSTS=[1,2,2,2,2]
const GOODS=["小人书","回力鞋","汽水提篮","收音机","保温箱"]
var ridge=Ridge.new()
var orchard=Orchard.new()
var book
var testing:=false
var muted:=false
var daytime=null
var prior:Dictionary={}
var chosen:=-1
var start_open:=false
var history:=false
var pending_buy:=""
var entering:=false
var ambient:AudioStreamPlayer

func _ready() -> void:
    testing="--night-test" in OS.get_cmdline_user_args() or "--night-shots" in OS.get_cmdline_user_args()
    if testing:book=Book.new(true)
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    ambient=AudioStreamPlayer.new();add_child(ambient);ambient.stream=preload("res://summer/assets/crickets.wav");ambient.volume_db=-15
    ambient.finished.connect(func():
        if daytime==null:ambient.play())
    if testing:AudioServer.set_bus_mute(0,true)
    if not testing:
        GameLedger.prepare(date,"night")
        muted=GameLedger.book.muted
        if date==5:
            PEOPLE=["小宇°"]
            CHAT=[["聽說伱家店今天變成客棧了？","明姮我也想去看！",["明天给你留根冰棍","binggun","给你留包膨化","penghua"],["那我带球场上的朋友一起来！","我去叫他们，明天见！"]]]
        boot(GameLedger.book)
        if game!="":open_program(game)
        if data.asleep:app="end"
        return
    var record=book.restore(false)
    if record.is_empty():record=book.restore(true)
    if record.is_empty():record=book.sample()
    boot(record)
    if testing:call_deferred("exercise")

func exercise():await preload("res://evening/check.gd").new().run(self,"--night-shots" in OS.get_cmdline_user_args())

func boot(record:Dictionary):
    data=record;app="";tucked="";draft="";age=0.;delay=0.;echo_age=0.;page=0;history=false;typo=0.;entering=false;chosen=-1;start_open=false;pending_buy="";hotspots.clear()
    unread=data.talk.size()<CHAT.size();saved=data.has("revision");ridge=Ridge.new();orchard.reset();phase="idle";pause_game=false
    ambient.play();snd.set_music(false);snd.play("message" if unread else "pop");queue_redraw()

func persist() -> bool:
    saved=book.persist(data) if testing else GameLedger.checkpoint()
    if not saved:msg("暂时没能保存。按 F5 再试一次。")
    return saved
func msg(s:String):notice=s;delay=2.1
func _process(delta:float) -> void:
    if daytime!=null:return
    if not testing:advance(minf(delta,.10))
    queue_redraw()
func advance(dt:float):
    age+=dt;delay=maxf(delay-dt,0);typo=maxf(typo-dt,0)
    if echo_age>0:
        echo_age=maxf(0.,echo_age-dt)
        if echo_age<=0:snd.play("message")
    match app:
        "ridge":ridge.tick(self,dt)
        "fruit":orchard.tick(self,dt)
        "pit":
            if not pause_game:tick_mine(dt)
func suspend():
    if app=="ridge" and ridge.state=="play":ridge.paused=true
    if app=="pit" and phase in ["aim","out","in"]:pause_game=true
    if app=="fruit" and orchard.running:orchard.paused=true
func _notification(what:int):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing:suspend()
func _input(e:InputEvent):
    if daytime!=null or entering:return
    if e is InputEventMouseMotion:pointer=e.position;return
    if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
        pointer=e.position;var action=hit()
        if action!="":tap(action)
        elif start_open:start_open=false
    elif e is InputEventKey and e.pressed and not e.echo and not e.ctrl_pressed and not e.alt_pressed:
        var code:int=e.keycode
        if e.physical_keycode>=KEY_A and e.physical_keycode<=KEY_Z:code=e.physical_keycode
        key(code)
    else:return
    get_viewport().set_input_as_handled();queue_redraw()

func open_program(name:String):
    suspend();start_open=false;app=name;pending_buy="";tucked="";delay=0.;hotspots.clear();snd.play("pop")
    if app=="qq":
        history=data.talk.size()==CHAT.size();page=0;echo_age=0.;chosen=-1
    elif app=="pit" and phase=="idle":phase="intro";menu55=0
    elif app=="shift":prior=book.previous()
    elif app=="ridge" and ridge.state=="done":ridge=Ridge.new()
    elif app=="shop":slot55=0

func tap(action:String):
    if entering or daytime!=null or action=="":return
    if not testing:
        if action in ["switch","playday","shift"]:return
        if app=="end":GameLedger.sleep_now();return
        if action=="power" and date==5:GameLedger.sleep_now();return
    if app=="end":
        if action=="quit":get_tree().quit()
        elif action=="home":open_program("")
        return
    if pending_buy!="":
        if action=="yes":buy(pending_buy)
        pending_buy="";return
    if action=="start":
        if not start_open:suspend()
        start_open=not start_open;return
    start_open=false
    if action=="resume":app=tucked;tucked="";hotspots.clear();return
    if action in ["home","min"]:
        suspend();tucked=app if action=="min" else "";app="";delay=0.;hotspots.clear();return
    if action in APPS or action=="shift":open_program(action);return
    match action:
        "save":
            if persist():msg("今晚已保存。下次启动自动读取。")
        "power":
            if not data.ridge_played:
                open_program("ridge");return
            data.asleep=true
            if persist():app="end";snd.play("result1");hotspots.clear()
        "begin":ridge.start(self)
        "fruit_start":orchard.start(self)
        "newmine":start_mine()
        "pause":
            if app=="ridge":ridge.paused=not ridge.paused
            elif app=="fruit":orchard.paused=not orchard.paused
            elif app=="pit":pause_game=not pause_game
        "record":
            if data.talk.is_empty():return
            if not history:history=true;page=0
            elif page+1<data.talk.size():page+=1
            else:history=data.talk.size()==CHAT.size();page=0
        "next_chat":
            if unread:history=false;chosen=-1;echo_age=0.;draft=""
            else:tap("home")
        "send":send_chat()
        "reply0","reply1":
            if not history and chosen<0 and unread:
                var idx=int(action.right(1));draft=CHAT[data.talk.size()][2][idx*2+1];send_chat()
        "playday":
            if app=="shift":enter_day()
        "switch":
            var alternate=book.restore(not data.sample)
            if alternate.is_empty():
                if data.sample:msg("还没有白天实玩记录。F6 从奶茶店开始。");return
                alternate=book.sample()
            boot(alternate);msg("已切换到"+("我的暑假"))
        "flag","board","buy0","buy1","buy2","buy3","buy4":request_buy(action)

func key(code:int):
    var enter=code in [KEY_ENTER,KEY_KP_ENTER]
    if code==KEY_F4:muted=not muted;AudioServer.set_bus_mute(0,testing or muted);msg("静音" if muted else "音效已开");persist();return
    if app=="end":
        if code==KEY_ESCAPE:tap("quit")
        if enter or code==KEY_SPACE:tap("home")
        return
    if pending_buy!="":
        if enter:tap("yes")
        elif code==KEY_ESCAPE:pending_buy=""
        return
    if code==KEY_ESCAPE:
        if start_open:start_open=false
        elif app=="qq" and draft!="" and not history:draft=""
        else:tap("off" if app=="" else "home")
        return
    if code==KEY_F5:tap("save");return
    if start_open:return
    if app=="":
        if code==KEY_F6:tap("shift")
        elif code==KEY_F10:tap("switch")
        elif code>=KEY_1 and code<=KEY_8:tap(APPS[code-KEY_1])
        elif enter and tucked!="":tap("resume")
        return
    match app:
        "qq":
            if code==KEY_TAB:tap("record")
            elif history:
                if enter:tap("next_chat")
                elif code in [KEY_DOWN,KEY_RIGHT]:tap("record")
            elif chosen>=0:
                if enter:tap("next_chat")
            elif code==KEY_BACKSPACE:draft=draft.left(-1)
            elif enter:send_chat()
            elif unread:
                var letter=keychar(code);var row=CHAT[data.talk.size()][2]
                if letter!="":
                    if row[1].begins_with(draft+letter) or row[3].begins_with(draft+letter):draft+=letter;snd.key()
                    else:typo=.15;snd.play("miss")
        "ridge":ridge.key(self,code)
        "off":
            if enter or code==KEY_SPACE:tap("power")
        "supply":
            if code==KEY_1:tap("flag")
            elif code==KEY_2:tap("board")
        "shop":
            if code in [KEY_UP,KEY_DOWN,KEY_TAB]:slot55=posmod(slot55+(-1 if code==KEY_UP else 1),5);snd.key()
            elif enter:tap("buy%d"%slot55)
            elif code>=KEY_1 and code<=KEY_5:slot55=code-KEY_1;tap("buy%d"%slot55)
        "pit":
            if phase in ["aim","out","in"]:
                if code==KEY_SPACE:tap("pause")
                elif code==KEY_BACKSPACE:typed=typed.left(-1)
                elif keychar(code)!="":mine_key(keychar(code))
            elif enter or code==KEY_SPACE:tap(RESULT_KEYS[menu55])
            elif code==KEY_4:tap("shop")
            elif code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_TAB]:menu55=posmod(menu55+(-1 if code in [KEY_LEFT,KEY_UP] else 1),3)
        "fruit":orchard.key(self,code)
        "shift":
            if enter:tap("playday")

func send_chat():
    if not unread or history or chosen>=0:return
    var i=data.talk.size();var row=CHAT[i][2]
    if draft not in [row[1],row[3]]:msg("敲完一条回复右侧的字母再发送。 ");return
    if i==2:data.he_talk_after=data.ridge_played
    chosen=1 if draft==row[3] else 0;data.talk.append(chosen);draft="";typo=0.;unread=data.talk.size()<CHAT.size();echo_age=.60;snd.play("message");delay=0.;persist()
func cost(action:String) -> int:
    if action=="flag":return 50
    if action=="board":return 40
    return COSTS[int(action.right(1))]
func product_name(action:String) -> String:
    if action=="flag":return "一包福娃"
    if action=="board":return "一块抽奖板"
    return GOODS[int(action.right(1))]
func blocked(action:String) -> String:
    if action=="flag" and data.dolls_left>0:return "还有库存，卖完再订。"
    if action=="board" and data.board and data.tickets<12 and data.wins<3:return "这块抽奖板还没用完。"
    if action.begins_with("buy"):
        if int(action.right(1)) in data.upgrades:return "已经兑换过了。"
        if stars()<cost(action):return "星星不够。试试刷新小游戏的最高星数。"
    elif data.cash<cost(action):return "钱包里还差一点钱。"
    return ""
func request_buy(action:String):
    var reason=blocked(action)
    if reason!="":msg(reason);return
    pending_buy=action;delay=0.;hotspots.clear()
func buy(action:String):
    if blocked(action)!="":return
    if action.begins_with("buy"):data.upgrades.append(int(action.right(1)))
    elif action=="flag":data.cash-=50;data.flag=true;data.dolls_left=8
    elif action=="board":
        data.cash-=40;data.board=true;data.tickets=0;data.wins=0;data.prize_map=[];data.sheets={}
        for i in 12:data.prize_map.append(i<3)
        data.prize_map.shuffle()
    snd.play("coin")
    if persist():msg("已收好，回小卖部时就能用。")

func enter_day():
    entering=true;ambient.stop();snd.set_music(false);hotspots.clear();queue_redraw()
    daytime=preload("res://evening/day.tscn").instantiate();add_child(daytime)
    daytime.actor=clampi(int(prior.get("cast23",data.cast23)),0,1);daytime.muted=muted;daytime.set_clerk();entering=false
func return_to_pc(finished:bool):
    if entering or daytime==null:return
    entering=true;call_deferred("complete_day",finished)
func complete_day(finished:bool):
    var new_record:Dictionary=data
    if finished:new_record=book.build(daytime.sim.result,daytime.actor,prior,false)
    muted=daytime.muted;daytime.hide();daytime.queue_free();daytime=null
    boot(new_record)
    if finished and persist():msg("奶茶店工钱已入账，今晚已保存。")

func desktop():
    for i in APPS.size():
        var x:int=134 if i<5 else (505 if i==5 else 214)
        var y:int=28+51*i if i<5 else (28 if i==5 else 28+(i-6)*51)
        var hover=hot(x-38,y-2,76,49,APPS[i])
        if hover:box(x-38,y-2,76,49,Color(.05,.23,.58,.47),SKY,false)
        var jump:=2 if i==0 and unread and int(age*4)%2==0 else 0
        program_icon(i,x-16,y-jump,32)
        if i==0 and unread:draw_circle(Vector2(x+13,y+4-jump),4,Color("ef4d2a"))
        if i==1 and not data.ridge_played:
            box(x+5,y-2,21,13,Color("d74423"),WHITE,false);center(x+16,y+8,"新",10,WHITE)
        var title="%d %s"%[i+1,NAMES[i]]
        center(x+1,y+45,title,11,Color("143469"));center(x,y+44,title,11,WHITE)
    if not data.ridge_played:
        box(262,80,271,105,WHITE,BLUE)
        for i in 21:rect(263,81+i,269,1,Color("61a6ee").lerp(BLUE,i/21.))
        txt(274,96,"表哥寄来的光盘",12,WHITE)
        stamp(preload("res://evening/disc.png"),274,111,48,48)
        txt(332,121,"云岭三关",16,DARK);txt(332,140,"今晚玩完一局，输赢都可以。",12,BLACK)
        xp(332,149,187,25,"2   放入光盘，开始游戏","ridge",true)
    else:
        box(298,106,235,69,WIN,BLUE)
        icon(4,307,119,27);txt(342,127,"《云岭三关》已玩过" if date==4 else "明天回小卖部",13,GREEN)
        txt(342,145,"最好成绩  %d 关   ·   %d 星"%[data.ridge_best,data.ridge_stars],12,DARK)
        txt(342,163,"按 6 保存关机，去睡觉。" if date==4 else "停电时，敲 lazhu 点灯。",12,BLACK);hot(298,106,235,69,"off")
    box(298,194,235,84,WHITE,BLUE);rect(299,195,233,20,SKY)
    txt(309,210,"8 月 5 日  ·  星期二" if date==4 else "8 月 6 日  ·  星期三",12,DARK);txt(444,210,"我的暑假",12,MUTED)
    txt(309,233,"钱包 %s 元   ·   可用 %d 星"%[money(data.cash),stars()],13,BLACK)
    var action="qq" if unread else ("off" if data.ridge_played else "ridge")
    xp(308,242,214,26,"1   还有 %d 条 QQ 消息"%(CHAT.size()-data.talk.size()) if unread else ("6   保存后关机" if data.ridge_played else "2   去闯云岭三关"),action,true)

func taskbar():
    for j in 23:
        rect(92,289+j,456,1,Color("4186ef").lerp(Color("154aaa"),j/23.))
        rect(92,289+j,61,1,Color("6cbb4b").lerp(Color("278035"),j/23.))
    rect(92,290,456,1,Color(.8,.92,1.,.55))
    for j in 4:rect(101+(j%2)*6,295+floori(j/2.)*6,5,5,[RED,Color("ace85e"),CYAN,GOLD][j])
    txt(117,305,"开始",13,WHITE);hot(92,289,61,23,"start")
    var active:String=app if app!="" else tucked
    if active!="":
        var title=NAMES[APPS.find(active)] if active in APPS else "奶茶店"
        xp(157,292,89,18,title,"resume" if app=="" else "min",true)
        txt(252,305,"Esc 返回   F5 存档",11,WHITE)
    else:
        txt(163,305,"F5 存档    Esc 关机",11,WHITE)

    rect(404,291,144,21,Color("1589d3"));icon(0,409,292,18);hot(406,291,28,21,"qq")
    if unread and int(age*3)%2==0:draw_circle(Vector2(424,295),3,Color("fb4941"))
    txt(435,305,"8 月 %d 日  20:%02d"%[date+1,mini(59,8+int(age/24.))],11,WHITE)
    if start_open:
        hotspots.clear();box(92,135,161,154,WIN,BLUE);rect(94,137,157,27,BLUE);txt(103,156,"我的暑假",14,WHITE)
        for i in 5:
            var action=["qq","save","supply","shop","off"][i];var title=["腾讯 QQ","保存今晚   F5","网上进货","星星兑换屋","关闭电脑"][i];var y=164+i*24
            if hot(94,y,157,24,action):rect(94,y,156,24,Color("afdbff"))
            if i==4:program_icon(5,101,y+3,18)
            else:icon([0,4,3,4][i],101,y+3,18)
            txt(125,y+17,title,12,DARK)
        hot(92,289,61,23,"start")

func qq():
    var i:int=page if history else (data.talk.size()-1 if chosen>=0 else data.talk.size());i=clampi(i,0,CHAT.size()-1)
    var row=CHAT[i];var who=PEOPLE[i];var opts=row[2];var replied=i<data.talk.size();var body:String=row[1]
    if i==1 and data.yesterday_talk.size()>0 and data.yesterday_talk[0]==1:body="本子上记了几种配方呀？还你一顿点心。"
    if i==2 and data.get("he_talk_after",data.ridge_played):body="已经玩过啦？我卡在石灯灵那儿了。"
    if i==3 and data.yesterday_talk.size()>=3:body="我那杯珍珠好多！想去江湖开间客栈吗？"
    chat_frame(who)
    txt(113,94,who+"    20:%02d"%(8+i*2),11,BLUE)
    if not replied:
        txt(121,115,row[0],13,BLACK);txt(121,135,body,12,BLACK)
        txt(112,165,"未读 %d  ·  打右边的字母后回车，也可点选回复。"%(CHAT.size()-data.talk.size()),11,DARK)
        for j in 2:
            var y=198+j*27;var letters:String=opts[j*2+1];var match_word=letters.begins_with(draft) and draft!=""
            var hover=hot(106,y,326,25,"reply%d"%j)
            rect(106,y,326,25,Color("dbf4e2") if match_word else (SKY if hover else WHITE))
            var font_size=12 if i==0 else 13
            txt(112,y+17,opts[2*j],font_size,DARK)
            var fs=12 if i==0 else 14;var x=425-wide(letters,fs);txt(x,y+17,letters,fs,BLUE)
            if match_word:txt(x,y+17,draft,fs,GREEN)
        rect(104,253,332,26,SKY);txt(110,271,(draft+"_" if draft!="" else "输入回复…"),13,RED if typo>0 else DARK)
        xp(341,255,91,22,"回车  发送","send",true)
    else:
        var answer=int(data.talk[i]);txt(121,111,row[0],12,BLACK);txt(121,127,body,12,BLACK)
        txt(112,146,"我："+str(opts[answer*2]),12,GREEN)
        txt(112,166,who+"："+("正在输入…" if echo_age>0 and not history else str(row[3][answer])),12,BLUE)
        txt(118,221,"聊天记录  %d / %d"%[i+1,data.talk.size()],12,DARK)
        xp(112,239,120,28,"Tab  下一条","record")
        xp(245,239,180,28,"回车  读下一位好友" if unread else "回车  回桌面","next_chat",true)
    if data.talk.size()>0:xp(444,248,89,24,"下一段记录" if history else "聊天记录","record")

func supply():
    win(105,35,430,245,"小镇批发网    /    第四晚" if date==4 else "小镇批发网    /    第五晚")
    txt(122,80,"钱包  %s 元"%money(data.cash),14,DARK)
    for i in 2:
        var y=90+56*i;var action="flag" if i==0 else "board";var owned=data.dolls_left>0 if i==0 else data.board and data.tickets<12 and data.wins<3
        rect(113,y,412,52,WHITE);stamp(asset("fuwa2" if i==0 else "board62"),122,y+5,33,40)
        txt(164,y+20,"福娃 8 只    5 元" if i==0 else "抽奖板 12 格    4 元",14,DARK)
        txt(164,y+39,"敲 fuwa 卖 1 元，卖完净赚 3 元。" if i==0 else "敲 chou 收 5 角，3 个大奖出完收板。",11,BLACK)
        xp(411,y+12,105,28,"库存 %d 只"%data.dolls_left if owned and i==0 else ("已订好" if owned else "%d  订货"%(i+1)),action,not owned)
    box(113,205,412,65,SKY,LINE,false);txt(123,225,"抽奖板：已抽 %d 格，剩 %d 个大奖。"%[data.tickets,maxi(0,3-data.wins)] if data.board else "抽奖板第八抽回本，大奖出得太早可能会亏。",12,DARK)
    txt(123,247,"订好的货先寄存在店里，回小卖部再卖。",13,GREEN)

func shop():
    win(105,35,430,245,"星星兑换屋    /    小游戏只补发星级差额")
    txt(119,77,"可用 %d 星"%stars(),14,BLUE);txt(248,77,"兑换后回小卖部自动生效，不用装备。",12,DARK)
    for i in 5:
        var y=85+i*35;var bought=i in data.upgrades
        rect(112,y,415,34,Color("cfe6ff") if slot55==i else (SKY if i%2==0 else WHITE))
        stamp(asset("prize56_%d"%i if i<4 else "warmer61"),117,y+2,29,29);txt(153,y+21,GOODS[i],13,DARK)
        txt(215,y+21,EFFECTS[i],12,BLACK)
        xp(413,y+4,104,26,"已兑换" if bought else "%d   换 %d 星"%[i+1,COSTS[i]],"buy%d"%i,not bought)
    txt(119,274,"上下选道具，回车确认。也可以直接按编号。",11,DARK)

func journal():
    win(105,35,430,245,"我的电脑    /    暑假账本")
    rect(113,65,414,72,WHITE);stamp(preload("res://play/cup0.png"),127,78,29,39)
    txt(169,86,"8 月 5 日  ·  满满奶茶代班" if date==4 else "8 月 6 日  ·  雨中客栈",15,DARK)
    txt(169,106,"接待 %d 人  ·  漏单 %d  ·  营业额 %s 元"%[data.served,data.missed,money(data.sale)],12,BLACK)
    txt(169,125,"保底 %s 元  +  分成 %s 元  =  %s 元"%[money(data.wage),money(data.share),money(data.pay)],12,GREEN)
    txt(123,159,"心愿：%s     %s / %s 元"%[data.wish,money(data.cash),money(data.goal)],14,DARK)
    rect(123,167,386,7,LINE);rect(123,167,386*clampf(float(data.cash)/maxi(1,data.goal),0,1),7,Color("36a675"))
    txt(123,195,"星石矿场 %d 星    泡泡果园 %d 星    云岭三关 %d 星"%[data.mine_stars,data.fruit_stars,data.ridge_stars],12,BLUE)
    txt(123,216,"云岭三关  %d 局   ·   今晚%s"%[data.ridge_rounds,"可以关机睡觉了" if data.ridge_played else "还要玩完一局"],12,BLACK)
    txt(123,238,"QQ 已回复 %d / %d    ·    已换 %d 件道具"%[data.talk.size(),CHAT.size(),data.upgrades.size()],12,BLACK)
    txt(123,262,"小胖今天拆出鲁智深，还差武松。" if date==4 else "明天回小卖部。万一停电，记得敲 lazhu 点灯！",11,MUTED)

func power_window():
    win(137,64,366,191,"关闭电脑    /    8 月 %d 日"%(date+1))
    program_icon(5 if data.ridge_played else 1,156,109,41)
    txt(212,118,"今天辛苦啦，关机睡觉吗？" if data.ridge_played else "光盘还放在桌上呢。",15,DARK)
    txt(212,141,"今晚的消息和账本会一起保存。" if data.ridge_played else "先玩完一局《云岭三关》，输赢都行。",12,BLACK)
    center(320,178,"钱包 %s 元   ·   剩余 %d 星"%[money(data.cash),stars()] if data.ridge_played else "只打开或中途退出不算一局。",12,GREEN)
    xp(155,201,205,32,"回车  保存并睡觉" if data.ridge_played else "回车  去玩云岭三关","power",true);xp(370,201,112,32,"Esc  取消","home")

func shift_window():
    win(120,52,400,207,"从白天玩到晚上")
    txt(138,103,"8 月 5 日  ·  去奶茶店代班",16,DARK)
    txt(138,129,"未找到第三晚正式存档，采用 42 元起始存款。" if prior.is_empty() else "只读接续第三晚：%s 元，心愿是%s。"%[money(prior.cash),prior.wish],12,BLACK)
    txt(138,152,"收摊后回车，用实际工钱和分成开电脑。",12,BLACK)
    txt(138,177,"收摊才替换本版实玩账本，体验账本与前三天不变。",12,RED)
    xp(138,202,228,33,"回车   开始白天试玩","playday",true);xp(379,202,119,33,"Esc   返回","home")

func ending():
    stamp(preload("res://evening/ridge2.png"),92,20,456,292);rect(92,20,456,292,Color(.03,.07,.18,.61))
    center(320,72,"8 月 5 日    ·    第四天结束",19,PALE_COLOR)
    center(320,112,"拔掉电源，闭上眼睛，耳边还是山里的风。",13,WHITE)
    center(320,136,"要是明天一睁眼，真到了江湖里呢？",13,WHITE)
    center(320,194,"存钱罐 %s 元    ·    还剩 %d 星"%[money(data.cash),stars()],14,AMBER)
    center(320,218,"第四晚已保存",12,SKY)
    xp(156,251,160,29,"回车   进入第五天","home",true);xp(327,251,154,29,"空格   去江湖","quit")
const PALE_COLOR=Color("ffdfa5")
func _draw():
    hotspots.clear()
    if daytime!=null or data.is_empty():return
    stamp(asset("bliss54"),92,20,456,292)
    match app:
        "":desktop()
        "qq":qq()
        "ridge":ridge.draw(self)
        "supply":supply()
        "shop":shop()
        "journal":journal()
        "off":power_window()
        "shift":shift_window()
        "pit":mine()
        "fruit":orchard.draw(self)
        "end":ending()
    if app not in ["pit","end"]:taskbar()
    if pending_buy!="":
        hotspots.clear();rect(92,20,456,292,Color(.04,.10,.22,.40));win(172,100,296,121,"确认订单");hotspots.clear()
        var price=money(cost(pending_buy))+" 元" if pending_buy in ["flag","board"] else str(cost(pending_buy))+" 星"
        center(320,155,"用 %s 换取%s？"%[price,product_name(pending_buy)],14,DARK)
        xp(192,177,110,28,"Esc  取消","cancel");xp(323,177,120,28,"回车  确认","yes",true)
    if delay>0:
        var w=wide(notice,12)+20;box(320-w*.5,260,w,24,Color("fff3bc"),Color("9b672f"));center(320,277,notice,12,INK)
    stamp(asset("room55"),0,0)
    center(612,69,"北京 2008",11,Color("712415"));center(611,68,"北京 2008",11,Color("ffc665"))
