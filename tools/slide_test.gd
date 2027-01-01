extends "res://tools/fall_test.gd"

func down():
	var g = fixture()
	g.distance = 6.
	g.cfg.sweeper_on = false
	for i in 2:
		g.feet[i].position = g.jump_foot(Vector3(0,0,-6),i)
	g.pose(0)
	g.fall.request(0.)
	g.fall.begin(g)
	g.advance(g.fall.motion.duration+.01)
	assert(g.fall.waiting())
	return g

func car(g,dist):
	g.car.build()
	g.car.node.position.z = g.body.position.z-dist
	g.car.next_z = g.car.node.position.z

func bike(g):
	var road = g.rows.filter(func(r):return r.position.z==-6).front()
	g.traffic.build(road)
	g.traffic.travel_x = -2.3
	g.traffic.next_sample = -2.3
	g.traffic.bike.position = g.traffic.future(0.)

func push(g,v):
	var q = g.body.position-v.normalized()
	g.fall.slide.hit(g,{"half_length":0.,"mass":3.},q,g.body.position,v)

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	if "--capture" in OS.get_cmdline_user_args():
		await demo()
		quit()
		return
	for fps in [30,60,120]:
		var g = down()
		var f = g.fall
		g.health.hp = 2
		var n = g.group(g,Vector3(0,0,-5.41))
		g.ground.register(n,100,Vector2(.06,.04),"tiny",Color.WHITE)
		g.ground.register(g.group(g,Vector3(0,0,-5.1)),100,Vector2.ONE*.18,"mud",Color.WHITE)
		car(g,3.8)
		for i in 2*fps:
			g.advance(1./fps)
		assert(f.waiting() and g.movers.contacts==1 and not g.dead and g.health.hp==1)
		assert(absf(g.distance-4.086)<.01 and f.slide.chest[1].amount>0)
		assert(g.ground.patches.any(func(a):return a.has("event") and a.tint==Color.WHITE))
		print("PASS ",fps," fps car slide ",6.-g.distance," tiny stain, one damage, conserved trail")
		g.free()
	var g = down()
	bike(g)
	for i in 90:
		g.advance(1./60.)
	assert(g.movers.contacts==1 and g.fall.waiting() and g.fall.center.x<-.7)
	print("PASS bike x=",g.fall.center.x)
	g.free()
	g = down()
	g.slow_left = 3.
	car(g,2.8)
	for i in 120:
		g.advance(1./60.)
	assert(g.movers.contacts==1 and g.distance>5.5)
	print("PASS bullet time travel ",6.-g.distance)
	g.free()
	g = down()
	g.stop_left = 2.
	car(g,1.4)
	g.advance(.02)
	assert(g.movers.contacts==1 and g.fall.waiting() and g.distance==6.)
	g.free()
	g = down()
	g.journal.angles = [0.]
	g.stride_input(true)
	g.stride_input(false)
	g.advance(.25)
	g.advance(.14)
	assert(g.fall.state==g.fall.RISE)
	push(g,Vector3.BACK*3.6)
	for i in 60:
		g.advance(1./60.)
	assert(g.fall.waiting() and g.fall.marker.visible)
	print("PASS EMP idle car, heavy hit during rise returns to palms")
	g.free()
	g = down()
	g.journal.angles = [0.]
	g.stride_input(true)
	push(g,Vector3(3.,0,2.))
	g.stride_input(false)
	for i in 120:
		g.advance(1./60.)
	assert(g.fall.center.x>0 and not g.fall.active() and g.stride.queue.is_empty())
	g.free()
	g = down()
	g.cfg.narrow_start = 5
	g.cfg.b_limit = 5.
	g.cfg.b_lock = .44
	for i in 29:
		push(g,Vector3.RIGHT*3.)
		g.advance(1./60.)
	assert(g.fall.waiting() and is_equal_approx(g.fall.center.x,.5))
	print("PASS queued crawl, diagonal movement, repeated hits and road edge")
	g.free()
	g = down()
	g.cfg.sweeper_on = true
	g.cfg.sweeper_start = 0.
	g.cfg.sweeper_gap = .4
	push(g,Vector3.BACK*3.)
	for i in 30:
		g.advance(1./60.)
		if g.dead:
			break
	assert(g.dead and g.end_reason.contains("扫地车"))
	print("PASS pursuit interrupts slide")
	g.free()
	g = down()
	var c = g.cfg
	var s = g.fall.slide
	var axis = Vector3.RIGHT
	assert(s.impulse(c,c.dog_mass,axis*c.speed,axis).length()<c.b_min_hit)
	assert(s.impulse(c,c.walker_mass,axis*c.walker_speed,axis).length()>c.b_min_hit)
	assert(s.impulse(c,3.,-axis,axis).is_zero_approx())
	assert(s.impulse(c,1.,axis,axis).length()<s.impulse(c,3.,axis,axis).length())
	assert(s.impulse(c,1.,axis,axis).length()<s.impulse(c,1.,axis*2.,axis).length())
	g.cfg.b_slide = 0
	car(g,2.7)
	for i in 30:
		g.advance(1./60.)
	assert(g.movers.contacts==1 and g.fall.waiting() and g.distance==6.)
	g.free()
	g = down()
	g.journal.angles = [0.]
	g.stride_input(true)
	for i in 47:
		g.advance(1./60.)
	g.stride_input(false)
	car(g,2.43)
	g.stop_left = 2.
	for i in 10:
		g.advance(1./60.)
	assert(g.movers.contacts==1 and g.fall.state==g.fall.SLIDE and g.fall.slide.heading.z>0.)
	print("PASS mass, speed, dog, walker, off switch and crawl into EMP vehicle")
	g.free()
	g = down()
	g.fall.request(0.)
	g.fall.begin(g)
	push(g,Vector3.LEFT*3.)
	assert(g.fall.state==g.fall.DROP)
	g.advance(g.fall.motion.duration+.01)
	assert(g.fall.state==g.fall.SLIDE)
	var before = g.fall.center
	g.menu.open("pause")
	g._process(.3)
	assert(g.fall.center==before)
	g.menu.hide()
	g.health.hp = 1
	g.ground.register(g.group(g,before+Vector3(-.52,0,-.48)),100,Vector2.ONE*.09,"mud",Color.WHITE)
	for i in 60:
		g.advance(1./60.)
		if g.dead:
			break
	assert(g.dead and g.end_reason=="mud")
	print("PASS queued drop impact, pause, fatal palm contact")
	g.free()
	quit()

func demo():
	for scene in 2:
		var g = down()
		g.health.hp = 2
		if scene==0:
			bike(g)
		else:
			car(g,4.8)
			var road = g.rows.filter(func(r):return r.position.z==-5).front()
			g.spawn_item(road,-.22,0)
		for i in 65:
			g._process(.032)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://slide%03d.png"%(i+65*scene))
		if scene==1:
			g.panel.show()
			g.panel.filter_box.button_pressed = true
			assert(g.panel.inputs.b_slide.get_parent().visible and g.panel.balance_stats.text.contains("位移"))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://slide-panel.png")
		print("demo ",scene," ",g.fall.slide.last_hit," ",g.health.hp)
		g.free()
