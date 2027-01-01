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
	# Exercise post-tutorial payouts in this short fixture.
	g.cfg.first_item = 0
	g.cfg.intro_span = 0
	g.journal.close_run(g,"fixture")
	g.sound.muted = true
	g.pose(0)
	var h = g.hud
	var m = g.movers
	m.balance = 28
	g.cfg.heart_chance = 0
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.traffic.next_crossing = 1
	g.traffic.tick(0)
	g.traffic.travel_x = 0
	g.traffic.tick(0)
	g.target = g.traffic.bike.position
	g.feet[g.side].position = g.target
	g.aim.hide()
	g.land()
	g.aim.hide()
	assert(g.held==6 and m.wallet_total()==30 and h.visible_balance()==28)
	assert(h.pickups.size()==3 and h.pickups[0].origin==h.pickups[2].origin)
	assert(h.pickups[0].dest==h.wallet_center() and h.pickups[1].dest==h.wallet_center() and h.pickups[2].dest==h.ACTIVE_SLOT)
	var render = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	for i in 26:
		if i>0:
			m.fx.fly(.04)
			h.advance_ui(.04)
		assert(h.visible_balance()==(28 if i<14 else (29 if i<17 else 30)))
		if render:
			h.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://pickup%02d.png"%i)
	assert(h.pickups.is_empty() and h.in_transit==0)
	var origin = Vector2(640,420)
	var row = g.rows.filter(func(r):return r.position.z==-2).front()
	g.target = Vector3(0,0,-2)
	var item = g.spawn_item(row,0,5)
	g.land()
	assert(item.is_queued_for_deletion() and h.pickups.back().kind==5)
	assert(h.pickups.back().origin.is_equal_approx(g.cam.unproject_position(g.target)))
	g.activate()
	assert(g.held==0 and g.slow_left>0)
	g.reward(8,origin)
	assert(h.pickups.back().dest==h.SHOE_SLOT)
	g.reward(11,origin)
	assert(h.pickups.back().dest==Vector2(492,642))
	g.reward(3,origin)
	assert(h.pickups.back().kind==3 and h.pickups.back().dest==Vector2(492,642))
	for i in 3:
		m.earned+=1
		h.fly_coin(origin)
	assert(h.visible_balance()==30)
	h.advance_ui(.57)
	assert(h.visible_balance()==31)
	h.advance_ui(.09)
	assert(h.visible_balance()==32)
	h.advance_ui(.1)
	assert(h.visible_balance()==33 and h.pickups.is_empty() and g.held==0)
	g.reward(6,origin)
	g.reward(12,origin)
	assert(h.outgoing.back().action=="swap" and h.pickups.size()==1)
	g.activate()
	assert(g.held==0 and h.pickups.is_empty() and h.outgoing.back().action=="use")
	g.shoes.discard(false)
	assert(h.outgoing.back().kind==8 and h.outgoing.back().action=="break")
	g.damage("test")
	assert(h.outgoing.back().kind==3 and g.health.hp==1)
	h.advance_ui(.18)
	h.queue_redraw()
	if render:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://loss.png")
	h.advance_ui(.4)
	assert(h.outgoing.is_empty())
	# A pickup requires sole contact, independently of damage or stance.
	var p = Vector3(0,0,-2)
	var edge = g.spawn_item(row,.62,6)
	assert(g.floor_items(p,false)==[edge])
	assert(g.floor_items(p+Vector3.LEFT*.04,false).is_empty())
	g.land_on_floor(p,true,false)
	assert(g.objects.has(edge))
	g.health.hp = 2
	g.spawn_item(row,0,0)
	g.land_on_floor(p,false,false)
	assert(g.health.hp==1 and g.held==6 and not g.objects.has(edge))
	g.ground.clean(func(_p):return true)
	g.reward(9)
	var outer = g.spawn_item(row,-.77,5)
	assert(g.floor_items(p,false).is_empty() and g.floor_items(p,true)==[outer])
	g.land_on_floor(p,false,true)
	assert(g.held==5 and outer.is_queued_for_deletion())
	var shared = g.spawn_item(row,0,12)
	assert(g.floor_items(p,true)==[shared])
	g.land_on_floor(p,false,true)
	assert(g.held==12 and shared.is_queued_for_deletion())
	var last = g.spawn_item(row,0,6)
	g.shoes.discard(false)
	g.health.hp = 1
	g.spawn_item(row,0,0)
	g.land_on_floor(p,false,false)
	assert(g.dead and g.objects.has(last))
	print("PASS edge, raised, dirty, both soles, deduplication and death")
	print("PASS swap, use, broken shoe, lost heart")
	print("PASS pickup origins, delayed balance, immediate use, shoe, health and staggered coins")
	quit()
