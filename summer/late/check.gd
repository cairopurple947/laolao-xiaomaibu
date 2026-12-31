extends RefCounted
var d
var n
var packaged=false
var seen={}
func demand(ok,why):
	if not ok:push_error("FAIL: "+why);d.get_tree().quit(3)
func capture(key):
	if seen.has(key):return
	seen[key]=true;d.queue_redraw();n.queue_redraw()
	await d.get_tree().process_frame
	await RenderingServer.frame_post_draw
	if n.visible:
		for h in n.hotspots:demand(Rect2(92,20,456,292).encloses(h[0]),"outside screen: "+str(h))
	if d.mode=="play":
		for w in d.sim.choices():
			if w.cat=="flame" or w.has("hero"):
				if w.has("hero"):
					var panel=d.feedback.word_rects[w.id]
					demand(panel.size==Vector2(142,42) and Rect2(0,34,640,298).encloses(panel),"hero order bounds "+key)
					demand(d.wide(w.key,13)<99 and d.wide(d.sim.HEROES[w.hero][0]+" · "+w.name,12)<99,"hero label width")
				for other in d.feedback.word_rects:
					if other!=w.id:demand(not d.feedback.word_rects[w.id].intersects(d.feedback.word_rects[other]),"special tag overlap "+key)
		demand(d.card_rects.size()==d.sim.orders().size(),"orders visible "+key)
		demand(d.feedback.word_rects.size()==d.sim.choices().size(),"all input labels "+key)
		for r in d.card_rects:
			for other in d.protected_rects:demand(not r.intersects(other),"overlap "+key)
	if not packaged:
		var im=d.get_viewport().get_texture().get_image()
		var folder=ProjectSettings.globalize_path("res://../验收/").simplify_path()
		demand(im.save_png(folder.path_join(key+".png"))==OK,"write screenshot")
func press(key):
	var e=InputEventKey.new();e.pressed=true;e.keycode=key
	if n.visible:n._input(e)
	else:d._input(e)
func type_word(text):
	for ch in text:press(ch.to_upper().unicode_at(0))
func check_outage(expected:bool):
	var room=d.shop.room;var light=d.outage_light
	demand(light.active==expected,"power and daylight state match")
	for path in light.SUN_PATHS:
		demand(room.get_node(path).visible!=expected,"power toggles "+path)
	for node in [d.shop.pollen,d.shop.filament,d.shop.warm_gradient]:
		demand(node.visible!=expected,"warm light off during outage")
	for path in light.DARK_LAYERS:
		demand((room.get_node(path).texture==light.DARK_LAYERS[path])==expected,"street and tiles restored: "+path)

func check_wax(s):
	check_outage(s.date==6 and s.outage)
	var rig=d.candle_stand
	demand(rig.visible==(s.date==6),"outage props only on day six")
	if s.date!=6:return
	demand(rig.get_parent()==d.shop.shop.get_node("Case") and rig.is_greater_than(rig.glass) and d.crowd.is_greater_than(rig),"sandwiched between glass and shoppers")
	demand(rig.lit==(s.candles if s.outage else 0),"flames follow power")
	for i in 3:
		var plate=rig.holders[i];var at=plate.global_position+rig.SEAT
		demand(plate.get_parent()==rig and at==rig.glass.to_global(rig.bases[i]),"fixed saucer contact")
		demand(plate.hframes==9 and plate.texture.get_size()==Vector2(216,32),"wax sprite dimensions")
		demand((plate.frame!=8)==(i<rig.lit) and rig.halos[i].visible==(i<rig.lit) and rig.reflections[i].visible==(i<rig.lit),"wick and reflection in sync")
		var anchor=rig.PLACES.data[i].glass
		demand(at==Vector2(anchor[0],anchor[1]),"glass aligned to outage mask: "+str(at))

