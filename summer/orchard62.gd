extends RefCounted
# A small orchard: trees stop water; the first crate breaks; other bubbles chain.
const DIRS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const KEYS={KEY_LEFT:2,KEY_A:2,KEY_RIGHT:0,KEY_D:0,KEY_UP:3,KEY_W:3,KEY_DOWN:1,KEY_S:1}
const MAP=["...+..+..+.....",".#.#+#.#.#.#.#.","..+...+..+..+..","+#.#.#.#+#.#.#+","....+..+..+....",".#+#.#.#.#+#.#.",".+..+...+....+.",".#.#.#+#.#.#.#.","...+..+....+..."]
const HOME=Vector2i.ZERO
var trees={};var crates={};var drops={};var bombs={};var water={};var bugs=[]
var pos=HOME;var left:=0.;var cooldown:=0.;var hearts:=3;var shield:=0.;var points:=0
var bug_clock:=0.;var running:=false;var paused:=false;var done:=false;var gain:=0
var radius:=2;var capacity:=1;var reason:="";var pulse:=0.;var last_dir=0
func reset():
	trees.clear();crates.clear();drops.clear();bombs.clear();water.clear()
	for y in MAP.size():
		for x in MAP[y].length():
			var cell=Vector2i(x,y)
			if MAP[y][x]=="#":trees[cell]=true
			if MAP[y][x]=="+":crates[cell]=(x+y*2)%3
	bugs=[{"p":Vector2i(14,0),"dir":2},{"p":Vector2i(14,8),"dir":3}]
	pos=HOME;left=75.;cooldown=0.;hearts=3;shield=1.;points=0;bug_clock=.65;pulse=0.;last_dir=0
	running=false;paused=false;done=false;gain=0;radius=2;capacity=1;reason=""
func start(n):
	reset();running=true;n.snd.play("bell")
func valid(p):return p.x>=0 and p.y>=0 and p.x<15 and p.y<9 and not trees.has(p)
func passable(p):return valid(p) and not crates.has(p) and not bombs.has(p)
func key(n,code):
	if not running:
		if done and code in [KEY_ENTER,KEY_KP_ENTER]:n.tap("shop")
		elif code in [KEY_ENTER,KEY_KP_ENTER] or (done and code==KEY_R):start(n)
		return
	if code in [KEY_P,KEY_ENTER]:paused=not paused;return
	if paused:return
	if code==KEY_SPACE and not bombs.has(pos) and bombs.size()<capacity:
		bombs[pos]=1.85;n.snd.play("toss")
	elif KEYS.has(code):move(n,KEYS[code])
func move(n,i):
	if cooldown>.015:return
	var step=pos+DIRS[i]
	if not passable(step):return
	pos=step;last_dir=i;cooldown=.136;contact(n)
func contact(n):
	if not running:return
	if water.has(pos) or bugs.any(func(b):return b.p==pos):
		if shield<=0.:
			hearts-=1;shield=2.2;pos=HOME;n.snd.play("miss")
			if hearts==0:finish(n,"被困住了")
		return
	if drops.has(pos):
		drops.erase(pos);points+=1;n.snd.play("coin")
		if points==2:capacity=2
		if points==4:radius=3
		if points>=10:finish(n,"果篮装满啦！")
func burst(n,root):
	var todo=[root]
	while not todo.is_empty():
		var center=todo.pop_front()
		if not bombs.has(center):continue
		bombs.erase(center);water[center]=.38
		for dir in DIRS:
			for dist in range(1,radius+1):
				var p=center+dir*dist
				if not valid(p):break
				water[p]=.38
				if crates.has(p):
					drops[p]=crates[p];crates.erase(p);break
				if bombs.has(p):todo.append(p);break
	n.snd.play("clink")
func finish(n,why):
	if not running:return
	running=false;done=true;reason=why;n.data.games+=1
	var stars=int(points>=2)+int(points>=5)+int(points>=10)
	gain=maxi(0,stars-int(n.data.fruit_stars));n.data.fruit_stars+=gain;n.data.fruit_best=maxi(points,int(n.data.fruit_best));n.saved=false;n.snd.result(stars)
	if not n.day.testing:n.data.played[1]=true;GameLedger.checkpoint()
