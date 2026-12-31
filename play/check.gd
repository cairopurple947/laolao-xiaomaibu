extends RefCounted
var host
var count:=0
var captures:=false
var failed:=false
var frames:={}
var views:=0
func check(ok:bool,what:String) -> void:
    if not ok:
        failed=true
        push_error("FAIL: "+what)
    count+=1

func key(code:int) -> void:
    var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true
    host.get_viewport().push_input(e,true)
    e.pressed=false;host.get_viewport().push_input(e,true)

func word(s:String) -> void:
    for c in s:key(KEY_A+c.unicode_at(0)-97)

func step(t:float) -> void:
    for n in ceili(t*30):host.advance(1./30.)

func photo(tag:String) -> void:
    if not captures or frames.has(tag):return
    frames[tag]=true
    host.set_clerk();host.redraw()
    await RenderingServer.frame_post_draw
    var im=host.get_viewport().get_texture().get_image()
    check(im.get_width()>=640,"screen width")
    check(im.save_png(OS.get_environment("TEA_CAPTURES").path_join(tag+".png"))==OK,"png")
    views+=1

func drive(speed:float) -> void:
    var s=host.sim
    var wait:=0.
    var parallel:=false
    var overlap:=false
    var bake:=false
    var press:=false
    for n in 10500:
        if s.closed:break
        if n==1250 and GameLedger.qa:await GameLedger.get_child(0).show_frame("tea")
        if s.customers.any(func(k):return k.has("sit")):
            frames["sit_test"]=true
            if s.slot_ids[1]!=-1:await photo("12_seats")
        if s.slot_ids[0]>=0 and s.slot_ids[1]>=0:
            parallel=true
            if s.customers.size()>=3:await photo("06_double")
        if s.heat>0:
            bake=true
            if s.customers.any(func(k):return k.status=="wait" and k.kind!="waffle"):overlap=true
            if not frames.has("heat_check"):
                frames["heat_check"]=true
                var h=s.heat;var t=s.time;key(KEY_SPACE);step(1);check(h==s.heat and t==s.time,"paused heat");key(KEY_SPACE)
                await photo("07_bake")
        if s.lesson().get("id",-1)==-2:await photo("08_refill")
        if not s.queue.is_empty() and s.queue[0].plan[s.queue[0].index].op=="press" and s.queue[0].wait>0:
            press=true;await photo("04_press")
        if s.served==1 and not host.cash.receipts.is_empty() and host.cash.receipts[0].age>.23:await photo("05_paid")
        if s.customers.filter(func(k):return k.status=="wait").size()==3:await photo("09_rush")
        wait-=1./30.
        if wait<=0 and s.queue.size()<4:
            var f:Dictionary=s.focus()
            if not f.is_empty():
                if f.id==-2 and not s.customers.any(func(k):return s.next_word(k)=="补料") and s.typed=="":
                    var other=s.options().filter(func(k):return k.id>=0)
                    if not other.is_empty():f=other[0]
                    else:f={}
                if not f.is_empty():
                    var c:String=f.key[s.typed.length()]
                    word(c);wait=speed
        host.advance(1./30.)
        if failed:break
    print("SIM ",s.result,"  served=",s.served,"  refills=",s.refills,"  steps=",s.hits,"  missed=",s.missed,"  total=",s.next_customer,"  parallel=",parallel,"  ovenOverlap=",overlap)
    check(s.closed and host.mode=="end","shift ends")
    check(s.served+s.missed==s.next_customer,"settlements")
    check(s.slot_ids==[-1,-1] and s.queue.is_empty(),"release job")
    check(s.stock==s.available,"no lost reservations")
    check(s.refills>0 and s.made>1 and press and bake,"production")
    check(parallel and frames.has("sit_test"),"parallel, watching TV")
    check(s.result.total_jiao==500+roundi(s.sales*.2),"ledger")
    if speed<.2:check(s.served==24 and s.missed==0 and s.stars==3,"full day")
    await photo("10_result")

func run(h,shots:bool) -> void:
    host=h;captures=shots
    await h.get_tree().process_frame
    await photo("00_start")
    key(KEY_ENTER);step(2.4)
    var s=h.sim
    check(s.next_word(s.customers[0])=="香芋","first order")
    var t=s.time;step(6.);check(t==s.time and s.next_customer==1,"first lesson frozen")
    await photo("01_lesson")
    word("xiz");check(s.typed=="xi" and s.errors==1,"wrong letter kept")
    key(KEY_BACKSPACE);check(s.typed=="x","undo")
    key(KEY_ESCAPE);check(s.typed=="","clear")
    word("xiangyu");step(1.75);check(s.stock.powder1==2,"use powder")
    word("bi");await photo("02_pinyin");word("ngshui");step(2.4);await photo("03_mix")
    key(KEY_F1);step(1.);await photo("help");key(KEY_ESCAPE)
    await drive(.135)
    if not failed:
        key(KEY_ESCAPE);check(h.mode=="intro","restart")
        key(KEY_TAB);key(KEY_F3);step(2.2);check(h.actor==0 and not h.sim.guide,"boy")
        word("xiangyubingshuizhenzhufengkou");check(h.sim.queue.size()==4,"prequeue")
        step(8);await photo("11_boy")
        await drive(.09)
    if not failed and not captures:
        h.start(false);step(2.5);word("xiangyubingshuizhenzhufengkou");step(7.5)
        step(240);check(h.sim.closed and h.sim.served==1 and h.sim.missed>0,"expired customers")
    h.snd.set_music(false);h.trees.stop();h.audio20.reset();h.mode="intro";h.sim=null
    print("FAIL" if failed else "PASS",": tea01  ",count," checks, ",views," screens")
    var tree=h.get_tree();host=null;h.queue_free();await tree.process_frame;await tree.process_frame
    tree.quit(1 if failed else 0)
