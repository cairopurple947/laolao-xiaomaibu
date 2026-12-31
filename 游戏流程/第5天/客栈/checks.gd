extends RefCounted
var app
var shots=false
var seen={}
var tests=0
var failures=0
func check(ok,txt):
 tests+=1
 if not ok:
  failures+=1
  if failures<10:print('FAIL ',txt)
func key(k,echo=false):
 var e=InputEventKey.new();e.pressed=true;e.keycode=k;e.echo=echo;app._unhandled_input(e)
func send(txt):
 # Archived scenario strings encode dish IDs, never the accepted keys.
 while not txt.is_empty():
  var old=app.s.cfg.code
  var found=false
  for id in old.size():
   if txt.begins_with(old[id]):
    raw(app.s.words.code[app.s.BASE if id<4 else id]);txt=txt.substr(old[id].length());found=true;break
  if not found:raw(txt);return
func raw(txt):
 for ch in txt.to_upper():key(ch.unicode_at(0))
func press(k):
 for down in [true,false]:
  var ev=InputEventKey.new();ev.keycode=k;ev.pressed=down;Input.parse_input_event(ev)
 Input.flush_buffered_events();await app.get_tree().process_frame
func shot(name):
 if not shots or seen.has(name):return
 seen[name]=true;app.sync_detail();app.room.queue_redraw();app.hud.queue_redraw()
 await RenderingServer.frame_post_draw
 var img=app.get_viewport().get_texture().get_image()
 check(img.save_png(OS.get_environment('INN_SHOTS').path_join(name+'.png'))==OK,name);print('frame ',name)
func wait_sim(seconds):
 for n in ceili(seconds*25):app.s.tick(.04)
func enter_shift():
 key(KEY_SPACE)
 for scene in 3:
  wait_sim(3.7)
  check(app.s.mode=='story' and app.s.intro_stage==scene,'story step '+str(scene))
  key(KEY_SPACE)
 check(app.s.mode=='play','all three story pages completed')
func open_first():
 app.reset();enter_shift();var s=app.s
 s.cfg.orders[1][0]=90;wait_sim(6);send('yangchunmian');return s
func until_phase(t,p):
 for i in 900:
  if t.phase==p:return true
  app.s.tick(.03)
 return false
func type_id(id):raw(app.s.words.code[id])
func wait_pass(seconds=18):
 for n in ceili(seconds*25):
  if app.s.dispatch_target()!=null:return true
  app.s.tick(.04)
 return false
