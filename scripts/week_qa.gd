extends Node
# -- --week-qa [--lean] [--continue-week] [--capture-week] : isolated files only.
var args=OS.get_cmdline_user_args()
var lean="--lean" in args
var actor=int(lean)
var logbook
var failures=0
var checks=0
var frames=0
var shots=0
var stopping=false
func _ready():
	logbook=get_parent()
	call_deferred("run")
func _process(_dt):
	frames+=1
	if frames>1200:push_error("QA watchdog");get_tree().quit(4)
func check(test,why):
	checks+=1
	if not test:
		failures+=1
		push_error("FAIL: "+str(why))
func scene():return get_tree().current_scene
func wait_scene():
	await get_tree().scene_changed
	await get_tree().process_frame
	print("ENTER ",scene().scene_file_path)
func key(code):
	var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true
	get_viewport().push_input(e,true)
	e.pressed=false;get_viewport().push_input(e,true)
func text(s):
	for ch in s:
		if ch==".":key(KEY_PERIOD)
		else:key(ch.to_upper().unicode_at(0))
func show_frame(tag):
	if scene().has_node("Day"):
		for child in [scene().get_node("Day"),scene().get_node("Night")]:child.queue_redraw()
	if scene() is CanvasItem:scene().queue_redraw()
	await get_tree().process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	if "--capture-week" in args:
		var img=get_viewport().get_texture().get_image()
		img.save_png("user://qa_"+tag+".png");shots+=1
func shop(n):
	var d=scene().get_node("Day");var s=d.sim;var dialogs=[];var taught=false;var dark=false
	d.set_process(false)
	check(d.actor23==actor,"actor %d"%n)
	if d.guide_open:key(KEY_ENTER)
	if d.mode=="pause":key(KEY_SPACE)
	for tick in 6100:
		if d.mode=="result":break
		if d.mode=="dialog":
			dialogs.append(d.dialogue);key(KEY_1 if d.dialogue in ["code","meet"] else KEY_SPACE);continue
		if s.third and s.quiz:
			text(str(s.RIDDLES[s.problem][2]));key(KEY_ENTER);continue
		d.advance(.05);d.shop.base.box._process(.05)
		if d.mode!="play":continue
		if tick==16:
			var before=s.t;key(KEY_SPACE);d.advance(2.);check(s.t==before,"pause");key(KEY_SPACE)
		if tick==2940:await show_frame("dusk"+str(n))
		if tick==150:await show_frame("day"+str(n))
		if n==1 and tick==150:
			check(s.stock.count()==0 and s.stock.prepared==0 and s.stock.collected==0 and d.lesson36.step!="prep","day one: direct sales only")
		if n==1 and tick%100==0:
			check(s.choices().all(func(o):return o.cat=="empty" or s.orders().has(o)),"day one: no unrequested labels")
		if n==2 and s.lesson_active():
			if not taught:
				var before=s.t;var grill=s.grill.seconds.duplicate();var pat=s.tutor.pat;d.advance(8.)
				check(before==s.t and grill==s.grill.seconds and pat==s.tutor.pat,"teaching freezes clocks");taught=true
			if s.tutor.cat=="signal":key(s.tutor.pattern[s.tutor.cursor])
			else:text(s.tutor.key.substr(s.typed.length()))
			continue
		if n==6 and s.outage:
			dark=true
			if s.candles<3 and s.typed=="" and s.t>=57.+4.*s.candles:
				text("lazhu")
				if s.candles==2:await show_frame("lit")
				continue
		if lean and s.t>7 and n in [1,2,3,6,7]:
			if s.final_pickup:text("huishou")
			continue
		if s.third and s.cat_left>0 and s.typed=="":text(s.cat_word[1]);continue
		if s.second and s.window>0 and s.typed=="":
			if s.selling_doll:text("fuwa")
			else:text("chou");key(KEY_ENTER);d.advance(.35);key(KEY_ENTER)
			continue
		if tick%2 or s.backlog()>=3:continue
		if s.get("checkout")!=null:
			var waiting_pay=s.checkout.payers(s)
			if not waiting_pay.is_empty():
				var pcode=String(waiting_pay[0].pay_code)
				if pcode.length()>s.checkout.typed.length():text(pcode[s.checkout.typed.length()])
				continue
		if s.second:
			var guest=s.gesture()
			if not guest.is_empty():key(guest.pattern[guest.cursor]);continue
		var item=s.focus_item()
		if item.get("cat","")=="flame" and s.typed=="":continue
		if not item.is_empty() and not item.get("prep",false) and item.key.length()>s.typed.length():text(item.key[s.typed.length()])
	print("SHOP ",n," mode=",d.mode," secs=",s.t," dialogs=",dialogs," served=",s.served," missed=",s.missed," input=",s.typed," tutorial=",d.lesson36.step," pending=",s.pending_dialog)
	check(d.mode=="result" and s.closed and s.card,"shop settlement "+str(n))
	if n==2:check(taught,"lesson")
	if n==3:check(s.invited,"invitation")
	if n==6:check(dark and s.restored and s.candles==3,"blackout and restoration")
	if n==7:check(s.heroes==3 and "album" in dialogs and s.ledger.wusong,"Wusong and heroes")
