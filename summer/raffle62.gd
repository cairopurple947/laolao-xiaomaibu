extends RefCounted
# Shuffled once on opening the store, not when a ticket is turned.
var open:=false
var chosen:=0
var opened:Dictionary={}
var reveal:=-1
var age:=0.
const NAMES=["亮片贴纸","玻璃弹珠","小风车"]
func begin(s):
	if s.wins>=3 or s.tickets>=12 or not s.yesterday.board or open:return
	s.window=0.;open=true;reveal=-1;age=0.;chosen=0
	while opened.has(chosen):chosen+=1
	s.host.prompt_time=0.;s.host.snd.play("toss")
func key(s,code):
	if reveal>=0:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_ESCAPE] and age>.17:open=false
		return
	if code==KEY_ESCAPE:open=false;s.draw_guest.sulk=1.4;s.release_guest();return
	if code>=620 and code<632:
		if opened.has(code-620):return
		chosen=code-620
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB]:
		var step={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-4,KEY_DOWN:4,KEY_TAB:1}[code]
		var pos=chosen
		for i in 12:
			pos=posmod(pos+step,12)
			if not opened.has(pos):chosen=pos;break
		s.host.snd.key();return
	elif code not in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:return
	if opened.has(chosen):return
	var win:bool=s.prizes[chosen];reveal=chosen;age=0.
	opened[chosen]=s.wins if win else -1;s.tickets+=1;s.bonus+=5;s.wins+=int(win)
	s.host.snd.play("coin")
	if win:s.host.snd.play("bell")
	if s.wins==3:s.host.shop.dates.all_stock.hide()
func draw(d,s):
	d.hotspots.clear();d.rect(0,0,640,360,Color(.09,.045,.02,.62))
	d.stamp(d.asset("board62"),145,34)
	d.center(320,71,"五 角 摸 彩",22,Color("ffedbc"));d.center(320,94,"剩 %d 格　·　大奖 %d / 3　·　抽完大奖收板"%[12-s.tickets,s.wins],12,d.INK)
	for i in 12:
		var x=179+72*(i%4);var y=104+49*floori(i/4.);var item=opened.get(i,-2)
		var over=d.hot(x,y,65,43,str(620+i)) if item==-2 and reveal<0 else false
		if i==chosen or over:d.box(x-3,y-3,71,49,Color("fff3bf"),Color("7e291f"),false)
		d.box(x,y,65,43,Color("c59b67"),Color("855533"),false)
		if item>=0:d.stamp(d.asset("gift62_"+str(item)),x+16,y+5,32,32)
		elif item==-1:d.center(x+32,y+26,"谢谢",13,Color("795634"))
		var h=43 if item==-2 else (roundi(43.*(1.-smoothstep(.0,.23,age))) if i==reveal else 0)
		if h>0:
			var color=Color("ad4930") if i==chosen or over else Color("286456")
			d.rect(x,y,65,h,color);d.rect(x+2,y+h-2,61,1,Color("efc881"))
			if h>32:
				for j in 10:d.rect(x+4+j*6,y+4,3,1,d.PAPER)
				d.center(x+32,y+29,"%02d"%(i+1),18,d.PAPER);d.rect(x+28,y+37,9,2,Color("fdcd88"))
	if reveal<0:d.center(320,274,"方向键挑一格，回车揭开　·　也可以直接点",12,d.INK)
	elif age>.18:
		var prize=opened[reveal];var text="谢谢惠顾" if prize==-1 else "抽中了"+NAMES[prize]+"！"
		d.center(320,274,text+"　收 5 角",14,d.RED)
	var net=s.tickets*5-40
	var balance="回本" if net==0 else ("赚" if net>0 else "还差")+d.money(abs(net))+"元"+("回本" if net<0 else "")
	if s.wins==3 and net<0:balance="亏"+d.money(-net)+"元"
	d.center(320,307,("大奖抽完，收板！" if s.wins==3 else "")+"进价4元　已收%s元　"%d.money(s.tickets*5)+balance,13,d.AMBER)
	d.center(320,330,"Esc  这次不抽" if reveal<0 else "回车  继续看店",12,d.MILK)
	if reveal>=0:d.hot(145,34,350,284,str(KEY_ENTER))
