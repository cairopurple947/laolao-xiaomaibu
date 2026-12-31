extends RefCounted
var scene
func frame(id:String) -> void:
	await RenderingServer.frame_post_draw
	var pic=scene.get_viewport().get_texture().get_image()
	assert(pic.get_size()==Vector2i(640,360))
	var dest=ProjectSettings.globalize_path("res://../验收").simplify_path()
	assert(pic.save_png(dest.path_join(id+".png"))==OK)
func run(store) -> void:
	scene=store;scene.wind=false;scene.clock=0.
	var w=scene.wall_set
	assert(scene.tall and scene.shelf_b and scene.stock_b.size()==15)
	for day in [1,0,2,3]:
		for mode in range(3):
			w.enabled=mode!=0;w.posters=mode==2
			scene.apply(day)
			assert(w.visible==w.enabled)
			for p in w.previous:assert(p.visible!=w.enabled)
			await frame(["before_","plain_","after_"][mode]+str(day))
	scene.apply(1)
	for i in 3:
		scene.set_hour([.04,.49,.99][i])
		await frame("daypart_"+str(i))
	scene.set_hour(.43)
	for i in 12:
		w.set_frame((i+.2)/30.);assert(w.rotor.frame==i)
		await frame("fan_"+str(i))
	w.set_frame(0.)
	for i in [480,612,720,941,1080]:
		w.set_time(i);await frame("hands_"+str(i))
	scene.apply(1)
	await frame("restored")
	print("PASS: four layouts, wall and posters separately, 12 fan positions and 5 hand tests")
	scene.get_tree().quit()
