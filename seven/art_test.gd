extends RefCounted
var store
func frame(id:String) -> void:
	await RenderingServer.frame_post_draw
	var pic=store.get_viewport().get_texture().get_image()
	assert(pic.get_size()==Vector2i(640,360))
	var dest=ProjectSettings.globalize_path("res://../验收").simplify_path()
	assert(pic.save_png(dest.path_join(id+".png"))==OK)
func compare(id:String) -> void:
	store.pixel_b=false;store.apply(store.layout)
	await frame("base_"+id)
	store.pixel_b=true;store.apply(store.layout)
	await frame(id)

func run(scene) -> void:
	store=scene;store.wind=false;store.clock=0.
	var w=store.wall_set;var o=store.options
	assert(store.tall and store.shelf_b and store.stock_b.size()==15)
	for day in [1,0,2,3]:
		o.previous_counter=true;store.apply(day)
		assert(not o.magazines.visible and not o.till.visible)
		await frame("before_"+str(day))
		o.previous_counter=false;store.apply(day)
		assert(o.magazines.is_visible_in_tree() and o.till.is_visible_in_tree())
		assert(store.soda.is_visible_in_tree() and store.layers.fair.visible)
		assert(not store.layers.basket.visible and not store.layers.till.visible)
		assert(not store.new_groups.paper.visible and not store.new_groups.coins.visible)
		assert(store.new_groups.counter1.visible and store.new_groups.counter2.visible)
		assert(o.till.get_child_count()==6 and o.magazines.get_child_count()==2)
		assert(store.station.desk.visible==(day==0 or day==3))
		assert(store.art.grill.visible==(day!=1))
		await compare("after_"+str(day))
		store.old_bulb=true;store.apply(day);await frame("legacy_"+str(day))
		store.old_bulb=false;store.apply(day)
		o.magazines.hide();await frame("no_mag_"+str(day));o.magazines.show()
		store.people=false;store.apply(day);await compare("empty_"+str(day));store.people=true
	store.apply(1)
	o.packed=false;store.apply(1);await frame("loose_1")
	o.packed=true;store.apply(1);await frame("restored")
	for i in 3:
		store.set_hour([.04,.49,.99][i]);await compare("daypart_"+str(i))
		store.old_bulb=true;store.apply(1);await frame("legacy_daypart_"+str(i))
		store.old_bulb=false;store.apply(1)
	for i in 5:
		store.set_hour(.56+.095*i);await frame("filament_"+str(i))
	store.set_hour(.43)
	for i in 8:
		store.sun.set_shader_parameter("clock",float(i)*.32)
		await frame("wind_"+str(i))
	store.set_hour(.43)
	for i in 12:
		w.set_frame((i+.2)/30.);assert(w.fan.frame==i);await frame("fan_"+str(i))
	for i in 24:
		w.set_frame((i+.2)/16.);assert(w.pendulum.frame==i);await frame("swing_"+str(i))
	w.set_frame(0.)
	for i in [480,612,720,941,1080]:
		w.set_time(i);await frame("hands_"+str(i))
	store.apply(1)
	for key in ["rack/2/1","rack/2/2","rack/2/3","rack/2/4","rack/1/5"]:
		var line=store.shelf_items[key]
		for idx in line.size():
			assert(line[idx]==store.stock_b[key][idx] and line[idx].is_visible_in_tree())
			line[idx].hide()
			await frame("pull_"+key.replace("/","_")+"_"+str(idx+1))
		for packet in line:packet.show()
	await frame("restocked")
	print("PASS: 09 vs 10 B style (11 matched pairs), dynamic dapple, 08 vs 09 bulb, 3 times, 5 light samples, 07 vs 08 counter, four layouts and real shop, 12 fan frames, 24 pendulum frames, 5 hand positions, stock removal and restore")
	store.get_tree().quit()
