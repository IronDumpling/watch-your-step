extends SceneTree

func _initialize():
	run.call_deferred()

func capture(name):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+name+".png")

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var g = load("res://Main.tscn").instantiate()
	set_meta("play_now",true)
	g.journal.run_seed=408
	root.add_child(g)
	g.set_process(false)
	g.sound.muted=true
	g.journal.close_run(g,"fixture")
	for i in 600:
		g._process(1.0/60)
	assert(g.distance==0 and g.charge<0 and g.swing<0)
	g.stride_input(true)
	g._process(g.cfg.time)
	assert(g.charge==1 and g.swing<0)
	g._process(g.cfg.delay+.01)
	assert(g.swing==0)
	g.stride_input(false)
	g._process(.3)
	assert(g.swing<0 and g.stride.queue.is_empty())
	g.ground.clean(func(_p):return true)
	var p = Vector3(-1,0,-2)
	var carrier = g.shoes.bare[0]
	carrier.amount=200
	g.ground.touch(carrier,p)
	var print_node=g.ground.at(p).node
	assert(print_node.is_visible_in_tree() and carrier.stain.material_override==carrier.clean_material)
	g.target=p
	g.update_marker()
	assert(g.sole_marks[0].material_override==g.marker_material(g.RED))
	g.scan_left=2
	assert(print_node.visible and carrier.stain.material_override!=carrier.clean_material)
	assert(g.sole_marks[0].material_override==g.marker_material(g.RED))
	g._process(2.1)
	assert(print_node.is_visible_in_tree() and g.ground.at(p)!=null)
	assert(carrier.stain.material_override==carrier.clean_material)
	g.single_bird.next_attack=0
	g.canine.next_dog=0
	g.canine.dog_x=1.15
	g.traffic.next_crossing=3
	g.cfg.bike_lead=4
	g.walker.crossing=2
	g.spawn_item(g.rows[8],.55,1)
	g._process(.02)
	# Advance the bike from the screen edge to the original wheel-contact fixture.
	g.traffic.tick(g.traffic.RUN_IN/g.cfg.bike_speed)
	await capture("manual")
	g.reward(13)
	g.activate()
	g._process(.04)
	assert(g.radar.marks.size()>0)
	var before=g.ground.patches.size()
	var predicted=[]
	for m in g.radar.marks:
		if absf(m[0].z+3)<.01:
			predicted.append(m[0])
	assert(predicted.size()>0)
	g.radar.update(g,.1)
	assert(g.ground.patches.size()==before)
	assert(is_equal_approx(g.radar.seconds(g,2),2))
	await capture("scan")
	g.slow_left=1
	assert(is_equal_approx(g.radar.seconds(g,2),2.75))
	g.slow_left=0
	for i in 90:
		g._process(1.0/60)
	var matches=0
	for pos in predicted:
		var patch=g.ground.at(pos)
		if patch and not patch.round:
			matches+=1
	assert(matches>0)
	print("PASS manual, clock, visible contact, highlight, expiry, predicted wheel hits ",matches)
	g.single_bird.bird.queue_free()
	g.single_bird.bird=null
	g.single_bird.warning.queue_free()
	g.single_bird.drop.queue_free()
	g.flock.next_at=0
	g._process(.02)
	await capture("flock")
	g.scan_left=0
	assert(g.radar.marks.is_empty())
	for patch in g.ground.patches:
		assert(patch.node.is_visible_in_tree())
	g.shoes.land(0,p)
	assert(g.dead)
	print("PASS visible prints still cause damage")
	quit()
