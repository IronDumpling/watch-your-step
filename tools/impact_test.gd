extends SceneTree

func _initialize():
	run.call_deferred()

func snap(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+label+".png")

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.pose(0)
	var fx = g.movers.fx
	g.car.build()
	var car = g.car.node
	assert(g.cam.unproject_position(car.position+Vector3.BACK*1.05).y<0)
	for row in g.rows:
		if row.position.z==-4:
			g.spawn_item(row,.54,0)
	g.car.tick((-1-g.car.node.position.z)/g.cfg.car_speed)
	var p = car.position+g.car.wheels[2].position
	assert(g.ground.at(p)!=null)
	assert(g.ground.at(car.position+g.car.wheels[0].position)==null)
	await snap("tread")
	g.target = car.position
	g.aim.hide()
	g.feet[g.side].position = g.target
	g.land()
	assert(not g.car.node and fx.flights.size()==1 and g.movers.earned==3)
	var count = g.ground.patches.size()
	g.car.tick(.5)
	assert(g.ground.patches.size()==count)
	g.hud.queue_redraw()
	fx.fly(.28)
	await snap("hit")
	fx.fly(.6)
	assert(fx.flights.is_empty())
	g.swing = .5
	assert(g.hud.trigger_eta(.5).ends_with("秒"))
	g.swing = -1
	assert(g.hud.trigger_eta(4).ends_with("米"))
	g.traffic.next_crossing = 1
	g.traffic.tick(0)
	g.traffic.travel_x = -.48
	g.traffic.tick(0)
	g.step()
	g.target = Vector3(.19,0,-1.45)
	while g.swing>=0 and not g.dead:
		g.advance(1.0/60)
	assert(not g.traffic.bike and g.movers.contacts==2 and fx.flights.size()==1)
	fx.fly(.28)
	await snap("bike_hit")
	fx.fly(.6)
	g.single_bird.next_attack = 0
	g.single_bird.tick(0)
	var bird = g.movers.actors.back()
	g.movers.launch(bird)
	assert(not g.single_bird.bird and not g.single_bird.warning)
	g.single_bird.next_attack = 0
	g.single_bird.tick(g.cfg.flight)
	g.movers.launch(g.movers.actors.back())
	assert(not g.single_bird.bird and g.single_bird.warning and g.single_bird.drop.visible)
	g.single_bird.warning.position.x += 1.5
	g.single_bird.tick(g.cfg.fall+.01)
	assert(not g.single_bird.warning and not g.ground.patches.is_empty())
	g.flock.start()
	var attack = g.flock.strikes[0]
	for a in g.movers.actors.duplicate():
		if a.node==attack.source:
			g.movers.launch(a)
	assert(attack.done and g.flock.birds.size()==4 and g.flock.strikes.size()==5)
	g.flock.tick(.1)
	g.flock.tick(g.cfg.flock_warning+5)
	g.exits(6)
	g.ground.clean(func(_p):return true)
	g.pose(0)
	g.sweeper.front = 0
	g.sweeper.build()
	g.sweeper.animate(0)
	g.dead = true
	g.end_reason = "被扫地车追上了"
	g.aim.hide()
	g.hud.hide()
	fx.launch_player()
	fx.fly(.41)
	assert(not g.menu.visible)
	await snap("caught")
	fx.fly(.55)
	assert(not g.menu.visible)
	await snap("sliding")
	fx.fly(.25)
	assert(g.menu.visible and g.menu.screen=="over")
	await create_timer(.28).timeout
	await snap("results")
	print("PASS front contact, launch, canceled bird strikes, delayed results")
	quit()
