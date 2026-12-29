extends SceneTree

func _initialize():
	run.call_deferred()

func fixture():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	g.journal.close_run(g,"fixture")
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.pose(0)
	return g

func forward(t,node):
	return node.position+Vector3.BACK*4*t

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var g = fixture()
	# Exercise the real wallet code on an isolated temporary file.
	var temporary = FileAccess.create_temp(FileAccess.READ_WRITE,"mover-wallet","cfg")
	var wallet = temporary.get_path_absolute()
	g.journal.mode = "human"
	g.movers.wallet_path = wallet
	var coin = {"paid":false,"label":"测试","marker":null}
	g.movers.collect(coin)
	g.movers.collect(coin)
	var reader = load("res://movers.gd").new()
	reader.wallet_path = wallet
	reader.setup(g)
	assert(reader.balance==1)
	g.free()
	print("PASS token save, reload and duplicate guard")
	g = fixture()
	var robot = g.group(g,Vector3(0,0,-4))
	var a0 = g.movers.register(robot,"测试",.35,0,.8,forward.bind(robot),{"electric":true})
	for row in g.rows:
		if row.position.z==-3:
			g.spawn_item(row,0,2)
	g.stop_left = .5
	g.slow_left = .75
	var predicted0 = g.movers.future(a0,1.0-.75*(1-g.cfg.slow))
	g.advance(1)
	assert(robot.position.is_equal_approx(predicted0) and a0.carrier.amount>0)
	g.advance(.6)
	assert(g.movers.earned==1 and g.ground.patches.size()>1)
	g.free()
	print("PASS automatic mover, EMP with slow motion, footprint transfer")
	g = fixture()
	g.traffic.next_crossing = 0
	g.walker.crossing = 0
	g.next_dog = 0
	g.dog_x = 0
	g.run_dog(0)
	g.traffic.tick(0)
	g.walker.tick(0)
	assert(g.movers.actors.size()==3)
	for a in g.movers.actors:
		var p = g.movers.future(a,.1)
		g.run_dog(.1)
		g.walker.tick(.1)
		g.traffic.tick(.1)
		assert(a.node.position.is_equal_approx(p))
	for a in g.movers.actors:
		assert(g.movers.landing(a.node.position,0,true))
		g.movers.landing(a.node.position,0,true)
	assert(g.movers.earned==3 and g.movers.pending.size()==3)
	g.movers.payout()
	assert(g.movers.pending.is_empty() and g.held>0)
	g.free()

	g = fixture()
	g.next_attack = 0
	g.aerial(0)
	g.advance(g.cfg.flight)
	assert(g.movers.earned==0)
	g.reward(9)
	g.swing = 0
	g.jump_starts = [g.feet[0].position,g.feet[1].position]
	g.target = Vector3(0,0,-.3)
	g.clock = g.cfg.flight-g.cfg.jump_time*.5
	g.bird.position = g.bird_future(0)
	g.advance(g.cfg.jump_time*.5)
	assert(g.movers.earned==1 and g.movers.pending.size()==1)
	g.advance(g.cfg.jump_time*.5)
	assert(g.movers.earned==1 and g.movers.pending.is_empty())
	g.free()

	g = fixture()
	g.flock.start()
	assert(g.movers.actors.size()==9)
	var flock_p = g.movers.future(g.movers.actors[0],.12)
	g.flock.tick(.12)
	assert(flock_p.is_equal_approx(g.flock.birds[0].node.position))
	g.free()
	print("PASS ground landing, single rewards, walking under birds, spring jump, flock paths")

	for both in [false,true]:
		g = fixture()
		g.car.next_at = 0
		g.car.tick(0)
		var a = g.movers.actors[0]
		for row in g.rows:
			if row.position.z==-6:
				g.spawn_item(row,-.54,2)
				if both:
					g.spawn_item(row,.54,0)
		g.car.tick((-7-g.car.node.position.z)/g.cfg.car_speed)
		var before = g.car.node.position
		var mass = g.ground.patches[0].amount
		g.radar.update(g,.1)
		assert(g.radar.marks.size()>0 and g.ground.patches[0].amount==mass)
		g.held = 12
		g.activate()
		g.cfg.sweeper_start = 0
		g.distance = 1
		g.sweeper.tick(0)
		var front = g.sweeper.front
		g.advance(g.cfg.stop_seconds-.1)
		assert(g.sweeper.front==front and g.car.node.position==before)
		var predicted = g.movers.future(a,.2)
		g.advance(.2)
		assert(g.sweeper.front>front and g.car.node.position.is_equal_approx(predicted))
		g.advance((-3-g.car.node.position.z)/g.cfg.car_speed)
		var tracks = [0,0]
		for patch in g.ground.patches:
			if not patch.round:
				var side = 1 if patch.node.global_position.x>0 else 0
				assert(patch.tint.is_equal_approx(g.ground.COLORS[0 if side else 2]))
				tracks[side]+=1
		assert(tracks[0]>0 and (tracks[1]>0)==both)
		if both and DisplayServer.get_name()!="headless":
			g.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://car_plain.png")
			g.scan_left = 2
			g.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://car.png")
		g.advance(1.2)
		assert(g.movers.earned==1 and g.movers.balance==0)
		g.advance(.01)
		assert(g.movers.earned==1)
		if both and DisplayServer.get_name()!="headless":
			g.scan_left = 0
			g.sweeper.front = -1.3
			g.sweeper.tick(0)
			g.pose(0)
			g.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://barrier.png")
		g.sweeper.front = -.01
		g.reward(9)
		g.swing = 0
		g.jump_starts = [g.feet[0].position,g.feet[1].position]
		g.target = Vector3.ZERO
		g.advance(g.cfg.jump_time*.5)
		assert(g.dead and g.feet[0].position.y>.9 and g.sweeper.barrier.scale.y>.99)
		g.free()
		print("PASS EMP expiry, prediction, swept car, airborne chase, tracks ",tracks)
	quit()