func kitchen_test():
 # First guest ordered plain; choose mushroom instead, reversed ingredient order.
 var s=open_first();s.cfg.orders[1][0]=36;s.cfg.orders[1][2]=[1];s.cfg.orders[2][0]=105
 var t=s.seats[2];wait_sim(9);type_id(s.SCOOP);wait_sim(3)
 check(s.current_bowl()==t and s.options().filter(func(c):return c.id<4).size()==4,'all four choices, no automatic recipe')
 if shots:await shot('31_choices')
 type_id(2);wait_sim(3)
 check(t.added==[2] and t.done.is_empty() and s.current_bowl()==t,'one ingredient only')
 if shots:await shot('32_wrong')
 type_id(1);wait_sim(6)
 check(s.rack[1].size()==1 and t.need==[0] and s.alternate==1 and s.errors==0,'different dish stored; original still wants plain')
 if shots:await shot('33_rack')
 wait_sim(20)
 check(s.rack[1].is_empty() and s.dispatch_target()!=null and s.seats[0].done==[1],'later guest matches without re-cooking')
 wait_sim(8);check(s.sales==0 and s.passed==0 and s.hold<0,'no auto delivery on stock')
 if shots:await shot('34_dispatch')
 type_id(s.SERVE);wait_sim(20)
 check(s.sales==38 and s.used_bowls==1 and s.passed==1 and s.cleaned==1,'exactly one dispatch and charge')
 # Simultaneous request, no shelf round-trip or extra keys.
 s=open_first();s.cfg.orders[1][0]=2;s.cfg.orders[1][2]=[1,8];s.cfg.orders[2][0]=90
 wait_sim(10);type_id(s.SCOOP);wait_sim(4);type_id(1);type_id(2);wait_sim(6)
 check(s.seats[0].done==[1] and s.seats[0].need==[8] and s.dispatch_target()==null,'pairing incomplete does not ship')
 type_id(8);check(wait_pass(),'meal becomes ready');type_id(s.SERVE);wait_sim(16)
 check(s.used_bowls==1 and s.sales==54 and s.alternate==1,'immediate reassignment to matching customer')
 # All permutations are valid, including a final meat choice and meat first.
 for order in [[3,1,2],[1,3,2],[2,3,1],[3,2,1],[1,2,3],[2,1,3]]:
  app.reset();enter_shift();s=app.s;s.cfg.orders[1][0]=100;s.seats[2].items=[3];s.seats[2].need=[3];s.seats[2].amount=56
  wait_sim(5);type_id(s.BASE);wait_sim(10);type_id(s.SCOOP);wait_sim(4)
  for item in order:
   type_id(item)
   if item==3:
    check(s.action_target(s.CUT)!=null,'choosing beef requires cutting');type_id(s.CUT)
  check(wait_pass() and s.seats[2].done==[3] and s.alternate==0 and s.sales==0,'exact combination '+str(order))
  type_id(s.SERVE);wait_sim(20);check(s.sales==56,'one sale per combination')
 print('manual mixing, all permutations, misorders and stock handoff checked')