func play(skip):
	var s=d.sim;check_wax(s);var day=str(s.date);var found=[];var wrong=false;var old=s.yesterday.cash
	demand(d.guide_open,"opening guide")
	await capture(day+"_01_看店小抄");press(KEY_ENTER);await capture(day+"_02_早上")
	for tick in 4100:
		if d.mode=="result":break
		if d.mode=="dialog":
			found.append(d.dialogue);await capture(day+"_剧情_"+d.dialogue)
			if d.dialogue=="album":
				var before_album=s.t;d.advance(1.5);d.queue_redraw()
				await d.get_tree().process_frame
				await RenderingServer.frame_post_draw
				demand(s.t==before_album and d.hotspots.size()==1 and d.hotspots[0][1]==str(KEY_SPACE),"album clock and continue button")
			if d.dialogue=="code":press(KEY_2);demand(d.mode=="dialog","mars wrong");press(KEY_1)
			else:press(KEY_SPACE)
			continue
		if s.quiz:
			if not wrong:
				press(KEY_0);press(KEY_ENTER);wrong=true;demand(s.quiz and s.wrong==1,"math retry")
			await capture("7_07_奥数")
			for ch in str(s.RIDDLES[s.problem][2]):press(ch.unicode_at(0))
			press(KEY_ENTER);continue
		d.advance(.05);d.shop.base.box._process(.05)
		if d.mode!="play":continue
		if tick%400==0:await d.get_tree().process_frame
		if s.t>130:await capture(day+"_11_傍晚")
		if s.t>140:await capture(day+"_12_亮灯")
		if s.t>148:await capture(day+"_13_日落")
		if s.date==6 and s.t>55 and not s.outage and not s.restored:await capture("6_停电前")
		if s.outage:
			check_outage(true)
			if not seen.has("6_03_停电"):
				await capture("6_03_停电");var before=s.t;press(KEY_SPACE);d.advance(5.);press(KEY_SPACE);demand(s.t==before,"outage pause")
			if not skip and s.candles<3 and s.typed=="" and s.t>=57.+4.*s.candles:
				type_word("lazhu");check_wax(s);await capture("6_04_蜡烛"+str(s.candles));continue
			if s.candles==3 and not seen.has("6_烛光暂停"):
				var saved_frame=d.candle_stand.holders[0].frame
				press(KEY_SPACE);d.advance(2.);await capture("6_烛光暂停");press(KEY_SPACE)
				demand(saved_frame==d.candle_stand.holders[0].frame,"flicker paused")
			if s.candles==3 and s.t>70. and s.t<102.:
				check_wax(s)
				for kid in s.kids:
					if kid.phase=="out" and absf(kid.pos.x-355.)<8. and kid.pos.y<260.:await capture("6_顾客经过")
		if s.restored:
			check_wax(s);await capture("6_05_来电")
		if s.date==7:
			for guest in s.kids:
				if guest.has("hero") and guest.phase in ["enter","out"] and guest.pos.x<488:
					await capture("7_"+guest.phase+"_"+s.HEROES[guest.hero][0])
			for k in s.orders():
				if k.has("hero"):
					demand(d.height28(k)==92.,"hero bubble anchor")
					demand(s.card and "album" in found,"card before heroes");await capture("7_好汉_"+s.HEROES[k.hero][0])
		if skip:continue
		if s.window>0 and s.typed=="":
			if s.selling_doll:type_word("fuwa")
			else:
				type_word("chou");demand(s.raffle.open,"raffle");press(KEY_ENTER);d.advance(.35);press(KEY_ENTER)
			continue
		if tick%2 or s.backlog()>=3:continue
		var guest=s.gesture()
		if not guest.is_empty():press(guest.pattern[guest.cursor]);continue
		var item=s.focus_item()
		if item.get("cat","")=="flame" and item.key.begins_with(s.typed) and s.typed=="":continue
		if not item.is_empty() and not item.get("prep",false) and item.key.length()>s.typed.length():type_word(item.key[s.typed.length()])
	demand(d.mode=="result" and s.closed,"shift ended "+day+" mode "+d.mode+str(s.t));var a=s.ledger
	print("TEST: day=",day," skip=",skip," served=",s.served," miss=",s.missed," pay=",a.pay," wallet=",a.cash," tickets=",s.tickets," flags=",s.flags," heroes=",s.heroes," hero sales=",s.hero_sales," candles=",s.candles," dialogs=",found)
	demand(a.cash==old+a.pay and a.day==s.date and a.bonus==a.draws_today*5+s.flags*10,"ledger "+day)
	demand(s.card and (s.has_card_sale!=skip),"card sold or spare")
	if skip:demand(s.sales==0 and s.missed>0,"no invented sales")
	if s.date==6:
		demand(s.restored and not s.outage and s.candles==(0 if skip else 3) and not a.wusong,"power and sixth card")
		if not skip:demand("crew" in found,"crew")
	else:
		demand(not s.restored and s.heroes==3 and s.math_done and "album" in found and a.wusong,"final quartet")
		if not skip:demand(s.hero_sales==3 and s.signals>0 and s.bowls_sold>=3 and s.chased==3 and "code" in found,"all mechanics")
	d.advance(1.);await capture(day+"_12_收摊");press(KEY_SPACE)
