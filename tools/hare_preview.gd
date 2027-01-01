extends SceneTree

# Same simulation as normal play. The launcher isolates settings and run logs.
func _initialize():
	if not OS.has_feature("editor") or "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	start.call_deferred()

func start():
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	current_scene = g
	g.cfg.sweeper_on = false
	g.cfg.hare_rate = 100
	g.cfg.hare_start = 0
	g.cfg.intro_thin = 0
	g.cfg.repeat = 3
	g.cfg.dog_cross = 2
	g.canine.next_dog = 0
	g.canine.plan_dog()
	g.canine.dog_dir = 1
	g.ground.clean(func(p):return -p.z<10)
	g.health.capacity = 3
	g.health.hp = 3

var pressed = false

func _process(_delta):
	var down = Input.is_key_pressed(KEY_R)
	if down and not pressed and current_scene:
		current_scene.journal.close_run(current_scene,"restart")
		current_scene.free()
		set_meta("play_now",true)
		start.call_deferred()
	pressed = down
	return false
