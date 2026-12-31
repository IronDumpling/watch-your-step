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
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	current_scene = g
	await process_frame
	await snap("home")
	for page in ["settings","guide","scores"]:
		g.menu.open(page)
		assert(g.menu.switching and g.menu.card.modulate.a==0)
		await create_timer(.14).timeout
		assert(g.menu.switching and g.menu.card.modulate.a>0 and g.menu.card.modulate.a<1)
		await create_timer(.22).timeout
		assert(not g.menu.switching and g.menu.card.scale.is_equal_approx(Vector2.ONE))
		await snap(page)
		var old = g.menu.card
		if page=="scores":
			old.get_child(-1).pressed.emit()
		else:
			g.menu.back()
		assert(g.menu.switching)
		await create_timer(.32).timeout
		assert(not is_instance_valid(old) and g.menu.screen=="home" and not g.menu.switching)
	g.menu.guide()
	g.menu.back()
	g.menu.back()
	await create_timer(.68).timeout
	assert(g.menu.screen=="home" and not g.menu.switching)
	g.menu.resume()
	assert(g.menu.moving)
	await create_timer(.58).timeout
	await snap("middle")
	await create_timer(.55).timeout
	assert(not g.menu.visible and g.aim.visible and g.distance==0)
	await snap("empty")
	g.shoes.equip(8)
	g.held = 5
	g.shoes.remaining = 3
	await create_timer(.42).timeout
	await snap("boots")
	g.shoes.equip(9)
	await create_timer(.42).timeout
	await snap("spring")
	g.slow_left = 4
	g.scan_left = 4
	g.vacuum_left = 3
	g.stop_left = 2
	g.single_bird.next_attack=0
	g.traffic.next_crossing=2
	g.canine.next_dog=0
	await create_timer(.2).timeout
	await snap("effects")
	g.shoes.discard(false)
	await create_timer(.12).timeout
	await snap("break")
	var e = InputEventMouseButton.new()
	e.position=Vector2(1224,54)
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
	assert(g.menu.screen=="pause" and g.held==5)
	var frozen = g.slow_left
	for page in ["guide","settings"]:
		if page=="guide":
			g.menu.guide()
		else:
			g.menu.settings()
		await create_timer(.35).timeout
		var escape = InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		g._input(escape)
		await create_timer(.32).timeout
		assert(g.menu.screen=="pause" and not g.menu.switching and g.slow_left==frozen)
	g.menu.resume()
	g.shoes.equip(9)
	g.menu.open("pause")
	g.menu.home()
	await create_timer(1.25).timeout
	g=current_scene
	assert(g.menu.screen=="home" and not g.menu.moving)
	await snap("back")
	g.menu.resume()
	await create_timer(1.2).timeout
	assert(not g.menu.visible)
	g.journal.close_run(g,"fixture")
	g.dead = true
	g.end_reason="被扫地车追上"
	g.distance=42.35
	g.hud.hide()
	g.menu.open("over")
	await create_timer(.3).timeout
	await snap("over")
	for i in 3:
		var retry = InputEventKey.new()
		retry.keycode = KEY_R
		retry.pressed = true
		if i==0:
			g._input(retry)
		else:
			g.menu.restart()
		g.menu.restart()
		retry.keycode=KEY_SPACE
		g._input(retry)
		await create_timer(.65).timeout
		g=current_scene
		assert(not g.menu.visible and not g.dead and g.distance==0)
		assert(g.charge<0 and g.swing<0 and g.stride.queue.is_empty() and not g.held)
		assert(g.shoes.kind==0 and g.aim.visible)
		g.menu.open("pause")
	g.journal.close_run(g,"fixture")
	g.dead=true
	g.menu.open("over")
	g.menu.home()
	await create_timer(1.25).timeout
	assert(current_scene.menu.screen=="home" and not current_scene.menu.moving)
	print("PASS popups, rapid back, home, guide, HUD, pause, home, game over, 3 restarts")
	quit()
