extends "res://summer/ink.gd"
const Shift=preload("res://play/shift.gd")
const UI=preload("res://play/ui.gd")
const Cash=preload("res://summer/cash60.gd")
const Audio=preload("res://summer/day_audio.gd")
const Music=preload("res://summer/sound.gd")
const ACTOR=["M3","F2"]
const KIDS=["kid30","kid33","kid28","kid31"]
@onready var room=$Room
@onready var cases=$Room/TeaShop08
@onready var press=cases.get_node("TeaShop07")
@onready var cups=press.get_node("TeaShop06")
@onready var rear=cups.get_node("TeaShop05")
var sim
var actor:=1
var easy:=false
var mode:="intro"
var panel:=""
var cash=Cash.new()
var audio20=Audio.new()
var snd=Music.new()
var ui=UI.new()
var people:=Node2D.new()
var hand:=Node2D.new()
var doses:=Node2D.new()
var clerk:Sprite2D
var fan:Sprite2D
var trees:=AudioStreamPlayer.new()
var effect_age:=0.0
var notices:=""
var notice_time:=0.
var flying:={}
var fill:=[-1,-1]
var testing:=false
var muted:=false

func _ready() -> void:
    testing="--test" in OS.get_cmdline_user_args() or "--shots" in OS.get_cmdline_user_args()
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(snd);add_child(audio20)
    add_child(trees);trees.stream=preload("res://summer/assets/trees.wav");trees.volume_db=-21
    trees.finished.connect(func():trees.play());trees.play()
    snd.set_music(true);snd.set_mood("class")
    clerk=rear.get_node("Clerk/clerkScale")
    clerk.centered=false
    rear.get_node("Clerk").add_child(hand);hand.draw.connect(draw_hand)
    add_child(people);people.z_index=3;people.draw.connect(draw_people)
    add_child(doses);doses.z_index=2;doses.draw.connect(draw_doses)
    fan=rear.get_node("Fan/rotor");fan.centered=true;fan.position=Vector2(66,269)
    add_child(ui);ui.host=self;ui.z_index=5
    if testing:AudioServer.set_bus_mute(0,true)
    preview()
    if testing:call_deferred("run_tests")
    elif not "--night-test" in OS.get_cmdline_user_args() and not "--night-shots" in OS.get_cmdline_user_args():
        GameLedger.prepare(4,"day")
        actor=GameLedger.book.cast23;muted=GameLedger.book.muted
        easy=GameLedger.book.settings.get("tea_easy",easy)
        start()
        if GameLedger.book.phase=="result":
            sim.result=GameLedger.last_day_summary;sim.made=sim.result.get("made",0);sim.refills=sim.result.get("tea_refills",0);sim.closed=true;mode="end";snd.set_music(false)

func run_tests() -> void:
    await preload("res://play/check.gd").new().run(self,"--shots" in OS.get_cmdline_user_args())

func preview() -> void:
    mode="intro";panel="";sim=null;cash.clear();flying.clear();room.reset_art();fill=[-1,-1];notice_time=0
    press.set_pickup(-1);room.set_iron("open");cups.take_cup("left");cups.take_cup("right")
    set_clerk();redraw()

func start(tutorials:=true) -> void:
    preview();mode="play";sim=Shift.new();sim.setup(self,tutorials,easy)
    snd.set_music(true);snd.set_mood("class");refresh_stock();set_clerk();redraw()

func refresh_stock() -> void:
    for key in sim.stock:
        var n:int=sim.stock[key]
        var value: String="empty" if n==0 else ("low" if n==1 else "full")
        if key.begins_with("mix"):cups.set_mix(int(key.right(1)),value)
        elif key in ["milk","tart"]:cases.set_count(key,n)
        elif key=="batter":room.set_batter(value)
        elif key=="sleeve":room.set_bags(n)
        elif key=="cup":rear.set_stock("cups",value)
        else:rear.set_stock(key,value)
        if key=="mix0":rear.set_stock("pearls",value)
    rear.set_stock("refill","low" if sim.stock.cup<=2 else "full")

func dose(side:int, flavor:int) -> void:
    fill[side]=flavor;doses.queue_redraw()

