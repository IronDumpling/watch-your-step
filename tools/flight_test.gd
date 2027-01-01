extends "res://tools/balance_test.gd"

func flight():
	var g = fixture()
	g.health.capacity = 5
	g.health.hp = 5
	g.cfg.bird_long = 100
	g.cfg.flock_long = 100
	g.cfg.air_start = 0
	g.cfg.intro_thin = 0
	g.single_bird.next_attack = 0
	g.flock.next_at = 100000
	return g

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		var g = flight()
		var b = g.single_bird
		b.tick(0.)
		assert(b.longitudinal and g.cam.unproject_position(b.bird.position).y<0.)
		var locked = b.warning.position
		var predicted = g.movers.future(g.movers.actors.back(),g.cfg.flight)
		assert(predicted.is_equal_approx(locked+Vector3.UP*g.cfg.bird_height))
		g.body.position.x += 1.
		for i in fps*2:
			b.tick(1./fps)
		assert(not b.warning and g.ground.at(locked) and g.health.hp==5)
		assert(g.departing.front().v.z>0.)
		g.exits(10.)
		assert(g.departing.is_empty())
		g.free()
		g = flight()
		var f = g.flock
		f.next_at = 0
		f.tick(0.)
		assert(f.longitudinal and f.birds.size()==5 and f.strikes.size()==5)
		for a in g.movers.actors:
			assert(g.cam.unproject_position(a.node.position).y<0.)
			for strike in f.strikes:
				if a.node==strike.source:
					var release = g.movers.future(a,strike.time)
					assert(release.is_equal_approx(strike.p+Vector3.UP*g.cfg.flock_height))
					assert(strike.p.x> -1.5+.615 and -strike.p.z<=4.401)
		var later = f.strikes[4]
		var first = f.strikes[0]
		var predicted_bird = g.movers.future(g.movers.actors[0],.5)
		for i in fps/2:
			f.tick(1./fps)
		assert(first.source.position.distance_to(predicted_bird)<.001)
		assert(later.ring.visible)
		for s in f.strikes:
			assert((s.source.position-s.p).distance_to(first.source.position-first.p)<.001)
		g.movers.launch(g.movers.actors.filter(func(a):return a.node==later.source).front())
		assert(later.done)
		f.tick(first.time-f.age+.01)
		assert(first.drop.visible)
		g.movers.launch(g.movers.actors.filter(func(a):return a.node==first.source).front())
		for i in fps*5:
			f.tick(1./fps)
		assert(g.ground.at(first.p) and not g.ground.at(later.p))
		assert(not f.active and g.ground.patches.size()==4)
		g.exits(10.)
		assert(g.departing.is_empty())
		g.free()
		print("PASS locks, timing, flight, interruptions and exits ",fps)
	var g = flight()
	g.single_bird.tick(.3)
	g.movers.launch(g.movers.actors.back())
	assert(not g.single_bird.warning and not g.single_bird.bird)
	g.flock.fork_wave([Vector3(-1,0,-3),Vector3(-1,0,-5)],1,1.,0.)
	assert(not g.flock.longitudinal)
	g.free()
	g = flight()
	g.cfg.air_start = 70
	assert(not g.flock.Air.selected(g,"flock",69))
	assert(g.flock.Air.selected(g,"flock",70))
	g.cfg.flock_long = 0
	assert(not g.flock.Air.selected(g,"flock",70))
	assert(g.flock.Air.selected(g,"bird",70))
	g.free()
	print("PASS single interruption, scripted fork, independent route gates")
	for vertical in [0,100]:
		for narrow in [false,true]:
			g = flight()
			g.cfg.flock_long = vertical
			if narrow:
				g.cfg.narrow_start = 1
				g.cfg.road_shape = g.road.BRIDGE
			g.flock.next_at = 0.
			g.flock.tick(.22)
			var flock = g.flock
			assert(flock.birds.size()==5 and flock.strikes.size()==5)
			for i in 5:
				var s = flock.strikes[i]
				assert(g.road.contains(g.cfg,s.p))
				assert(s.source.position.distance_to(flock.strikes[0].source.position+s.p-flock.strikes[0].p)<.001)
				assert(flock.future(s.time-flock.age,flock.birds[i]).distance_to(s.p+Vector3.UP*g.cfg.flock_height)<.001)
			g.free()
	print("PASS matching bird and target layouts in all four routes")
	quit()
