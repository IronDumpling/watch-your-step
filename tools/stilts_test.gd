extends SceneTree

func _initialize():
	run.call_deferred()

func fixture():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.objects.clear()
	g.cfg.heart_chance = 0
	g.cfg.shoe_chance = 0
	g.pose(0)
	return g

func flight(shoe,height,elevation,expected,fps):
	var g = fixture()
	if shoe:
		g.reward(shoe)
	for foot in g.feet:
		foot.position.y = elevation
	g.advance(.4)
	g.cfg.bird_height = height
	g.single_bird.next_attack = 0
	g.single_bird.tick(0)
	var a = g.movers.actors.front()
	var start = g.cfg.flight-.18
	g.advance(start)
	g.target = Vector3(0,elevation,-.45)
	g.charge = 0
	# The marker predicts releasing now, whereas the actual trial stands still.
	assert(g.movers.fx.targeted(a)==(shoe==9))
	g.charge = -1
	for i in ceili(.35*fps):
		g.advance(1.0/fps)
	assert(g.movers.earned==0)
	if expected:
		assert(a.paid and not a.strike and g.movers.contacts==1)
	assert((g.movers.fx.flights.size()==1)==expected)
	g.free()
	return true

func stationary(_t,node):
	return node.position

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		for args in [[0,2.8,0,false],[0,2.4,0,true],[0,2.8,.8,true],[8,2.4,0,true],[4,2.8,0,true],[4,3.65,0,false],[9,2.8,0,false]]:
			if not flight(args[0],args[1],args[2],args[3],fps):
				quit(1)
				return
	print("PASS real birds and markers at 30/60/120 fps: bare, elevated, boots, stilts, standing springs")
	var g = fixture()
	# No air or shoe flags: contact depends only on volumes and support height.
	var probe = g.group(g,Vector3(0,3.4,0))
	var a = g.movers.register(probe,"test",.2,-.1,.1,stationary.bind(probe))
	g.advance(.02)
	assert(g.movers.earned==0)
	probe.position.y = 2.4
	probe.position.x = .55
	g.advance(.02)
	assert(g.movers.earned==0)
	probe.position.x = .42
	g.advance(.02)
	assert(g.movers.contacts==1)
	var source = g.rows.filter(func(r):return r.position.z==-2).front()
	g.spawn_item(source,0,0)
	var pad = g.group(g,Vector3(0,.6,-2))
	var mover = g.movers.register(pad,"pad",.2,-.1,.1,stationary.bind(pad))
	g.advance(.02)
	assert(mover.carrier.amount==0)
	pad.position.y = .1
	g.advance(.02)
	assert(mover.carrier.amount>0)
	g.free()
	print("PASS generic volume, horizontal miss, airborne and grounded carrier")
	g = fixture()
	g.cfg.boot_unlock = 90
	g.cfg.shoe_chance = 1
	for pool in [g.course,g.rewards.bonus_pool]:
		pool.last_shoe = -1000
		assert(pool.reward(g.cfg,44)!=4)
		assert(pool.reward(g.cfg,45)==4)
	g.cfg.shoe_chance = 0
	var row = g.rows.filter(func(r):return r.position.z==-15).front()
	g.spawn_item(row,0,4)
	g.target = Vector3(0,0,-15)
	g.feet[g.side].position = g.target
	g.land()
	assert(g.shoes.kind==4 and g.shoes.remaining==15 and is_equal_approx(g.reach(),2.1))
	assert(g.hud.pickups.back().dest==g.hud.SHOE_SLOT)
	g.advance(.14)
	assert(g.shoes.lift>0 and g.shoes.lift<.85)
	g.advance(.2)
	assert(is_equal_approx(g.body.position.y,1.74))
	g.shoes.land(0,Vector3.ZERO)
	assert(g.shoes.remaining==14)
	g.reward(4)
	assert(g.shoes.remaining==15)
	g.spawn_item(row,0,0)
	var mass = g.ground.patches.back().amount
	g.shoes.land(1,g.target)
	assert(g.shoes.kind==0 and g.health.hp==1 and g.ground.patches.back().amount<mass)
	g.advance(.25)
	assert(g.shoes.lift==0 and is_equal_approx(g.reach(),g.cfg.max_step))
	g.reward(4)
	g.advance(.4)
	for i in 15:
		g.shoes.land(i%2,Vector3.ZERO)
	assert(g.shoes.kind==0)
	g.advance(.24)
	assert(is_equal_approx(g.body.position.y,.89))
	g.free()
	g = fixture()
	g.reward(4)
	g.advance(g.cfg.stilt_rise)
	g.shoes.remaining = 1
	g.journal.replay = true
	g.journal.angles = [0.]
	var back = g.feet[1-g.side].position
	g.stride_input(true)
	g.advance(g.stride.charge_duration(g))
	g.stride_input(false)
	g.advance(g.stride_duration()+.001)
	var front = g.feet[1-g.side].position
	assert(g.shoes.kind==0 and is_equal_approx(front.distance_to(back),2.1))
	assert(is_equal_approx(g.reach(),1.4))
	for i in 16:
		g.advance(1./60)
		assert(g.feet[1-g.side].position==front and g.feet[g.side].position==back)
	assert(is_zero_approx(g.shoes.lift))
	g.journal.angles = [0.]
	g.stride_input(true)
	g.stride_input(false)
	g.advance(.3)
	assert(is_equal_approx(g.feet[1-g.side].position.distance_to(front),g.cfg.min_step))
	g.free()
	print("PASS stilt expiry after full reach, no sliding, normal next step")
	print("PASS both pools, stilt pickup, rise, stride, wear, refresh, transfer, detachment, descent")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await capture()
	quit()

func capture():
	var g = fixture()
	g.reward(4,Vector2(640,485))
	g.single_bird.next_attack = 0
	g.journal.replay = true
	g.journal.angles = [0.0]
	for i in 57:
		if i==10 or i==12:
			g.stride_input(i==10)
		g._process(.04)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://stilts%02d.png"%i)
	assert(g.movers.contacts==1)
	g.free()
