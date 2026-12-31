extends SceneTree

func _initialize():
	run.call_deferred()

func snap(id):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+id+".png")

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	var fx = g.movers.fx
	var s = g.sound
	s.muted = false
	s.master = 1
	g.car.build()
	var car = g.car.node
	var a = g.movers.actors[0]
	s.mix_motor()
	for i in 2:
		var pcm = s.motor[i].stream.data
		var peak = 0
		for j in range(0,pcm.size(),4):
			peak = maxi(peak,absi(pcm.decode_s16(j+2*i)))
			assert(pcm.decode_s16(j+2*(1-i))==0)
		assert(peak>4000)
	var far = s.motor[0].volume_db
	car.position = Vector3(-1,0,-2)
	s.mix_motor()
	assert(s.motor[0].volume_db>far+5 and s.motor[0].volume_db>s.motor[1].volume_db)
	car.position.x = 1
	s.mix_motor()
	assert(s.motor[0].volume_db<s.motor[1].volume_db)
	s.muted = true
	s.mix_motor()
	assert(s.motor[1].volume_db< -79)
	s.muted = false
	g.panel.show()
	s.mix_motor()
	assert(s.motor[0].stream_paused)
	g.panel.hide()
	s.mix_motor()
	assert(s.motor[0].playing and not s.motor[0].stream_paused)
	car.position = Vector3(0,0,-2.4)
	g.sweeper.front = -2.1
	g.sweeper.build()
	g.sweeper.tick(0)
	g.sweeper.camera_blend = 1
	g.pose(0)
	g.held = 12
	g.activate()
	g.stop_left = 2
	g.car.tick(0)
	s.mix_motor()
	assert(s.motor[0].stream_paused)
	var cursor = s.cursor
	fx.electricity(.2)
	assert(s.cursor==(cursor+2)%s.voices.size())
	for d in fx.devices:
		assert(d.arc.visible)
	g.target = car.position
	g.update_marker()
	fx.markers(.1)
	assert(a.marker==null)
	g.charge = .8
	fx.markers(.045)
	assert(a.marker.visible and a.marker.material_override.albedo_color.a<.8)
	fx.markers(.06)
	assert(not g.ring.visible)
	g.hud.queue_redraw()
	await snap("emp")
	g.charge = -1
	fx.markers(.05)
	assert(a.marker.visible and a.marker.material_override.albedo_color.a<.8)
	fx.markers(.11)
	assert(not a.marker.visible and g.ring.visible)
	g.stop_left = 0
	fx.electricity(.01)
	s.mix_motor()
	for d in fx.devices:
		assert(not d.arc.visible)
	assert(not s.motor[1].stream_paused)
	g.car.tick(0)
	g.feedback_time = 0
	g.preview()
	g.hud.queue_redraw()
	await snap("idle_car")
	g.car.node.queue_free()
	g.car.node = null
	s.mix_motor()
	assert(not s.motor[0].playing)
	g.single_bird.next_attack = 0
	g.single_bird.tick(0)
	g.single_bird.clock = g.cfg.flight-g.cfg.jump_time*.5
	g.single_bird.bird.position = g.single_bird.bird_future(0)
	g.charge = .25
	g.target = Vector3(0,0,-.42)
	var bird = g.movers.actors.back()
	assert(not fx.targeted(bird))
	g.reward(9)
	assert(fx.targeted(bird))
	bird.paid = true
	assert(not fx.targeted(bird))
	for voice in s.voices+s.motor:
		voice.stop()
	# Allow the audio server to release pending playbacks before test shutdown.
	OS.delay_msec(100)
	await process_frame
	print("PASS engine distance, pan, mute, pause, EMP x2, restart, ring fades, jump target")
	quit()