func draw_doses() -> void:
    for i in 2:
        if fill[i]<0:continue
        var a:=Vector2(321,195) if i==0 else Vector2(347,183)
        var c:=Color(["a797c5","c99cab","dc8071","abc16f","a06540","778db3"][fill[i]])
        doses.draw_set_transform(a-Vector2(0,3),0.,Vector2(1,.43));doses.draw_circle(Vector2.ZERO,6,c);doses.draw_circle(Vector2(1,-2),4,c.lightened(.27))
        doses.draw_set_transform_matrix(Transform2D.IDENTITY)

func product_art(tag:String) -> Texture2D:return image("res://play/"+tag+".png")
func draw_item(canvas:Node2D,tag:String,where:Vector2,edge:float) -> void:
    var pic:=product_art(tag);var extent:=pic.get_size()
    var size:Vector2=(extent*(edge/maxf(extent.x,extent.y))).round()
    canvas.draw_texture_rect(pic,Rect2((where-size*.5).round(),size),false)

func set_clerk() -> void:
    var who: String=ACTOR[actor]
    var foot:Vector2=sim.foot if sim else Vector2(280,209)
    var side:int=sim.direction if sim else 1
    var back:bool=sim!=null and sim.rear
    clerk.visible=true;clerk.scale=Vector2(.5,.5);clerk.position=foot.round();clerk.flip_h=side==1
    if sim and (sim.walking or sim.reaching):
        var key:=who+("_rear_" if back else "_front_")+("hold38" if sim.held!="" or sim.reaching else "walk38")
        var step_index:int=floori(sim.stride/23.)
        var index:int=(67*(step_index%2)+roundi(fposmod(sim.stride,23.)/23.*32.)) if sim.walking else 16
        clerk.region_enabled=true;clerk.texture=asset("summer26/"+key);clerk.region_rect=Rect2(index%16*128,floori(index/16.)*184,128,184)
        clerk.offset=Vector2(-64,-168+(4 if sim.reaching else 0))
    else:
        clerk.region_enabled=false;clerk.texture=asset("summer26/"+who+("_breath" if fmod(effect_age,2.3)<.36 else "_0"));clerk.offset=Vector2(-clerk.texture.get_width()*.5,-158)
    hand.queue_redraw()

func draw_hand() -> void:
    if not sim or sim.held=="":return
    draw_item(hand,sim.held,sim.foot+Vector2(sim.direction*13,-36),18)

func handoff(k:Dictionary) -> void:
    flying={"obj":"cup%d"%k.fi if k.kind=="tea" else sim.held,"age":0.,"start":Vector2(415,148),"end":k.pos-Vector2(7,30)}

func draw_people() -> void:
    if sim==null:return
    var crowd:Array=sim.customers.duplicate()
    crowd.sort_custom(func(a,b):return a.pos.y<b.pos.y)
    for k in crowd:
        if k.has("sit"):
            var sip:float=.5-.5*cos((5.6-k.sit)*TAU/1.9)
            var nod:float=roundf(sip*2.)
            # 09D stool top is 16px above the anchor. The seated pose in the shop uses 20px.
            var anchor:Vector2=k.pos.round()+Vector2(0,4)
            people.draw_set_transform(anchor,0,Vector2(-1,1))
            people.draw_texture_rect(asset("shop69/knees_4"),Rect2(-12,-24,34,33),false)
            people.draw_texture_rect(asset("shop69/sitting_4"),Rect2(-12,-60+nod,34,46-nod),false)
            people.draw_set_transform_matrix(Transform2D.IDENTITY)
            var drink:Vector2=anchor+Vector2(-11,-28-sip*8)
            draw_item(people,k.carry,drink,15)
            people.draw_line(drink-Vector2(0,6),drink+Vector2(3,-12),Color("f2cf91"),1.)
            continue
        var foot:Vector2=k.pos.round();var walking:bool=not k.route.is_empty()
        var scale_factor:=clampf(.78+(foot.y-152.)*.00185,.78,1.05)
        var file=KIDS[k.skin]+("/walk_%d"%(floori(k.distance/6.5)%8) if walking else "/idle")
        var pic:=asset(file);var dims:Vector2=(pic.get_size()*.5*scale_factor).round()
        var alpha:=clampf(k.distance/14.,.1,1.) if k.status=="in" else 1.0
        if k.status=="out" and k.route.size()==1 and (not k.has("seat") or k.carry==""):alpha=clampf(foot.distance_to(k.route.back())/15.,0.,1.)
        var tint:=Color(1.02,.97,.9,alpha)
        if k.status=="out" and not k.paid:tint=Color(.88,.81,.77,alpha)
        people.draw_set_transform(foot-Vector2(5,0),-.2,Vector2(1.,.30));people.draw_circle(Vector2.ZERO,14*scale_factor,Color(.18,.11,.06,alpha*.21))
        people.draw_set_transform(foot,0,Vector2(1.,.49));people.draw_circle(Vector2.ZERO,7*scale_factor,Color(.15,.07,.03,alpha*.33))
        people.draw_set_transform(foot+Vector2(0,0 if k.skin==2 else 4),0,Vector2(k.face,1))
        people.draw_texture_rect(pic,Rect2(-dims.x*.5,-dims.y,dims.x,dims.y),false,tint)
        people.draw_set_transform_matrix(Transform2D.IDENTITY)
        if k.status=="out" and k.paid and k.carry!="" and alpha>.6:draw_item(people,k.carry,foot+Vector2(9*k.face,-30)*scale_factor,16)
    if not flying.is_empty():
        var t:=minf(1,flying.age/.18);draw_item(people,flying.obj,flying.start.lerp(flying.end,t)-Vector2(0,sin(t*PI)*15),17)

