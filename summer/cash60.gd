extends RefCounted
# Visual receipts only. The shift posts each sale immediately and remains the only ledger.
const COINS=preload("res://summer/till60/coins.png")
const TARGET=Vector2(516,19)
const LAND=.72
const END=1.04
var receipts:Array=[]
var pulse:=0.

func clear() -> void:
	receipts.clear();pulse=0.

func accept(d,at:Vector2,price:int) -> void:
	receipts.append({"origin":at.round(),"price":price,"age":0.})
	if d.audio20.modern:d.audio20.sale(price)
	else:d.snd.play("coin")

func tick(d,dt:float) -> void:
	pulse=maxf(0.,pulse-dt)
	for i in range(receipts.size()-1,-1,-1):
		var e=receipts[i]
		var before:float=e.age
		e.age+=dt
		if before<LAND and e.age>=LAND:
			pulse=.28
			if d.audio20.modern:d.audio20.deposit(e.price)
		if e.age>=END:receipts.remove_at(i)

func shown_sales(total:int) -> int:
	for e in receipts:
		if e.age<LAND:total-=e.price
	return total

func ledger(d) -> void:
	var shown=shown_sales(d.sim.sales)
	var u=1.-pulse/.28
	var lift=roundi(sin(PI*u)*3.)
	if pulse>0.:
		d.rect(500,11,30,16,Color(1.,.73,.28,.28*(1.-u)))
		d.rect(501+roundi(13*u),27,28-roundi(26*u),1,Color("ffe695"))
	d.txt(502,24-lift,d.money(shown),14,Color("fff9c1") if pulse>0.09 else d.AMBER)

# The money travels under labels and customer requests, not over them.
func draw(d) -> void:
	for e in receipts:
		var t:float=e.age
		var base:Vector2=e.origin-Vector2(0,71)
		var lift=19.*(1.-pow(1.-minf(1.,t/.19),3.))-3.*smoothstep(.19,.30,t)
		var pair:bool=e.price>10
		var alpha=1.-smoothstep(.64,.98,t)
		if alpha>0.:
			var label="+"+d.money(e.price)+"元"
			var size=20 if t<.16 else 18
			var x=roundf(base.x-d.wide(label,size)*.5)
			var y=roundf(base.y+8-lift-12.*smoothstep(.38,.98,t))
			var at=Vector2(x,y)
			d.draw_string_outline(d.FONT,at+Vector2(0,1),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(.22,.10,.05,alpha))
			d.txt(x,y+1,label,size,Color(.87,.42,.12,alpha))
			d.txt(x,y,label,size,Color(1.,.96 if t<.16 else .85,.48,alpha))
		for i in (2 if pair else 1):
			var age60=t-i*.075
			var duration=LAND-(.055 if pair and i==0 else i*.075)
			if age60<0. or age60>=duration:continue
			var side=0 if not pair else (-1 if i==0 else 1)
			var a=base+Vector2(side*10,-37+2*i)
			var u=clampf((age60-.32)/(duration-.32),0.,1.)
			var v=u*u*(1.65-.65*u)
			var arc=Vector2(-13.,-minf(34.,(a.y-TARGET.y)*.29))*sin(PI*u)
			var p=a.lerp(TARGET,v)+arc
			p.y+=32.*pow(1.-minf(1.,age60/.18),3.)-4.*sin(PI*minf(1.,age60/.24))
			var frame=roundi(12*u)%12
			var row=1 if i==1 and e.price==15 else 0
			var size=roundi(24.-10.*v)
			if age60<.08:size=roundi(14.+age60*125.)
			d.draw_texture_rect_region(COINS,Rect2((p-Vector2.ONE*(size*.5)).round(),Vector2.ONE*size),Rect2(frame*24,row*24,24,24))
			if i==0 and age60>.12 and age60<.30:
				var h=roundi(3*sin(PI*(age60-.12)/.18))
				d.rect(p.x-7-h,p.y-7,h*2+1,1,Color("fffbdc"));d.rect(p.x-7,p.y-7-h,1,h*2+1,Color("fffbdc"))
