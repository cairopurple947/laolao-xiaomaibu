extends Node
## 第一天的声音：照老网页版 audio.js 现场合成的那一套，开场一次性算成 AudioStreamWAV。
## 带回声的（八音盒、敲完一个词、星）走 Echo 总线（420ms 延迟、反馈、低通），听起来隔着一层梦。

const RATE := 22050
const SCALES := {
	"class": [220.0, 261.63, 293.66, 329.63, 392.0, 440.0],
	"rush": [293.66, 329.63, 369.99, 440.0, 493.88, 587.33],
}

var dry_players: Array[AudioStreamPlayer] = []
var wet_players: Array[AudioStreamPlayer] = []
var dry_i := 0
var wet_i := 0
var fx := {}      # 名字 → [干声, 湿声]（没有就是 null）
var notes := {}   # 频率 → 八音盒一个音
var radio56:=false
var beat56:=0
const SUMMER56=[392.,440.,523.26,440.,392.,329.63,293.66,0.,329.63,392.,440.,659.26,587.33,523.26,440.,0.,392.,440.,523.26,587.33,659.26,587.33,523.26,440.,392.,329.63,293.66,261.63,293.66,329.63,392.,0.]
var music_on := false
var scale_name := "class"
var pace := 1.25
var clock := 0.0
var next_note := 0.0


func _ready() -> void:
	var bus := AudioServer.get_bus_index("Echo")
	if bus == -1:
		bus = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, "Echo")
		AudioServer.set_bus_send(bus, "Master")
		var d := AudioEffectDelay.new()
		d.dry = 1.0
		d.tap1_active = true
		d.tap1_delay_ms = 420.0
		d.tap1_level_db = -6.0
		d.tap2_active = false
		d.feedback_active = true
		d.feedback_delay_ms = 420.0
		d.feedback_level_db = -7.0
		d.feedback_lowpass = 1800.0
		AudioServer.add_bus_effect(bus, d)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		dry_players.append(p)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Echo"
		add_child(p)
		wet_players.append(p)
	_build()


func _process(delta: float) -> void:
	clock += delta
	if music_on and clock >= next_note:
		if radio56:
			var f56=SUMMER56[beat56%SUMMER56.size()]
			if f56>0:_play_wet(notes[f56])
			beat56+=1;next_note=clock+.28;return
		var list: Array = SCALES[scale_name]
		var f: float = list[randi() % list.size()]
		var oct := 2 if randf() < 0.3 else 1
		_play_wet(notes.get(f * oct))
		next_note = clock + (0.3 if randf() < 0.35 else 0.6) * pace


func set_mood(name: String) -> void:
	scale_name = name
	pace = 0.6 if name == "rush" else 1.25


func set_music(on: bool) -> void:
	music_on = on
	next_note = clock + 0.2


func play(name: String) -> void:
	var pair = fx.get(name)
	if pair == null:
		return
	_play_dry(pair[0])
	_play_wet(pair[1])


func key() -> void:
	play("key%d" % (randi() % 3))


func word_done(combo: int) -> void:
	play("word%d" % mini(combo, 7))


func star(n: int) -> void:
	play("star%d" % clampi(n, 1, 3))


func result(stars: int) -> void:
	play("result%d" % clampi(stars, 0, 3))


func _play_dry(s: AudioStreamWAV) -> void:
	if s == null:
		return
	var p := dry_players[dry_i]
	dry_i = (dry_i + 1) % dry_players.size()
	p.stream = s
	p.play()


func _play_wet(s: AudioStreamWAV) -> void:
	if s == null:
		return
	var p := wet_players[wet_i]
	wet_i = (wet_i + 1) % wet_players.size()
	p.stream = s
	p.play()


# ---------- 合成 ----------

# 一段声音的配方：每一项 {k: "t" 音 / "n" 噪声, e: 走回声, ...参数}
func _make(name: String, parts: Array) -> void:
	var dry := PackedFloat32Array()
	var wet := PackedFloat32Array()
	for part in parts:
		var buf: PackedFloat32Array = wet if part.get("e", false) else dry
		if part["k"] == "t":
			buf = _tone(buf, part)
		else:
			buf = _noise(buf, part)
		if part.get("e", false):
			wet = buf
		else:
			dry = buf
	fx[name] = [_wav(dry) if dry.size() else null, _wav(wet) if wet.size() else null]


