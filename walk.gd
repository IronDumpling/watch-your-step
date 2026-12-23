extends Node3D

var cam = Camera3D.new()
var body = Node3D.new()
var flock = preload("res://flock.gd").new()
var course = preload("res://course.gd").new()
var feet = []
var jump_starts = []
var jump_center = Vector3.ZERO
var sole_marks = []
var gathering = 0.0
var ground = preload("res://ground.gd").new()
var shoes = preload("res://shoes.gd").new()
var paws = []
var dog_stride = 0.0
var dog_pair = 0
var legs = []
var side = 0
var aim = Node3D.new()
var ring
var charge = -1.0
var swing = -1.0
var origin = Vector3.ZERO
var target = Vector3.ZERO
var rows = []
var objects = []
var next_row = -5
var distance = 0.0
var panel = preload("res://tuning.gd").new()
var cfg
var sweeper = preload("res://sweeper.gd").new()
var traffic = preload("res://traffic.gd").new()
var lives
const CLOCK = 5
const VACUUM = 6
var held = 0
var vacuum_left = 0.0
var stop_left = 0.0
var slow_left = 0.0
var buffered = false
var buffer_up = false
var buffer_time = 0.0
var elapsed = 0.0
var dog
var dog_x = 0.0
var walker = preload("res://pedestrian.gd").new()
var next_dog
var trail_z

var idle = 0.0
var last_charge = 0.0
var auto_charge = false
var feedback = ""
var feedback_time = 0.0
const PURPLE = "a460ff"

var dead = false
var scores = []
var bird
var warning
var drop
var clock = 0.0
var next_attack = 18.0


var menu = preload("res://menu.gd").new()
var sound = preload("res://sound.gd").new()
var end_reason = ""
var scan_left = 0.0

var font = SystemFont.new()
var mats = {}
const MINT = "16e8bd"
const RED = "ff413d"
const NAVY = "19334a"
const GOLD = "ffbf23"


var hud = preload("res://hud.gd").new()
var pending_colors = []
var flash = ColorRect.new()
var pulse: Tween
const HEART = "ff3255"

func heart_shape():
	var points = PackedVector2Array()
	for i in 48:
		var a = i*TAU/48.0
		var y = 13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)
		points.append(Vector2(16*pow(sin(a),3),-y-2)/32)
	return points

func heart_pickup(n):
	var shape = CSGPolygon3D.new()
	shape.polygon = heart_shape()
	shape.depth = .15
	shape.scale = Vector3(.86,-.86,-.86)
	shape.rotation_degrees.x = -51
	shape.position.y = .49
	shape.material = paint(HEART).duplicate()
	shape.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	n.add_child(shape)
	part(n,Vector3(0,.04,0),Vector3(.99,.25,.99),HEART,3)

func setup_flash():
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color.TRANSPARENT
	var mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
