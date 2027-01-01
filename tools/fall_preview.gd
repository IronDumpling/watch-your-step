extends SceneTree

# Dedicated editor practice. No score, wallet writes or in-run prompt changes.
var scene_id = 0
var held = {}
var selected = -1
var shoe = 0
var mirror = 1.
var info
var request = -1

func _initialize():
	if not OS.has_feature("editor") or "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	change_scene_to_file.call_deferred("res://Main.tscn")

func setup(g):
	scene_id = g.get_instance_id()
	g.cfg.sweeper_on = false
	g.health.hp = 4
	g.health.capacity = 4
	g.single_bird.next_attack = 999
	g.flock.next_at = 999
	g.walker.crossing = 999
	g.traffic.next_crossing = 999
	g.canine.next_dog = 999
	g.car.next_at = 999
	g.distance = 6.
	g.furthest = g.distance
	g.grow()
	g.ground.clean(func(_p):return true)
	for item in g.objects:
		item.queue_free()
	g.objects.clear()
	g.jump_center = Vector3(0,0,-g.distance)
	for i in 2:
		g.feet[i].position = g.jump_foot(g.jump_center,i)
	if shoe:
		g.shoes.equip(shoe)
		g.shoes.advance(1.)
		g.gathering = 0.
	g.pose(0.)
	g.preview()
	info = Label.new()
	info.position = Vector2(26,205)
	info.add_theme_font_override("font",g.font)
	info.add_theme_font_size_override("font_size",17)
	info.add_theme_color_override("font_outline_color",Color("173048"))
	info.add_theme_constant_override("outline_size",6)
	g.hud.add_child(info)
	if request>=0:
		demo(g,request)
		request = -1

func demo(g,id):
	var poses = [{},{},{"wide":1.,"pose":.9},{"cross":1.,"pose":.9},{}]
	var axis = [Vector3.FORWARD,Vector3.RIGHT*mirror,Vector3.RIGHT*mirror,Vector3.LEFT*mirror,Vector3(.12*mirror,0,1.)][id]
	g.fall.request(axis.x,axis,poses[id])
	g.fall.begin(g)

func pressed(key):
	var was = held.get(key,false)
	held[key] = Input.is_key_pressed(key)
	return held[key] and not was

func _process(_dt):
	var g = current_scene
	if not g or not g.is_node_ready():
		return false
	if scene_id!=g.get_instance_id():
		setup(g)
	info.visible = not g.panel.visible and not g.menu.visible
	if not info.visible:
		return false
	info.text = "1 前扑   2 侧扑   3 劈叉   4 绊倒   5 后摔
6 光脚   7 高跷   8 雨靴   9 弹簧
B 横车   V 放污渍   C 来车
R 重试   M 镜像   F1 调参
%s   落点风险 %.2f"%[g.shoes.NAMES[g.shoes.kind],g.balance.preview.get("risk",0.)]
	if pressed(KEY_B) and not g.car.node:
		g.car.build(int(mirror),g.distance)
	if pressed(KEY_C) and not g.car.node:
		g.car.build()
	if pressed(KEY_V) and g.fall.waiting():
		var f = g.fall
		var offset = Vector3(f.motion.roll_side*g.cfg.b_turn_arc,0,-.33 if f.motion.kind==f.motion.SIDE else -.05)
		if f.motion.kind not in [f.motion.BACK,f.motion.SIDE]:
			offset = Vector3(g.cfg.b_hand_x,0.,-g.cfg.b_palm-g.cfg.b_min)
		var p = g.road.project(g.cfg,f.center+offset,.07,f.center.x)
		var row = g.rows.filter(func(n):return is_equal_approx(n.position.z,roundf(p.z))).front()
		var stain = g.group(row,p-row.position)
		g.part(stain,Vector3.UP*.022,Vector3(.14,.04,.14),"70472b",1)
		g.ground.register(stain,250,Vector2.ONE*.14,"碰到了污渍",Color("70472b"))
	var restart = pressed(KEY_R)
	if pressed(KEY_M):
		mirror *= -1.
		restart = true
	for i in 9:
		if pressed(KEY_1+i):
			if i<5:
				selected = i
			else:
				selected = -1
				shoe = [0,4,8,9][i-5]
			restart = true
	if restart:
		request = selected
		set_meta("play_now",true)
		reload_current_scene.call_deferred()
	return false
