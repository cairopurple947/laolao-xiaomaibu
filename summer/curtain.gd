extends RefCounted
# The lane and the broadcast are separate plates. Both shots retain the actual TV cabinet.
const STEP_AT=[.40,1.05,1.70,2.35,3.00,3.65]
const TUBE={"wide":Vector2i(49,57),"near":Vector2i(163,45)}
const GOLD=Color("f4d293")
const PAPER=Color("fff3d7")
const JADE=Color("143a40")
var page:=0
var seconds:=0.
var book:Dictionary
var preview:=false

func start(d,receipt,trial:=false):
	book=receipt.duplicate(true);page=0;seconds=0.;preview=trial
	d.mode="cinema";d.hotspots.clear();d.shop.hide();d.arms.hide();d.crowd.hide();d.night.hide()
	d.snd.set_music(false);d.summer_sound(true);d.queue_redraw()

func next(d):
	page+=1;seconds=0.
	if not d.testing and not preview:
		GameLedger.book.page=page
		if page>=4:GameLedger.book.phase="ending"
		GameLedger.checkpoint()
	if page==1:d.snd.play("tv_count")
	if page==6:d.snd.play("bell")
	d.queue_redraw()

func advance(d,dt):
	var old=seconds;seconds+=dt
	if page==1:
		if seconds>=3.:next(d)
		elif int(old)!=int(seconds):d.snd.play("tv_count")
	elif page==2:
		for at in STEP_AT:
			if old<at and seconds>=at:d.snd.play("tv_step")
		if seconds>=5.75:next(d)

func key(d,code):
	if preview and code in [KEY_F9,KEY_ESCAPE]:d.welcome(true);return
	if page==7:
		if not d.testing and code in [KEY_R,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER,KEY_ESCAPE]:GameLedger.travel(GameLedger.ENTRY)
		elif code==KEY_R:d.welcome(true)
		elif code==KEY_ESCAPE:d.get_tree().quit()
		return
	if code not in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] or seconds<.18:return
	if page==2 and seconds<STEP_AT[-1]:
		seconds=STEP_AT[-1]+.01;d.snd.play("tv_step");return
	next(d)

func words():
	var saved=book.cash>=book.goal
	var seat="说了给你留座的，快坐！" if book.last_evening.size()>0 and book.last_evening[0]==0 else "往里挪挪，还能坐一个！"
	return [
		["姥姥","小板凳搬过来。小禾，坐前头，别让他们挡着你。"],
		["小宇°",seat+"快，跟着电视一起数！"],
		["小满","快看电视！一个脚印，又一个……"],
		["干脆面小孩","这么大的脚丫子，咱们这小电视差点装不下！"],
		["妈妈","我在巷口喊了你好几声。看得这么入迷呀？"],
		["我","妈，你看！买"+book.wish+"的钱，我"+("自己攒够啦！" if saved else "还差一点……")],
		["妈妈",("那就存着，明年请大伙儿吃冰棍。这个，妈妈送你。" if saved else "差的那点，妈妈给你添上。喏，打开看看。")],
		["我","姥姥，明年暑假，还给我留这张小板凳啊。"]]

func broadcast_frame() -> int:
	if page==0:return 0
	if page==1:return 1+mini(2,int(seconds))
	if page!=2:return 10
	var frame=4
	for at in STEP_AT:
		if seconds>=at:frame+=1
	return frame

func gift(d):
	# Keep the crowd and their television in view. The ledger is tucked into the empty lane.
	d.rect(14,209,185,81,Color(.03,.02,.05,.38))
	d.box(12,206,185,81,Color("f4deb2"),Color("492a1e"),false)
	d.rect(18,207,2,79,Color("ba7652"));d.rect(25,234,161,1,Color("c89b6d"))
	d.txt(28,227,"暑假的存钱罐",14,Color("8e3925"))
	d.txt(28,251,book.wish,13,d.INK)
	d.txt(28,270,"%s / %s 元"%[d.money(book.cash),d.money(book.goal)],12,d.INK)
	if page==6:d.stamp(d.asset("ui"+str(5+d.ITEMS.find(book.wish))),144,239,44,44)

func draw(d):
	var lens="near" if page in [1,2] else "wide"
	var pos=TUBE[lens]
	d.stamp(d.asset("aug8/wide_f" if lens=="wide" and d.actor23==1 else "aug8/"+lens),0,0)
	# Never show a stadium plate outside the opaque pixels of the tilted picture tube.
	d.stamp(d.asset("aug8/"+lens+"_"+str(broadcast_frame())),pos.x,pos.y)
	if page in [5,6]:
		d.draw_set_transform(Vector2(-3,-12),0.,Vector2(.84,.84));gift(d);d.draw_set_transform(Vector2.ZERO)
	d.rect(0,300,640,60,Color("09242d"));d.rect(0,301,640,2,GOLD)
	d.rect(0,304,640,55,JADE);d.rect(5,306,630,1,Color("386063"))
	for x in [6,629]:
		d.rect(x,304,5,5,GOLD);d.rect(x+1,305,3,3,d.MUTED)
	var line=words()[page]
	d.txt(21,325,line[0],14,GOLD);d.txt(21,348,line[1],15,PAPER)
	if page==0:d.txt(480,324,"2008 年 8 月 8 日　夜",11,Color("bfd0c3"))
	if page==7:
		d.txt(371,326,"暑假 · 完",13,GOLD)
		d.button(448,314,168,33,"回车   主菜单",str(KEY_R))
	else:
		d.hot(0,0,640,360,str(KEY_ENTER))
		if page not in [1,2]:d.txt(511,348,"空格 / 回车  继续",11,Color("c4d5c3"))
