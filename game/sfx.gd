extends Node
## Looping day / atrium score and pooled voices. Laugh source: yugh6, https://github.com/yugh6/Naiwa (原版笑声.wav).
const SHORTS := ["laugh","laugh_full","breath","click","hover","pick","open","rare","alert","tick","throw","hit","hurt","out","win","lose","step","heal","smoke","coin"]
const PITCH_SPREAD := {"step":0.13,"throw":0.09,"hit":0.11,"hurt":0.07,"pick":0.022,"open":0.045,"hover":0.03,"breath":0.055,"out":0.08}
const THROTTLE := {"zip_past":180,"precision":85,"plate":65,"knee_slide":95,"hover":60,"step":55,"hit":30,"throw":30,"pick":45,"coin":60,"tick":70,"laugh":125}
const SURFACES := ["stone","earth","wood","metal","water"]
const CUES := ["knee_slide","crawl","zip_past","plate","precision"]
const LOOPS := ["menu", "field"]
const PATH := "res://art_props/"
const VOICES := 20
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _beds: Array[AudioStreamPlayer] = []
var _pan_bus: Array[StringName] = []
var _last := {}
var _next := 0
var _bed := -1
var _mix := [0.0,0.0]
var _fx := 0.85
var _music := 0.65
var _laugh := 0.89
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sounds=SHORTS+LOOPS+CUES
	for kind in SURFACES:
		for foot in 2:sounds.append("sole_"+kind+str(foot))
	for k in sounds:
		var path := PATH + str(k) + ".wav"
		var clip: AudioStreamWAV
		if ResourceLoader.exists(path):
			clip = load(path) as AudioStreamWAV
		elif FileAccess.file_exists(path):
			clip = AudioStreamWAV.load_from_file(path)
		if clip == null:
			push_warning("Missing sound: " + path)
		else:
			_streams[k] = clip
	for i in 9:
		var freq=[625.,845.,450.,960.,535.,731.,318.,1052.,284.][i]
		_streams["pulse"+str(i)]=_tone(freq,.39 if i==8 else .17-.009*i,i)
	for i in range(9,21):
		_streams["pulse"+str(i)]=_tone([921.,370.,1040.,510.,410.,309.,680.,288.,348.,260.,806.,883.][i-9],.29 if i in [10,14,16,18] else .135,i%9)
	_streams["glass"]=_tone(2250.,.39,9)
	_streams["reload"]=_tone(488.,.15,10)
	_streams["lock"]=_tone(782.,.125,10)
	_streams["break"]=_tone(1330.,.23,9)
	_streams["reveal"]=_tone(865.,.126,5)
	_streams["laugh_director"]=_streams["laugh"]
	_streams["jump"]=_tone(216.,.218,6)
	for p in range(-4,5):
		if p == 0:
			_pan_bus.append(&"Master")
			continue
		var bus := StringName("StudioPan_" + str(p))
		if AudioServer.get_bus_index(bus) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(idx,bus)
			var effect := AudioEffectPanner.new()
			effect.pan = float(p) * 0.236
			AudioServer.add_bus_effect(idx,effect)
		_pan_bus.append(bus)
	for n in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Channel_" + str(n)
		add_child(voice)
		_players.append(voice)
	for k in LOOPS:
		var player := AudioStreamPlayer.new()
		player.name = "Loop_" + str(k)
		player.volume_db = -80.0
		if _streams.has(k):
			var loop := _streams[k] as AudioStreamWAV
			loop.loop_begin = 0
			loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
			loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			player.stream = loop
		add_child(player)
		_beds.append(player)

func _tone(hz:float,span:float,mode:int):
	var rate=22050
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	var frames=roundi(span*rate)
	var buf=PackedByteArray()
	buf.resize(frames*2)
	var phase=0.
	for j in frames:
		var t=float(j)/frames
		var f=hz*(.21+1.1*exp(-t*6.))
		if mode==5:f=hz*(1.5 if t>.38 else 1.)
		if mode==6:f=hz*(.72+1.1*t)
		var env=smoothstep(0.,.036,t)*pow(1.-t,2.)
		phase+=TAU*f/rate
		var sample=sin(phase)+.27*sin(phase*(2.+.16*mode))+.12*sin(phase*3.14)
		if mode==9:sample=sin(phase*1.77)+.6*sin(phase*2.372)+.55*_rng.randf_range(-1.,1.)
		if mode in [8,10]:sample=.9*sample+(_rng.randf_range(-1.,1.)*1.44+sin(phase*.43))*exp(-t*6.)
		if mode in [2,4]:sample+=.27*sin(phase*.5)
		buf.encode_s16(j*2,roundi(env*sample*(6100 if mode<5 else 3700)))
	wav.data=buf
	return wav

func set_levels(effects: float, music_vol: float, laughs: float) -> void:
	_fx = clampf(effects,0.0,1.0)
	_music = clampf(music_vol,0.0,1.0)
	_laugh = clampf(laughs,0.0,1.0)
	for player in _players:
		if player.playing:
			var amount := float(player.get_meta("source_gain",1.0)) * _fx
			if player.get_meta("is_laugh",false):
				amount *= _laugh
			player.volume_db = linear_to_db(maxf(amount,0.00001))

func play(key: String, volume: float=1.0, pan: float=0.0) -> void:
	if not _streams.has(key):
		return
	var amount := clampf(volume,0.0,1.0) * _fx
	if key.begins_with("laugh"):
		amount *= _laugh
	if amount < 0.001:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(key,-1000)) < int(THROTTLE.get(key,0)):
		return
	_last[key] = now
	for j in VOICES:
		if not _players[(_next+j)%VOICES].playing:
			_next = (_next+j)%VOICES
			break
	var v := _players[_next]
	_next = (_next+1)%VOICES
	v.bus = _pan_bus[clampi(roundi(pan*4.0),-4,4)+4]
	v.stream = _streams[key]
	v.set_meta("source_gain",clampf(volume,0.0,1.0))
	v.set_meta("is_laugh",key.begins_with("laugh"))
	v.volume_db = linear_to_db(amount)
	var spread := .065 if key.begins_with("sole_") else float(PITCH_SPREAD.get(key,0.0))
	v.pitch_scale = .76 if key=="laugh_director" else 1.0 + _rng.randf_range(-spread,spread)
	v.play()

func music(mode: String) -> void:
	_bed = LOOPS.find(mode)

func _process(delta: float) -> void:
	for j in _beds.size():
		var v := _beds[j]
		if not v.stream:
			continue
		if _bed==j and not v.playing:
			v.play()
		var goal := _music if _bed==j else 0.0
		_mix[j] = move_toward(float(_mix[j]),goal,delta*1.45)
		v.volume_db = linear_to_db(maxf(0.00001,float(_mix[j])))
		if _bed!=j and _mix[j]==0.0 and v.playing:
			v.stop()


func stop_laugh():
	for p in _players:
		if p.playing and p.get_meta("is_laugh",false):p.stop()
	_last.erase("laugh")

func silence() -> void:
	_bed = -1
	for p in _players:
		p.stop()
	for v in _beds:
		v.stop()
	_mix = [0.0,0.0]

func _exit_tree() -> void:
	silence()
