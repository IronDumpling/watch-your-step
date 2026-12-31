extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	for from_results in [false,true]:
		set_meta("play_now",true)
		var g = load("res://Main.tscn").instantiate()
		root.add_child(g)
		current_scene = g
		g.journal.close_run(g,"fixture")
		g.journal.replay = true
		g.sound.muted = true
		g.pose(0)
		g.car.build()
		var car = g.car.node
		car.position = Vector3(.56,0,-3.65)
		g.canine.next_dog = 0
		g.canine.tick(0)
		g.canine.dog.position = Vector3(-1.21,0,-1.9)
		var tracked = [car,g.canine.dog]
		if from_results:
			g.traffic.next_crossing = 2
			g.traffic.tick(0)
			g.traffic.bike.position.x = -1.2
			g.movers.launch(g.movers.actors.back())
			g.movers.fx.fly(.16)
			tracked.append(g.movers.fx.flights.back().pivot)
			g.dead = true
			g.hud.hide()
		g.menu.open("over" if from_results else "pause")
		await create_timer(.32).timeout
		var initial = []
		for n in tracked:
			initial.append(n.basis)
		var zoom = g.cam.size
		g.menu.home()
		var last = 1.
		var samples = 0
		for i in 76:
			await process_frame
			if capture and not from_results:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://return%03d.png"%i)
			if not is_instance_valid(g):
				continue
			var factor = car.basis.x.length()/initial[0].x.length()
			assert(factor<=last+.0001)
			last = factor
			if i==13:
				assert(g.cam.size==zoom)
				for j in tracked.size():
					var n = tracked[j]
					var ratio = n.basis.x.length()/initial[j].x.length()
					assert(n.visible and ratio>.2 and ratio<.91)
					assert(n.basis.is_equal_approx(initial[j]*ratio))
			if factor>.1 and factor<.9:
				samples += 1
			if i==34:
				for n in tracked:
					assert(not n.visible)
		assert(samples>=10 and current_scene.menu.screen=="home")
		current_scene.free()
	print("PASS gradual return from pause and results, road and launched actors")
	quit()
