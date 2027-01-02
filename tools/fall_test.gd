extends SceneTree

func _initialize():
	run.call_deferred()

func fixture():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.cfg.b_chain = 0
	g.journal.close_run(g,"fixture")
	g.journal.replay = true
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	for n in g.objects:
		n.hide()
	g.objects.clear()
	g.pose(0)
	return g

func stride(g,fps,angle,charge=1.):
	g.journal.angles = [deg_to_rad(angle)]
	g.charge = charge
	g.step()
	var predicted = g.balance.preview.get("risk",0.)
	for i in fps:
		g.advance(1./fps)
		if g.swing<0:
			break
	assert(g.swing<0 and not g.dead)
	if g.cfg.b_mode>0:
		assert(is_equal_approx(predicted,g.balance.last.risk))

func fail_step(g,fps):
	stride(g,fps,-55.)
	assert(g.balance.unstable)
	stride(g,fps,55.) # Reverse sharply even in the body-relative frame.
	assert(g.fall.active())

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if "--capture" in OS.get_cmdline_user_args():
		await capture()
		quit()
		return
	for fps in [30,60,120]:
		var g = fixture()
		fail_step(g,fps)
		var d = g.distance
		for i in fps:
			g.advance(1./fps)
		assert(g.fall.waiting() and g.fall.marker.visible and g.distance==d)
		g.journal.angles = [deg_to_rad(30.)]
		g.stride_input(true)
		for i in int(fps*.25):
			g.advance(1./fps)
		g.stride_input(false)
		assert(g.fall.state in [g.fall.TURN,g.fall.CRAWL])
		for i in fps*2:
			g.advance(1./fps)
			if g.fall.state==g.fall.CRAWL:
				var f = g.fall
				var hand = f.lead if f.planted else 1-f.lead
				var anchors = f.points if f.planted else f.from_points
				var palm = g.hero.arms[hand][1].get_node("Palm").global_position
				assert(palm.distance_to(anchors[hand]+Vector3.UP*.075)<.001)
				var knee = g.hero.knees[1-hand][2].position
				assert(knee.distance_to(anchors[3-hand]+Vector3.UP*.093)<.001)
		assert(g.distance>d and g.distance<=d+.651 and not g.fall.active() and not g.balance.unstable)
		assert(not g.dead and g.aim.visible and g.swing<0)
		stride(g,fps,0.)
		print("PASS ",fps," fps controlled crawl, stand, next step")
		g.free()
	var g = fixture()
	fail_step(g,60)
	# Both taps arrive during the drop. Only the crawl should launch.
	g.journal.angles = [0.]
	for i in 2:
		g.stride_input(true)
		g.stride_input(false)
	assert(g.stride.queue.size()==1)
	for i in 130:
		g.advance(1./60)
	assert(not g.fall.active() and g.stride.queue.is_empty() and g.journal.angles.is_empty())
	assert(g.swing<0 and g.charge<0)
	print("PASS buffered crawl without an extra standing step")
	g.free()
	g = fixture()
	g.health.hp = 2
	fail_step(g,60)
	var n = g.group(g,g.fall.center+Vector3.FORWARD*.3)
	var patch = g.ground.register(n,100,Vector2.ONE*1.3,"mud",Color.WHITE)
	g.advance(g.fall.motion.duration+.01)
	assert(g.health.hp==1 and not g.dead)
	var left = patch.amount
	g.advance(.25)
	assert(patch.amount==left and left<100)
	g.journal.angles = [0.]
	g.stride_input(true)
	g.stride_input(false)
	g.advance(.3)
	assert(not g.dead)
	print("PASS hand and knee transfer, single damage, stationary contact")
	g.free()
	g = fixture()
	g.cfg.b_intro = 15.
	stride(g,60,-55.)
	stride(g,60,55.)
	assert(not g.fall.active() and g.balance.last.result=="would_fall")
	g.free()
	g = fixture()
	g.reward(8)
	fail_step(g,60)
	var wear = g.shoes.remaining
	# Force a palm-first landing for this rain-boot protection check.
	g.fall.motion.kind = g.fall.motion.FRONT
	var hand = g.fall.points[0]
	g.ground.register(g.group(g,hand),40,Vector2.ONE*.12,"mud",Color.WHITE)
	g.advance(g.fall.motion.duration+.01)
	assert(g.dead and g.shoes.remaining==wear)
	print("PASS grace distance, unprotected hands with rain boots")
	g.free()
	g = fixture()
	g.reward(8)
	stride(g,60,-55.)
	g.journal.angles = [deg_to_rad(55.)]
	g.charge = 1.
	g.step()
	g.ground.register(g.group(g,g.target),120,Vector2.ONE*2.,"mud",Color.WHITE)
	for i in 68:
		g.advance(1./60)
	assert(not g.dead and g.fall.waiting() and g.fall.spent)
	g.cfg.sweeper_on = 1
	g.cfg.sweeper_start = 0
	g.cfg.sweeper_gap = .01
	g.advance(.1)
	g.advance(.2)
	assert(g.dead and not g.fall.marker.visible and g.end_reason.contains("扫地车"))
	print("PASS single shield use, chase interrupts waiting")
	g.free()
	g = fixture()
	g.reward(4)
	stride(g,60,-36.)
	stride(g,60,36.)
	assert(g.fall.active())
	g.advance(g.fall.motion.duration+.01)
	wear = g.shoes.remaining
	assert(g.shoes.lift==0.)
	g.journal.angles = [0.]
	g.stride_input(true)
	for i in 180:
		g.advance(1./60.)
	assert(g.shoes.lift>0. and g.shoes.remaining==wear and not g.fall.active())
	print("PASS stilt height, full charge and no extra wear")
	g.free()
	g = fixture()
	fail_step(g,60)
	g.advance(g.fall.motion.duration+.01)
	g.menu.open("pause")
	var age = g.fall.age
	g._process(.35)
	assert(g.fall.age==age)
	g.menu.hide()
	g.cfg.width = 2
	g.fall.center = Vector3(.49,0,-g.distance)
	g.journal.angles = [deg_to_rad(55.)]
	g.charge = 1.
	g.step()
	assert(g.fall.goal.x<=.5 and g.fall.goal.distance_to(g.fall.center)<=g.cfg.b_max+.001)
	for p in g.fall.points:
		assert(absf(p.x)<1.)
	print("PASS pause and narrow-road contact bounds")
	g.free()
	quit()

var demo_angle = 0.

func capture():
	var g = fixture()
	for i in 123:
		if i in [4,36,80]:
			g.stride_input(true)
		if i in [25,57,95]:
			g.journal.angles = [deg_to_rad(-55. if i==25 else (-25. if i==57 else 35.))]
			g.stride_input(false)
		if g.swing<0 and not g.fall.active():
			var angle = deg_to_rad(-55. if i<25 else (-25. if i<57 else 0.))
			demo_angle = angle
		g.impact.tick(.04)
		g.advance(.04)
		if g.swing<0 and not g.fall.active():
			var base = g.feet[1-g.side].position
			g.target = g.keep_inside(base+Vector3(sin(demo_angle),0,-cos(demo_angle))*lerpf(g.cfg.min_step,g.reach(),maxf(0,g.charge)))
			g.balance.predict(g,base,g.target,false)
			g.update_marker()
		if g.fall.waiting():
			g.fall.preview(g,deg_to_rad(35.))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://fall%03d.png"%i)
	print("capture complete ",g.balance.failures)
	g.free()
