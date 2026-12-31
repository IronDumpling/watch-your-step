extends SceneTree

func _initialize():
	run.call_deferred()

func outside(g,node):
	return not g.get_viewport().get_visible_rect().has_point(g.cam.unproject_position(node.position))

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	g.journal.close_run(g,"fixture")
	for size in [Vector2i(1280,720),Vector2i(1680,720),Vector2i(720,1280)]:
		root.content_scale_size = size
		root.size = size
		await process_frame
		var zoom = 7.0 if size.x==1280 else 11.25
		g.cam.size = zoom
		var b = g.traffic
		var w = g.walker
		b.next_crossing = 2
		w.crossing = 3
		b.tick(0)
		w.tick(0)
		var bike = b.bike
		var actor = w.actor
		assert(outside(g,bike) and outside(g,actor))
		var saw_bike = false
		var saw_actor = false
		for i in 900:
			if b.bike:
				b.tick(.02)
				saw_bike = saw_bike or not outside(g,bike)
			if w.actor:
				w.tick(.02)
				saw_actor = saw_actor or not outside(g,actor)
		assert(saw_bike and saw_actor and not w.actor and not b.bike)
		assert(outside(g,bike) and outside(g,actor))
		g.canine.next_dog = 0
		g.canine.tick(0)
		var dog = g.canine.dog
		var dog_dir = g.canine.dog_dir
		assert(outside(g,dog))
		for i in 190:
			g.canine.tick(.02)
		assert(not outside(g,dog))
		g.car.build()
		var car = g.car.node
		assert(g.cam.unproject_position(car.position+Vector3.BACK*1.05).y<0)
		var seen = false
		for i in 1200:
			if g.canine.dog:
				g.canine.tick(.02)
				if not g.canine.dog:
					if dog_dir:
						assert(outside(g,dog) and dog.position.x*dog_dir>=g.side_edge())
					else:
						assert(g.below_screen(dog,.62,1.14))
			if g.car.node:
				g.car.tick(.02)
				seen = seen or not outside(g,car)
				if not g.car.node:
					assert(g.below_screen(car,1.1,1.14))
			if not g.canine.dog and not g.car.node:
				break
		assert(seen and not g.canine.dog and not g.car.node)
		assert(not g.movers.landing(dog.position))
		g.single_bird.next_attack = 0
		g.single_bird.tick(0)
		var bird = g.single_bird.bird
		assert(outside(g,bird))
		g.single_bird.tick(g.cfg.flight)
		assert(absf(bird.position.x-g.single_bird.warning.position.x)<.001)
		g.single_bird.tick(g.cfg.fall+.01)
		g.flock.start()
		var flock = g.flock.birds.duplicate()
		for b2 in flock:
			assert(outside(g,b2.node))
		g.flock.tick(g.cfg.flock_warning+5)
		for i in 600:
			g.exits(.02)
		assert(g.departing.is_empty() and outside(g,bird) and outside(g,dog))
		for b2 in flock:
			assert(outside(g,b2.node))
		print("PASS edges zoom=",zoom," viewport=",root.get_visible_rect().size)
		await process_frame
	quit()