func _tone(buf: PackedFloat32Array, o: Dictionary) -> PackedFloat32Array:
	var freq: float = o["f"]
	var type: String = o.get("type", "sine")
	var gain: float = o.get("g", 0.1)
	var attack: float = o.get("a", 0.004)
	var decay: float = o.get("d", 0.15)
	var slide: float = o.get("s", 0.0)
	var start := int(float(o.get("w", 0.0)) * RATE)
	var n := int((attack + decay + 0.05) * RATE)
	if buf.size() < start + n:
		buf.resize(start + n)
	var to_f := maxf(20.0, freq + slide)
	var phase := 0.0
	var floor_k := 0.0001 / gain
	for i in n:
		var t := float(i) / RATE
		var f := freq
		if slide != 0.0:
			f = freq * pow(to_f / freq, minf(t / decay, 1.0))
		phase = fmod(phase + f / RATE, 1.0)
		var s := 0.0
		match type:
			"square":
				s = 0.6 if phase < 0.5 else -0.6
			"sawtooth":
				s = (2.0 * phase - 1.0) * 0.7
			"triangle":
				s = 4.0 * absf(phase - 0.5) - 1.0
			_:
				s = sin(TAU * phase)
		var a := 0.0
		if t < attack:
			a = gain * t / attack
		elif t < attack + decay:
			a = gain * pow(floor_k, (t - attack) / decay)
		buf[start + i] += s * a
	return buf


func _noise(buf: PackedFloat32Array, o: Dictionary) -> PackedFloat32Array:
	var gain: float = o.get("g", 0.1)
	var decay: float = o.get("d", 0.1)
	var freq: float = minf(o.get("f", 3000.0), RATE * 0.45)
	var start := int(float(o.get("w", 0.0)) * RATE)
	var n := int((decay + 0.02) * RATE)
	if buf.size() < start + n:
		buf.resize(start + n)
	# 带通（跟 WebAudio 的 BiquadFilter 一样，Q=1）
	var w0 := TAU * freq / RATE
	var alpha := sin(w0) / 2.0
	var a0 := 1.0 + alpha
	var b0 := alpha / a0
	var b2 := -alpha / a0
	var a1 := -2.0 * cos(w0) / a0
	var a2 := (1.0 - alpha) / a0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var floor_k := 0.0001 / gain
	for i in n:
		var t := float(i) / RATE
		var x := randf() * 2.0 - 1.0
		var y := b0 * x + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		var a := gain * pow(floor_k, minf(t / decay, 1.0))
		buf[start + i] += y * a * 2.0
	return buf


