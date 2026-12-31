extends SceneTree

# Controlled exposure, not player win rates. Use a fresh user directory.
func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	for speed in [1.,2.,2.5]:
		var g = load("res://Main.tscn").instantiate()
		g.journal.run_seed = 407
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--seed="):
				g.journal.run_seed = int(arg.trim_prefix("--seed="))
		root.add_child(g)
		g.set_process(false)
		g.sound.muted = true
		var totals = {}
		var seen = {}
		var last = -10.
		var dt = .05
		for i in range(1,roundi(500./speed/dt)+1):
			g.distance = speed*dt*i
			g.body.position.z = -g.distance
			g.sweeper.camera_blend = 1.
			g.follow_player()
			g.grow()
			g.movers.begin_frame()
			g.movers.advance_clock(dt,dt)
			g.exits(dt)
			g.canine.tick(dt)
			g.single_bird.tick(dt)
			var near = []
			for a in g.movers.actors:
				var id = a.node.get_instance_id()
				var label = a.label
				if label=="汽车" and g.car.side:
					label = "转弯车" if g.car.get("turning") else "横穿车"
				if not seen.has(id):
					seen[id] = true
					totals[label] = totals.get(label,0)+1
				var p = a.node.position
				if absf(p.x)<2.1 and absf(p.z+g.distance)<4.5 and label not in near:
					near.append(label)
			if near.size()>=3 and g.distance>last+10:
				print("overlap ",speed," ",g.distance," ",near)
				last = g.distance
			if i%40==0:
				await process_frame
		print("SPAWNS per 500m @ ",speed," ",totals)
		g.free()
	quit()