func stress():
 var s=open_first();var t=s.seats[2]
 check(t.phase=='waiting' and t.cooking==0,'timer not before lower')
 check(until_phase(t,'boiling') and is_equal_approx(t.cooking,5.0),'five seconds from pot')
 wait_sim(1);var before=t.cooking;key(KEY_SPACE);wait_sim(12);key(KEY_SPACE)
 check(t.cooking==before and t.phase=='boiling','freeze heat in pause')
 send('guihuagao');wait_sim(3.5)
 check(s.prepared==1 and t.cooking>0 and (s.action_target(s.SCOOP)==null or t.cooking<=s.SCOOP_LEAD),'actually prep during boil')
 check(until_phase(t,'ready') and s.jobs.is_empty(),'manual scoop required')
 wait_sim(6.5);check(t.phase=='ready' and t.done.is_empty(),'does not auto serve')
 send('laomian');check(t.phase=='lifting','heat locked on word')
 check(until_phase(t,'season') and s.soggy==0,'walking does not spoil')
 wait_sim(2);check(t.done.is_empty(),'manual toppings required')
 type_id(0);check(wait_pass(),'ready for explicit dispatch');type_id(s.SERVE);wait_sim(20);check(s.sales==28 and s.cleaned==1,'sale only after dispatch')
 s=open_first();t=s.seats[2];wait_sim(22)
 check(t.phase=='late' and s.soggy==1 and t.amount==14,'late half price only once')
 send('laomian');wait_sim(4);type_id(0);check(wait_pass(),'ready for explicit dispatch');type_id(s.SERVE);wait_sim(20)
 check(s.sales==14 and s.served==1 and s.cleaned==1,'late still edible')
 s=open_first();t=s.seats[2];send('jiangniurouguihuagaonverhong')
 check(s.tickets.size()==4,'four full hands')
 check(until_phase(t,'ready'),'boil in background');send('laomian')
 check(t.phase=='lifting','scoop priority over pending tasks')
 wait_sim(9);check(s.sliced.size()==1,'sliced not automatically plated');send('zhuangdie');wait_sim(5);type_id(0);check(wait_pass(),'ready for explicit dispatch');type_id(s.SERVE);wait_sim(20)
 check(s.prepared==3 and s.sales==28 and s.shelf.count(null)==1,'manual plate and stock')
 s=open_first();s.cfg.orders[1][0]=.2;s.cfg.orders[1][2]=[1];s.cfg.orders[2][0]=90
 wait_sim(2.8);send('xianggumian');wait_sim(4.8)
 check(not s.pots.has(null) and s.pots[0].phase=='ready' and s.pots[1].phase=='boiling','two independent portions')
 send('laomian');wait_sim(3);send('laomian');wait_sim(4);check(s.bases().size()==2,'two waiting bases');key(KEY_TAB);check(s.current_bowl().bowl==1,'switch bowls');type_id(2);type_id(1);type_id(0);check(wait_pass(),'first tray');type_id(s.SERVE);check(wait_pass(),'second tray');type_id(s.SERVE);wait_sim(31)
 check(s.sales==66 and s.served==2 and s.pots.count(null)==2,'two bowls correct')
 s=open_first();wait_sim(65);check(s.pots.count(null)==2 and s.tickets.is_empty() and s.missed==1,'expired pot released')
 s=open_first();send('zhuyeqingzhuyeqing');wait_sim(8);send('laomian');wait_sim(7);type_id(0);check(wait_pass(),'ready for explicit dispatch');type_id(s.SERVE);wait_sim(22)
 check(s.prepared==2 and s.shelf.count(null)==2,'duplicate shelf stock')
 key(KEY_SPACE);key(KEY_R);check(app.s.pots.count(null)==2 and app.s.shelf.count(null)==4,'reset')
 s=open_first();s.cfg.orders[1][0]=4;s.cfg.orders[1][2]=[9];s.cfg.orders[2][0]=90
 send('jiangniurou');wait_sim(10)
 check(s.seats[0].linked==1 and s.awaiting_plate(s.seats[0]),'pending stock beef owner')
 wait_sim(62);check(s.seats.count(null)==4 and s.shelf[0].owner==null,'reservation released on missed plate')
 send('zhuangdie');wait_sim(6);check(s.shelf[0].ready and s.sales==0,'no phantom sale for missed guest')
 s=open_first();s.cfg.orders[1][0]=.2;s.cfg.orders[1][2]=[1];s.cfg.orders[2][0]=90
 wait_sim(2.8);send('xianggumian');wait_sim(12)
 check(s.action_target(s.SCOOP).bowl==1,'save fresh portion before late one')
 var scoop=s.words.code[s.SCOOP];raw(scoop.left(2));wait_sim(6);check(s.prefix==scoop.left(2) and s.action_target(s.SCOOP).bowl==1,'do not switch bowl mid-word')
 raw(scoop.substr(2));check(s.seats[0].phase=='lifting','correct portion claimed')
 print('heat, parallel prep, manual stages, two portions, timeout and restart checked')

