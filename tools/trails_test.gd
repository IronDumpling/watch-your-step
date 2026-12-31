extends SceneTree

func _initialize():
	run.call_deferred()

func check_tracks(g):
	var counts = [0,0,0]
	var targets = []
	for patch in g.ground.patches:
		if patch.round:
			continue
		var i = 0 if is_equal_approx(patch.size.x,g.ground.WHEEL_STEP) else (1 if maxf(patch.size.x,patch.size.y)>.4 else 2)
		counts[i]+=1
		var p = patch.node.global_position
		assert(g.ground.at(p)!=null)
		assert(patch.node.is_visible_in_tree())
		assert(patch.node.get_child(0).is_visible_in_tree())
		assert(patch.tint.is_equal_approx(g.ground.COLORS[[2,0,1][i]]))
		targets.append(p)
	print("Visible tyre, sole, paw stamps: ",counts)
	assert(counts.min()>0)
	return targets

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.sound.muted=true
	g.journal.close_run(g,"fixture")
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.aim.hide()
	g.traffic.next_crossing=2
	g.walker.crossing=4
	g.canine.next_dog=0
	g.canine.dog_x=1.26
	g.traffic.tick(.01)
	g.walker.tick(.01)
	g.canine.tick(.01)
	assert(g.ground.patches.is_empty())
	for row in g.rows:
		match int(-row.position.z):
			2: g.spawn_item(row,1.05,2)
			4: g.spawn_item(row,-.46,0)
			6: g.spawn_item(row,1.26,1)
	for i in 660:
		g.traffic.tick(1.0/60)
		g.walker.tick(1.0/60)
		if g.canine.dog and g.canine.dog.position.z< -2.94:
			g.canine.tick(1.0/60)
	await process_frame
	assert(not g.traffic.bike and not g.walker.actor and g.scan_left==0)
	var targets = check_tracks(g)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://trails.png")
	g.scan_left=2
	g.scan_left=0
	assert(check_tracks(g)==targets)
	var p = targets[0]
	for target in targets:
		if absf(target.x)<.25 and is_equal_approx(target.z,-2):
			p = target
			break
	var clean = g.ground.carrier(g.ground.sole,Vector2(.27,.46),100)
	assert(g.ground.touch(clean,p)!="" and clean.amount>0)
	g.shoes.land(0,p)
	assert(g.dead)
	g.sweep(g.cfg.vac_clear)
	assert(g.ground.at(p)==null)
	print("PASS trails: visibility, colour, transfer, damage and vacuum")
	quit()