func day(n):
	if n==4:
		var h=scene();h.set_process(false)
		if h.panel!="":key(KEY_SPACE)
		check(h.actor==actor,"tea actor")
		var tea=preload("res://play/check.gd").new();tea.host=h
		await show_frame("day4");await tea.drive(.09)
		check(not tea.failed and h.sim.card_seen,"milk tea, cards")
	elif n==5:
		var h=scene();h.set_process(false)
		var inn=preload("res://游戏流程/第5天/客栈/checks.gd").new();inn.app=h
		await show_frame("story");await inn.day("F4" if lean else "M1","stock")
		check(inn.failures==0,"inn")
	else:await shop(n)
func verify_save(where):
	var live=logbook.book
	var disk=logbook.latest()
	for k in live:
		if disk.get(k)!=live[k]:print("DIFF ",where," ",k)
	check(not disk.is_empty() and disk==live,"save mismatch: "+where)
func mine(pc):
	key(KEY_2);key(KEY_ENTER)
	for tick in 2200:
		if pc.phase=="done":break
		if pc.phase=="aim":
			for rock in pc.rocks:
				if abs(atan2(float(rock[0]-222),float(rock[1]-47))-pc.angle)<.027:
					text(pc.KEYS[pc.turn%4]);break
		pc.advance(.025)
	print("MINE ",pc.phase," score=",pc.score)
	check(pc.phase=="done" and pc.data.mine_stars>=2,"mine gameplay")
	key(KEY_ESCAPE)
func ridge(pc):
	key(KEY_6);key(KEY_ENTER);check(pc.app=="ridge" and not pc.data.ridge_played,"sleep gate")
	key(KEY_ENTER);text("yun");pc.advance(.43);key(KEY_ESCAPE)
	check(not pc.data.ridge_played and not logbook.latest().ridge_played,"no credit for exit")
	key(KEY_6);key(KEY_ENTER);key(KEY_SPACE)
	await show_frame("ridge")
	if lean:pc.advance(61.)
	else:
		pc.advance(61.);key(KEY_R)
		for word in ["yun","dun","yun","dun","yun","yun","yao","yun","dun","yun"]:text(word);pc.advance(.42)
	check(pc.data.ridge_played and pc.ridge.state=="done" and pc.data.ridge_stars==(0 if lean else 3),"ridge complete")
	verify_save("ridge")
	key(KEY_ENTER)
func night(n):
	var pc=scene() if n in [4,5] else scene().get_node("Night")
	pc.set_process(false)
	var b=logbook.book
	check(b.unlocked==[true,n>=2,n>=4,n>=6],"unlocks")
	if pc.app=="end":key(KEY_ENTER);return
	key(KEY_1);await show_frame("qq"+str(n))
	if n in [4,5]:
		for i in range(b.talk.size(),pc.CHAT.size()):
			text(pc.CHAT[i][2][1]);key(KEY_ENTER);pc.advance(.7);key(KEY_ENTER)
	else:
		for i in range(b.talk.size(),3 if n==1 else pc.august.replies.size()):
			text(pc.CHAT.CHOICES[i][0][3] if n==1 else pc.august.replies[i][1]);key(KEY_ENTER);pc.advance(.7)
	check(b.talk.size()==[3,2,3,4,1,4][n-1],"QQ night "+str(n));verify_save("QQ")
	if pc.app!="":key(KEY_ESCAPE)
	key(KEY_5);await show_frame("journal"+str(n));key(KEY_ESCAPE)
	if n==1:
		mine(pc)
		var record=b.mine_stars
		key(KEY_2);key(KEY_ENTER);pc.advance(45.);key(KEY_ESCAPE)
		check(b.mine_stars==record,"best not added twice")
		key(KEY_3);key(KEY_1);key(KEY_ESCAPE)
		if not lean:check(b.board,"board")
	elif n==2:
		key(KEY_2);key(KEY_ENTER);pc.advance(90.);key(KEY_ESCAPE)
		key(KEY_4);key(KEY_5);key(KEY_ESCAPE)
		check(4 in b.upgrades,"warmer")
		key(KEY_3);key(KEY_1);key(KEY_ESCAPE)
	elif n==4 and not b.ridge_played:await ridge(pc)
	elif n==6:
		key(KEY_9);check(pc.app=="ridge","ridge remains playable");await show_frame("ridge6");key(KEY_ESCAPE)
		key(KEY_2);key(KEY_ENTER)
		for i in 100:pc.advance(.2)
		key(KEY_ESCAPE)
	verify_save("night action %d"%n)
	print("NIGHT ",n," games=",b.played," chats=",b.chats," stars=",logbook.game_best_stars," wallet=",b.cash," items=",b.upgrades," stock=",b.dolls_left," tickets=",b.tickets)
	if (n==2 and "--stop2" in args) or (n==4 and "--stop4" in args):
		print("CHECKPOINT PASS ",n," failures=",failures);stopping=true;return
	key(KEY_6);key(KEY_ENTER)
	if n!=5:
		check(pc.app=="end","night transition");await show_frame("sleep"+str(n));key(KEY_ENTER)
