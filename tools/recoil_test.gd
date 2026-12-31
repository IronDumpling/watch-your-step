extends SceneTree

func _initialize():
	run.call_deferred()

func fixture():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	# Exercise the legacy buffered step here. recovery_test covers the intervening beats.
	g.cfg.b_chain = 0
	g.journal.close_run(g,"fixture")
	g.sound.muted = true
	g.ground.clean(func(_p): return true)
	for item in g.objects:
		item.hide()
	g.cfg.heart_chance = 0
	g.cfg.shoe_chance = 0
	g.distance = 5
	for foot in g.feet:
		foot.position.z = -5
	g.pose(0)
	return g

func collide(g):
	g.car.build()
	g.car.tick((-5.98-g.car.node.position.z)/g.cfg.car_speed)
	g.advance(.01)
	assert(not g.car.node and g.movers.contacts==1 and g.movers.fx.flights.size()==1)

func capture():
	var g = fixture()
	g.reward(11)
	g.reward(3)
	g.flash.hide()
	var row = g.rows.filter(func(r):return r.position.z==-4).front()
	g.spawn_item(row,.21,1)
	g.car.build()
	g.car.tick((-7.8-g.car.node.position.z)/g.cfg.car_speed)
	for i in 45:
		g._process(.04)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://recoil%02d.png"%i)
	assert(g.furthest==5 and is_equal_approx(g.distance,3.6) and g.health.hp==1)
	g.free()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await capture()
	for fps in [30,60,120]:
		var g = fixture()
		g.stride_input(true)
		collide(g)
		assert(g.recoil.active and g.stride.queue.size()==1)
		g.advance(g.recoil.hold+.12)
		assert(g.feet[0].position.y>.2 and g.swing<0)
		g.stride_input(false)
		while g.recoil.active:
			g.advance(1.0/fps)
		assert(g.swing==0 and is_equal_approx(g.distance,3.6) and g.furthest==5)
		assert(g.stride.queue.is_empty() and g.last_charge>0)
		g.free()
	print("PASS buffered charge, knockback distance and peak score at 30/60/120 fps")
	for mode in ["bare","boots","fatal","track"]:
		var g = fixture()
		if mode!="fatal":
			g.reward(11)
			g.reward(3)
		if mode=="boots":
			g.reward(8)
		var row = g.rows.filter(func(r):return r.position.z==-4).front()
		if mode=="track":
			var carrier = g.ground.carrier(g.ground.sole,Vector2(.27,.46),100)
			carrier.amount = 100
			carrier.tint = Color("81442c")
			g.ground.touch(carrier,Vector3(.17,0,-3.6))
		else:
			g.spawn_item(row,0,0).global_position.z=-3.6
		collide(g)
		assert(g.recoil.active)
		g.stride_input(true)
		g.stride_input(false)
		g.advance(g.recoil.hold+g.cfg.push_time+.0001)
		assert(not g.recoil.active and is_equal_approx(g.distance,3.6))
		if mode=="boots":
			assert(g.health.hp==2 and g.shoes.saved_hits==1 and g.shoes.carriers[0].amount>0)
		elif mode=="fatal":
			assert(g.dead and g.health.hp==0 and g.swing<0)
		else:
			assert(g.health.hp==1 and not g.dead and g.swing==0)
			assert(g.shoes.bare[0].amount+g.shoes.bare[1].amount>0)
		g.free()
	print("PASS both soles, one damage, real track transfer, fatal before buffered launch, rain boots")
	for mode in ["off","equal","lighter","chase"]:
		var g = fixture()
		match mode:
			"off": g.cfg.push_on = false
			"equal": g.cfg.player_mass = 3
			"lighter": g.cfg.car_mass = .7
			"chase":
				g.cfg.sweeper_start = 0
				g.cfg.sweeper_gap = .55
		collide(g)
		if mode=="chase":
			g.advance(g.recoil.hold+.16)
			assert(g.dead and g.recoil.active and g.end_reason=="被扫地车追上了")
		else:
			assert(g.recoil.active and g.recoil.duration==0 and g.distance==5)
			g.advance(g.recoil.hold+.001)
			assert(not g.recoil.active and g.distance==5)
		g.free()
	print("PASS F1 disable, equal/lighter mass, midair sweeper capture")
	quit()