void fragment(){
	vec2 d = abs(UV * 2.0 - 1.0);
	float edge = smoothstep(0.35, 1.12, length(d));
	COLOR.a *= 0.19 + 0.81 * edge;
}
"""
	flash.material = mat

func blink(tint):
	pending_colors.append(Color(tint,cfg.flash*(.2 if menu.reduced_flash else 1.0)))
	if not pulse or not pulse.is_valid():
		show_next_flash()

func show_next_flash():
	if pending_colors.is_empty():
		pulse = null
		return
	flash.color = pending_colors.pop_front()
	pulse = create_tween()
	pulse.tween_interval(cfg.fade*.27)
	pulse.tween_property(flash,"color:a",0.0,cfg.fade*.73)
	pulse.tween_callback(show_next_flash)

func change_lives(amount):
	var old = lives
	lives = clampi(lives+amount,0,maxi(int(cfg.max_lives),int(cfg.lives)))
	if lives>old:
		sound.play("heal")
		blink("00ed64")
	elif lives<old:
		sound.play("hurt")
		blink("ff152b")

func paint(c):
	if not mats.has(c):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(c)
		m.roughness = 1
		mats[c] = m
	return mats[c]

func group(parent,p):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func part(parent,p,s,c,kind=0):
	var n = MeshInstance3D.new()
	if kind == 0:
		n.mesh = BoxMesh.new()
	elif kind == 1:
		var ball = SphereMesh.new()
		ball.radial_segments = 9
		ball.rings = 4
		n.mesh = ball
	elif kind == 2:
		var tube = CylinderMesh.new()
		tube.radial_segments = 9
		tube.height = 1
		tube.top_radius = 0
		n.mesh = tube
	else:
		var tor = TorusMesh.new()
		tor.inner_radius = .37
		tor.outer_radius = .5
		tor.rings = 28
		tor.ring_segments = 6
		n.mesh = tor
	n.material_override = paint(c)
	n.scale = s
	parent.add_child(n)
	n.position = p
	return n

func _ready():
	add_child(sound)
	font.font_names = ["Microsoft YaHei","Noto Sans CJK SC"]
	font.font_weight = 700
	panel.setup(font)
	cfg = panel.values
	ground.setup(self)
	traffic.setup(self)
	flock.setup(self)
	sweeper.game = self
	lives = int(cfg.lives)
	next_attack = cfg.bird
	next_dog = cfg.dog
	plan_dog()
	walker.setup(self)
	Input.use_accumulated_input = false
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cfg.zoom
	cam.rotation_degrees.x = -51
	var env = Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff6ee")
	env.ambient_light_energy = .36
	cam.environment = env
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-54,-37,0)
	sun.shadow_enabled = true
	sun.light_energy = .55
	add_child(body)
	for i in [-1,1]:
		var f = group(self,Vector3(i*.19,0,0))
		feet.append(f)
		legs.append(part(self,Vector3.ZERO,Vector3.ONE,NAVY))
		part(body,Vector3(i*.41,.31,0),Vector3(.2,.46,.26),GOLD).rotation.z = i*.22
		part(body,Vector3(i*.46,.06,0),Vector3.ONE*.22,"ed995e",1)
	part(body,Vector3(0,.32,0),Vector3(.68,.7,.49),GOLD)
	part(body,Vector3(0,.92,0),Vector3(.65,.59,.59),"ffbc85")
	part(body,Vector3(0,1,.18),Vector3(.68,.4,.3),"55312c")
	part(body,Vector3(0,1.23,0),Vector3(.83,.43,.81),RED,1)
	part(body,Vector3(0,1.16,-.33),Vector3(.76,.08,.53),RED)
	part(body,Vector3(0,.37,.29),Vector3(.5,.55,.24),"147e95")
	part(body,Vector3(0,.29,.43),Vector3(.39,.22,.09),"37c8bb")
	for i in [-1,1]:
		part(body,Vector3(i*.14,.94,-.306),Vector3(.065,.105,.048),NAVY,1)
		part(body,Vector3(i*.225,.835,-.304),Vector3(.102,.05,.03),"e98666",1)
	part(body,Vector3(0,.808,-.301),Vector3(.096,.029,.018),"723d31")
	shoes.setup(self)
	add_child(aim)
	ring = part(aim,Vector3.ZERO,Vector3(.9,.24,.9),MINT,3)
	for i in 2:
		sole_marks.append(part(aim,Vector3.ZERO,Vector3(.21,.03,.4),"ffffff"))
	setup_flash()
	add_child(hud)
	hud.setup(self)
	grow()
	add_child(panel)
	if FileAccess.file_exists("user://walk.dat"):
		scores = FileAccess.open("user://walk.dat",FileAccess.READ).get_var()
	pose(0)
	add_child(menu)
	menu.setup(self)

func width_at(d):
	var offset = floori(d+.5)-int(cfg.narrow_start)
	if offset>=0 and offset%int(cfg.narrow_gap)<cfg.narrow_len:
		return minf(cfg.width,cfg.narrow_width)
	return cfg.width

func road_limit(d):
	# Reserve half a cell around each landing even at the lip of a bottleneck.
	return (minf(width_at(d-.499),width_at(d+.499))-1)*.5

func keep_inside(p):
	var bound = road_limit(-p.z)
	p.x = clampf(p.x,-bound,bound)
	return p

func grow():
	while next_row < distance+17:
		var j = next_row
		next_row += 1
		var row = group(self,Vector3(0,0,-j))
		rows.append(row)
		var width = width_at(j)
		var edge = (width-1)*.5
		var narrow = width<cfg.width
		var zone = course.environment(j)
		var path = Color(course.PATHS[zone])
		part(row,Vector3(0,-.11,0),Vector3(width,.22,1),path.to_html(false) if j%4 else path.darkened(.025).to_html(false))
		for i in [-1,1]:
			part(row,Vector3(i*(edge+5),-.18,0),Vector3(9,.32,1),course.BANKS[zone])
			part(row,Vector3(i*(edge+.62),.025,0),Vector3(.24,.15,.97),"ff862f" if narrow else "fff2ce")
			if narrow:
				part(row,Vector3(i*(edge+.62),.112,0),Vector3(.23,.025,.39),"fff2ce").rotation.y = i*.26
			if width_at(j+1)<width:
				var span = (width-width_at(j+1))*.5
				part(row,Vector3(i*(width-span)*.5,.05,-.4),Vector3(span,.1,.2),"ff862f")
			course.scenery(self,row,j,i,edge)
		course.populate(self,row,j)
	while rows.front().position.z > -distance+8:
		rows.pop_front().queue_free()
	ground.prune()
	objects = objects.filter(func(n): return n.global_position.z < -distance+6)

func spawn_item(row,x,k):
	var n = group(row,Vector3(x,0,0))
	n.set_meta("kind",k)
	if k<3:
		n.scale = Vector3(1.20,1,1.20)
		ground.pile(n,k)
	else:
		objects.append(n)
	if k==2:
		for i in range(5):
			part(n,Vector3(cos(i*2.5)*.21,.045,sin(i*2.5)*.21),Vector3(.47,.12,.43),"fffefa",1)
		part(n,Vector3(0,.09,0),Vector3(.35,.12,.33),"575746",1)
	elif k<2:
		for i in range(3):
			var w = .83-i*.2
			part(n,Vector3(.065*i,.14+i*.16,0),Vector3(w,.35,w),"81442c" if k==0 else "513128",1 if k==0 else 2)
	elif k==3:
		heart_pickup(n)
	else:
		var c = shoes.COLORS.get(k,{5:PURPLE,6:"0ed9ef",11:HEART,12:"ff6539",13:"00c887"}.get(k,GOLD))
		part(n,Vector3(0,.04,0),Vector3(.99,.25,.99),c,3)
		var sprite = Sprite3D.new()
		n.add_child(sprite)
		sprite.texture = hud.items[k]
		sprite.pixel_size = .0072
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.position.y = .55
	return n

func pose(t):
	body.position = keep_inside((feet[0].position+feet[1].position)*.5)
	body.position.y = .89+.08*sin(t*PI)-maxf(charge,0)*.09
	body.rotation.z = (.08 if side else -.08)*sin(t*PI)
	if shoes.kind==9:
		body.position.y = .9+feet[0].position.y-.18*maxf(charge,0)-.13*sin(PI*t)
		body.rotation.z = 0
	align_legs()
	var blend = smoothstep(0,1,sweeper.camera_blend)
	cam.size = cfg.zoom+blend*1.25
	cam.position = Vector3(0,10,body.position.z+5.65+blend*2.7)

func align_legs():
	for i in 2:
		var a = feet[i].position+Vector3.UP*.14
		var b = body.position+Vector3((i*2-1)*.18,.04,0)
		var leg = legs[i]
		leg.position = (a+b)*.5
		leg.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(.2,a.distance_to(b),.21))

func contact(p):
	for n in objects:
		if n.global_position.distance_to(p)<=.5:
			return n
	return null

func reach():
	return cfg.max_step+shoes.bonus()

func jump_foot(center,i):
	return center+Vector3((i*2-1)*.17,0,0)

func dirty_landing():
	if shoes.kind==9:
		return ground.at(jump_foot(target,0))!=null or ground.at(jump_foot(target,1))!=null
	return ground.at(target)!=null

func preview():
	var base = jump_center if shoes.kind==9 else feet[1-side].position
	var mouse = get_viewport().get_mouse_position()
	var point = Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(mouse),cam.project_ray_normal(mouse))
	var diff = point-base
	var limit = deg_to_rad(cfg.angle)
	var theta = clampf(atan2(diff.x,maxf(.001,-diff.z))*cfg.sense*menu.sensitivity,-limit,limit)
	var stride = lerpf(cfg.min_step,reach(),maxf(charge,0))
	target = base+Vector3(sin(theta),0,-cos(theta))*stride
	target = keep_inside(target)
	# Use the remaining stride to approach the entrance without snapping sideways.
	if target.distance_to(base)>stride+.0001:
		var dx = clampf(target.x-base.x,-stride,stride)
		var forward = sqrt(maxf(0,stride*stride-dx*dx))
		target = base+Vector3(dx,0,-forward)
		if absf(target.x)>road_limit(-target.z):
			target.z = base.z
	update_marker()

func update_marker():
	aim.position = target+Vector3.UP*.09
	sole_marks[1].visible = shoes.kind==9
	sole_marks[0].position.x = -.17 if shoes.kind==9 else 0.0
	sole_marks[1].position.x = .17
	var tint = MINT
	var duration = cfg.jump_time if shoes.kind==9 else cfg.swing
	var until_land = duration*(1.0-maxf(swing,0))
	if traffic.hit(target,until_land) or on_dog(target):
		tint = GOLD
	elif scan_left>0 and dirty_landing():
		tint = RED
	if not mats.has("ring"+tint):
		var marker = paint(tint).duplicate()
		marker.no_depth_test = true
		marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marker.render_priority = 10
		mats["ring"+tint] = marker
	ring.material_override = mats["ring"+tint]

func wait_limit():
	if distance<cfg.start_auto:
		return -1.0
	if distance<30:
		return cfg.wait1
	if distance<60:
		return cfg.wait2
	if distance<100:
		return cfg.wait3
	return cfg.wait4

func _input(e):
	if menu.moving:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if panel.visible:
			panel.cancel()
		elif menu.visible:
			menu.back()
		else:
			menu.open("pause")
		get_viewport().set_input_as_handled()
		return
	if menu.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			if menu.screen=="home" and e.keycode==KEY_ENTER:
				menu.resume()
			elif menu.screen=="over" and e.keycode==KEY_R:
				menu.restart()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if panel.visible:
			return
		if Rect2(1030,20,52,48).has_point(e.position):
			menu.open("pause")
		elif Rect2(1092,20,168,48).has_point(e.position):
			panel.show()
		elif not dead and held!=0:
			activate()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and not e.echo:
		if e.keycode==KEY_F1 and e.pressed:
			if panel.visible:
				panel.cancel()
			else:
				panel.show()
			get_viewport().set_input_as_handled()
			return
		if panel.visible:
			return
		if not dead and e.keycode==KEY_SPACE:
			stride_input(e.pressed)
			get_viewport().set_input_as_handled()

func stride_input(down):
	# Preserve a complete tap or a held press across the airborne part of a step.
	if swing>=0:
		if down:
			buffered = true
			buffer_up = false
			buffer_time = 0.0
		elif buffered:
			buffer_up = true
		return
	if down:
		if charge<0:
			auto_charge = false
			elapsed = 0
			charge = 0
		else:
			step()
	elif charge>=0 and not auto_charge:
		step()

func consume_buffer():
	if not buffered or dead:
		return
	buffered = false
	auto_charge = false
	elapsed = buffer_time
	charge = panel.curve(minf(1,elapsed/cfg.time),cfg)
	preview()
	if buffer_up:
		step()

func step():
	preview()
	last_charge = charge
	origin = feet[side].position
	if shoes.kind==9:
		sound.play("hop")
		jump_starts = [feet[0].position,feet[1].position]
		gathering = 0
	swing = 0
	charge = -1
	aim.visible = shoes.kind==9

func reward(k):
	if k==3 or k==11:
		var amount = int(cfg.extra)*(2 if k==11 else 1)
		var before = lives
		change_lives(amount)
		feedback = "红心 +%d"%(lives-before) if lives>before else "红心已满"
	elif k in shoes.TYPES:
		feedback = shoes.equip(k)
		if k==9:
			jump_center = target
			gathering = .19
	else:
		held = k
		feedback = "已装备"+hud.ACTIVES[k]
	if k not in [3,11]:
		sound.play("get")
	feedback_time = 1.3

func activate():
	sound.play("scan" if held==13 else "use")
	if held==CLOCK:
		slow_left = cfg.duration
		blink("a421ff")
		feedback = "时间缓行 · 自选出脚时机"
	elif held==13:
		scan_left = cfg.scan_time
		feedback = "探测开启 · 留意右侧预警"
	elif held==12:
		stop_left = cfg.stop_seconds
		feedback = "扫地车暂停"
	elif held==VACUUM:
		vacuum_left = cfg.vac_seconds
		sweep()
		feedback = "吸尘器启动"
	held = 0
	feedback_time = 1.0

func in_fan(p):
	var delta = Vector2(p.x-body.position.x,body.position.z-p.z)
	return delta.length()<=cfg.vac_range and delta.y>=delta.length()*cos(deg_to_rad(cfg.vac_angle*.5))

func sweep():
	ground.clean(in_fan)

func on_dog(p):
	return dog != null and dog.position.distance_to(p)<=cfg.precision

func land():
	var bike_hit = traffic.hit(target)
	var dog_hit = on_dog(target)
	var dirty = dirty_landing()
	if shoes.kind==9:
		jump_center = target
	if dirty and not bike_hit and not dog_hit:
		sound.play("splat")
	else:
		sound.play("land" if shoes.kind==9 else ("shoe" if shoes.kind else "step"))
	shoes.land(side,target,bike_hit or dog_hit)
	swing = -1
	side = 1-side
	distance = -target.z
	idle = 0.0
	var hit = contact(target)
	if bike_hit or dog_hit:
		var prize = course.reward(cfg,distance)
		if prize>=0:
			reward(prize)
		else:
			feedback = "尚未解锁道具"
		if bike_hit:
			traffic.claim()
			feedback = "踩中自行车！ "+feedback
		else:
			retire_dog()
			feedback = "踩中狗狗！ "+feedback
	elif not dirty and hit:
		reward(hit.get_meta("kind"))
		objects.erase(hit)
		hit.queue_free()
	grow()
	aim.visible = not dead

func damage(reason):
	change_lives(-1)
	if lives>0:
		feedback = "红心 −1"
		feedback_time = 1
		return
	finish(reason)

func finish(reason):
	if dead:
		return
	dead = true
	aim.hide()
	hud.queue_redraw()
	scores.append(snappedf(distance,.01))
	scores.sort()
	scores.reverse()
	if scores.size()>5:
		scores.resize(5)
	var file = FileAccess.open("user://walk.dat",FileAccess.WRITE)
	if file:
		file.store_var(scores)
	end_reason = reason
	sound.play("end")
	hud.hide()
	menu.open("over")

func bird_pile(p):
	sound.play("drop")
	for row in rows:
		if absf(row.position.z-p.z)<=.5:
			spawn_item(row,p.x,2).global_position = p
			break

func aerial(dt):
	flock.tick(dt)
	if flock.active:
		return
	if not bird and distance>=next_attack:
		sound.play("warning")
		clock = 0
		bird = group(self,Vector3.ZERO)
		warning = group(self,Vector3(body.position.x,0,body.position.z))
		part(warning,Vector3.UP*.06,Vector3(cfg.radius*2,.28,cfg.radius*2),RED,3)
		part(bird,Vector3.ZERO,Vector3(.85,.44,.48),"ffffff",1)
		part(bird,Vector3(.46,0,0),Vector3(.32,.16,.21),GOLD)
		for i in [-1,1]:
			part(bird,Vector3(0,.09,i*.42),Vector3(.36,.09,.76),NAVY)
		drop = part(self,Vector3.ZERO,Vector3(.25,.46,.25),"ffffff",1)
		drop.hide()
	if not bird:
		return
	clock += dt
	bird.position = warning.position+Vector3((clock/cfg.flight-1)*6,3,0)
	for i in [2,3]:
		bird.get_child(i).rotation.x = sin(clock*16)*.59*(1 if i==2 else -1)
	if clock>=cfg.flight:
		drop.show()
		drop.position = warning.position+Vector3.UP*(3-3*(clock-cfg.flight)/cfg.fall)
	if clock>=cfg.flight+cfg.fall:
		var p = warning.position
		var edge = road_limit(-p.z)
		p.x = clampf(p.x,-edge,edge)
		if Vector2(body.position.x-p.x,body.position.z-p.z).length()<cfg.radius:
			damage("被鸟粪击中")
		bird_pile(p)
		var exit_flight = create_tween()
		exit_flight.tween_property(bird,"position:x",11.0,.65)
		exit_flight.tween_callback(bird.queue_free)
		bird = null
		warning.queue_free()
		drop.queue_free()
		next_attack = distance+cfg.period

func plan_dog():
	var edge = road_limit(next_dog+6)
	dog_x = randf_range(-edge,edge)

func retire_dog():
	dog.queue_free()
	dog = null
	next_dog = distance+cfg.repeat
	plan_dog()

func dog_contacts(old_pos):
	var travel = dog.position.z-old_pos.z
	while dog_stride<=travel:
		var center = old_pos.lerp(dog.position,dog_stride/maxf(.00001,travel))
		for i in [[0,3],[1,2]][dog_pair]:
			var foot = paws[i]
			ground.touch(foot,center+foot.stain.position)
		dog_pair = 1-dog_pair
		dog_stride += .35
	dog_stride -= travel

func run_dog(dt):
	if not dog and distance>=next_dog:
		dog = group(self,Vector3(dog_x,0,-next_dog-6))
		trail_z = dog.position.z+1.4
		paws.clear()
		dog_stride = 0
		dog_pair = 0
		part(dog,Vector3(0,.4,0),Vector3(.54,.43,.83),"ce7537")
		part(dog,Vector3(0,.65,.37),Vector3(.59,.56,.5),"ee9847")
		part(dog,Vector3(0,.55,.65),Vector3(.34,.22,.19),"fff2d8")
		part(dog,Vector3(0,.6,.75),Vector3.ONE*.12,NAVY)
		part(dog,Vector3(0,.69,-.46),Vector3(.13,.49,.13),"ffffff").rotation.x = -.5
		for i in [-1,1]:
			part(dog,Vector3(i*.24,.92,.33),Vector3(.22,.34,.24),"74412c",2)
			part(dog,Vector3(i*.15,.73,.63),Vector3.ONE*.08,NAVY)
			for j in [-1,1]:
				var foot = part(dog,Vector3(i*.18,.17,j*.28),Vector3(.15,.32,.16),"fff1de")
				paws.append(ground.carrier(ground.paw,Vector2(.27,.28),int(cfg.paw_loss),foot))
		part(dog,Vector3.UP*.07,Vector3(cfg.precision*2,.2,cfg.precision*2),GOLD,3)
	if dog:
		var old_pos = dog.position
		dog.position.z += dt*cfg.speed
		var lane_limit = road_limit(-dog.position.z)
		dog.position.x = clampf(dog.position.x,-lane_limit,lane_limit)
		dog_contacts(old_pos)
		for i in 4:
			var phase = TAU*(dog_stride/.7)+PI*(dog_pair+(1 if i in [1,2] else 0))
			paws[i].stain.rotation.x = sin(phase)*.6
			paws[i].stain.position.y = .17+.08*(1-cos(phase))
		if dog.position.z>=trail_z:
			var p = Vector3(dog.position.x,0,trail_z-.86)
			trail_z += cfg.trail
			var allowed = absf(p.x)<=road_limit(-p.z) and not ground.at(p)
			for n in objects:
				if n.global_position.distance_to(p)<1:
					allowed = false
			if allowed:
				for row in rows:
					if absf(row.position.z-p.z)<=.5:
						spawn_item(row,p.x,1).global_position = p
						break
		if dog.position.z>body.position.z+4:
			retire_dog()

func _process(delta):
	if menu.visible or panel.visible or dead:
		return
	scan_left = maxf(0,scan_left-delta)
	feedback_time -= delta
	var slow_dt = minf(delta,slow_left)
	var dt = delta-slow_dt*(1.0-cfg.slow)
	var charge_dt = delta-slow_dt*(1.0-cfg.clock_charge)
	if buffered and not buffer_up:
		buffer_time += charge_dt
	slow_left = maxf(0,slow_left-delta)
	if vacuum_left>0:
		sweep()
	traffic.tick(dt)
	walker.tick(dt)
	run_dog(dt)
	if swing>=0:
		var jump = shoes.kind==9
		swing = minf(1,swing+delta/(cfg.jump_time if jump else cfg.swing))
		if jump:
			var height = 4.0*swing*(1.0-swing)*.93
			for i in 2:
				var center = jump_starts[i].lerp(jump_foot(target,i),swing)
				feet[i].position = center+Vector3.UP*height
		else:
			feet[side].position = keep_inside(origin.lerp(target,smoothstep(0,1,swing)))+Vector3.UP*.43*sin(PI*swing)
		pose(swing)
		if vacuum_left>0:
			sweep()
		if jump:
			update_marker()
		if swing>=1:
			if not jump:
				feet[side].position = target
			land()
			consume_buffer()
	else:
		if gathering>0:
			for i in 2:
				feet[i].position = feet[i].position.lerp(jump_foot(jump_center,i),minf(1,delta/gathering))
			gathering = maxf(0,gathering-delta)
		var tick = charge_dt
		if charge<0 and wait_limit()>=0 and slow_left<=0:
			idle += delta-slow_dt
			if idle>=wait_limit():
				auto_charge = true
				tick = idle-wait_limit()
				charge = 0
				elapsed = 0
		if charge>=0:
			elapsed += tick
			charge = panel.curve(minf(1,elapsed/cfg.time),cfg)
		pose(0)
		if vacuum_left>0:
			sweep()
		preview()
		if slow_left<=0 and charge>=1 and elapsed>=cfg.time+cfg.delay:
			step()
	if not dead:
		aerial(dt)
		if vacuum_left>0:
			sweep()
			vacuum_left = maxf(0,vacuum_left-delta)
	if not dead:
		var frozen = minf(delta,stop_left)
		stop_left -= frozen
		var free_dt = delta-frozen
		sweeper.tick(free_dt-maxf(0,slow_dt-frozen)*(1.0-cfg.slow))
	hud.queue_redraw()
