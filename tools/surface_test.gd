extends SceneTree

func _initialize():
	run.call_deferred()

func mass(g,carriers):
	var total = 0
	for patch in g.ground.patches:
		total += patch.amount
	for c in carriers:
		total += c.amount
	return total

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	g.journal.replay = true
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.objects.clear()
	g.pose(0)
	g.aim.hide()
	g.hud.hide()
	var floor_data = g.ground
	var row = g.rows.filter(func(r):return r.position.z==-3).front()
	var start = Vector3(1.45,0,-3)
	g.spawn_item(row,start.x,2)
	g.traffic.next_crossing = 3
	g.traffic.tick(0)
	var tires = g.traffic.tires
	var a = tires[0]
	var b = tires[1]
	floor_data.touch(a,start)
	var full = a.amount
	floor_data.touch(a,start)
	assert(a.amount==full and full==300)
	floor_data.touch(b,start)
	assert(mass(g,tires)==1000 and b.amount==full)
	var grass = Vector3(2.75,0,-3)
	floor_data.touch(a,grass+Vector3.UP*.2)
	floor_data.touch(a,Vector3(14,0,-3))
	assert(a.amount==full and not floor_data.at(grass))
	floor_data.set_surfaces(row,4,2)
	assert(floor_data.support(grass).is_empty())
	floor_data.touch(a,grass)
	assert(a.amount==full and a.residue.visible)
	g.scan_left = 1
	g.scan_left = 0
	assert(a.residue.visible and a.tint==floor_data.COLORS[2])
	floor_data.set_surfaces(row,4,0)
	var original = a.residue.scale
	floor_data.touch(a,grass)
	assert(a.amount==full-a.loss and a.residue.scale.x<original.x)
	assert(is_equal_approx(floor_data.at(grass).node.position.y,-.02))
	floor_data.touch(b,Vector3(2.11,0,-3))
	assert(is_equal_approx(floor_data.at(Vector3(2.11,0,-3)).node.position.y,.12))
	assert(mass(g,tires)==1000)
	g.spawn_item(row,-1.,0)
	floor_data.touch(a,Vector3(-1,0,-3))
	assert(a.tint.is_equal_approx(floor_data.COLORS[2].lerp(floor_data.COLORS[0],float(a.loss)/full)))
	assert(mass(g,tires)==2000)
	var shoe = floor_data.carrier(floor_data.sole,Vector2(.27,.46),100)
	floor_data.touch(shoe,grass)
	assert(shoe.amount>0 and shoe.tint==floor_data.COLORS[2])
	assert(mass(g,tires+[shoe])==2000)
	print("PASS curb, grass, water, air, recontact, mixed colour, secondary transfer and conservation")
	floor_data.clean(func(_p):return true)
	for tire in tires:
		tire.amount=0
		tire.last_source=-1
	g.spawn_item(row,-1.39,2)
	g.traffic.tick((-.5-g.traffic.travel_x)/g.cfg.bike_speed)
	g.radar.update(g,.1)
	var predicted = g.radar.marks.filter(func(m):return m[0].x< -2.3)
	assert(not predicted.is_empty())
	g.traffic.tick(1.32)
	assert(predicted.any(func(m):return floor_data.at(m[0])!=null))
	assert(mass(g,tires)==1000)
	g.walker.crossing = 1
	g.walker.build()
	g.spawn_item(g.rows.filter(func(r):return r.position.z==-1).front(),1.13,0)
	g.walker.tick(7.35)
	assert(floor_data.patches.any(func(p):return p.node.global_position.x>2.25 and p.size.x>.4))
	g.canine.next_dog = 0
	g.cfg.dog_ahead = 5
	g.canine.dog_dir = 1
	g.spawn_item(g.rows.filter(func(r):return r.position.z==-5).front(),1.32,1)
	g.canine.tick(g.canine.DOG_ENTRY)
	g.canine.tick(4.9/g.cfg.speed)
	assert(floor_data.patches.any(func(p):return p.node.global_position.x>2.25 and p.size.x<.3 and p.node.global_position.z< -4.5))
	print("PASS real bicycle prediction, pedestrian soles and dog paws outside the road")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://offroad.png")
	# Transition across real generated zones while retaining a live contact.
	var remaining = a.amount
	assert(remaining>0)
	for zone in [1,2,3]:
		g.distance = zone*g.course.zone_length
		g.grow()
		var bank = Vector3(3.3,0,-g.distance)
		assert((not floor_data.support(bank).is_empty())==(zone!=2))
		assert(a.amount==remaining)
		if zone==2:
			floor_data.touch(a,bank)
			assert(a.amount==remaining and not floor_data.at(bank))
	floor_data.touch(a,Vector3(3.3,0,-g.distance))
	assert(a.amount<remaining)
	print("PASS generated zone changes and resumed transfer on snow")
	g.free()
	quit()
