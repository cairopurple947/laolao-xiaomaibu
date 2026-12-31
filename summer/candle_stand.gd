extends Node2D
## Glass-local, below foreground visitors. One wax body per plate; only the wick animates.
const PLACES=preload("res://summer/assets/candles.json")
const FRAME_SIZE=Vector2(24,32)
const SEAT=Vector2(12,26)
var glass:Sprite2D
var bases:Array[Vector2]=[]
var holders:Array[Sprite2D]=[]
var reflections:Array[Sprite2D]=[]
var halos:Array[Sprite2D]=[]
var lit:=0

func attach(d):
	var counter=d.shop.shop.get_node("Case")
	glass=counter.get_node("Glass/glass_top")
	name="CounterCandles"
	counter.add_child(self)
	position=counter.to_local(glass.global_position)
	for i in PLACES.data.size():
		var ref=PLACES.data[i].anchor
		var at=Vector2(ref[0],ref[1]);bases.append(at)
		var patch=Sprite2D.new();patch.texture=d.asset("waxlight%d"%i)
		patch.centered=false;patch.position=at-Vector2(48,40);add_child(patch);reflections.append(patch)
		var light=Sprite2D.new();light.texture=d.asset("halo")
		light.position=at-Vector2(0,PLACES.data[i].wick+2);add_child(light);halos.append(light)
		var holder=Sprite2D.new();holder.texture=d.asset("wax%d"%i)
		holder.centered=false;holder.position=at-SEAT;holder.hframes=9
		add_child(holder);holders.append(holder)
	clear()

func clear():
	lit=0;hide()
	for i in holders.size():
		holders[i].frame=8;reflections[i].hide();halos[i].hide()

func sync(s):
	visible=s.third and s.date==6
	if not visible:return
	lit=s.candles if s.outage else 0
	for i in holders.size():
		var burning=i<lit
		reflections[i].visible=burning;halos[i].visible=burning
		if not burning:
			holders[i].frame=8;continue
		var frame=int(s.t*9.0+i*2.6)%8
		holders[i].frame=frame
		# Vary the light intensity, never the size or position of the saucer.
		var flicker=sin(s.t*8.3+i*2.1)*.055+sin(s.t*13.1+i)*.035
		reflections[i].modulate.a=.90+flicker
		halos[i].scale=Vector2(.37,.44)
		halos[i].modulate=Color(1.,.88,.66,.54+flicker)

func reserve(used):
	if not visible:return
	for i in lit:
		var h=PLACES.data[i].wick+8
		used.append(Rect2(to_global(bases[i])-Vector2(7,h),Vector2(15,h+4)))
