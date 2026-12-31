extends "res://tools/fall_test.gd"

func place(g,x,d):
	g.distance = d
	g.grow()
	g.ground.clean(func(_p):return true)
	for n in g.objects:
		n.hide()
	g.objects.clear()
	for i in 2:
		g.feet[i].position = g.jump_foot(Vector3(x,0,-d),i)
	g.pose(0)
	g.aim.hide()

func road_snap(name):
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+name+".png")

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for dir in [-1,1]:
		var g = fixture()
		place(g,1.15,70.5)
		var car = g.car
		car.build(dir,74,true)
		var a = g.movers.actors.back()
		var row = g.rows.filter(func(n):return n.position.z==-74).front()
		for i in 2:
			var p = Vector3(-dir*3.,0,-74+dir*(1-2*i)*car.TRACK)
			g.spawn_item(row,p.x,i*2).global_position = p
		var mid = car.RADIUS*(PI*.25-1.)
		car.tick((mid-car.progress)/g.cfg.car_speed)
		assert(is_equal_approx(car.node.rotation.y,dir*PI*.25))
		assert(car.tires[0].amount>0 and car.tires[2].amount>0)
		assert(car.tires[0].tint!=car.tires[2].tint)
		var pos = car.node.position
		var axis = car.axis_at(pos)
		assert(g.movers.sole_overlap(a,pos,pos+axis*1.35))
		assert(not g.movers.sole_overlap(a,pos,pos+axis.rotated(Vector3.UP,PI*.5)*1.1))
		var load_before = car.tires[0].amount
		g.stop_left = .75
		var forecast = g.movers.future(a,1.5)
		g.movers.advance_clock(.5,.5)
		assert(car.node.position==pos and load_before==car.tires[0].amount)
		g.radar.update(g,.2)
		assert(car.tires[0].amount==load_before and g.radar.marks.size()>0)
		if dir==1:
			g.stop_left = 0.
			car.tick(0.)
			await road_snap("corner")
			g.stop_left = .25
		g.movers.advance_clock(1.,1.)
		assert(car.node.position.distance_to(forecast)<.001 and absf(car.node.rotation.y)<.001)
		assert(g.ground.patches.any(func(p):return p.has("angle")))
		if dir==1:
			await road_snap("traces")
		g.movers.resolve_contact(a,car.node.position)
		g.movers.resolve_contact(a,pos)
		assert(g.movers.contacts==1 and g.movers.pending.size()==1 and not car.node)
		g.free()
	print("PASS both turn directions, capsule, separate tire loads, curved tracks, EMP forecast, reward once")
	var h = fixture()
	place(h,0,117.)
	var predicted = h.car.upcoming(1.)
	assert(predicted.turn and predicted.side==-1 and predicted.d==122)
	h.car.tick(.01)
	assert(h.car.turning and h.car.junction_d==122)
	h.free()
	for d in [60,108,132,204,300,348]:
		var g = fixture()
		place(g,-1.5 if g.road.divided(g.road.kind(g.cfg,d)) else 0.,d-.4)
		await road_snap("deck%d"%d)
		g.free()
	print("PASS automatic turn and regional decks")
	quit()
