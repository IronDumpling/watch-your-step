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
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.hide()
	g.objects.clear()
	g.cfg.heart_chance = 0
	g.cfg.shoe_chance = 0
	g.pose(0)
	return g

func run():
	var g = fixture()
	var p = Vector3(0,0,-3)
	g.spawn_item(g.group(g,p),.37,0)
	var pile = g.ground.patches[0].node
	g.target = p
	g.update_marker()
	assert(g.overlap.visible and g.dirty_landing())
	var vertices = g.overlap.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(vertices.size()>0 and vertices.size()<96*6)
	assert(g.sole_marks[0].material_override==g.marker_material(g.RED))
	g.target.x = -.24
	g.update_marker()
	assert(g.overlap.visible and not g.dirty_landing())
	assert(g.sole_marks[0].material_override==g.marker_material("ffffff"))
	g.shoes.kind = 9
	g.update_marker()
	assert(g.sole_marks[1].material_override==g.marker_material(g.RED))
	assert(g.sole_marks[0].material_override==g.marker_material("ffffff"))
	g.shoes.kind = 0
	g.target = p
	g.update_marker()
	var origin = g.suction.origin()
	assert(origin.z<g.body.position.z and not g.in_fan(g.body.position))
	assert(not g.in_fan(origin+Vector3.RIGHT))
	assert(not g.in_fan(origin+Vector3.FORWARD*(g.cfg.vac_range+.01)))
	var start = g.body.position
	g.body.position.z = -g.cfg.narrow_start+g.cfg.vac_offset
	assert(not g.in_fan(g.suction.origin()+Vector3(1.1,0,-1.5)))
	assert(g.in_fan(g.suction.origin()+Vector3(.9,0,-1.5)))
	g.body.position = start
	var size = pile.scale.x
	g.held = g.VACUUM
	g.activate()
	var patch = g.ground.at(p)
	var full = patch.amount
	assert(g.dirty_landing())
	var angle = deg_to_rad(g.cfg.vac_angle*.5)
	var edge = Vector2(sin(angle),cos(angle))
	var test_patch = {"node":Node3D.new(),"round":true,"size":Vector2.ONE}
	g.add_child(test_patch.node)
	for sign_x in [-1,1]:
		test_patch.node.position = origin+Vector3(sign_x,0,-.3)
		assert(not g.in_fan(test_patch.node.position))
		assert(g.suction.overlaps(test_patch,origin,4.,edge))
		test_patch.node.position.z = origin.z
		assert(not g.suction.overlaps(test_patch,origin,4.,edge))
	test_patch.node.position = origin+Vector3.FORWARD*4.49
	assert(g.suction.overlaps(test_patch,origin,4.,edge))
	test_patch.node.position.z -= .02
	assert(not g.suction.overlaps(test_patch,origin,4.,edge))
	test_patch.round = false
	test_patch.size = Vector2(.1,.4)
	test_patch.node.position = origin+Vector3.FORWARD*4.15
	assert(g.suction.overlaps(test_patch,origin,4.,edge))
	test_patch.size = Vector2(.4,.1)
	assert(not g.suction.overlaps(test_patch,origin,4.,edge))
	test_patch.node.free()
	for fps in [30,60,120]:
		patch.amount = full
		patch.suction_fraction = 0.
		for i in int(fps*.2):
			g.advance(1./fps)
		g.target = p
		assert(patch.amount==full/2 and g.dirty_landing())
		assert(pile.scale.y<patch.height)
	pile.position.z -= 8.
	g.advance(.1)
	assert(patch.amount==full/2)
	pile.position.z += 8.
	g.vacuum_left = .1
	g.advance(.2)
	g.target = p
	assert(patch.amount==full/4 and g.dirty_landing())
	g.held = g.VACUUM
	g.activate()
	g.sweep(.1)
	assert(not g.dirty_landing() and is_instance_valid(pile))
	g.suction.tick(g.cfg.vac_pull*.5)
	assert(pile.scale.x<size and pile.position.z>p.z)
	g.suction.tick(g.cfg.vac_pull)
	assert(pile.is_queued_for_deletion() and g.suction.wind.visible)
	g.vacuum_left = 0
	g.suction.tick(.01)
	assert(not g.suction.wind.visible)
	print("PASS gradual drain, 30/60/120 fps, pause, expiry, arc/side/track overlap, partial rim, grazing, split landing, intake, narrow roads, pull and expiry")
	g.free()
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await capture()
	quit()

func capture():
	var g = fixture()
	for x in [.37,-1.13,1.4]:
		g.spawn_item(g.group(g,Vector3(0,0,-3 if x==.37 else -2.55)),x,0 if x==.37 else 1)
	g.held = g.VACUUM
	for i in 57:
		if i==18:
			g.activate()
		g._process(.04)
		g.target = Vector3(0,0,-3)
		g.update_marker()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://vacuum%02d.png"%i)
	g.free()
