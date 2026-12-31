extends RefCounted
const DIR={KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN,KEY_A:Vector2i.LEFT,KEY_D:Vector2i.RIGHT,KEY_W:Vector2i.UP,KEY_S:Vector2i.DOWN}
const SIZE=Vector2i(18,11)
var body:Array=[]
var food:=Vector2i(10,5)
var direction:=Vector2i.RIGHT
var turn:=Vector2i.RIGHT
var clock:=0.
var points:=0
var paused:=false
var state:="intro"
var gain:=0
var reason:=""
func reset():
	body=[Vector2i(6,5),Vector2i(5,5),Vector2i(4,5)];food=Vector2i(10,5);direction=Vector2i.RIGHT;turn=direction
	clock=0.;paused=false;points=0;gain=0;state="intro";reason=""
func start(n):
	reset();state="play";n.snd.play("bell")
func finish(n,why):
	if state!="play":return
	state="done";reason=why
	var stars=int(points>=2)+int(points>=5)+int(points>=9)
	gain=maxi(0,stars-int(n.data.snake_stars));n.data.snake_stars+=gain;n.data.snake_best=maxi(points,int(n.data.snake_best));n.data.games+=1;n.saved=false;n.snd.result(stars)
	if not n.day.testing:n.data.played[3]=true;GameLedger.checkpoint()
func key(n,code):
	if state=="intro":
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:start(n)
	elif state=="done":
		if code in [KEY_ENTER,KEY_KP_ENTER]:n.tap("shop")
		elif code==KEY_R:start(n)
	elif code in [KEY_P,KEY_SPACE,KEY_ENTER]:paused=not paused
	elif not paused and DIR.has(code) and DIR[code]!=-direction:turn=DIR[code]
func tick(n,dt):
	if state!="play" or paused:return
	clock+=dt
	var delay=maxf(.115,.235-points*.012)
	while clock>=delay:
		clock-=delay;direction=turn
		var head=body[0]+direction
		if not Rect2i(Vector2i.ZERO,SIZE).has_point(head):finish(n,"撞到围栏啦");return
		if head!=food:body.pop_back()
		if body.has(head):finish(n,"咬到尾巴啦");return
		body.push_front(head)
		if head==food:
			points+=1;n.snd.play("coin")
			if points==12:finish(n,"一篮果子装满了！");return
			var empty=[]
			for y in SIZE.y:
				for x in SIZE.x:
					var cell=Vector2i(x,y)
					if not body.has(cell) and cell.distance_to(head)>3:empty.append(cell)
			food=empty.pick_random()
func draw(n):
	n.win(99,25,442,258,"果园小蛇    ·    方向键移动   空格暂停   Esc 返回")
	n.box(108,58,334,206,Color("245744"),n.DARK,false)
	for y in SIZE.y:
		for x in SIZE.x:n.rect(113+x*18,62+y*18,18,18,Color("5c9349") if (x+y)%2 else Color("669e50"))
	n.stamp(n.asset("pear62_"+str(points%3)),112+food.x*18,60+food.y*18,20,20)
	for i in body.size():
		var x=113+body[i].x*18;var y=62+body[i].y*18
		n.box(x,y,18,18,Color("feda63") if i==0 else Color("9bdd60"),Color("28583c"),false);n.rect(x+3,y+2,10,3,Color("e2fc91"))
		if i==0:
			for sign in [-1,1]:n.rect(x+7+direction.x*4+sign*direction.y*4,y+7+direction.y*4+sign*direction.x*4,3,3,n.INK)
	n.center(490,84,"果篮",14,n.DARK);n.center(490,109,"%d / 12"%points,17,n.RED)
	for i in 3:n.draw_texture_rect(n.asset("star55"),Rect2(454+i*24,125,22,22),false,Color.WHITE if points>=[2,5,9][i] else Color(.5,.55,.6))
	n.center(490,175,"最好 %d"%n.data.snake_best,12,n.BLUE)
	if state=="play":n.xp(450,221,79,25,"继续" if paused else "暂停","snake_pause",true)
	if state=="play" and not paused:return
	n.rect(111,61,326,200,Color(.05,.09,.08,.4));n.box(131,86,285,146,n.PAPER,n.INK)
	n.center(274,115,"暂停中" if paused else (reason if state=="done" else "果 园 小 蛇"),19,n.INK)
	n.center(274,142,"吃到 %d 个果子，新增 %d 星"%[points,gain] if state=="done" else "用方向键转弯吃果子，别碰围栏和自己。",12,n.INK)
	n.center(274,165,"2 / 5 / 9 个得星，重玩只补差额。",12,n.RED)
	if state=="done":
		n.xp(150,188,126,27,"回车  去兑换","shop",true);n.xp(285,188,110,27,"R  再来一局","snake_start")
	else:n.xp(192,188,160,27,"回车  继续" if paused else "回车  进果园","snake_pause" if paused else "snake_start",true)
