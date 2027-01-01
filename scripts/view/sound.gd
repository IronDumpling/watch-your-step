extends Node

# Short game sounds. Each sound is built once and can overlap other effects.
const RATE = 22050
var clips = {}
var voices = []
var cursor = 0
var motor = []
var motor_source
var master = .72
var steps = .72
var muted = false
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 131
	for i in 10:
		var voice = AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	# delay, duration, starting and ending frequency, gain, noise mix
	synth("step",[[0,.103,165,47,.48,.39],[.034,.07,900,310,.13,.86]])
	synth("shoe",[[0,.07,305,86,.52,.28],[.046,.086,195,82,.32,.56]])
	synth("clack",[[0,.09,1030,510,.27,.23],[.008,.1,465,240,.36,.12],[.055,.065,850,415,.16,.28]])
	synth("snap",[[0,.10,890,106,.4,.72],[.06,.18,260,70,.35,.48]])
	synth("hop",[[0,.155,235,740,.29,.04],[.06,.13,360,990,.13,0]])
	synth("land",[[0,.17,175,53,.6,.33],[.028,.09,480,109,.24,.42]])
	synth("drop",[[0,.09,570,185,.25,.16],[.05,.075,211,95,.2,.5]])
	synth("heal",[[0,.17,523,523,.3,0],[.09,.2,659,659,.3,0],[.18,.32,1046,1046,.27,0]])
	synth("hurt",[[0,.18,392,261,.34,.04],[.13,.24,247,123,.38,.025]])
	synth("get",[[0,.1,780,880,.27,0],[.065,.23,1175,1319,.23,0]])
	synth("scan",[[0,.36,1050,1030,.27,0],[.18,.4,1380,1360,.17,0]])
	synth("use",[[0,.28,245,890,.27,.12],[.06,.31,490,1780,.12,.05]])
	synth("brace",[[0,.085,380,840,.21,.035],[.028,.082,770,1650,.115,.01]])
	synth("steady",[[0,.115,250,68,.29,.19],[.012,.18,970,790,.2,.02]])
	synth("precise",[[0,.08,220,70,.33,.32],[0,.22,1270,1240,.25,.01],[.022,.29,2190,2110,.14,0]])
	synth("tap",[[0,.085,680,420,.27,.015]])
	synth("end",[[.23,.22,392,392,.24,0],[.4,.23,311,311,.24,0],[.58,.41,196,147,.3,0]])

	synth("launch",[[0,.23,185,1140,.12,.33],[.04,.2,310,1600,.05,.68]])
	synth("bonk",[[0,.14,215,61,.32,.28],[.03,.12,640,285,.13,.08]])
	synth("short",[[0,.26,1120,83,.31,.44],[.045,.057,2700,360,.24,.81],[.14,.085,1660,173,.24,.75],[.22,.22,193,62,.24,.31]])
	synth("spark",[[0,.055,2200,320,.17,.78],[.068,.04,1380,140,.13,.76]])
	synth("restart",[[0,.18,78,370,.32,.1],[.095,.17,235,565,.12,.17]])
	synth("hare",[[0,.085,260,75,.44,.53],[.092,.065,390,145,.39,.68],[.21,.12,1250,740,.16,.16]])
	for id in ["short","spark","restart","hare"]:
		for side in range(-4,5):
			clips[id+str(side)] = stereo_clip(clips[id],side*.25)
	build_motor()
	build_impacts()

	for id in ["bell","bird","dog","shoe"]:
		var path = "res://audio/"+id+".wav"
		# A fresh source checkout may not yet have editor imports. Exports use remapped resources.
		var source = AudioStreamWAV.load_from_file(path) if FileAccess.file_exists(path) else load(path)
		for side in range(-4,5) if id in ["dog","shoe","bell"] else [-4,4]:
			clips[id+str(side)] = stereo_clip(source,side*.25)

