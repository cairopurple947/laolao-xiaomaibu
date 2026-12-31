extends Node2D
const Day=preload('res://游戏流程/第5天/客栈/shift.gd')
var s
var room=preload('res://游戏流程/第5天/客栈/room.gd').new()
var hud=preload('res://游戏流程/第5天/客栈/hud.gd').new()
var sound=preload('res://游戏流程/第5天/客栈/sound.gd').new()
var rain=AudioStreamPlayer.new()
var testing=false
var driver
var detail=Control.new()
var zoom=preload('res://游戏流程/第5天/客栈/room.gd').new()
var closeup=false
func _ready():
 get_window().content_scale_size=Vector2i(1728,972)
 hud.room=room;add_child(room);add_child(hud);add_child(sound);add_child(rain)
 detail.position=Vector2(475,445);detail.size=Vector2(312,156);detail.clip_contents=true;detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
 room.add_child(detail);detail.add_child(zoom);zoom.scale=Vector2(1.10,1.10);detail.hide()
 rain.stream=preload('res://游戏流程/第5天/客栈/art/rain.wav');rain.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;rain.volume_db=-14;rain.play()
 reset()
 var args=OS.get_cmdline_user_args()
 if '--test' in args or '--shots' in args:
  testing=true;driver=preload('res://游戏流程/第5天/客栈/checks.gd').new();driver.call_deferred('run',self,'--shots' in args)

 else:
  GameLedger.prepare(5,'day')
  hud.muted=GameLedger.book.muted;hud.choice=GameLedger.book.cast23
  closeup=GameLedger.book.settings.get('inn_closeup',false)
  if GameLedger.book.phase=='result':
   var r=GameLedger.last_day_summary
   s.role=hud.ROLES[hud.choice];s.mode='result';s.summary=r
   s.sales=r.sales_jiao
   for k in ['served','missed','stocked','used_bowls']:s.set(k,r[k])
  else:
   open_inn()
   for i in GameLedger.book.get('inn_pages',0):s.next_story()
func _exit_tree():
 get_window().content_scale_size=Vector2i(640,360)
func reset():
 s=Day.new();hud.s=s;room.s=s;zoom.s=s;s.fx.connect(fx)
 sound.set_music(false);room.queue_redraw();hud.queue_redraw()

func fx(event):
 if event=='result' and not testing:GameLedger.settle(s.summary)
 if testing and DisplayServer.get_name()=='headless':return
 match event:
  'flower':sound.star(s.flower_count)
  'word':sound.word_done(s.combo)
  'key':sound.key()
  'result':sound.set_music(false);sound.result(s.summary.stars)
  _:sound.play(event)

func _process(delta):
 if not testing:s.tick(minf(.1,delta))
 if s.mode!='pause':
  room.wind+=delta;hud.age+=delta
 sync_detail()
 room.queue_redraw();hud.queue_redraw()

func sync_detail():
 var show_detail=closeup and s.face_time<=0 and s.chase==null and s.started and s.mode=='play' and s.tip_time<=0 and s.card_t<=0 and (not s.jobs.is_empty() or s.hold>=0)
 detail.visible=show_detail;hud.inset=show_detail
 if show_detail:
  var target=s.runner-Vector2(0,56)
  if not s.on_way:
   if s.motion=='clip':target.x-=26
   elif s.motion in ['serve','wipe']:target.x+=40 if s.facing else -40
  zoom.position=(detail.size*.5-zoom.scale*target).round()
  zoom.wind=room.wind;zoom.queue_redraw()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing and s!=null and s.mode=='play':
  s.mode='pause';sound.set_music(false)

func _unhandled_input(e):
 if e is InputEventMouseMotion or e is InputEventMouseButton:
  if s.mode=='title':
   for i in 2:
    if hud.SELECT[i].has_point(e.position):hud.choice=i
   if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and Rect2(168,772,512,76).has_point(e.position):open_inn()
  elif s.mode=='play' and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
   if Rect2(1200,12,512,136).has_point(e.position):s.mode='pause';sound.set_music(false)
  return
 if not e is InputEventKey or e.echo or not e.pressed or e.alt_pressed or e.ctrl_pressed or e.meta_pressed:return
 var k=e.keycode
 if not testing:
  if s.mode=='result':
   if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:GameLedger.after_result()
   return
  if s.mode=='pause' and k==KEY_R:GameLedger.travel(GameLedger.ENTRY);return
  if k in [KEY_F2,KEY_F3]:call_deferred('save_settings')
 if k==KEY_F3:closeup=not closeup;return
 if k==KEY_F2:toggle_sound();return
 if k==KEY_F11:
  get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN;return
 match s.mode:
  'story':
   if k==KEY_SPACE:
    s.next_story()
    if not testing:
     GameLedger.book.inn_pages=s.intro_stage if s.mode=='story' else 3
     GameLedger.checkpoint()
  'title':
   if k in [KEY_1,KEY_LEFT]:hud.choice=0
   elif k in [KEY_2,KEY_RIGHT]:hud.choice=1
   elif k==KEY_SPACE:open_inn()
   elif k==KEY_ESCAPE:get_tree().quit()
  'guide':
   if k in [KEY_SPACE,KEY_8,KEY_ESCAPE]:s.mode='play';sound.set_music(true)
  'pause':
   if k in [KEY_SPACE,KEY_F1,KEY_ESCAPE]:s.mode='play';sound.set_music(true)
   elif k==KEY_R:reset()
  'result':
   if k in [KEY_SPACE,KEY_ENTER]:reset()
   elif k==KEY_ESCAPE:get_tree().quit()
  'play':
   if k in [KEY_SPACE,KEY_F1]:s.mode='pause';sound.set_music(false)
   elif k==KEY_8 and s.chase==null:s.mode='guide';sound.set_music(false)
   elif s.chase!=null:
    if k==KEY_BACKSPACE:s.chase.typed=s.chase.typed.left(maxi(0,s.chase.typed.length()-1))
    elif k==KEY_ESCAPE:s.chase.typed=''
    elif k>=KEY_A and k<=KEY_Z:s.letter(char(k+32))
   elif k==KEY_TAB:s.switch_bowl()
   elif k==KEY_TAB:s.switch_bowl()
   elif k==KEY_BACKSPACE:
    s.prefix=s.prefix.left(maxi(0,s.prefix.length()-1))
    if s.prefix=='':s.clear_text()
   elif k==KEY_ESCAPE:s.clear_text()

   elif k>=KEY_A and k<=KEY_Z:s.letter(char(k+32))
   elif e.unicode>=97 and e.unicode<=122:s.letter(char(e.unicode))
func open_inn():
 s.open_story(hud.ROLES[hud.choice]);sound.set_music(true)
func toggle_sound():
 hud.muted=not hud.muted;AudioServer.set_bus_mute(0,hud.muted)




func save_settings():
 GameLedger.book.settings.inn_closeup=closeup
 GameLedger.checkpoint()
