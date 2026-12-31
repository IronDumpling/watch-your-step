extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	var cfg = g.cfg
	assert(cfg.first_item==15 and cfg.zone_length==100)
	assert(g.objects.size()==1 and g.objects[0].global_position.z==-15)
	assert(g.floor_items(Vector3(0,0,-14.25),false).is_empty())
	assert(g.floor_items(Vector3(0,0,-14.99),false)==g.objects)
	assert(g.floor_items(Vector3(0,0,-15),false).front().get_meta("kind")==6)
	g.distance = 14.99
	g.movers.collect({"paid":false})
	assert(g.movers.earned==1 and g.movers.pending.is_empty())
	g.target = Vector3(0,0,-14.99)
	g.feet[g.side].position = g.target
	g.land()
	assert(g.held==g.VACUUM)
	g.activate()
	assert(g.held==0 and g.vacuum_left>0 and g.journal.stats.use>0)
	g.journal.close_run(g,"fixture")
	g.distance = 25
	g.movers.collect({"paid":false})
	assert(g.movers.pending.size()==1)
	for d in [30,99.99,100,99,101,199,200,299,300,400,500,600,1000]:
		g.distance = d
		g.grow()
		g.hud.advance_ui(.1)
		assert(g.course.environment(d)==floori(d/100.0)%5)
		assert(g.hud.zone==(1 if d==99 else floori(d/100.0)))
		assert(not g.dead and g.next_row>d)
		await process_frame
	print("PASS pickup threshold, coin, HUD, recoil and infinite course through 1000 m")
	for settings in [[15,100],[30,60],[12,75],[100,100],[29,37],[1,30],[200,500]]:
		cfg.first_item = settings[0]
		cfg.zone_length = settings[1]
		for seed_id in 64:
			var c = preload("res://scripts/world/course.gd").new()
			c.rng.seed = seed_id
			var fixed = 0
			for start in range(0,1080,c.BLOCK):
				c.plan_block(g,start)
				assert(c.chapter(start)==floori(float(start)/cfg.zone_length))
				for d in c.plan:
					if d==cfg.first_item:
						assert(c.plan[d]==[[0.0,6]])
						fixed += 1
					for point in c.plan[d]:
						if point[1]>=3:
							assert(d==cfg.first_item or d>=c.random_start(cfg))
						else:
							assert(d>=cfg.first_pile and d%int(cfg.zone_length)<cfg.zone_length-cfg.zone_rest)
			assert(fixed==1)
	print("PASS 448 layouts, custom lengths, fixed vacuum, quiet finish and random unlock")
	g.free()
	quit()
