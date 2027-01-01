extends "res://tools/balance_test.gd"

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		for kind in ["walker","bike"]:
			var g = fixture()
			g.cfg.long_start = 0
			g.cfg[kind+"_long"] = 100
			var c = g.walker if kind=="walker" else g.traffic
			g.walker.crossing = 3
			g.traffic.next_crossing = 3
			c.tick(0.)
			assert(c.route.longitudinal)
			var a = g.movers.actors.back()
			var start = a.node.position
			var future = c.future(1.)
			assert(start.z<future.z and start.z< -4.)
			var p = Vector3(start.x,0,-3.)
			var row = g.rows.filter(func(r):return r.position.z==-3.).front()
			g.spawn_item(row,p.x,2)
			for i in fps:
				c.tick(1./fps)
			assert(a.node.position.distance_to(future)<.001)
			g.radar.crossing(g)
			assert(g.radar.contacts.size()>0)
			for i in fps*15:
				c.tick(1./fps)
				if (not g.walker.actor and not g.traffic.bike):
					break
			assert(not g.walker.actor and not g.traffic.bike)
			var marks = g.ground.patches.filter(func(m):return not m.round)
			assert(marks.size()>0 and marks[0].tint==Color("fffefa"))
			if kind=="bike":
				assert(is_equal_approx(marks[0].size.y,g.ground.WHEEL_STEP))
			print("PASS ",kind," ",fps," prints ",marks.size())
			g.free()
		var g = fixture()
		var h = g.canine
		g.cfg.hare_start = 0
		g.cfg.hare_rate = 100
		h.next_dog = 0
		h.plan_dog()
		h.dog_dir = -1
		h.tick(0.)
		g.radar.paws(g)
		var births = g.radar.contacts.filter(func(e):return e[2]==null)
		assert(h.clusters==4 and births.size()==h.clusters)
		for i in fps*3:
			h.tick(1./fps)
		var patches = g.ground.patches.filter(func(m):return m.node.has_meta("pellets"))
		assert(patches.size()==4)
		var units = 0
		for i in patches.size():
			var patch = patches[i]
			units += patch.initial
			var p = patch.node.global_position
			assert(p.distance_to(births[i][1])<.001)
			assert(patch.node.get_child_count()>=g.cfg.hare_grains)
			assert(g.ground.at(p) and not g.ground.at(p+Vector3.RIGHT*.25))
		assert(units==g.cfg.hare_load)
		print("PASS scatter ",fps," ",units)
		g.free()
	var g = fixture()
	var route = g.walker.route
	for k in [g.road.FORK,g.road.LEFT,g.road.RIGHT,g.road.BRIDGE,g.road.UNEVEN]:
		g.cfg.road_shape = k
		for x in [-1.5,0.,1.5]:
			for i in range(-100,200):
				var z = -g.cfg.narrow_start+i*.05
				var p = route.point(g.cfg,x,z)
				assert(g.road.contains(g.cfg,p))
				assert(g.road.contains(g.cfg,p+Vector3.RIGHT*.4))
				assert(g.road.contains(g.cfg,p-Vector3.RIGHT*.4))
	print("PASS narrow decks")
	g.cfg.road_shape = 0
	g.cfg.hare_rate = 100
	g.cfg.hare_start = 0
	var h = g.canine
	h.next_dog = 0
	h.plan_dog()
	h.dog_dir = 0
	h.dog_x = 0
	h.tick(0)
	h.tick(h.DOG_ENTRY+(h.dog_trail+.1)/h.speed())
	assert(h.emitted==1)
	var actor = g.movers.actors.back()
	g.movers.resolve_contact(actor,h.dog.position,-1.,null,true)
	h.tick(2.)
	assert(not h.dog and g.ground.patches.filter(func(m):return m.node.has_meta("pellets")).size()==1)
	print("PASS interrupted trail")
	g.cfg.bike_long = 100
	assert(not route.selected(g,"bike",20))
	assert(route.selected(g,"bike",60))
	g.cfg.bike_long = 0
	assert(not route.selected(g,"bike",60))
	g.cfg.walker_long = 100
	assert(route.selected(g,"walker",60))
	print("PASS route gates")
	g.free()
	quit()