func build_impacts():
	synth("aim_tick",[[0,.052,1020,1550,.17,.04]])
	synth("strike_pop",[[0,.065,350,1470,.38,.12],[.032,.13,1590,2010,.25,.02],[.043,.06,2960,2730,.105,.05]])
	synth("bump_thud",[[0,.19,137,44,.52,.19],[.042,.24,414,69,.39,.89],[.104,.12,232,80,.2,.66]])
	# The first transient describes the surface. The later bonk belongs to the screen.
	synth("hit_default",[[0,.115,240,58,.64,.24],[.008,.08,525,180,.24,.62]])
	synth("hit_bird",[[0,.065,930,360,.34,.72],[.014,.09,520,1080,.21,.07],[.064,.1,680,230,.21,.87]])
	synth("hit_dog",[[0,.099,268,84,.56,.16],[.015,.13,338,525,.21,.08],[.04,.066,780,285,.12,.75]])
	synth("hit_walker",[[0,.14,190,58,.66,.23],[.008,.065,630,140,.29,.78],[.062,.105,148,81,.31,.31]])
	synth("hit_bike",[[0,.14,230,76,.61,.36],[.004,.23,1330,1270,.32,.04],[.008,.14,2080,2050,.19,.12],
		[.047,.061,570,235,.28,.75],[.078,.27,940,932,.18,.08],[.123,.07,1770,830,.18,.66],
		[.132,.23,1840,1829,.11,.02],[.158,.055,1010,732,.1,.8]])
	synth("hit_car",[[0,.32,133,37,.73,.13],[.003,.11,935,98,.44,.84],[.018,.24,249,68,.33,.18],
		[.064,.23,431,163,.24,.62],[.146,.14,151,57,.26,.34],
		[.073,.32,318,292,.15,.08],[.143,.064,830,450,.14,.91],[.19,.12,220,110,.19,.54]])
	synth("hit_sweeper",[[0,.35,111,38,.75,.17],[.01,.19,730,86,.43,.79],[.065,.19,304,81,.37,.16],[.12,.26,670,140,.24,.58]])
	synth("fall",[[0,.16,198,55,.5,.39],[.036,.26,126,46,.62,.16],[.084,.22,410,110,.22,.97],[.155,.14,157,87,.21,.47]])
	# Compression, irregular wet bubbles, sticky stretch and a final suction pop.
	var wet = [[0,.17,178,48,.57,.24],[.005,.15,490,93,.32,.93],[.029,.14,292,72,.33,.12],
		[.104,.24,129,445,.34,.4],[.185,.19,184,698,.28,.17],[.245,.15,195,540,.26,.18],
		[.335,.095,545,146,.44,.09],[.343,.10,745,270,.18,.83],[.366,.081,360,880,.19,.04]]
	for i in 37:
		var at = rng.randf_range(.009,.34)
		var hz = rng.randf_range(310.,1910.)
		wet.append([at,rng.randf_range(.018,.061),hz,hz*rng.randf_range(.29,1.85),rng.randf_range(.09,.2),.24])
	synth("splat",wet)

# Constant power with some signal in both ears, even at the road edges.
func stereo_clip(source,pan):
	var left = sqrt(.5-.4*pan)
	var right = sqrt(.5+.4*pan)
	var mono = source.data
	var data = PackedByteArray()
	data.resize(mono.size()*2)
	for i in range(0,mono.size(),2):
		var sample_value = mono.decode_s16(i)
		data.encode_s16(2*i,roundi(sample_value*left))
		data.encode_s16(2*i+2,roundi(sample_value*right))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = source.mix_rate
	wav.stereo = true
	wav.data = data
	return wav

func cue(id,pan,source=null):
	var side = roundi(clampf(pan,-1,1)*4)
	play(id+str(side),id=="shoe",source)

func synth(id,notes):
	var mix = PackedFloat32Array()
	for n in notes:
		var offset = int(n[0]*RATE)
		var count = int(n[1]*RATE)
		if mix.size()<offset+count:
			mix.resize(offset+count)
		var phase = 0.0
		var noise = 0.0
		for i in count:
			var t = float(i)/count
			phase += TAU*lerpf(n[2],n[3],t)/RATE
			noise = lerpf(noise,rng.randf_range(-1,1),.38)
			var wave = sin(phase)+.14*sin(phase*2)
			var env = minf(1,i/64.0)*(1-t)*(1-t)
			mix[offset+i] += n[4]*env*lerpf(wave,noise*1.9,n[5])
	var bytes = PackedByteArray()
	bytes.resize(mix.size()*2)
	for i in mix.size():
		bytes.encode_s16(i*2,int(clampf(mix[i],-1,1)*32760))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	clips[id] = wav