func continuous_input():
 app.reset();enter_shift();var s=app.s;var t=s.seats[2];s.cfg.orders[1][0]=90
 check(t.state=='enter' and s.options().size()==7,'stove and prep immediately available')
 for id in [8,4,5,9,s.PLATE,s.BASE]:type_id(id)
 check(s.errors==0 and s.typed_count==6 and s.tickets.size()==5 and s.jobs.size()==6,'prep, plate and fifth ticket before first frame')
 check(s.action_target(s.PLATE)==null and not s.shelf.has(null),'no duplicate plating or shelf overflow')
 check(until_phase(t,'boiling') and s.prepared==4,'batch prep finishes in order')
 wait_sim(4.2);check(t.cooking>0 and s.action_target(s.SCOOP)==t,'scoop lead window')
 type_id(s.SCOOP);type_id(0);type_id(s.SERVE)
 check(s.errors==0 and t.get('serve_queued',false) and s.serve_target()==null and s.passed==0,'immediate scoop topping serve without duplicate')
 wait_sim(.4);check(t.noodle==-1 and t.scoop_wait>0 and s.sales==0,'honor full cooking time')
 wait_sim(21);check(s.served==1 and s.passed==1 and s.sales==28 and s.tickets.is_empty(),'one delivery after food ready')
 app.reset();enter_shift();s=app.s;t=s.seats[2];s.cfg.orders[1][0]=90;t.items=[3,9];t.need=[3,9];t.amount=90
 type_id(s.BASE);check(until_phase(t,'ready'),'mixed meal ready to scoop')
 for id in [s.SCOOP,3,s.CUT,2,1,9]:type_id(id)
 check(s.serve_target()==null and s.action_target(s.PLATE)==t,'cannot send unplated meat')
 type_id(s.PLATE);type_id(s.SERVE)
 check(s.typed_count==9 and s.errors==0 and s.sales==0 and t.get('serve_queued',false),'entire mixed meal queued during lift')
 wait_sim(35);check(s.sales==90 and s.served==1 and s.passed==1 and s.jobs.is_empty(),'mixed meal served once')
 s=open_first();t=s.seats[2];wait_sim(9);type_id(s.SCOOP);type_id(2);type_id(1)
 check(s.serve_target()==null,'different flavor cannot be sent to original guest')
 wait_sim(10);check(s.rack[1].size()==1 and t.need==[0],'incorrect meal still saved')
 print('continuous input: opening, full hands, heat, toppings, plating and reserved delivery checked')

func chase_stress():
 var s=open_first();wait_sim(3.0)
 var t=s.seats[2];var cook=t.cooking;var p=s.words.code[8].left(2);raw(p)
 check(s.prefix==p and cook>0,'partial word before event')
 s.cfg.orders[1][0]=0;s.arrive();var g=s.seats[0];g.pos=s.SEAT[0];g.state='eat';s.flee(g)
 var code=s.chase.code;var moment=s.elapsed
 wait_sim(1.6);check(s.chase.left<6 and g.pos!=s.SEAT[0] and s.elapsed==moment,'moving to gate with timers stopped')
 raw('v' if not code.begins_with('v') else 'w');check(s.chase.flash>0,'bad chase key')
 raw(code.left(2));key(KEY_BACKSPACE);check(s.chase.typed==code.left(1),'edit chase only')
 key(KEY_SPACE);var left=s.chase.left;wait_sim(8);check(s.chase.left==left,'pause chase')
 key(KEY_SPACE);raw(code.substr(1));s.chase_key(code[0])
 check(s.caught==1 and s.sales==g.amount,'no double collection')
 check(s.prefix==p and not s.chasing(),'recover previous word the instant the fugitive is caught')
 raw(s.words.code[8].substr(p.length()))
 check(s.tickets.size()==2 and s.prefix=='','accept rest of prep during caught animation')
 wait_sim(1.36);check(s.chase==null and t.cooking==cook,'restore heat after chase')
 key(KEY_8);wait_sim(4);check(s.mode=='guide' and t.cooking==cook,'guide pauses heat');key(KEY_8)
 check(s.wall_minutes()>480,'clock advances')
 for id in 15:
  var prev=s.words.code[id]
  for j in 24:
   s.words.advance(id);check(s.words.code[id]!=prev,'no adjacent word repeats');prev=s.words.code[id]
 print('role, time, word rotation and chase interruptions checked')

