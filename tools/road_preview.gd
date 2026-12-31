extends SceneTree

# Editor-only, deterministic practice from just before the second car junction.
func _initialize():
	if not OS.has_feature("editor") or "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	start.call_deferred()

var pressed = false

func _process(_delta):
	var down = Input.is_key_pressed(KEY_R)
	if down and not pressed and current_scene:
		current_scene.free()
		start.call_deferred()
	pressed = down
	return false

func start():
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = 407
	root.add_child(g)
	current_scene = g
	g.cfg.sweeper_on = false
	g.cfg.road_route = 2
	g.distance = 116.
	g.furthest = g.distance
	g.grow()
	g.ground.clean(func(p):return -p.z<=134)
	for obj in g.objects.duplicate():
		if -obj.global_position.z<=134:
			g.objects.erase(obj)
			obj.queue_free()
	g.health.capacity = 3
	g.health.hp = 3
	g.single_bird.next_attack = 145
	g.flock.next_at = 160
	g.walker.crossing = 150
	g.traffic.next_crossing = 142
	g.canine.next_dog = 140
	g.car.next_at = 152
	var row = g.rows.filter(func(n):return n.position.z==-122).front()
	for i in 2:
		g.spawn_item(row,3.,2*i).position.z = (2*i-1)*g.car.TRACK
	g.jump_center = Vector3(0,0,-g.distance)
	for i in 2:
		g.feet[i].position = g.jump_foot(g.jump_center,i)
	g.pose(0)
	g.preview()
	g.held = 12
	print("Preview 116m: move to trigger the turn; left click for EMP. No scores.")
