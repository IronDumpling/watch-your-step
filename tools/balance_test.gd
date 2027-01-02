extends SceneTree

func _initialize():
	run.call_deferred()

func fixture():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	g.set_process(false)
	g.cfg.b_fall = 0
	g.cfg.b_chain = 0
	g.journal.close_run(g,"fixture")
	g.journal.replay = true
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	for n in g.objects:
		n.hide()
	g.objects.clear()
	g.pose(0)
	return g

func stride(g,fps,angle,charge=1.):
	g.journal.angles = [deg_to_rad(angle)]
	g.charge = charge
	g.step()
	var predicted = g.balance.preview.get("risk",0.)
	for i in fps:
		g.advance(1./fps)
		if g.swing<0:
			break
	assert(g.swing<0 and not g.dead)
	if g.cfg.b_mode>0:
		assert(is_equal_approx(predicted,g.balance.last.risk))

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		var g = fixture()
		var b = g.balance
		stride(g,fps,0.)
		assert(not b.unstable and b.last.risk==0)
		stride(g,fps,54.)
		assert(b.unstable and b.tries==1 and b.direction>0)
		for i in fps:
			g.advance(1./fps)
		assert(b.amount==1. and b.tries==1 and b.failures==0)
		stride(g,fps,-18.)
		assert(not b.unstable and b.last.result=="recovered")
		stride(g,fps,-25.)
		assert(b.unstable and b.direction<0)
		stride(g,fps,29.)
		assert(b.failures==1 and b.unstable and b.last.result=="would_fall")
		assert(g.health.hp==1 and not g.dead)
		stride(g,fps,16.)
		assert(not b.unstable and b.failures==1)
		print("PASS ",fps," fps straight, spread, wait, rescue, cross, failed rescue and retry")
		g.free()
	var g = fixture()
	var b = g.balance
	g.cfg.b_mode = 1
	stride(g,60,-57.)
	g.advance(.3)
	assert(b.unstable and b.amount==0 and not b.arc.visible)
	g.cfg.b_mode = 2
	g.reward(9)
	g.advance(.22)
	stride(g,60,50.)
	assert(b.unstable and b.last.drift>0. and b.last.risk>=g.cfg.b_safe)
	stride(g,60,0.)
	assert(not b.unstable and b.previous==Vector2.ZERO)
	g.free()
	g = fixture()
	b = g.balance
	g.reward(4)
	g.shoes.remaining = 1
	g.advance(.31)
	stride(g,60,0.)
	g.advance(.26)
	assert(not b.unstable and g.shoes.kind==0 and b.last.risk==0)
	var base = Vector3(1.38,0,-10.9)
	g.side = 1
	g.target = Vector3(.5,0,-12.1)
	b.predict(g,base,Vector3(1.38,0,-12.1),false)
	assert(b.preview.clipped and b.preview.risk==0.)
	g.target = Vector3(.97,0,-11.25)
	b.predict(g,base,g.target,false)
	g.spawn_item(g.group(g,g.target),0,1)
	g.update_marker()
	assert(b.arc.visible and g.overlap.visible and g.sole_marks[0].material_override==g.marker_material(g.RED))
	g.free()
	print("PASS record-only, simultaneous jump, expired stilt, narrowing and red priority")
	g = fixture()
	b = g.balance
	g.cfg.b_tries = 2
	g.cfg.b_local = 0 # Original road-axis retry and contact sequence.
	stride(g,60,-55.)
	stride(g,60,-25.)
	assert(b.unstable and b.tries==1 and b.failures==0)
	var a = {"node":g.group(g,Vector3.RIGHT),"before":Vector3.ZERO,"mass":1.,"label":"test"}
	b.contact(g,a,1.)
	assert(b.direction>0 and b.tries==1)
	g.recoil.contact(g.cfg,3.)
	g.recoil.begin(g)
	g.advance(.6)
	assert(not b.unstable and b.failures==0)
	g.free()
	print("PASS configurable retries, directional passive contact and knockback")
	g = fixture()
	g.cfg.b_mode = 0
	stride(g,60,-59.)
	assert(not g.balance.unstable and not g.balance.arc.visible and g.balance.last.is_empty())
	g.free()
	g = fixture()
	g.cfg.b_mode = 2
	g.journal.angles = [deg_to_rad(-55.),deg_to_rad(17.)]
	g.charge = 1
	g.step()
	g.stride_input(true)
	g.advance(.21)
	g.stride_input(false)
	g.advance(.09)
	assert(g.balance.unstable and g.swing==0)
	g.advance(g.stride_duration()+.01)
	assert(not g.balance.unstable and g.balance.last.result=="recovered")
	if g.panel.developer_build():
		g.panel.show()
		g.panel.filter_box.button_pressed = true
		for key in g.panel.inputs:
			assert(g.panel.inputs[key].get_parent().visible==key.begins_with("b_"))
		g.panel.inputs.b_enter.value = .2
		g.panel.save()
		assert(g.panel.visible)
		g.panel.cancel()
		assert(is_equal_approx(g.panel.inputs.b_enter.value,.7))
	g.free()
	print("PASS disabled mode, pre-buffered rescue, F1 filter, invalid threshold and cancel")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await demo()
	quit()

func demo():
	var g = fixture()
	var dt = 1./30
	var theta = deg_to_rad(-58.)
	for i in 126:
		if i in [0,57]:
			g.stride_input(true)
		if i==57:
			theta = deg_to_rad(21.)
		if i in [25,75]:
			g.journal.angles = [theta]
			g.stride_input(false)
		g.advance(dt)
		if g.swing<0:
			var base = g.feet[1-g.side].position
			var length = lerpf(g.cfg.min_step,g.reach(),maxf(g.charge,0))
			g.target = base+Vector3(sin(theta),0,-cos(theta))*length
			g.balance.predict(g,base,g.target,false)
			g.update_marker()
		if i==48:
			assert(g.balance.unstable)
			g.panel.show()
			g.panel.filter_box.button_pressed = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://balance-panel.png")
			g.panel.hide()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://balance%03d.png"%i)
	assert(not g.balance.unstable and g.balance.last.result=="recovered")
	g.free()
