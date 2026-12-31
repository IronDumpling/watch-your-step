extends SceneTree

func _initialize():
	run.call_deferred()

func measure(node,expected):
	var bounds = AABB()
	var first = true
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible:
			continue
		var tx = node.global_transform.affine_inverse()*mesh.global_transform
		for vertex in mesh.mesh.get_faces():
			var p = tx*vertex
			if first:
				bounds = AABB(p,Vector3.ZERO)
				first = false
			bounds = bounds.expand(p)
	print(node.name," ",bounds.size," vs ",expected)
	return (bounds.size-expected).abs().length()<.09

func fixture():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	g.journal.replay = true
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	for obj in g.objects:
		obj.hide()
	g.objects.clear()
	g.pose(0)
	g.aim.hide()
	g.hud.hide()
	return g

func check_clearance(g):
	# A one-metre player envelope must fit on both sides of a narrowing.
	var d = g.cfg.narrow_start
	for side in [-1,1]:
		for step in 41:
			var p = g.keep_inside(Vector3(side*1.5,0,-d+1.5-step*.05))
			for dz in [-.499,0,.499]:
				assert(absf(p.x)+.5<=g.width_at(-p.z+dz)*.5+.00001)
			for i in 2:
				assert(absf(g.jump_foot(p,i).x)+.15<=g.width_at(-p.z)*.5)
	var car = g.car
	assert(is_equal_approx(absf(car.wheels[0].position.x-car.wheels[2].position.x),1.23))
	for wheel in car.wheels:
		assert(absf(wheel.position.x)+g.cfg.smear*.5<=g.cfg.narrow_width*.5)
		assert(is_equal_approx(wheel.position.y,wheel.get_child(0).mesh.top_radius))
	var actor = g.movers.actors.back()
	assert(g.movers.sole_overlap(actor,Vector3.ZERO,Vector3(0,0,1.49)))
	assert(not g.movers.sole_overlap(actor,Vector3.ZERO,Vector3(0,0,1.51)))
	var rotated = Basis(Vector3.UP,PI*.5)*g.art.CAR
	assert(g.art.CAR.x<=g.cfg.narrow_width and absf(rotated.x)>g.cfg.narrow_width)
	assert(Vector2(g.art.CAR.x,g.art.CAR.z).length()<g.cfg.width)
	assert(g.cfg.bird_height-g.cfg.bird_thickness*.5>g.body.position.y+g.crown_height)
	assert(g.cfg.bird_height-g.cfg.bird_thickness*.5<g.body.position.y+g.crown_height+g.cfg.stilt_lift)
	print("PASS narrow entry, rotation clearance, wheelbase contacts, car ends and flight clearance")

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var g = fixture()
	g.canine.next_dog = 0
	g.canine.dog_dir = 1
	g.cfg.dog_ahead = 2.22
	g.canine.tick(0)
	g.walker.crossing = 4.65
	g.walker.build()
	g.single_bird.next_attack = 0
	g.single_bird.tick(0)
	var ok = measure(g.canine.dog,g.art.DOG)
	ok = measure(g.walker.actor,g.art.WALKER) and ok
	ok = measure(g.single_bird.bird,Vector3(g.art.GULL.z,g.art.GULL.y,g.art.GULL.x)) and ok
	g.walker.progress = 2.16
	g.canine.dog_entry = 0
	g.canine.dog.position = g.canine.dog_route_start()
	g.single_bird.clock = 1.22
	g.cfg.flight = 2.88
	g.single_bird.warning.position.z = -1.43
	g.single_bird.bird.position.z = -1.43
	g.single_bird.warning.hide()
	if capture:
		for i in 60:
			g.canine.tick(.04)
			g.walker.tick(.04)
			g.single_bird.tick(.027)
			g.exits(.027)
			g.hero.tick(.04)
			g.pose(0)
			await snap(i)
	g.free()
	g = fixture()
	g.traffic.next_crossing = 3
	g.traffic.tick(0)
	ok = measure(g.traffic.bike,Vector3(g.art.BIKE.z,g.art.BIKE.y,g.art.BIKE.x)) and ok
	g.traffic.travel_x = -3.6
	if capture:
		for i in 60:
			g.traffic.tick(.04)
			g.hero.tick(.04)
			g.pose(0)
			await snap(i+60)
	g.free()
	g = fixture()
	g.car.build()
	check_clearance(g)
	ok = measure(g.car.node,g.art.CAR) and ok
	g.sweeper.build()
	g.sweeper.gap = 5.
	g.sweeper.front = g.cfg.narrow_start+1.
	g.sweeper.animate(0)
	ok = measure(g.sweeper.vehicle,g.art.TRUCK) and ok
	g.sweeper.front = -1.55
	g.sweeper.gap = 1.55
	g.sweeper.speed = .7
	g.sweeper.animate(0)
	assert(is_equal_approx(g.sweeper.span,4.))
	g.car.tick((-5.6-g.car.node.position.z)/g.cfg.car_speed)
	if capture:
		for i in 60:
			if i==18:
				g.stop_left = 1.
			g.stop_left = maxf(0,g.stop_left-.04)
			var dt = .016 if g.stop_left<=0 else 0.
			g.car.tick(dt)
			g.sweeper.animate(dt)
			g.movers.fx.electricity(.04)
			g.hero.tick(.04)
			g.pose(0)
			g.cam.size = 8.9
			g.cam.position.z = 7.05
			await snap(i+120)
	g.free()
	if not ok:
		quit(1)
		return
	print("PASS moving model envelopes")
	quit()

func snap(i):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://art06%03d.png"%i)
