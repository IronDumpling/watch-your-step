extends "res://tools/fall_test.gd"

func tap(g):
	g.stride_input(true)
	g.stride_input(false)

func fresh():
	var g = fixture()
	g.cfg.b_chain = 1
	g.cfg.sweeper_on = false
	return g

func frame(g,dt,angle=0.):
	var r = g.recovery
	if r.active and r.grade=="":
		g.journal.angles = [deg_to_rad(angle)]
	g.impact.tick(dt)
	g.movers.fx.fly(dt)
	g.advance(dt)

func cross(g,fps):
	g.journal.angles = [deg_to_rad(52.)]
	g.charge = 1.
	g.step()
	for i in fps:
		frame(g,1./fps)
		if g.recovery.active:
			break
	assert(g.recovery.active)

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if "--capture" in OS.get_cmdline_user_args():
		await demo()
		quit()
		return
	for fps in [30,60,120]:
		var g = fresh()
		cross(g,fps)
		var r = g.recovery
		var clocks = []
		for i in fps*4:
			if r.grade=="" and r.cued:
				tap(g)
				clocks.append(r.world)
			frame(g,1./fps)
			if not r.active:
				break
		assert(not r.active and r.number>=2 and clocks.size()==r.number and clocks[1]>clocks[0])
		assert(not g.fall.active() and not g.balance.unstable)
		var good = r.number
		g.free()
		g = fresh()
		cross(g,fps)
		r = g.recovery
		for i in fps*3:
			if r.duration-r.age<=g.cfg.b_exact:
				tap(g)
			frame(g,1./fps)
			if not r.active:
				break
		assert(not g.fall.active() and r.number<good)
		print("PASS ",fps," fps normal=",good," perfect=",r.number," end=",g.distance)
		g.free()
	var g = fresh()
	cross(g,60)
	for i in 35:
		tap(g)
		frame(g,1./60.)
	assert(g.fall.active() and g.recovery.grade=="early")
	g.free()
	g = fresh()
	cross(g,60)
	for i in 35:
		frame(g,1./60.)
	assert(g.fall.active() and g.balance.failures==1)
	g.free()
	g = fresh()
	g.slow_left = 3.
	cross(g,60)
	var r = g.recovery
	for i in 30:
		frame(g,1./60.,-25)
	assert(r.active)
	g.menu.open("pause")
	var age = r.age
	g._process(.1)
	assert(r.age==age)
	g.menu.hide()
	var point = g.target
	tap(g)
	frame(g,.016,45.)
	assert(point==g.target)
	print("PASS spam, timeout, clock, pause and locked direction")
	g.free()
	g = fresh()
	g.distance = 6.
	for j in 2:
		g.feet[j].position = g.jump_foot(Vector3(0,0,-6),j)
	g.pose(0)
	g.car.build()
	g.car.node.position.z = -9.
	g.car.next_z = -9.
	for i in 120:
		frame(g,1./60.)
		if g.recovery.active:
			break
	assert(g.recovery.active and g.recovery.axis.z>.95 and g.target.z>g.feet[1-g.side].position.z)
	for i in 60:
		frame(g,1./60.)
		if g.fall.active():
			break
	assert(g.fall.active() and g.fall.motion.kind==g.fall.motion.BACK)
	print("PASS incoming car produces backward step and back fall")
	g.free()
	g = fresh()
	cross(g,60)
	g.health.hp = 2
	r = g.recovery
	while not r.cued:
		frame(g,1./60.)
	var pickup = g.group(g,r.ideal)
	g.ground.register(pickup,100,Vector2(.15,.15),"mud",Color.WHITE)
	var locked = r.number
	tap(g)
	while r.active and r.number==locked:
		frame(g,1./60.)
	assert(g.health.hp==1 and not g.dead)
	g.free()
	g = fresh()
	cross(g,60)
	r = g.recovery
	while not r.cued:
		frame(g,1./60.)
	g.journal.replay = false
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	g._input(click)
	assert(r.grade=="")
	var key = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	g._input(key)
	assert(r.grade=="good")
	g.journal.replay = true
	while r.number==1 and r.active:
		frame(g,1./60.)
	assert(r.number==2 and r.grade=="")
	g.stride_input(true)
	assert(r.grade=="")
	g.stride_input(false)
	for i in 45:
		frame(g,1./60.)
	assert(g.fall.active() and g.stride.queue.is_empty())
	print("PASS contaminated recovery, Space press, held suppression and right-click ignored")
	g.free()
	g = fresh()
	cross(g,60)
	r = g.recovery
	frame(g,r.duration-r.window)
	assert(r.cued and absf(r.radius(g)-.45)<.001)
	frame(g,r.window-g.cfg.b_exact)
	assert(r.exact(g) and is_equal_approx(r.radius(g),.3915))
	frame(g,g.cfg.b_exact+.04)
	assert(r.active and not g.fall.active())
	tap(g)
	assert(r.grade=="perfect")
	frame(g,.016)
	assert(not g.fall.active())
	print("PASS ring alignment and 40ms grace")
	g.free()
	quit()

func demo():
	for scene in 2:
		var g = fresh()
		var r = g.recovery
		for foot in g.feet:
			foot.position.x -= .75
		g.pose(0)
		g.preview()
		for i in 90:
			if i==6:
				g.charge = 1.
				g.journal.angles = [deg_to_rad(52.)]
				g.step()
			if r.active and r.cued and scene==0 and (r.duration-r.age<=(.155 if r.number<3 else .06)):
				tap(g)
			frame(g,.032,(36. if r.number==1 else 25.))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://steady%03d.png"%(i+90*scene))
		if scene==0:
			g.panel.show()
			g.panel.filter_box.button_pressed = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://steady-panel.png")
		print("demo ",scene," ",r.number," ",r.result," ",g.fall.state)
		g.free()