func attenuation(offset):
	return 1.0/sqrt(1.0+offset.length_squared()/16.0)

func bearing(offset):
	return clampf(offset.x/sqrt(1.0+offset.x*offset.x+offset.z*offset.z*.16),-1,1)

func device_cue(id,source):
	cue(id,bearing(source.position-get_parent().body.position),source)

# Two phase-aligned loop channels allow smooth panning without restarting a clip.
func build_motor():
	var channels = [PackedByteArray(),PackedByteArray()]
	for bytes in channels:
		bytes.resize(RATE*4)
	var noise = 0.0
	for i in RATE:
		var t = TAU*i/RATE
		var phase = 78*t+.24*sin(t*3)
		noise = lerpf(noise,rng.randf_range(-1,1),.23)
		var engine = (.16*sin(phase)+.11*sin(phase*2)+.048*sin(phase*3)+.028*sin(phase*5))*(.8+.2*sin(13*t))
		var sample_value = int(32760*(engine+.17*noise*sin(t*.5)))
		for channel in 2:
			channels[channel].encode_s16(4*i+2*channel,sample_value)
	for bytes in channels:
		var wav = AudioStreamWAV.new()
		wav.stereo = true
		wav.mix_rate = RATE
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = bytes
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = RATE
		var voice = AudioStreamPlayer.new()
		voice.stream = wav
		add_child(voice)
		motor.append(voice)

func _process(_delta):
	mix_motor()

func mix_motor():
	var g = get_parent()
	var source = g.car.node
	if not is_instance_valid(source) or g.dead:
		if motor_source!=null or motor[0].playing:
			for voice in motor:
				voice.stop()
			motor_source = null
		return
	var offset = source.position-g.body.position
	var pan = bearing(offset)
	var gain = 0.0 if muted else master*attenuation(offset)
	var paused = g.stop_left>0 or g.menu.visible or g.panel.visible
	for i in 2:
		var voice = motor[i]
		voice.volume_db = linear_to_db(maxf(.00001,gain*sqrt(.5+(i*2-1)*.46*pan)))
		voice.pitch_scale = clampf(.82+g.cfg.car_speed*.06-offset.z*.012,.76,1.48)*(.78 if g.slow_left>0 else 1.0)
		if source!=motor_source and not paused:
			voice.play()
		voice.stream_paused = paused
	if not paused:
		motor_source = source

func mix_voice(voice):
	var gain = master*voice.get_meta("gain",1.)*(steps if voice.get_meta("foot",false) else 1.0)
	if voice.has_meta("source"):
		var source = voice.get_meta("source")
		if not is_instance_valid(source):
			voice.stop()
			voice.remove_meta("source")
			return
		gain *= attenuation(source.position-get_parent().body.position)
	voice.volume_db = -80 if muted or gain<=0 else linear_to_db(gain)

func track_sources():
	for voice in voices:
		if voice.playing and voice.has_meta("source"):
			mix_voice(voice)

func update_volume():
	mix_motor()
	for voice in voices:
		mix_voice(voice)

func play(id,foot=false,source=null,pitch=1.,gain=1.):
	if muted or master<=0:
		return
	var voice = voices[cursor]
	cursor = (cursor+1)%voices.size()
	foot = foot or id in ["step","shoe","land","hop","clack","snap"]
	voice.set_meta("gain",gain)
	voice.set_meta("foot",foot)
	voice.pitch_scale = rng.randf_range(.92,1.08) if foot or id=="splat" or id.begins_with("hit_") else 1.0
	voice.pitch_scale *= pitch
	voice.stream = clips[id]
	voice.set_meta("source",source)
	mix_voice(voice)
	voice.play()