func night6(skip):
	demand(n.visible and n.second and n.data.day==6,"night six")
	if not skip:
		await capture("6_20_桌面");n.advance(2.);demand(n.data.game_arrived,"snake unlock");await capture("6_21_小蛇解锁")
		press(KEY_1);await capture("6_22_聊天")
		for row in n.august.replies:type_word(row[1]);press(KEY_ENTER)
		demand(n.data.talk.size()==4,"QQ");press(KEY_ESCAPE);press(KEY_2);await capture("6_23_小蛇玩法");press(KEY_ENTER)
		var game=n.august.snake;var base=n.stars();press(KEY_LEFT);n.advance(.96);demand(game.points==1,"pickup, no reversal")
		press(KEY_SPACE);var old=game.body.duplicate();n.advance(5.);demand(game.body==old,"pause");press(KEY_SPACE)
		press(KEY_DOWN);game.food=game.body[0]+Vector2i.DOWN;n.advance(.24);demand(game.points==2,"turn")
		await capture("6_24_小蛇");n.advance(3.);demand(game.state=="done" and n.stars()==base+1,"snake wall and reward")
		await capture("6_25_小蛇结算");press(KEY_R);game.points=2;game.finish(n,"重玩");demand(n.stars()==base+1,"no duplicated snake stars")
		press(KEY_ENTER);demand(n.app=="shop","exchange");await capture("6_26_兑换");press(KEY_2);demand(1 in n.data.upgrades,"shoes")
		press(KEY_ESCAPE);press(KEY_8);press(KEY_ENTER);demand(n.august.orchard.running,"orchard");press(KEY_ESCAPE);press(KEY_7);press(KEY_ENTER);demand(n.phase=="aim","mine");press(KEY_ESCAPE)
		press(KEY_5);await capture("6_27_日记");press(KEY_ESCAPE);press(KEY_3);await capture("6_28_进货")
		var backup=n.data.duplicate(true);n.data.wins=3;n.data.flag=false;n.data.dolls_left=0
		press(KEY_1);press(KEY_2);press(KEY_1);press(KEY_2)
		demand(n.data.dolls_left==8 and n.data.cash==backup.cash-90 and not n.data.has("prize_map") and n.data.wins==0,"restock each once")
		n.data=backup;press(KEY_ESCAPE)
		press(KEY_F5);d.welcome(true);press(KEY_F10);demand(n.data.talk.size()==4 and n.data.snake_stars==1 and 1 in n.data.upgrades,"resume")
	press(KEY_6);press(KEY_ENTER);demand(n.app=="end" and n.saved,"sleep");await capture("6_29_关机");var cash=n.data.cash;press(KEY_ENTER)
	demand(d.sim.date==7 and d.sim.yesterday.cash==cash and not n.visible,"carry to seven")
func ending(skip):
	demand(d.mode=="cinema" and not n.visible,"no seventh desktop")
	var c=d.curtain;demand((c.book.cash<c.book.goal)==skip,"goal branches")
	for page in 8:
		d.advance(.65);demand(c.page==page,"ending step")
		for line in c.words():demand(d.wide(line[1],15)<480,"ending text width")
		if not skip or page==6:await capture("8_结尾_"+str(page)+("_不足" if skip else ""))
		press(KEY_ENTER)
		if page==2:
			demand(c.page==2 and c.broadcast_frame()==10,"skip to complete TV image");press(KEY_SPACE)
	press(KEY_R);demand(d.mode=="cast","back to start")
