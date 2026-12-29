extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed=407
	set_meta("play_now",true)
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	for d in [0,6,11,17,22,28,31,55,81,112,136,150,165]:
		g.distance = d
		g.grow()
		for foot in g.feet:
			foot.position.z = -d
		g.pose(0)
		var state = g.course.rng.state
		var preview = g.group(g,Vector3.ZERO)
		g.park.verge(preview,d,1,4,false)
		preview.free()
		for row in g.rows:
			var at = -int(row.position.z)
			if g.course.environment(at)==0 and g.park.crossing(at):
				for n in row.get_children():
					if n is MeshInstance3D and n.material_override==g.park.paint:
						assert(absf(n.position.x)<=g.width_at(at)*.5+.12)
		assert(g.course.rng.state==state)
		assert(g.park.shapes.size()<=76)
		assert(is_equal_approx(g.width_at(d),g.course.width_for(g.cfg,d)))
		g.charge = .63
		g.target = Vector3(.63,0,-d-.96)
		g.update_marker()
		g.hud.queue_redraw()
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://park%d.png"%d)
		await process_frame
		print("park ",d," cache ",g.park.shapes.size()," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("PARK_CAPTURE_OK")
	quit()
