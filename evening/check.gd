extends RefCounted
var pc
var count:=0
var failed:=false
var live:=false
var captures:=0
func ok(cond:bool,note:String):
    count+=1
    if not cond:failed=true;push_error("FAIL: "+note)
func key(code:int):
    var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true
    pc.get_viewport().push_input(e,true);e.pressed=false;pc.get_viewport().push_input(e,true)
func click(where:Vector2):
    var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=where;e.pressed=true
    pc.get_viewport().push_input(e,true);e.pressed=false;pc.get_viewport().push_input(e,true)
func type_text(word:String):
    for letter in word:key(KEY_A+letter.unicode_at(0)-97)
func photo(tag:String):
    pc.queue_redraw()
    if not live:
        await pc.get_tree().process_frame;return
    await RenderingServer.frame_post_draw
    var im=pc.get_viewport().get_texture().get_image()
    ok(im.save_png(OS.get_environment("NIGHT_CAPTURES").path_join(tag+".png"))==OK,"save frame")
    captures+=1
func playword(s:String):
    type_text(s);pc.advance(.42)
func run(n,shots):
    pc=n;live=shots;var tree=n.get_tree();await tree.process_frame
    pc.advance(2.);await photo("01_pc")
    ok(pc.data.sample and pc.data.cash==1024 and pc.stars()==4,"sample start")
    if live:click(Vector2(129,45))
    else:key(KEY_1)
    ok(pc.app=="qq","open QQ");type_text("seex");ok(pc.draft=="see","chat typo");key(KEY_BACKSPACE);ok(pc.draft=="se","undo");await photo("02_qq");key(KEY_ESCAPE)
    for i in 4:
        var choice=i%2
        if i==1 and live:
            await photo("03_chat2");click(Vector2(211,234))
        else:
            type_text(pc.CHAT[i][2][2*choice+1]);key(KEY_ENTER)
        ok(pc.data.talk.size()==i+1 and pc.data.talk[i]==choice,"QQ answer %d"%i)
        pc.advance(.9)
        if i==0:await photo("04_reply")
        key(KEY_ENTER)
    ok(pc.app=="" and not pc.unread,"replies complete")
    key(KEY_1);key(KEY_TAB);ok(pc.history and pc.page==1,"QQ history");key(KEY_ESCAPE)
    key(KEY_6);await photo("05_sleepgate");key(KEY_ENTER);ok(pc.app=="ridge" and not pc.data.ridge_played,"locked")
    await photo("06_disc");key(KEY_ENTER);type_text("yux");ok(pc.ridge.typing=="yu","combat prefix")
    type_text("n");pc.advance(.39);ok(pc.ridge.hp==14 and pc.ridge.enemy==3 and pc.ridge.intent()==5,"first attack")
    await photo("07_fight");key(KEY_SPACE);var left=pc.ridge.left;pc.advance(8);ok(pc.ridge.left==left,"pause")
    key(KEY_ESCAPE);key(KEY_6);ok(not pc.data.ridge_played,"Esc not a finish");key(KEY_ENTER);key(KEY_SPACE);pc.advance(61)
    ok(pc.ridge.state=="done" and pc.data.ridge_played and pc.data.ridge_rounds==1 and pc.data.ridge_stars==0,"timeout")
    key(KEY_ENTER);key(KEY_6);key(KEY_ENTER);ok(pc.app=="end","timeout can sleep");key(KEY_ENTER)
    pc.tap("journal");pc.tap("min");ok(pc.tucked=="journal" and pc.app=="","minimize")
    key(KEY_ENTER);ok(pc.app=="journal","taskbar restore");key(KEY_ESCAPE)
    var timeout_save=pc.book.restore(true);ok(timeout_save.get("asleep",false) and timeout_save.get("ridge_played",false),"timeout save")
    key(KEY_2);key(KEY_ENTER)
    for j in 8:
        if pc.ridge.state!="done":playword("yun")
    ok(pc.ridge.hp==0 and pc.data.ridge_rounds==2 and pc.data.ridge_stars==0,"defeat")
    await photo("08_defeat");key(KEY_ENTER);key(KEY_6);key(KEY_ENTER);ok(pc.app=="end","defeat can sleep");key(KEY_SPACE)
    key(KEY_2);key(KEY_ENTER)
    for i in 2:
        if i==1:key(KEY_R)
        playword("yun");playword("dun");ok(pc.ridge.stage==1 and pc.ridge.hp==16,"reflect and heal")
        if i==0:await photo("09_lamp")
        playword("yun");playword("dun");playword("yun");ok(pc.ridge.stage==2,"reach king")
        playword("yun");playword("yao");ok(pc.ridge.hp==9,"heal cap")
        playword("yun");type_text("du")
        if i==0:await photo("10_cloud")
        playword("n");playword("yun")
        ok(pc.ridge.state=="done" and pc.ridge.stage==3 and pc.data.ridge_stars==3,"clear")
        ok(pc.ridge.gain==(3 if i==0 else 0) and pc.stars()==7,"best only")
        if i==0:await photo("11_win")
    key(KEY_4);await photo("12_shop");key(KEY_2);key(KEY_ESCAPE);ok(pc.stars()==7,"cancel")
    key(KEY_2);key(KEY_ENTER);ok(pc.stars()==5 and 1 in pc.data.upgrades,"shoes")
    key(KEY_2);ok(pc.pending_buy=="" and pc.stars()==5,"no duplicate")
    key(KEY_ESCAPE);key(KEY_3);await photo("13_stock");key(KEY_2);key(KEY_ENTER);ok(pc.data.board and pc.data.cash==984,"pay board")
    key(KEY_2);ok(pc.pending_buy=="" and pc.data.cash==984,"no duplicate board")
    key(KEY_1);key(KEY_ENTER);ok(pc.data.dolls_left==8 and pc.data.cash==934,"pay stock")
    key(KEY_ESCAPE);key(KEY_5);await photo("14_journal");key(KEY_ESCAPE)
    key(KEY_7);key(KEY_ENTER);type_text("jin");pc.advance(.11);ok(pc.phase=="out","mine launches");await photo("15_mine");pc.advance(43);ok(pc.phase=="done","mine finish");key(KEY_ESCAPE)
    key(KEY_8);key(KEY_ENTER);key(KEY_SPACE);pc.advance(.1);ok(pc.orchard.running and pc.orchard.bombs.size()==1,"orchard")
    await photo("16_fruit");pc.orchard.left=.05;pc.advance(.1);ok(pc.orchard.done,"orchard end");key(KEY_ESCAPE)
    key(KEY_6);await photo("17_power");key(KEY_ENTER);ok(pc.app=="end" and pc.data.asleep,"win sleep");await photo("18_end")
    var snapshot=pc.book.restore(true);ok(snapshot.get("cash")==934 and snapshot.get("talk",[]).size()==4 and snapshot.get("ridge_rounds")==4 and snapshot.get("games")==8,"saved fourth night")
    if not snapshot.is_empty():
        pc.boot(snapshot);ok(pc.stars()==5 and not pc.unread,"restore stars and QQ");key(KEY_F5)
    key(KEY_F6);await photo("19_shift");ok(pc.app=="shift","day bridge dialog");key(KEY_ENTER);await tree.process_frame
    ok(pc.daytime!=null,"day bridge")
    if pc.daytime!=null:
        key(KEY_ESCAPE);await tree.process_frame;await tree.process_frame
        ok(pc.daytime==null and pc.data.sample,"cancel day keeps save")
        key(KEY_F6);key(KEY_ENTER);await tree.process_frame
        var day=pc.daytime;day.testing=true;day.set_process(false);key(KEY_F3)
        var wait_time:=0.
        for j in 12000:
            if day.mode=="end":break
            if day.mode!="play":break
            var s=day.sim
            if wait_time<=0 and s.queue.size()<4:
                var w=s.focus()
                if not w.is_empty():
                    type_text(w.key[s.typed.length()]);wait_time=.09
            day.advance(1./30.);wait_time-=1./30.
        ok(day.mode=="end","real day end")
        if day.mode=="end":
            var ledger=day.sim.result.duplicate();print("DAY4 ",ledger)
            await photo("20_dayresult");key(KEY_ENTER);await tree.process_frame;await tree.process_frame
            ok(pc.daytime==null and not pc.data.sample and pc.data.cash==420+ledger.total_jiao,"single daily pay")
            ok(not pc.data.ridge_played and pc.data.talk.is_empty(),"new ledger, no skipped game")
            var actual=pc.book.restore(false);ok(actual.get("cash")==pc.data.cash and actual.get("pay")==ledger.total_jiao,"earned save")
            pc.advance(3.);await photo("21_earned");key(KEY_F10);ok(pc.data.sample and pc.data.cash==934,"separate sample")
            key(KEY_F10);ok(not pc.data.sample and not pc.data.ridge_played,"separate real ledger")
    var imported=pc.book.build({"served":3,"missed":2,"sales_jiao":55,"wage_jiao":500,"share":11,"total_jiao":511},0,{"day":3,"cash":521,"talk":[1,0,1],"mine_stars":3,"fruit_stars":2,"upgrades":[1,2],"flag":true,"flags_sold":2},false)
    ok(imported.cash==1032 and imported.dolls_left==6 and imported.talk.is_empty() and imported.yesterday_talk.size()==3,"third-night carryover")
    var isolated=pc.book.sample();isolated.cash=0;isolated.mine_stars=0;isolated.fruit_stars=0
    pc.boot(isolated);key(KEY_3);key(KEY_1);ok(pc.pending_buy=="" and pc.data.cash==0,"insufficient cash")
    key(KEY_ESCAPE);key(KEY_4);key(KEY_1);ok(pc.pending_buy=="" and pc.stars()==0,"insufficient stars")
    var test_book=pc.Book.new(true);ok(test_book.persist(isolated),"save A")
    isolated.cash=12;ok(test_book.persist(isolated),"save B")
    ok(test_book.restore(true).get("cash")==12,"newest wins")
    var bad=FileAccess.open(test_book.file(true,0),FileAccess.WRITE);bad.store_string("{}");bad.close()
    ok(test_book.restore(true).get("cash")==0,"older usable save after interrupted write")
    pc.ambient.stop();pc.snd.set_music(false)
    for node in pc.find_children("*","AudioStreamPlayer",true,false):node.stop()
    print("FAIL" if failed else "PASS",": Fourth night: ",count," checks, ",captures," frames")
    pc.queue_free();host_clear();await tree.process_frame;await tree.process_frame
    tree.quit(1 if failed else 0)
func host_clear():pc=null