func wick_patch():
	var im=d.get_viewport().get_texture().get_image()
	return im.get_region(Rect2i(706,302,10,40))
func light_sample():
	var im=d.get_viewport().get_texture().get_image()
	var values=[]
	# Native screen regions which contain the old beam, exterior, and all three wicks.
	for r in [Rect2i(558,81,43,63),Rect2i(411,213,72,28),Rect2i(472,189,53,30),Rect2i(262,122,157,93)]:
		var total=0.;var peak=0.
		for y in range(r.position.y,r.end.y):
			for x in range(r.position.x,r.end.x):
				var l=im.get_pixel(x*2,y*2).get_luminance()*255.
				total+=l;peak=maxf(l,peak)
		values.append(snappedf(total/r.get_area(),.01))
		values.append(snappedf(peak,.01))
	return values
func verify_daylight():
	d.welcome(true);press(KEY_6);press(KEY_ENTER)
	var s=d.sim;s.kids.clear();s.t=66.;d.sync_scene()
	await capture("6_定点_正常");var before=light_sample()
	var original={}
	for path in d.outage_light.DARK_LAYERS:original[path]=d.shop.room.get_node(path).texture
	s.outage=true;var unlit=[]
	for i in 4:
		s.candles=i;d.sync_scene();check_outage(true)
		await capture("6_定点_烛光%d"%i);var samples=light_sample()
		print("TEST: exterior / rear and front tile / counter (mean,max), candles=",i," ",samples)
		if i==0:unlit=samples
		for j in [0,2,4]:
			demand(absf(samples[j]-unlit[j])<.3,"no daylight leak on floor or outside")
			demand(samples[j]<before[j]*.30,"no sunlight during outage")
		if i==3:demand(samples[6]>unlit[6]+10.,"counter illuminated")
	s.outage=false;d.sync_scene();check_outage(false)
	await capture("6_定点_恢复");var after=light_sample()
	for path in original:demand(d.shop.room.get_node(path).texture==original[path],"original artwork restored")
	for j in [0,2,4]:demand(after[j]>unlit[j]*2.,"daylight returns")
	print("TEST: normal / restored ",before," -> ",after)
	s.outage=true;d.sync_scene();press(KEY_SPACE);press(KEY_R);check_outage(false)
	demand(d.mode=="cast","restart during outage resets light")

func verify_depth():
	# Same game tick, same light mask. Compare the pixels in front of and behind a real customer sprite.
	d.welcome(true);press(KEY_6);press(KEY_ENTER)
	var s=d.sim;s.kids.clear();s.t=66.;s.outage=true;s.candles=3;d.sync_scene()
	await capture("6_台面空镜")
	var free_patch=wick_patch();s.spawn(1,"candy","",2)
	var k=s.kids.back();k.path=[];k.phase="out";k.pos=Vector2(355,211);d.sync_scene()
	await capture("6_前景遮挡")
	var covered=wick_patch();d.candle_stand.hide()
	await capture("6_遮挡对照")
	var control=wick_patch();var hidden=0;var changed=0
	for y in 40:
		for x in 10:
			var p=covered.get_pixel(x,y)
			if free_patch.get_pixel(x,y)!=p:changed+=1
			if control.get_pixel(x,y)==p:hidden+=1
	print("TEST: customer pass, occluded wick matching control ",hidden,"/400, changed ",changed)
	demand(hidden>275 and changed>275,"candle must not overlay guest")
	d.candle_stand.show();s.kids.clear();d.sync_scene()
	await capture("6_前景离开")
	demand(wick_patch().get_pixel(4,10).g>.65,"wick visible again")
	var mark=d.candle_stand.holders[0].global_position;var frames={}
	for j in 8:
		s.t=66.+j/9.;d.sync_scene()
		demand(d.candle_stand.holders[0].global_position==mark,"stationary candlestick")
		frames[d.candle_stand.holders[0].frame]=true
		await capture("6_火苗%d"%j)
	demand(frames.size()==8,"all wick frames")