func run():
	await get_tree().process_frame
	await show_frame("menu")
	print("START ",scene().scene_file_path," QA ",args)
	if "--continue-week" in args:
		check(not scene().previous.is_empty(),"resume available")
		key(KEY_ENTER);await wait_scene()
		print("RESUME ",logbook.book.day," ",logbook.book.phase," ",logbook.book.cash," ",logbook.book.upgrades," ",logbook.book.ridge_played)
	else:
		if not scene().previous.is_empty() or scene().damaged:
			key(KEY_N);check(scene().confirm,"confirm new");key(KEY_ESCAPE);key(KEY_N)
		key(KEY_ENTER);await wait_scene()
		key(KEY_SPACE);key(KEY_SPACE);key(KEY_3 if lean else KEY_1);await wait_scene()
		key(KEY_2 if lean else KEY_1);await show_frame("cast");key(KEY_ENTER);await wait_scene()
		check(logbook.book.cash==20,"start money");verify_save("cast")
	var b=logbook.book
	for n in range(b.day,8):
		check(b.day==n and b.cast23==actor and b.goal==(1800 if lean else 800),"identity")
		if b.phase=="day":await day(n)
		if b.phase=="result":
			check(b.history.size()==n,"one payment per day")
			var bal=b.cash;logbook.settle(b.history[n]);check(b.cash==bal,"no double pay")
			await show_frame("result"+str(n));verify_save("day receipt")
			if n==5 and "--stop5" in args:print("INN RECEIPT PASS");await finish_run();return
			key(KEY_SPACE);await wait_scene()
		if n<=6:
			check(b.phase=="night","evening %d"%n);await night(n)
			if stopping:
				await finish_run();return
			await wait_scene()
			verify_save("sleep")
	var d=scene().get_node("Day");d.set_process(false)
	check(d.mode=="cinema","cinema")
	for i in 12:
		await show_frame("film"+str(d.curtain.page))
		if d.curtain.page==7:break
		d.advance(.5);key(KEY_SPACE)
		if b.page==5 and "--stop7" in args:print("ENDING CHECKPOINT");await finish_run();return
	check(d.curtain.page==7 and b.history.size()==7 and b.chats.size()==6 and b.cards.size()==7,"final history")
	check((b.cash>=b.goal)!=lean,"wish branch")
	verify_save("cinema")
	var balance=20
	for n in range(1,8):
		var r=b.history[n];check(r.balance_before==balance,"balance carry");balance+=r.income-r.expense;check(balance==r.balance,"balance")
		print("ROW ",JSON.stringify([n,r.balance_before,r.income,r.expense,r.balance,r.stars,r.items,r.stock,r.tickets,r.events,r.served,r.missed]))
	print("WISH ",b.wish," ",b.cash,"/",b.goal," ",d.curtain.words()[6])
	key(KEY_ENTER);await wait_scene();check(scene().scene_file_path==logbook.ENTRY,"return to menu")
	print("WEEK COMPLETE checks=",checks," failures=",failures," frames=",shots)
	await finish_run()
func finish_run():
	if scene()!=null:scene().queue_free()
	# Unthrottled headless frames can finish before the audio driver has consumed even one buffer.
	var drain_until=Time.get_ticks_msec()+650
	while Time.get_ticks_msec()<drain_until:
		OS.delay_msec(12)
		await get_tree().process_frame
	get_tree().quit(failures)
