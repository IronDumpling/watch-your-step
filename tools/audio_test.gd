extends SceneTree

var failed = false

func _initialize():
	run.call_deferred()

func check_side(sound,side):
	var voice = sound.voices[sound.cursor-1]
	var wav = voice.stream
	if not wav or not wav.stereo:
		push_error("Missing stereo cue")
		failed = true
		return
	var data = wav.data
	var left = 0.0
	var right = 0.0
	for i in range(0,data.size(),4):
		left += abs(data.decode_s16(i))
		right += abs(data.decode_s16(i+2))
	if left<=0 or right<=0 or sign(right-left)!=side:
		push_error("Unexpected stereo balance")
		failed = true

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	g.cfg.intro_thin = 0 # This fixture needs every directional cue.
	var s = g.sound
	s.muted = false
	s.master = 1
	g.distance = g.traffic.next_crossing-g.cfg.bike_lead+.01
	g.grow()
	g.traffic.tick(.01)
	check_side(s,1)
	g.distance = g.walker.crossing
	g.walker.tick(.01)
	check_side(s,-1)
	s.steps = 0
	g.walker.tick((g.walker.half*1.6+1+g.walker.RUN_IN)/g.cfg.walker_speed)
	check_side(s,1)
	assert(s.voices[s.cursor-1].volume_db<=-79)
	g.canine.dog_x = -.8
	g.canine.next_dog = g.distance
	g.canine.tick(.01)
	check_side(s,-1)
	var bark = s.voices[s.cursor-1]
	var far_db = bark.volume_db
	g.canine.dog.position = g.body.position+Vector3.RIGHT
	s.mix_voice(bark)
	assert(far_db<bark.volume_db-5 and bark.volume_db>-1)
	s.update_volume()
	assert(bark.volume_db>-1)
	g.single_bird.next_attack = g.distance
	g.single_bird.tick(.01)
	check_side(s,-1)
	g.flock.start()
	check_side(s,1)
	s.cue("dog",0)
	check_side(s,0)
	s.muted = true
	var cursor = s.cursor
	s.cue("bell",-1)
	assert(s.cursor==cursor)
	if failed:
		quit(1)
		return
	for voice in s.voices:
		voice.stop()
	g.queue_free()
	await create_timer(1.2).timeout
	print("DIRECTIONAL_AUDIO_OK")
	quit()
