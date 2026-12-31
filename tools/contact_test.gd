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
	g.ground.clean(func(_p): return true)
	for item in g.objects:
		item.hide()
	g.cfg.heart_chance = 0
	g.cfg.shoe_chance = 0
	g.distance = 5
	for foot in g.feet:
		foot.position.z = -5
	g.pose(0)
	return g

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var g = fixture()
	assert(g.canine.next_dog<g.walker.crossing-g.walker.lead())
	assert(g.walker.crossing-g.walker.lead()<g.traffic.next_crossing-g.traffic.lead())
	assert(g.canine.next_dog<g.single_bird.next_attack)
	var times = []
	for mass in [g.cfg.bird_mass,g.cfg.dog_mass,g.cfg.walker_mass,g.cfg.bike_mass,g.cfg.car_mass]:
		var impact = preload("res://scripts/player/recoil.gd").new()
		impact.contact(g.cfg,mass)
		var pause = impact.pending_hold
		impact.contact(g.cfg,mass)
		assert(pause==impact.pending_hold and pause>0)
		assert(times.is_empty() or (pause==times.back() if mass==g.cfg.dog_mass else pause>times.back()))
		times.append(pause)
		assert(impact.begin(g))
		assert((impact.duration>0)==(mass>g.cfg.player_mass))
		if mass==g.cfg.bike_mass:
			assert(g.distance+impact.destination.z>.1 and g.distance+impact.destination.z<.25)
	print("PASS first dog, walker, bike and impact pauses ",times)
	g.free()
	for dir in [-1,1]:
		g = fixture()
		g.canine.interrupt_dog()
		assert(g.canine.dog_dir!=0)
		g.canine.dog_dir = dir
		g.canine.next_dog = 5
		g.cfg.sweeper_on = false
		g.canine.tick(0)
		var dog = g.canine.dog
		assert(dog.position.x*dir<0 and absf(dog.position.x)>=g.side_edge()-.001)
		var row = g.rows.filter(func(r):return r.position.z==-8).front()
		g.spawn_item(row,-dir*1.25,2)
		g.canine.tick(g.canine.DOG_ENTRY)
		g.radar.update(g,.1)
		var predicted = g.radar.marks.filter(func(mark):return not mark[1])
		assert(not predicted.is_empty())
		var found = false
		for i in 500:
			if not g.canine.dog:
				break
			var p = g.canine.dog_future(.02)
			g.canine.tick(.02)
			assert(dog.position.is_equal_approx(p))
			for mark in predicted:
				var patch = g.ground.at(mark[0])
				if patch and not patch.round and patch.tint.is_equal_approx(g.ground.COLORS[2]):
					found = true
		assert(found and not g.canine.dog and dog.position.x*dir>=g.side_edge())
		assert(g.canine.dog_dir==0)
		g.free()
	print("PASS both crossings, edge entry/exit, radar, white paw transfer")
	for fps in [30,60,120]:
		g = fixture()
		g.cfg.first_item=0
		g.cfg.intro_span=0
		g.cfg.scan_unlock=100
		g.canine.next_dog=5
		g.canine.dog_dir=1
		g.canine.tick(0)
		g.canine.tick(g.canine.DOG_ENTRY+2./g.cfg.speed)
		var actor = g.movers.actors[0]
		g.movers.resolve_contact(actor,actor.node.position)
		g.movers.payout()
		assert(g.movers.contacts==1 and g.held==g.VACUUM and not g.canine.dog)
		assert(g.recoil.begin(g) and g.recoil.duration==0)
		g.stride_input(true)
		g.stride_input(false)
		while g.recoil.active:
			g.advance(1./fps)
		assert(g.swing==0 and g.distance==5 and g.stride.queue.is_empty())
		g.free()
	print("PASS cross-dog rewards and queued taps at 30/60/120 fps")
	quit()