func verify_sunset():
	d.welcome(true);var old=JSON.stringify(d.save_data);var name=d.actor23;var wish=d.wish
	var street=d.shop.room.get_node("Street")
	var road=street.get_node("门外街道").texture
	var leaves=street.get_node("门外树冠").texture
	press(KEY_F8);demand(d.mode=="twilight" and d.sunset.running,"time preview starts")
	for stage in 6:
		press(KEY_1+stage);await capture("黄昏_"+str(stage+1))
		demand(not d.sunset.running and d.sunset.sample==d.sunset.STAGES[stage],"preview stops at requested time")
		print("TEST: light stage ",stage+1," ",light_sample())
		demand(street.get_child_count()==2 and street.get_node("门外街道").texture==road and street.get_node("门外树冠").texture==leaves,"original street and canopy only")
		var image=d.get_viewport().get_texture().get_image()
		# Two formerly sunlit/shaded patches at the same depth on the original road.
		var a=image.get_pixel(568*2,108*2)
		var b=image.get_pixel(592*2,108*2)
		var delta=absf(a.get_luminance()-b.get_luminance())*255.
		print("TEST: noon dapple contrast ",stage+1," ",delta," rgb ",a.to_html(false)," ",b.to_html(false))
		if stage==0:demand(delta>50. and not d.sunset.glow.visible,"original daylight")
		if stage>=2:demand(delta<15.,"no midday leaf shadows at dusk")
		if stage>=4:demand(a.b>a.g and a.r>a.g,"purple dusk outside")
		if stage==2:demand(not d.sunset.glow.visible,"lamp off in afternoon")
		if stage==5:demand(d.sunset.glow.visible,"lamp on at close")
	press(KEY_SPACE);d.advance(5.);press(KEY_SPACE);var frozen=d.sunset.sample;d.advance(10.)
	demand(frozen==105. and d.sunset.sample==frozen,"preview playback and pause")
	press(KEY_LEFT);press(KEY_RIGHT);press(KEY_ESCAPE)
	demand(d.mode=="cast" and old==JSON.stringify(d.save_data) and name==d.actor23 and wish==d.wish,"preview does not change save")
	press(KEY_6);press(KEY_ENTER);var s=d.sim;s.kids.clear();s.t=141.;d.sync_scene()
	demand(d.sunset.lamp>0.99,"lamp actually lit in game")
	s.outage=true;d.sync_scene();check_outage(true)
	demand(d.sunset.street_light.get_shader_parameter("evening")==0. and street.get_node("门外树冠").self_modulate==Color.WHITE,"no evening tint in outage")
	for item in [d.sunset.glow,d.sunset.rim,d.sunset.shade,d.sunset.pool]:demand(not item.visible,"no sunset during blackout")
	d.welcome(true);check_outage(false)

func run(owner):
	d=owner;n=d.night;packaged=OS.get_cmdline_user_args().has("--check-build")
	for i in 3:
		demand(d.asset("hero_walk"+str(i)).get_size()==Vector2(576,94),"stance and eight walking frames")
		demand(d.asset("hero_portrait"+str(i)).get_size()==Vector2(128,128),"portrait atlas")
	for i in 4:demand(d.asset("blackout"+str(i)).get_size()==Vector2(640,332),"outage mask")
	var rig=d.candle_stand;var tex=rig.glass.texture.get_image()
	for pos in rig.bases:
		for dy in range(-2,3):
			var width=3 if abs(dy)==2 else 5
			for dx in range(-width,width+1):demand(tex.get_pixel(int(pos.x)+dx,int(pos.y)+dy).a>0.,"unsupported plate pixel")
	print("TEST: three dishes on 141 supported glass pixels")
	await capture("00_选人")
	await check_broadcast()
	d.input_key(807);demand(d.route_day==7 and d.mode=="cast","select day before launch");d.input_key(806)
	for skip in [false,true]:
		press(KEY_3 if skip else KEY_2);press(KEY_6);await play(skip);await night6(skip);await play(skip);await ending(skip)
	for seed_value in [807,808,2008]:
		d.test_seed=seed_value
		for date in [6,7]:
			d.welcome(true);press(KEY_6 if date==6 else KEY_7);await play(false)
			if date==6:n.hide()
	await verify_sunset()
	await verify_daylight()
	await verify_depth()
	d.welcome(true);d.actor23=0;press(KEY_TAB);press(KEY_7);demand(d.sim.date==7 and d.actor23==1 and d.sim.yesterday.cash==1240,"direct day seven")
	await verify_fixed_shadows()
	print("PASS: preview70Q shots=",seen.size()," release=",packaged);d.get_tree().quit()


