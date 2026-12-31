extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	var c = g.cfg
	var r = g.road
	assert(r.kind(c,12)==r.CENTER and r.kind(c,36)==r.LEFT and r.kind(c,60)==r.FORK and r.kind(c,84)==r.RIGHT)
	for side in [-1,1]:
		var a = Vector3(side*1.45,0,-58)
		for j in 9:
			var b = r.move(c,a,a+Vector3(.08*side*(-1 if j%2 else 1),0,-1),false,1.4)
			assert(b.z<a.z-.95 and r.contains(c,b))
			a = b
		var p = Vector3(side*1.5,0,-61)
		assert(r.move(c,p,p*Vector3(-1,1,1)).x*side>1.)
		assert(r.move(c,p,p*Vector3(-1,1,1),true,3.2).x*side<0.)
	assert(r.move(c,Vector3(0,0,-58.8),Vector3(0,0,-60),false,1.4).z>=-59.01)
	print("PASS connected fork, both exits, jump, no gap snap")
	for d in [26,36,60,74,84,108,132,204,300,348]:
		g.distance = d-3 if d==74 else d-1.5
		g.grow()
		for i in 2:
			g.feet[i].position = g.jump_foot(Vector3(0,0,-g.distance),i)
		g.pose(0)
		g.aim.hide()
		if d==60:
			assert(not g.ground.support(Vector3(0,0,-61)) and g.ground.support(Vector3(1.5,0,-61)))
		if d==74:
			g.car.tick(0)
			assert(g.car.side and r.kind(c,-g.car.node.position.z)==r.JUNCTION)
			g.car.tick((absf(g.car.node.position.x)-1.2)/c.car_speed)
			var p = g.car.node.position
			g.stop_left = 1.
			g.movers.advance_clock(.2,.2)
			assert(p==g.car.node.position)
			g.stop_left = 0.
			assert(g.car.future(.5).z==p.z)
			print("PASS junction crossing, EMP and forecast")
		if d==84:
			g.car.tick(8.)
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://road%d.png"%d)
	print("PASS road scenes")
	g.free()
	quit()
