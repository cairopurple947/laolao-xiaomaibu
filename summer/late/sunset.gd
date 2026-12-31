extends RefCounted
# Six and seven share the same light clock. Preview samples the same path without running a shift.
const STAGES=[90.,115.,127.5,137.5,145.,150.]
const NOTES=["午后","斜阳入店","夕照","斜阳渐暗","灯亮了","暮色"]
var shade:Sprite2D
var pool:Sprite2D
var glow:Sprite2D
var rim:Sprite2D
var bulb:Sprite2D
var street:Node2D
var street_light:=ShaderMaterial.new()
var lamp:=0.
var warmth:=0.
var twilight:=0.
var sample:=0.
var running:=false
var chosen:=0

func plate(d,parent,id,additive=false):
	var node=Sprite2D.new();node.texture=d.asset(id);node.centered=false;node.hide();parent.add_child(node)
	if additive:
		var mat=CanvasItemMaterial.new();mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;node.material=mat
	return node
func bind(d):
	var store=d.shop
	street=store.room.get_node("Street")
	street_light.shader=preload("res://summer/street_light.gdshader")
	street.get_node("门外街道").material=street_light
	shade=plate(d,store,"dusk_shade");pool=plate(d,store,"dusk_lamppool",true)
	bulb=store.layers.ceiling.get_node("Bulb")
	glow=plate(d,store,"halo",true);rim=plate(d,store,"halo",true)
	for node in [glow,rim]:
		node.centered=true;node.global_position=bulb.to_global(Vector2(11,41))
	glow.scale=Vector2(.94,.92);rim.scale=Vector2(.24,.26)

func layer(node:Sprite2D,power:float):
	node.visible=power>.0001;node.self_modulate.a=clampf(power,0.,1.)
func apply(store,t:float,blackout:bool):
	var time=0. if blackout else minf(t,150.)
	warmth=smoothstep(105.,126.,time)
	twilight=smoothstep(129.,150.,time)
	lamp=smoothstep(134.,140.,time)
	var low=smoothstep(119.,148.,time)
	var dim=smoothstep(113.,147.,time)
	# Remove the noon dapple on the original road; tint the existing treetop separately.
	street_light.set_shader_parameter("evening",warmth)
	street_light.set_shader_parameter("dusk",smoothstep(124.,149.,time))
	street.get_node("门外树冠").self_modulate=Color.WHITE.lerp(Color(.62,.44,.58),warmth).lerp(Color(.32,.21,.41),twilight)
	layer(shade,dim);layer(pool,lamp);layer(glow,.45*lamp);layer(rim,.88*lamp)
	store.wind05.set_shader_parameter("golden",warmth)
	store.wind05.set_shader_parameter("horizon",low)
	store.wind05.set_shader_parameter("nightfall",twilight)
	store.room.get_node("Lighting/室内反光").self_modulate.a=1.-.87*dim
	store.room.get_node("Joinery/门框受光").self_modulate.a=1.-.88*twilight
	store.room.get_node("Door/木门受光").self_modulate.a=1.-.88*twilight
	if blackout or warmth<=0.:return
	# Pull cool colours into the shade. The filament stays warm as the street cools.
	store.modulate=store.modulate.lerp(Color(.97,.84,.89),warmth).lerp(Color(.77,.75,.99),twilight)
	store.warm_gradient.modulate.a*=1.-.8*warmth
	store.filament.self_modulate.a=lerpf(store.filament.self_modulate.a,1.,lamp)

func reset(store):
	apply(store,0.,false)
func preview(d):
	d.mode="twilight";d.hotspots.clear();running=true;chosen=0;sample=STAGES[0]
	d.shop.apply(3);d.shop.dates.day3.hide();d.shop.dates.all_stock.show()
	d.shop.art.grill.preset(false);d.shop.art.box.reset(0);d.shop.station.desk.reset()
	d.shop.shop.get_node("Customers").hide();d.stand23(Vector2(308,190),false)
	d.crowd.show();d.arms.hide();update_preview(d)
func update_preview(d):
	d.shop.set_hour(sample/150.);d.shop.wall_set.set_time(480+roundi(sample*4.))
	apply(d.shop,sample,false);d.queue_redraw()
func tick(d,dt):
	if not running:return
	sample=minf(150.,sample+dt*3.);d.shop.wall_set.advance(dt)
	while chosen<STAGES.size()-1 and sample>=STAGES[chosen+1]:chosen+=1
	if sample>=150.:running=false
	update_preview(d)
func key(d,code):
	if code in [KEY_ESCAPE,KEY_F8]:running=false;d.welcome(true);return
	if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		if sample>=150.:chosen=0;sample=STAGES[0];running=true
		else:running=not running
	elif code in [KEY_LEFT,KEY_RIGHT] or code in range(KEY_1,KEY_6+1):
		running=false
		if code==KEY_RIGHT:chosen=posmod(chosen+1,STAGES.size())
		elif code==KEY_LEFT:chosen=posmod(chosen-1,STAGES.size())
		else:chosen=code-KEY_1
		sample=STAGES[chosen]
	update_preview(d)
func draw(d):
	d.rect(0,328,640,32,Color("182039"));d.rect(0,328,640,1,Color("876454"));d.rect(0,328,640*(sample-90.)/60.,2,d.AMBER)
	var minutes=480+roundi(sample*4.)
	d.txt(12,350,"%02d:%02d"%[floori(minutes/60.),minutes%60],15,d.AMBER);d.txt(65,350,NOTES[chosen],13,d.PAPER)
	d.txt(169,350,"1 – 6  选时刻     ← →  切换",12,d.MILK)
	d.txt(382,350,"空格  "+("暂停" if running else ("重播" if sample>=150. else "播放")),12,d.MILK)
	d.txt(540,350,"Esc  返回",12,d.AMBER)
	d.hot(365,330,148,30,str(KEY_SPACE));d.hot(518,330,120,30,str(KEY_ESCAPE))