# A patch of lit tiles below the dust particles. Keep the business hour fixed while
# stepping through the same 5.2 seconds of wind as the reported screen recording.
func verify_fixed_shadows():
	var patch=Rect2i(752,492,92,72)
	var beam=d.shop.room.get_node("Lighting/门口阳光")
	var start_clock=d.shop.clock
	for date in [6,7]:
		d.welcome(true);press(KEY_6 if date==6 else KEY_7);press(KEY_ENTER)
		if d.guide_open:press(KEY_ENTER)
		d.sim.kids.clear()
		var previous=PackedByteArray()
		for hour in [60.,115.,145.]:
			d.sim.t=hour;d.sync_scene()
			demand(d.mode=="play" and d.shop.wind and d.shop.pollen.visible and beam.visible,"active daytime light and air")
			var baseline=PackedByteArray()
			var fan=0.0
			for tick in 14:
				d.shop.clock=start_clock+tick*.4
				d.shop._process(0.)
				await RenderingServer.frame_post_draw
				var pixels=d.get_viewport().get_texture().get_image().get_region(patch).get_data()
				if tick==0:baseline=pixels;fan=d.shop.rotor.rotation
				else:demand(pixels==baseline,"moving floor day %d time %s tick %d"%[date,hour,tick])
			demand(d.shop.rotor.rotation!=fan,"fan moves during each sampling window");demand(baseline!=previous,"lighting changes with hour")
			previous=baseline
			if hour==60.:
				beam.hide();await RenderingServer.frame_post_draw
				var dark=d.get_viewport().get_texture().get_image().get_region(patch).get_data()
				beam.show();demand(dark!=baseline,"test patch includes real sunlit floor")
		print("TEST: fixed floor day=",date," times=3 samples=42; fan, dust and daylight active")
	d.shop.clock=start_clock;d.welcome(true)

func check_broadcast():
	var save=JSON.stringify(d.save_data);var wish=d.wish;var route=d.route_day
	press(KEY_F9);var c=d.curtain
	demand(d.mode=="cinema" and c.preview and c.page==0,"seventh night preview")
	d.advance(.5);press(KEY_SPACE)
	for i in 3:
		demand(c.broadcast_frame()==i+1,"countdown inside TV")
		d.advance(1.)
	demand(c.page==2 and c.broadcast_frame()==4,"live TV cut")
	await capture("8_电视_0")
	var region=Rect2i(0,0,1280,600)
	var first=d.get_viewport().get_texture().get_image().get_region(region)
	var prev=first.duplicate()
	var cabinet=Rect2i(326,90,432,356)
	first.fill_rect(cabinet,Color.BLACK)
	for i in 6:
		d.advance(.45 if i==0 else .65)
		demand(c.broadcast_frame()==5+i,"six sequential footprints")
		await capture("8_电视_"+str(i+1))
		var frame=d.get_viewport().get_texture().get_image().get_region(region)
		demand(frame.get_region(cabinet).get_data()!=prev.get_region(cabinet).get_data(),"new footprint in TV")
		prev=frame.duplicate();frame.fill_rect(cabinet,Color.BLACK)
		demand(frame.get_data()==first.get_data(),"no fireworks outside TV")
	d.advance(2.2);demand(c.page==3,"return to street")
	press(KEY_ESCAPE);demand(d.mode=="cast" and save==JSON.stringify(d.save_data) and route==d.route_day and wish==d.wish,"preview preserves progress")
	print("TEST: broadcast only, all six steps contained; timed return and preview exit")