func tick(n,dt):
	if not running or paused:return
	left=maxf(0,left-dt);cooldown-=dt;shield-=dt;bug_clock-=dt;pulse+=dt
	if left<=0.:finish(n,"收园啦");return
	for cell in water.keys():
		water[cell]-=dt
		if water[cell]<=0:water.erase(cell)
	for cell in bombs.keys():
		if not bombs.has(cell):continue
		bombs[cell]-=dt
		if bombs[cell]<=0 or water.has(cell):burst(n,cell)
	for b in bugs.duplicate():
		if water.has(b.p):bugs.erase(b);n.snd.play("pop");continue
		if bug_clock<=0:
			for turn in [0,1,3,2]:
				var dir=(b.dir+turn)%4;var step=b.p+DIRS[dir]
				if passable(step):b.p=step;b.dir=dir;break
			if water.has(b.p):bugs.erase(b)
	if bug_clock<=0:bug_clock=.47
	contact(n)
	if not running or n.day.testing:return
	for k in KEYS:
		if Input.is_key_pressed(k) and KEYS[k]==last_dir:move(n,last_dir);return
	for k in KEYS:
		if Input.is_key_pressed(k):move(n,KEYS[k]);return
func spot(p):return Vector2(110+22*p.x,68+22*p.y)
func draw(n):
	n.win(101,30,438,249,"泡泡果园    ·    方向键移动    空格放水泡    P 暂停")
	n.rect(103,53,434,224,Color("254e44"));n.rect(108,66,334,202,Color("162e2e"))
	for y in 9:
		for x in 15:
			var p=Vector2i(x,y);var v=spot(p)
			n.stamp(n.asset("lawn62_%d"%((x+y)%2)),v.x,v.y)
			var sprite=""
			if trees.has(p):sprite="tree62"
			elif crates.has(p):sprite="crate62"
			elif drops.has(p):sprite="pear62_%d"%drops[p]
			if sprite!="":n.stamp(n.asset(sprite),v.x,v.y)
			if bombs.has(p):
				var zoom=2 if sin(pulse*(24 if bombs[p]<.6 else 12))>0 else 0
				n.stamp(n.asset("orb62"),v.x+zoom,v.y+zoom,22-2*zoom,22-2*zoom)
	for p in water:
		var v=spot(p)+Vector2(11,11);n.draw_circle(v,10,Color("30addd"))
		for dir in DIRS:
			if water.has(p+dir):n.draw_line(v,v+Vector2(dir)*12,Color("36bded"),16)
		for dir in DIRS:
			if water.has(p+dir):n.draw_line(v,v+Vector2(dir)*11,Color("c9ffff"),4)
		n.draw_circle(v+Vector2(-3,-3),2,Color.WHITE)
	for b in bugs:
		var v=spot(b.p);n.stamp(n.asset("bug62"),v.x,v.y+roundi(sin(pulse*9)))
	var hero=spot(pos)
	if shield>0.:n.draw_arc(hero+Vector2(11,10),11,0,TAU,16,Color("ffffcc"),1.)
	n.stamp(n.asset("sprout62"),hero.x,hero.y-2)
	var cream=Color("fff0c3");n.center(489,83,"剩 %d 秒"%ceili(left),13,cream)
	n.center(489,107,"水果 %d/10"%points,12,n.WHITE);n.center(489,131,"体力 %d/3"%hearts,12,cream)
	for i in 3:
		var x=454+i*24;n.draw_texture_rect(n.asset("star55"),Rect2(x,141,20,20),false,Color.WHITE if points>=[2,5,10][i] else Color(.35,.46,.45))
	n.center(489,184,"水泡 ×%d"%capacity,12,n.WHITE);n.center(489,203,"射程 %d 格"%radius,12,n.WHITE)
	if running:n.xp(449,230,80,26,"继续" if paused else "暂停 P","pause",true)
	if paused or not running:
		n.rect(110,68,330,198,Color(.05,.11,.11,.45));n.box(123,91,304,151,n.PAPER,n.INK)
		n.center(275,120,"暂停中" if paused else (reason if done else "泡 泡 果 园"),19,n.INK)
		n.center(275,148,"方向键走，空格放水泡，拐弯躲水浪。" if not done else "摘了 %d 颗　·　新增 %d 星"%[points,gain],13,n.INK)
		n.center(275,170,"冲开木箱摘水果，小心巡逻的果虫。",12,n.INK);n.center(275,191,"2 / 5 / 10 颗得星，重玩只补差。",12,n.RED)
		if done:
			n.xp(139,203,138,27,"回车　星星兑换屋","shop",true);n.xp(283,203,125,27,"R　再玩一局","fruit")
		else:n.xp(191,203,168,27,"回车　继续" if paused else "回车　进果园","pause" if paused else "fruit",true)

