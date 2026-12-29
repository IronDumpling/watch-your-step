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
		g.next_dog = 0
		g.run_dog(0)
		var dog = g.dog
		assert(outside(g,dog))
		for i in 190:
			g.run_dog(.02)
		assert(not outside(g,dog))
		g.retire_dog()
		assert(not g.movers.landing(dog.position))
		g.next_attack = 0
		g.aerial(0)
		var bird = g.bird
		assert(outside(g,bird))
		g.aerial(g.cfg.flight)
		assert(absf(bird.position.x-g.warning.position.x)<.001)
		g.aerial(g.cfg.fall+.01)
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