func notice(text:String,seconds:=1.6) -> void:
    notices=text;notice_time=seconds

func redraw() -> void:
    people.queue_redraw();hand.queue_redraw();ui.queue_redraw();doses.queue_redraw()

func advance(dt:float) -> void:
    if panel!="":return
    effect_age+=dt;fan.rotation=fmod(effect_age*7.,TAU);notice_time=maxf(0,notice_time-dt)
    if mode=="play":
        cash.tick(self,dt)
        if not flying.is_empty():
            flying.age+=dt
            if flying.age>.18:flying.clear()
        sim.tick(dt)
        if sim.closed:
            mode="end";snd.set_music(false)
            if not testing:
                sim.result.made=sim.made;sim.result.tea_refills=sim.refills
                GameLedger.settle(sim.result)
    if not testing or "--shots" in OS.get_cmdline_user_args():set_clerk();redraw()

func _process(dt:float) -> void:
    if testing:return
    advance(minf(dt,.06))

func _notification(what:int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing and mode=="play" and panel=="":panel="pause";ui.queue_redraw()

func _input(e:InputEvent) -> void:
    if not e is InputEventKey or not e.pressed or e.echo:return
    var code:int=e.keycode
    if e.physical_keycode>=KEY_A and e.physical_keycode<=KEY_Z:code=e.physical_keycode
    handle(code);get_viewport().set_input_as_handled();redraw()

func handle(code:int) -> void:
    if not testing:
        if mode=="end":
            if code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:GameLedger.after_result()
            return
        if panel=="pause" and code==KEY_R:GameLedger.travel(GameLedger.ENTRY);return
        if code in [KEY_F4,KEY_0]:call_deferred("save_tea")
    if code==KEY_F4:
        muted=not muted;AudioServer.set_bus_mute(0,muted or testing);return
    if mode=="intro":
        if code in [KEY_TAB,KEY_LEFT,KEY_RIGHT]:actor=1-actor;set_clerk()
        if code==KEY_0:easy=not easy
        if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F3]:start(code!=KEY_F3)
        return
    if mode=="end":
        if code in [KEY_ENTER,KEY_KP_ENTER]:start(false)
        if code==KEY_ESCAPE:preview()
        return
    if code==KEY_F1:panel="" if panel=="help" else "help";return
    if panel!="":
        if code==KEY_R and panel=="pause":preview();return
        if code in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:panel=""
        return
    match code:
        KEY_SPACE:panel="pause"
        KEY_TAB:sim.cycle()
        KEY_ESCAPE:sim.erase(true)
        KEY_BACKSPACE:sim.erase(false)
        KEY_F3:sim.guide=false;notice("已跳过引导。",1.)
        KEY_0:
            easy=not easy;sim.slow=easy;notice("舒缓节奏" if easy else "正常节奏",1.)
        _:
            var ch:=keychar(code)
            if ch!="":sim.letter(ch)

func save_tea():
    GameLedger.book.settings.tea_easy=easy
    GameLedger.checkpoint()
