extends RefCounted
var scene
func frame(id:String) -> void:
	await RenderingServer.frame_post_draw
	var pic=scene.get_viewport().get_texture().get_image()
	assert(pic.get_size()==Vector2i(640,360))
	var dest=ProjectSettings.globalize_path("res://../验收").simplify_path()
	assert(pic.save_png(dest.path_join(id+".png"))==OK)
func run(store) -> void:
	scene=store
	scene.wind=false
	scene.clock=0.
	assert(scene.shelf_items.size()==23 and scene.display_stock.size()==23)
	assert(scene.display_stock["rack/2/4"].size()==8)
	assert(scene.stock_b.size()==15 and scene.stock_b["rack/2/4"].size()==8)
	for i in [1,2,3,0]:
		scene.shelf_b=false
		scene.refined=true
		scene.apply(i)
		assert(scene.shelf_items["rack/2/4"][0]==scene.display_stock["rack/2/4"][0])
		await frame("v5_"+str(i))
		scene.shelf_b=true
		scene.tall=false
		scene.apply(i)
		await frame("low_"+str(i))
		scene.tall=true
		scene.refined=false
		scene.apply(i)
		await frame("old_"+str(i))
		scene.refined=true
		scene.enabled_through=6
		scene.apply(i)
		await frame("new_"+str(i))
		assert(scene.dates["day"+str(maxi(1,i))].visible)
		assert(scene.dates.all_stock.visible==(i==0))
	scene.people=false
	scene.tall=false
	scene.apply(1)
	await frame("quiet_low")
	scene.filled=false
	scene.apply(1)
	await frame("empty_low")
	scene.filled=true
	scene.tall=true
	for b in [false,true]:
		scene.shelf_b=b
		scene.apply(1)
		await frame("quiet_b" if b else "quiet_a")
		scene.filled=false
		scene.apply(1)
		await frame("empty_b" if b else "empty_a")
		scene.filled=true
	for i in range(1,7):
		scene.enabled_through=i
		scene.apply(1)
		await frame("step_"+str(i))
	scene.people=true
	scene.apply(1)
	for index in range(3):
		scene.set_hour([.03,.49,.99][index])
		await frame("time_"+str(index))
	scene.set_hour(.43)
	for key in ["rack/2/1","rack/2/2","rack/2/3","rack/2/4","rack/1/5"]:
		var packet=scene.shelf_items[key][0]
		assert(packet.has_node("Contact"))
		packet.hide()
		await frame("take_"+key.replace("/","_"))
		packet.show()
	await frame("filled")
	scene.people=false
	scene.apply(1)
	for key in ["rack/2/1","rack/2/2","rack/2/3","rack/2/4","rack/1/5"]:
		var line=scene.shelf_items[key]
		for idx in line.size():
			assert(line[idx]==scene.stock_b[key][idx] and line[idx].is_visible_in_tree())
			line[idx].hide()
			await frame("pull_"+key.replace("/","_")+"_"+str(idx+1))
		for packet in line:packet.show()
	await frame("restocked")
	scene.people=true
	scene.refined=false
	scene.apply(1)
	await frame("restored")
	print("PASS: 23 bays, 4 display layouts, 3 day parts, 5 layer checks, V5 A/B, 5 picks, all stock orders, original restored")
	scene.get_tree().quit()