func _wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i] * 0.8, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _build() -> void:
	# Short, bandwidth-limited TV sounds without the music echo or street-scale blasts.
	_make("tv_count",[{"k":"t","f":520.,"s":-18.,"g":.055,"d":.12}])
	_make("tv_step",[{"k":"n","f":330.,"g":.16,"d":.42},{"k":"t","f":160.,"s":-78.,"g":.085,"a":.009,"d":.35},{"k":"n","f":1500.,"g":.036,"d":.48,"w":.04}])
	_make("sizzle", [
		{"k":"t","type":"triangle","f":1046.,"g":.18,"a":.004,"d":.105},
		{"k":"t","type":"triangle","f":1568.,"g":.12,"a":.004,"d":.085,"w":.067}])
	for i in 3:
		_make("key%d" % i, [
			{"k": "n", "g": 0.05, "d": 0.03, "f": 2400.0 + i * 500.0},
			{"k": "t", "f": 880.0 + i * 50.0, "type": "square", "g": 0.018, "d": 0.03},
		])
	for c in 8:
		var base := 523.25 * pow(2.0, c / 12.0)
		_make("word%d" % c, [
			{"k": "t", "f": base, "type": "triangle", "g": 0.09, "d": 0.2, "e": true},
			{"k": "t", "f": base * 1.5, "type": "triangle", "g": 0.09, "d": 0.35, "w": 0.09, "e": true},
		])
	_make("miss", [
		{"k": "t", "f": 130.0, "type": "sawtooth", "g": 0.09, "d": 0.16, "s": -50.0},
		{"k": "n", "g": 0.06, "d": 0.08, "f": 500.0},
	])
	_make("coin", [
		{"k": "t", "f": 1975.5, "type": "triangle", "g": 0.08, "d": 0.12},
		{"k": "t", "f": 2637.0, "type": "triangle", "g": 0.07, "d": 0.3, "w": 0.07},
		{"k": "n", "g": 0.04, "d": 0.05, "f": 6000.0, "w": 0.02},
	])
	_make("leave", [{"k": "t", "f": 330.0, "type": "triangle", "g": 0.06, "d": 0.18, "s": -90.0}])
	_make("door", [
		{"k": "t", "f": 2637.0, "g": 0.025, "d": 0.5, "e": true},
		{"k": "t", "f": 3136.0, "g": 0.025, "d": 0.5, "w": 0.06, "e": true},
		{"k": "t", "f": 2793.0, "g": 0.025, "d": 0.5, "w": 0.12, "e": true},
	])
	_make("huff", [{"k": "t", "f": 260.0, "type": "triangle", "g": 0.05, "a": 0.02, "d": 0.16, "s": -60.0}])
	_make("toss", [{"k": "n", "g": 0.05, "d": 0.12, "f": 1600.0}])
	_make("combo_break", [
		{"k": "t", "f": 659.25, "type": "triangle", "g": 0.06, "d": 0.12},
		{"k": "t", "f": 440.0, "type": "triangle", "g": 0.06, "d": 0.25, "s": -60.0, "w": 0.1},
	])
	for n in [1, 2, 3]:
		var b := 1046.5 * pow(2.0, (n - 1) * 4.0 / 12.0)
		_make("star%d" % n, [
			{"k": "t", "f": b, "type": "triangle", "g": 0.09, "d": 0.5, "e": true},
			{"k": "t", "f": b * 2.0, "g": 0.03, "d": 0.4, "w": 0.04, "e": true},
		])
	_make("clock", [{"k": "t", "f": 1800.0, "type": "square", "g": 0.025, "d": 0.025}])
	var chords := [[392.0, 329.63, 261.63], [523.25, 659.25, 783.99], [523.25, 659.25, 783.99, 1046.5], [523.25, 659.25, 783.99, 1046.5, 1318.5]]
	for s in 4:
		var parts := []
		var list: Array = chords[s]
		for i in list.size():
			parts.append({"k": "t", "f": list[i], "type": "triangle", "g": 0.08, "d": 0.45, "w": i * 0.11, "e": true})
		_make("result%d" % s, parts)
	var bell := []
	for i in 14:
		bell.append({"k": "t", "f": 1760.0 + (i % 2) * 90.0, "type": "square", "g": 0.025, "a": 0.002, "d": 0.07, "w": i * 0.075})
	_make("bell", bell)
	_make("timeout", [
		{"k": "t", "f": 392.0, "type": "square", "g": 0.05, "d": 0.2, "s": -150.0},
		{"k": "t", "f": 261.0, "type": "square", "g": 0.05, "d": 0.35, "s": -120.0, "w": 0.18},
	])
	_make("message", [
		{"k": "t", "f": 1568.0, "type": "square", "g": 0.03, "d": 0.07},
		{"k": "t", "f": 1568.0, "type": "square", "g": 0.03, "d": 0.07, "w": 0.12},
	])
	# 起子撬瓶盖：啵——嘶
	_make("pop", [
		{"k": "t", "f": 520.0, "g": 0.1, "d": 0.08, "s": 900.0},
		{"k": "n", "g": 0.06, "d": 0.35, "f": 5000.0, "w": 0.05},
	])
	# 空瓶进筐：叮当
	_make("clink", [
		{"k": "t", "f": 2400.0, "type": "triangle", "g": 0.05, "d": 0.1},
		{"k": "t", "f": 3100.0, "type": "triangle", "g": 0.04, "d": 0.18, "w": 0.06},
	])
	var freqs := {}
	for list in SCALES.values():
		for f in list:
			freqs[f] = true
			freqs[f * 2.0] = true
	for f in freqs.keys():
		var buf := _tone(PackedFloat32Array(), {"f": f, "type": "triangle", "g": 0.07, "a": 0.005, "d": 1.4})
		notes[f] = _wav(buf)