func day(role,scenario):
 if GameLedger.qa:
  for scene in 3:
   wait_sim(3.7);check(app.s.mode=='story' and app.s.intro_stage==scene,'story step');key(KEY_SPACE)
  check(app.s.mode=='play' and app.s.role==role,'continuity')
 else:
  app.reset();key(KEY_1 if role=='M1' else KEY_2);enter_shift()
 var s=app.s;var delay=0.0;var max_count=0;var max_tickets=0;var layouts={}
 if scenario in ['render','escape']:s.runaway=6
 var plan=[8,4,9,5,8,8,6,9,7,9,5,8,4,9,8]
 var stock_mode=scenario in ['stock','render']
 for k in 10000:
  if k==750 and GameLedger.qa:
   app.hud.queue_redraw();app.room.queue_redraw()
   await GameLedger.get_child(0).show_frame("day5")
  s.tick(.04);delay-=.04
  if s.mode=='result':break
  max_count=maxi(max_count,4-s.seats.count(null));max_tickets=maxi(max_tickets,s.tickets.size())
  if s.chase!=null:
   var e=s.chase
   if e.held>0:
    if shots:await shot('22_caught')
   elif scenario!='escape' and e.left<5.6:
    if shots:await shot('21_run')
    if delay<=0:raw(e.code.substr(e.typed.length(),1));delay=.15
   continue
  var opts=s.options();var c=opts.front() if not opts.is_empty() else null
  if c!=null and c.id<4:
   var t=c.t
   var missing=s.recipe(t.bowl).filter(func(n):return n not in t.chosen)
   var candidates=opts.filter(func(x):return x.id==missing[0])
   if not candidates.is_empty():c=candidates[0]
  if c!=null and c.prep and s.started and s.prefix=='' and stock_mode and not plan.is_empty():
   var id=plan[0];var ready=opts.filter(func(x):return x.id==id)
   if not ready.is_empty() and s.shelf.count(null)>1:c=ready[0];plan.pop_front()
   else:c=null
  elif c!=null and c.prep and s.prefix=='':c=null
  if scenario=='skip' and s.started:c=null
  if scenario=='some' and c!=null and not c.prep and c.t.id in [1,4,8]:c=null
  if delay<=0 and c!=null:
   raw(c.code.substr(s.prefix.length(),1));delay=.2 if scenario=='render' else .16
  if k%10==0:
   var layout=app.hud.stations.layout(app.hud,s.options());var ids=layout.map(func(q):return str(q.c.id)+str(q.typing))
   check(layout.size()==s.choices(true).filter(func(x):return x.enabled).size(),'all station signs stay visible')
   if s.prefix!='':check(layout.filter(func(x):return x.typing).size()==s.options().size(),'only matching signs highlighted')
   for card in layout:
    if card.c.id!=s.SERVE:continue
    var target=s.serve_target()
    check(target==card.c.t and s.can_reserve_serve(target),'serve sign belongs to fully entered order')
    var delta=card.rect.get_center()-app.room.CENTRE[target.i]
    check(absf(delta.x)<55 and delta.y<0 and delta.y>=-75,'serve sign above correct table')
    if shots:await shot('table_'+str(target.i+1))
   if not layouts.has(str(ids)):
    layouts[str(ids)]=true;var used=[]
    for q in layout:
     check(''.join(q.parts)==q.c.code,'shown spelling')
     for r in used:check(not r.intersects(q.rect),'overlap')
     used.append(q.rect)
  if shots:
   if s.face_id==0 and s.now<5.3 and s.prefix!='':await shot('01_first')
   if s.elapsed>155 and s.flower_count>=2:await shot('24_dusk')
   if s.face_id==3 and s.face_time>0:await shot('23_hero')
   if s.prefix!='' and s.face_id==7:await shot('25_busy')
   if not s.clip.is_empty() and s.jobs[0].c.kind=='scoop':await shot('02_scoop')
   if s.pots[0]!=null and s.pots[0].phase=='boiling' and s.pots[0].cooking<3.4:await shot('12_heat')
   if s.prefix.length()==2 and s.words.code[s.SCOOP].begins_with(s.prefix) and s.action_target(s.SCOOP)!=null:await shot('13_ready')
   if s.prefix.length()==2 and s.current_bowl()!=null:await shot('14_garnish')
   if s.slice_clock>.2:await shot('15_carve')
   if s.prefix.length()==2 and s.words.code[s.PLATE].begins_with(s.prefix) and s.action_target(s.PLATE)!=null:await shot('16_plate')
   if s.prefix.length()==2 and s.words.code[s.CUT].begins_with(s.prefix) and s.action_target(s.CUT)!=null:await shot('17_cut')
   if s.prefix.length()==2 and s.words.code[8].begins_with(s.prefix):await shot('03_prep')
   if s.used_notice>1.8:await shot('04_stock')
   if s.shelf.count(null)<=1:await shot('05_shelf')
   if not s.clip.is_empty() and s.jobs[0].c.kind=='dish' and s.jobs[0].c.item==9:await shot('06_beef')
   if s.seats.count(null)==0:await shot('07_busy')
   if s.seats.any(func(t):return t!=null and t.state=='order' and t.need.size()>1):await shot('08_order')
   if s.hold>=0 and s.runner.x>825:await shot('09_deliver')
   if k%350==0:await app.get_tree().process_frame
 print(scenario,' ',role,' sec=',snappedf(s.elapsed,.1),' count=',s.cursor,' peak=',max_count,' queued=',max_tickets,' cleaned=',s.cleaned,' ',s.summary)
 check(s.mode=='result','finished')
 if s.mode!='result':print('stuck ',s.seats,' pending ',s.jobs.size());return
 check(s.seats.count(null)==4 and s.cleaned==s.served+s.escaped and s.served+s.missed+s.escaped==s.cursor,'clear')
 check(s.jobs.is_empty() and s.tickets.is_empty() and s.hold==-1,'no tasks left')
 check(s.passed==s.served+s.escaped,'one manual dispatch per table')
 check(s.prepared+s.returned==s.discarded+s.stocked+4-s.shelf.count(null),'stock conservation')
 check(s.summary.total_jiao==30+roundi(s.sales*.2),'wage')
 check(s.flower_count==s.summary.stars,'bloom count')
 for i in s.words.history.size():
  var used=[]
  for value in s.words.history[i]:
   if used.size()==s.words.data.sets[i].size():used.clear()
   check(value not in used,'deck repeats before exhaustion');used.append(value)
 if scenario=='escape':check(s.escaped==1 and s.caught==0 and s.served==13 and s.sales==658 and s.escape_loss==56,'escaped without paying; no double charge')
 elif scenario=='skip':check(s.served==0 and s.sales==0,'no sale without order')
 elif scenario=='some':check(s.missed>0 and s.served>1,'mixed')
 else:
  check(s.caught==1 and s.escaped==0,'catch exactly once')
  check(s.served==14 and s.sales==714 and s.missed==0 and s.summary.stars==3,'full service')
  check(s.errors==0,'no errors')
  check(s.typed_count-s.prepared+s.stocked==24+7+14+3+5+14,'manual hot stages')
  if stock_mode:check(s.stocked>=2,'auto stock usage')
  for id in s.cursor:
   var acts=[];var toppings=[]
   for a in s.audit:
    if a[0]==id:
     acts.append(a[1])
     if a[1]=='top':toppings.append(a[2])
   if id==s.runaway:check(acts.slice(-3)==['take','serve','wipe'],'runner leaves after catch')
   else:check(acts.slice(-4)==['take','serve','bill','wipe'],'end in order')
   var food=s.cfg.orders[id][2][0]
   if food<4:
    check(toppings==[['加葱花'],['加青菜','加香菇'],['加葱花','加酱牛肉'],['加青菜','加香菇','加酱牛肉']][int(food)],'toppings')
    check(acts.has('cut')==(food>=2),'beef sliced')
 if shots:await shot('10_end')
 if not GameLedger.qa:key(KEY_SPACE);check(app.s.mode=='title' and app.s.sales==0,'replay')
