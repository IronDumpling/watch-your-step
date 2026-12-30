extends SceneTree

func _initialize():
	run.call_deferred()

func preview_audio(s):
	var bytes = PackedByteArray()
	for id in ["hit_bird","hit_dog","hit_walker","hit_bike","hit_car","hit_sweeper","fall","splat"]:
		var pcm = s.clips[id].data
		assert(pcm.size()>0 and pcm.size()<s.RATE)
		bytes.append_array(pcm)
		bytes.resize(bytes.size()+int(.36*s.RATE)*2)
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = s.RATE
	wav.data = bytes
	assert(wav.save_to_wav("user://impacts.wav")==OK)

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	var s = g.sound
	s.muted = false
	g.menu.shake = true
	g.pose(0)
	g.preview()
	var pointer = Vector2(700,260)
	var base = g.feet[1-g.side].position
	var original = g.aim_angle(base,pointer)
	var camera = g.cam.get_camera_transform()
	var fx = g.impact
	var visual = DisplayServer.get_name()!="headless"
	var baseline
	g.car.build()
	g.car.node.hide()
	if visual:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		baseline = root.get_texture().get_image().get_region(Rect2i(280,120,720,420)).get_data()
	var actor = g.movers.actors.back()
	fx.contact(g,actor)
	assert(s.voices[s.cursor-1].stream==s.clips["hit_car"])
	assert(fx.offset(g).length()>3)
	if visual:
		await RenderingServer.frame_post_draw
		var shaken = root.get_texture().get_image().get_region(Rect2i(280,120,720,420)).get_data()
		assert(shaken!=baseline and fx.applied)
	for i in 24:
		fx.render(g)
		assert(is_equal_approx(original,g.aim_angle(base,pointer)))
		assert(g.cam.get_camera_transform().is_equal_approx(camera))
		fx.tick(.01)
	fx.render(g)
	assert(not fx.applied and fx.offset(g)==Vector2.ZERO)
	if visual:
		await RenderingServer.frame_post_draw
		assert(baseline==root.get_texture().get_image().get_region(Rect2i(280,120,720,420)).get_data())
	g.menu.shake = false
	fx.fall(g)
	assert(fx.offset(g)==Vector2.ZERO and s.voices[s.cursor-1].stream==s.clips["fall"])
	g.menu.shake = true
	g.reward(8)
	var row = g.rows.filter(func(n):return n.position.z==-2).front()
	g.spawn_item(row,0,2)
	var before = s.cursor
	g.shoes.land(0,Vector3(0,0,-2),true)
	assert(s.cursor==before)
	g.shoes.land(0,Vector3(0,0,-2),false,true)
	assert(s.cursor==(before+1)%s.voices.size() and s.voices[before].stream==s.clips["splat"])
	s.muted = true
	before = s.cursor
	fx.contact(g,actor)
	assert(s.cursor==before)
	if "--capture" in OS.get_cmdline_user_args():
		preview_audio(s)
	print("PASS impacts, disabled shake, mute, wet double landing, steady aim, render=",visual)
	g.free()
	quit()
