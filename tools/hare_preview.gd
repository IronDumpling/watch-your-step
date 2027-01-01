extends SceneTree

# Same simulation as normal play. The launcher isolates settings and run logs.
func _initialize():
	if not OS.has_feature("editor") or "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	start.call_deferred()

var mode = 1
var last_key = 0
var scene_id = 0

func start():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	current_scene = g
	configure(g)

func configure(g):
	scene_id = g.get_instance_id()
	g.cfg.sweeper_on = false
	g.cfg.intro_thin = 0
	g.ground.clean(func(p):return -p.z<12)
	g.health.capacity = 3
	g.health.hp = 3
	g.canine.next_dog = 100000
	g.walker.crossing = 100000
	g.traffic.next_crossing = 100000
	if mode<=2:
		g.cfg.hare_rate = 100
		g.cfg.hare_start = 0
		g.cfg.repeat = 3
		g.cfg.dog_cross = 2
		g.canine.next_dog = 0
		g.canine.plan_dog()
		g.canine.dog_dir = 1 if mode==1 else 0
		g.canine.dog_x = -.55
	else:
		g.cfg.long_start = 0
		var kind = "walker" if mode==3 else "bike"
		g.cfg[kind+"_long"] = 100
		if mode==3:
			g.walker.crossing = 3
		else:
			g.traffic.next_crossing = 3
		var row = g.rows.filter(func(r):return r.position.z==-3.).front()
		g.spawn_item(row,g.walker.route.offset(g,kind,3.),2)
	DisplayServer.window_set_title("小心脚下    1 横穿野兔    2 迎面野兔    3 纵向行人    4 纵向自行车    R 重试    T 探测")

func _process(_delta):
	if not current_scene:
		return false
	if current_scene.get_instance_id()!=scene_id:
		configure(current_scene)
	var key = 0
	for k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_R,KEY_T]:
		if Input.is_key_pressed(k):
			key = k
			break
	if key and key!=last_key and not current_scene.panel.visible:
		if key==KEY_T:
			current_scene.scan_left = 0. if current_scene.scan_left>0 else 30.
		else:
			if key!=KEY_R:
				mode = key-KEY_1+1
			for voice in current_scene.sound.voices:
				voice.stop()
			current_scene.free()
			start.call_deferred()
	last_key = key
	return false
