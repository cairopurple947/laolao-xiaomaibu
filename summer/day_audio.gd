extends Node
## Daytime only. One immediate dry cue per accepted keystroke, with a separate
## player pool for physical events so fast input never cuts off the cash sound.
const PARTS=preload("res://summer/syllables.json")
const BANK={
	"basket":preload("res://summer/foley/basket.wav"),
	"busy":preload("res://summer/foley/busy.wav"),
	"glass":preload("res://summer/foley/glass.wav"),
	"key0":preload("res://summer/foley/key0.wav"),
	"key1":preload("res://summer/foley/key1.wav"),
	"key2":preload("res://summer/foley/key2.wav"),
	"key3":preload("res://summer/foley/key3.wav"),
	"miss":preload("res://summer/foley/miss.wav"),
	"part0":preload("res://summer/foley/part0.wav"),
	"part1":preload("res://summer/foley/part1.wav"),
	"part2":preload("res://summer/foley/part2.wav"),
	"pay10":preload("res://summer/till60/pay10.wav"),
	"pay15":preload("res://summer/till60/pay15.wav"),
	"pay20":preload("res://summer/till60/pay20.wav"),
	"till":preload("res://summer/till60/till.wav"),
	"till_big":preload("res://summer/till60/till_big.wav"),
	"undo":preload("res://summer/foley/undo.wav"),
	"word0":preload("res://summer/foley/word0.wav"),
	"word1":preload("res://summer/foley/word1.wav"),
	"word2":preload("res://summer/foley/word2.wav"),
	"word3":preload("res://summer/foley/word3.wav"),
	"word4":preload("res://summer/foley/word4.wav"),
	"wrap":preload("res://summer/foley/wrap.wav")
}
var crisp:=true
const CRISP={
	"key0":preload("res://summer/foley36/key0.wav"),
	"key1":preload("res://summer/foley36/key1.wav"),
	"key2":preload("res://summer/foley36/key2.wav"),
	"key3":preload("res://summer/foley36/key3.wav"),
	"part0":preload("res://summer/foley36/part0.wav"),
	"part1":preload("res://summer/foley36/part1.wav"),
	"part2":preload("res://summer/foley36/part2.wav"),
	"word0":preload("res://summer/foley36/word0.wav"),
	"word1":preload("res://summer/foley36/word1.wav"),
	"word2":preload("res://summer/foley36/word2.wav"),
	"word3":preload("res://summer/foley36/word3.wav"),
	"word4":preload("res://summer/foley36/word4.wav"),
}
func compare36() -> String:
	for p in key_pool:p.stop()
	if not modern:modern=true;crisp=true
	else:crisp=not crisp
	return "36 清脆" if crisp else "35 柔和"
const VOLUMES=[0.,-6.,-80.]
const LEVELS=["标准","轻声","关闭"]
const WORD_LIMIT=4
var modern:=true
var level:=0
var key_pool:Array[AudioStreamPlayer]=[]
var prop_pool:Array[AudioStreamPlayer]=[]
var key_index:=0
var prop_index:=0
var recent:Dictionary={}
var last_key:=-1000
var last_cue:=""
var total:=0
var events:Dictionary={}
var track:=false

func _ready() -> void:
	for i in 12:
		var p=AudioStreamPlayer.new()
		add_child(p)
		if i<8:key_pool.append(p)
		else:prop_pool.append(p)

func reset() -> void:
	for p in key_pool:p.stop()
	for p in prop_pool:p.stop()
	recent.clear();last_key=-1000;last_cue=""

func toggle() -> String:
	reset();modern=not modern;level=0
	return ("36 清脆" if crisp else "35 柔和") if modern else "19 原声"

func volume() -> String:
	if not modern:modern=true;level=0
	level=(level+1)%LEVELS.size()
	for p in key_pool:p.stop()
	return LEVELS[level]

func cue(id:String,physical:=false,db:=0.,gap_ms:=0) -> void:
	if not physical and level==2:return
	var now=Time.get_ticks_msec()
	if gap_ms>0 and now-recent.get(id,-1000)<gap_ms:return
	recent[id]=now
	var p:AudioStreamPlayer
	if physical:
		p=prop_pool[prop_index];prop_index=(prop_index+1)%prop_pool.size()
	else:
		p=key_pool[key_index];key_index=(key_index+1)%key_pool.size()
		db+=VOLUMES[level]
	p.stream=CRISP[id] if crisp and CRISP.has(id) else BANK[id];p.volume_db=db;p.play()
	if track:
		last_cue=id;total+=1;events[id]=events.get(id,0)+1

func boundary(key:String,n:int) -> int:
	var used=0;var index=0
	for part in PARTS.data[key]:
		used+=part.length()
		if used==n:return mini(index,2)
		if used>n:break
		index+=1
	return -1

func classify(found:Array,n:int,combo:int) -> String:
	var part=-1
	for item in found:
		if item.key.length()==n:return "word%d"%clampi(combo,0,WORD_LIMIT)
		part=maxi(part,boundary(item.key,n))
	if part>=0:return "part%d"%part
	return "key%d"%((n-1)%4)

func accepted(found:Array,n:int,combo:int) -> void:
	var id=classify(found,n,combo)
	var now=Time.get_ticks_msec()
	var fast=now-last_key<83
	last_key=now
	cue(id,false,(-1. if crisp else -2.5) if fast and id.begins_with("key") else 0.)

func miss() -> void:cue("miss",false,0.,85)
func undo() -> void:cue("undo",false,0.,40)
func blocked() -> void:cue("busy",false,0.,380)
func put(cat:String) -> void:cue("glass" if cat=="soda" else "basket",true)
func sale(price:int) -> void:
	var now=Time.get_ticks_msec()
	var elapsed=now-recent.get("sale",-1000)
	recent["sale"]=now
	var bucket:=20 if price>=20 else (15 if price>=15 else 10)
	cue("pay%d"%bucket,true,-8. if elapsed<170 else 0.)
func deposit(price:int) -> void:
	var now=Time.get_ticks_msec()
	if now-recent.get("deposit",-1000)<135:return
	recent["deposit"]=now
	cue("till_big" if price>=20 else "till",true)
