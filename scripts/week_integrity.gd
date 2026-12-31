extends SceneTree
# --headless --script res://scripts/week_integrity.gd
var checks=0
var failures=0
var ledger
func _initialize():run.call_deferred()
func check(ok,msg):
	checks+=1
	if not ok:failures+=1;push_error("FAIL: "+msg)
func slot(i):return ledger.folder+str(i)+".sav"
func spoil(i):
	var f=FileAccess.open(slot(i),FileAccess.WRITE);f.store_buffer(PackedByteArray([7,0,2]));f.close()
func run():
	ledger=root.get_node("GameLedger")
	ledger.folder="user://integrity_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	ledger.formal=true
	ledger.make_book(1,"day",1)
	check(ledger.checkpoint(),"slot 1")
	ledger.settle({"day":1,"served":4,"missed":0,"pay":60})
	check(ledger.latest().cash==80,"receipt cash")
	ledger.settle({"day":1,"served":4,"missed":0,"pay":60})
	check(ledger.latest().cash==80,"receipt idempotency")
	ledger.book.phase="night";ledger.book.talk=[1];ledger.checkpoint()
	spoil(ledger.revision%2)
	var recovered=ledger.latest()
	check(recovered.phase=="result" and recovered.cash==80,"corrupt newest fallback")
	spoil(ledger.revision%2)
	check(ledger.latest().is_empty(),"both corrupted")
	ledger.formal=false;ledger.book={}
	var paths=[ledger.INTRO,ledger.CAST,ledger.TV,ledger.FINALE]
	for i in 4:paths.append(ledger.MINIGAME_META[i].scene)
	for n in range(1,8):
		paths.append("res://游戏流程/第%d天/第%d天_白天.tscn"%[n,n])
		if n<7:paths.append("res://游戏流程/第%d天/第%d天_晚上电脑.tscn"%[n,n])
	for path in paths:
		ledger.book={};ledger.started_from_flow=false
		check(change_scene_to_file(path)==OK,path)
		await scene_changed
		await process_frame
		check(not ledger.formal and ledger.checkpoint() and ledger.latest().is_empty(),"no write: "+path)
		if path==ledger.MINIGAME_META[0].scene:check(current_scene.get_node("Night").phase=="intro","mine")
		if path==ledger.MINIGAME_META[1].scene:check(current_scene.get_node("Night").app=="mine" and current_scene.get_node("Night").second,"orchard")
		if path==ledger.MINIGAME_META[2].scene:check(current_scene.app=="ridge","ridge")
		if path==ledger.MINIGAME_META[3].scene:check(current_scene.get_node("Night").app=="mine" and current_scene.date==6,"snake")
		print("STANDALONE ",path)
	print("INTEGRITY checks=",checks," failures=",failures)
	quit(failures)
