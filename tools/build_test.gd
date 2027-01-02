extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var dev = OS.has_feature("editor")
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.journal.close_run(g,"fixture")
	for key in [KEY_F1,KEY_F1,KEY_F2]:
		var e = InputEventKey.new()
		e.keycode = key
		e.pressed = true
		g._input(e)
		if g.panel.visible:
			break
	var valid = g.panel.visible==dev and not g.show_input and (g.panel.inputs.size()>0)==dev
	if dev:
		g.panel.filter_box.button_pressed = true
		await g.panel.focus_short()
		await process_frame
		for key in ["short_on","short_time","short_end","short_bonus"]:
			var field = g.panel.inputs[key]
			assert(field.is_visible_in_tree() and g.panel.scroll.get_global_rect().encloses(field.get_global_rect()))
		g.panel.inputs.short_end.value = g.panel.inputs.min_step.value
		g.panel.save()
		assert(g.panel.visible and g.panel.note.text.contains("最小步幅"))
		g.panel.cancel()
	if not dev:
		valid = valid and g.cfg.sweeper_on and g.cfg.push_on and g.cfg.first_item==15 and g.panel.get_child_count()==0
	g.panel.hide()
	g.menu.open("pause")
	var hint = false
	for label in g.menu.card.find_children("*","Label",true,false):
		if label.text.contains("F1"):
			hint = true
	valid = valid and hint==dev
	var result = "BUILD TEST %s editor=%s F1 hint=%s controls=%d first_item=%s"%["PASS" if valid else "FAIL",dev,hint,g.panel.inputs.size(),g.cfg.first_item]
	print(result)
	if "--report" in OS.get_cmdline_user_args():
		var report = FileAccess.open("user://build-test.txt",FileAccess.WRITE)
		report.store_line(result)
		report.close()
	g.free()
	quit(0 if valid else 1)
