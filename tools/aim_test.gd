extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	g.journal.close_run(g,"fixture")
	for d in [0.,4.,6.,8.,9.5,10.]:
		for foot in g.feet:
			foot.position.z = -d
		g.pose(0)
		var angle = heading(g,Vector2(700,260))
		for charge in [0.,.2,.8,1.]:
			g.charge = charge
			g.pose(0)
			assert(absf(heading(g,Vector2(700,260))-angle)<.001)
	g.charge = -1
	g.distance = 10
	g.pose(0)
	var pointer = Vector2(700,260)
	var initial = heading(g,pointer)
	g.preview()
	var offset = g.cam.unproject_position(g.aim.position).distance_to(g.cam.unproject_position(g.target))
	for i in 60:
		g.sweeper.tick(1./60)
		g.pose(0)
	var final = heading(g,pointer)
	print("Fixed cursor at 10 m: ",initial," -> ",final," degrees, marker offset px ",offset)
	assert(absf(final-initial)<.001 and offset<.01)
	for size in [Vector2i(1280,720),Vector2i(1680,720),Vector2i(720,1280)]:
		root.content_scale_size = size
		root.size = size
		await process_frame
		for zoom in [7.,8.,10.]:
			g.cfg.zoom = zoom
			g.pose(0)
			for side in 2:
				g.side = side
				var base = g.feet[1-side].position
				for degrees in [-50.,-10.,0.,10.,50.]:
					var dir = Vector3(sin(deg_to_rad(degrees)),0,-cos(deg_to_rad(degrees)))
					var pixel = g.cam.unproject_position(base+dir*.9)
					assert(absf(rad_to_deg(g.aim_angle(base,pixel))-degrees)<.001)
					g.target = base+dir*.9
					g.update_marker()
					assert(pixel.distance_to(g.cam.unproject_position(g.aim.position))<.01)
			g.charge = .6
			g.preview()
			var expected = g.target
			g.step()
			assert(g.target.is_equal_approx(expected))
			g.swing = -1
	g.ground.clean(func(_p):return true)
	g.step()
	var landing = g.target
	g.advance(g.stride_duration()+.001)
	assert(g.feet[1-g.side].position.is_equal_approx(landing))
	assert(not g.target.is_equal_approx(landing))
	var next = g.target
	g.preview()
	assert(next.is_equal_approx(g.target))
	g.reward(9)
	g.charge = .6
	g.preview()
	var jump = g.target
	g.step()
	g.advance(g.stride_duration()+.001)
	assert(g.jump_center.is_equal_approx(jump))
	assert(not g.target.is_equal_approx(jump))
	print("PASS aim projection, both feet, zoom, release and same-frame handoff")
	g.free()
	quit()

func heading(g,pointer):
	return rad_to_deg(g.aim_angle(g.feet[1-g.side].position,pointer))