func run(game,render):
 app=game;shots=render
 var pins=app.hud.stations
 var used_rects=[]
 for id in 15:
  var count=0
  for row in app.s.words.data.sets[id]:count=maxi(count,row.find(' '))
  var tips=[pins.TIPS[id]]
  if id==app.s.SCOOP:tips=[Vector2(90,pins.pot_y(0)+25),Vector2(90,pins.pot_y(1)+25)]
  if id==app.s.SERVE:
   tips=[]
   for seat in 4:tips.append(pins.serve_tip(app.room,seat))
  for tip in tips:
   var r=pins.bounds(tip,count,id<8)
   check(Rect2(0,0,1728,888).encloses(r),'longest sign fits screen')
   for prev in used_rects:check(not prev.intersects(r),'longest signs separated')
   used_rects.append(r)
 if shots:
  await press(KEY_1);await press(KEY_SPACE)
  for i in 3:
   wait_sim(12)
   await press(KEY_ENTER);await press(KEY_KP_ENTER);await press(KEY_ESCAPE)
   check(app.s.mode=='story' and app.s.intro_stage==i,'one scene per real Space event, no bypass')
   await shot(['20_screen','20_dream','20_inn'][i])
   if i<2:await press(KEY_SPACE)
  check(app.s.mode=='story' and app.s.cursor==0 and app.s.elapsed==0,'opening has no hidden timers')
  await press(KEY_SPACE);check(app.s.mode=='play' and app.s.cursor==1,'Space from final page opens shop');wait_sim(5);await press(KEY_8);await shot('20_guide');await press(KEY_8)
  for ch in app.s.words.code[app.s.BASE].to_upper():await press(ch.unicode_at(0))
  check(app.s.started and app.s.tickets.size()==1,'engine input')
  await press(KEY_SPACE);check(app.s.mode=='pause','engine pause');await shot('11_pause')
  await press(KEY_R);key(KEY_1);enter_shift();app.s.cfg.orders[1][0]=50
  wait_sim(5);send('yangchunmian');wait_sim(9);send('laomian');wait_sim(4);type_id(0);check(wait_pass(),'ready for explicit dispatch');type_id(app.s.SERVE);wait_sim(10);send('guihuagaojiangniurounverhonglihuabai');wait_sim(15);send('zhuangdie');wait_sim(6)
  check(app.s.prepared==4,'rack visibly full');await shot('05_shelf')
  var s=open_first();s.cfg.orders[1][0]=.2;s.cfg.orders[1][2]=[1];s.cfg.orders[2][0]=90
  wait_sim(2.8);send('xianggumian');wait_sim(4.8);await shot('18_two');wait_sim(8);await shot('19_late')
  await kitchen_test()
  await day('F4','render')
 else:
  key(KEY_2);key(KEY_SPACE)
  for i in 3:
   wait_sim(25);key(KEY_SPACE,true);key(KEY_ENTER);key(KEY_KP_ENTER);key(KEY_ESCAPE)
   check(app.s.mode=='story' and app.s.intro_stage==i and app.s.cursor==0 and app.s.elapsed==0,'wait and key repeat do not advance')
   key(KEY_SPACE)
  check(app.s.mode=='play' and app.s.role=='F4' and app.s.cursor==1,'manual intro end')
  app.reset();key(KEY_ENTER);key(KEY_KP_ENTER)
  check(app.s.mode=='title','Enter cannot advance the opening')
  var codes=[]
  for group in app.s.words.data.sets:
   for row in group:
    var k=row.find(' ');check(row.left(k).length()==row.substr(k+1).split(' ').size(),'syllable count')
    var code=row.substr(k+1).replace(' ','')
    for prev in codes:
     if code.begins_with(prev) or prev.begins_with(code):check(false,'prefix collision')
    codes.append(code)
  continuous_input();stress();chase_stress();await kitchen_test()
  await day('M1','escape')
  await day('M1','normal');await day('F4','stock');await day('M1','some');await day('F4','skip')
 for player in app.sound.get_children():player.stop()
 app.rain.stop();await app.get_tree().create_timer(.23).timeout
 print('CHECKS ',tests,' failures=',failures);app.get_tree().quit(1 if failures else 0)
