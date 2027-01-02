extends Node3D

var park = preload("res://scripts/view/park.gd").new()
var cam = Camera3D.new()
var art = preload("res://scripts/view/moving_art.gd").new()
var hero = preload("res://scripts/view/hero.gd").new()
var body = Node3D.new()
var crown_height = 0.0
var pacing = preload("res://scripts/actors/event_pacing.gd").new()
var flock = preload("res://scripts/actors/flock.gd").new()
var canine = preload("res://scripts/actors/dog.gd").new()
var single_bird = preload("res://scripts/actors/single_bird.gd").new()
var rewards = preload("res://scripts/items/rewards.gd").new()
var course = preload("res://scripts/world/course.gd").new()
var feet = []
var jump_starts = []
var jump_center = Vector3.ZERO
var sole_marks = []
var gathering = 0.0
var ground = preload("res://scripts/world/ground.gd").new()
var shoes = preload("res://scripts/player/shoes.gd").new()
var legs = []
var side = 0
var fall = preload("res://scripts/player/fall.gd").new()
var road = preload("res://scripts/world/road.gd").new()
var road_art = preload("res://scripts/view/road_art.gd").new()
var recovery = preload("res://scripts/player/recovery.gd").new()
var balance = preload("res://scripts/player/balance.gd").new()
var aim = Node3D.new()
var ring
var charge = -1.0
var swing = -1.0
var origin = Vector3.ZERO
var target = Vector3.ZERO
var rows = []
var objects = []
var next_row = -5
var impact = preload("res://scripts/view/impact.gd").new()
var recoil = preload("res://scripts/player/recoil.gd").new()
var furthest = 0.0
var distance = 0.0:
	set(value):
		distance = value
		furthest = maxf(furthest,value)
var panel = preload("res://scripts/game/tuning.gd").new()
var cfg
var encounter
var sweeper = preload("res://scripts/actors/sweeper.gd").new()
var movers = preload("res://scripts/actors/movers.gd").new()
var car = preload("res://scripts/actors/car.gd").new()
var traffic = preload("res://scripts/actors/traffic.gd").new()
var health = preload("res://scripts/player/health.gd").new()
var stride = preload("res://scripts/player/stride.gd").new()
var journal = preload("res://scripts/game/run_log.gd").new()
var show_input = false
var replay_source
const CLOCK = 5
const VACUUM = 6
var held = 0
var suction = preload("res://scripts/items/vacuum.gd").new()
var overlap = MeshInstance3D.new()
var vacuum_left = 0.0
var stop_left = 0.0
var slow_left = 0.0
var elapsed = 0.0
var walker = preload("res://scripts/actors/pedestrian.gd").new()
var departing = []

var last_charge = 0.0
var feedback = ""
var feedback_time = 0.0
const PURPLE = "a460ff"

var dead = false
var scores = []


var menu = preload("res://scripts/ui/menu.gd").new()
var sound = preload("res://scripts/view/sound.gd").new()
var end_reason = ""
var radar = preload("res://scripts/items/radar.gd").new()
var scan_left = 0.0:
	set(value):
		var toggle = (scan_left>0)!=(value>0)
		scan_left = value
		if toggle:
			ground.set_carrier_highlight(value>0)
			radar.reset()
			if aim.visible and ring:
				update_marker()
			hud.queue_redraw()

var font = SystemFont.new()
var mats = {}
const MINT = "16e8bd"
const RED = "ff413d"
const NAVY = "19334a"
const GOLD = "ffbf23"


var hud = preload("res://scripts/ui/hud.gd").new()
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
	var delta = health.change(amount)
	if delta>0:
		record("heal",delta)
		sound.play("heal")
		blink("00ed64")
	elif delta<0:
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
	if panel.developer_build() and not replay_source and "--encounters" in OS.get_cmdline_user_args() and not get_tree().has_meta("practice_boot"):
		get_tree().set_meta("practice_boot",true)
		var args = OS.get_cmdline_user_args()
		var drill = 15 if "--fork-a" in args else (151 if "--fork-b" in args else 13)
		if "--series" in args:
			drill = preload("res://scripts/world/encounter.gd").SERIES
		if "--impact" in args:
			drill = 8
		get_tree().set_meta("practice",{"id":drill})
		get_tree().set_meta("play_now",true)
	panel.setup(font,get_tree().get_meta("practice",{}))
	journal.setup(panel.values,replay_source)
	cfg = journal.cfg
	if panel.developer_build() and not journal.replay and panel.practice.id>=0:
		encounter = preload("res://scripts/world/encounter.gd").new()
		encounter.configure(self,panel.practice)
	course.zone_length = int(cfg.zone_length)
	course.rng.seed = journal.run_seed
	course.decoration.seed = journal.run_seed+1
	rewards.setup(self)
	ground.setup(self)
	suction.setup(self)
	pacing.setup(self)
	movers.setup(self)
	car.setup(self)
	movers.add_controller(car,true)
	movers.add_controller(traffic)
	movers.add_controller(walker)
	traffic.setup(self)
	flock.setup(self)
	sweeper.game = self
	health.reset(cfg)
	single_bird.setup(self)
	canine.setup(self)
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
	art.g = self
	hero.build(self)
	shoes.setup(self)
	park.setup(self,sun)
	add_child(aim)
	balance.setup(self)
	fall.setup(self)
	ring = part(aim,Vector3.ZERO,Vector3(.9,.24,.9),MINT,3)
	ring.add_child(overlap)
	overlap.mesh = ImmediateMesh.new()
	overlap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		sole_marks.append(part(aim,Vector3.ZERO,Vector3(.21,.03,.4),"ffffff"))
	setup_flash()
	add_child(hud)
	hud.setup(self)
	grow()
	add_child(panel)
	if encounter:
		encounter.start(self)
	if FileAccess.file_exists("user://balance-scores.dat"):
		scores = FileAccess.open("user://balance-scores.dat",FileAccess.READ).get_var()
	pose(0)
	add_child(menu)
	menu.setup(self)
	RenderingServer.frame_pre_draw.connect(render_impact)

func render_impact():
	impact.render(self)

func width_at(d):
	return course.width_for(cfg,d)

func road_limit(d):
	# Reserve half a cell around each landing even at the lip of a bottleneck.
	return (minf(width_at(d-.499),width_at(d+.499))-1)*.5

func keep_inside(p):
	return road.project(cfg,p)

func grow(min_horizon=0.):
	var horizon = maxf(distance+17,min_horizon)
	if encounter and not encounter.volley.is_empty():
		horizon = maxf(horizon,encounter.last_drop+1.)
	while next_row < horizon:
		var j = next_row
		next_row += 1
		var row = group(self,Vector3(0,0,-j))
		rows.append(row)
		var width = width_at(j)
		var edge = (width-1)*.5
		var narrow = width<cfg.width
		var zone = course.environment(j)
		ground.set_surfaces(row,width,zone)
		var k = road.kind(cfg,j)
		if k not in [road.FULL,road.CENTER]:
			road_art.paint(self,row,j,zone,k)
			course.populate(self,row,j)
			continue
		if zone==0:
			park.tile(row,j,0,width)
		else:
			var path = Color(course.PATHS[zone])
			part(row,Vector3(0,-.11,0),Vector3(width,.22,1),path.to_html(false) if j%4 else path.darkened(.025).to_html(false)).set_meta("terrain",true)
		for i in [-1,1]:
			if zone==0:
				park.verge(row,j,i,width,narrow)
			else:
				part(row,Vector3(i*(edge+5),-.18,0),Vector3(9,.32,1),course.BANKS[zone]).set_meta("terrain",true)
				part(row,Vector3(i*(edge+.62),.025,0),Vector3(.24,.15,.97),"ff862f" if narrow else "fff2ce")
			if narrow:
				part(row,Vector3(i*(edge+.62),.112,0),Vector3(.23,.025,.39),"fff2ce").rotation.y = i*.26
			if width_at(j+1)<width and road.kind(cfg,j+1)==road.CENTER:
				var span = (width-width_at(j+1))*.5
				part(row,Vector3(i*(width-span)*.5,.05,-.4),Vector3(span,.1,.2),"ff862f")
			if zone==0:
				continue
			if road.kind(cfg,j-1)==road.JUNCTION or road.kind(cfg,j+1)==road.JUNCTION or road.kind(cfg,j+2)==road.JUNCTION:
				continue
			var scenery = group(row,Vector3.ZERO)
			course.scenery(self,scenery,j,i,edge)
			if scenery.get_child_count():
				scenery.position.x = scenery.get_child(0).position.x
				for piece in scenery.get_children():
					piece.position.x -= scenery.position.x
		course.populate(self,row,j)
	while rows.front().position.z > -distance+8:
		rows.pop_front().queue_free()
	ground.prune()
	objects = objects.filter(func(n): return n.global_position.z < -distance+6)

func spawn_item(row,x,k):
	return rewards.spawn_item(row,x,k)

func stride_duration():
	if shoes.kind==9:
		return cfg.jump_time
	# The support foot stays planted during a swing. Use the reachable landing,
	# including road clipping, for both the prediction and the animation.
	var meters = target.distance_to(feet[1-side].position)
	return stride.walk_seconds(cfg,meters,stride.pace(self))

func stride_rise(phase):
	return jump_height(phase) if shoes.kind==9 else 0.0

func torso_height(phase,crouch):
	if shoes.kind==9:
		return .9-.18*crouch-.13*sin(PI*phase)
	return .89+.08*sin(PI*phase)-.09*crouch

func foot_level():
	return minf(feet[0].position.y,feet[1].position.y)

# Body centre and support height for a stride starting now or already in flight.
func predict_stance(fraction,seconds):
	var start = maxf(0,swing)
	var phase = lerpf(start,1,fraction)
	var p = body.position.lerp(target,fraction)
	if shoes.kind!=9:
		var moving = origin if swing>=0 else feet[side].position
		p = keep_inside((moving.lerp(target,smoothstep(0,1,phase))+feet[1-side].position)*.5)
	var low = foot_level()-stride_rise(start)+stride_rise(phase)
	p.y = low+torso_height(phase,0)+shoes.height_after(seconds)
	return [p,low]

func pose(t):
	body.position = (feet[0].position+feet[1].position)*.5
	if shoes.kind!=9 or (swing<0 and not recovery.active):
		body.position = keep_inside(body.position)
	body.position.y = foot_level()+torso_height(t,maxf(charge,0))+shoes.lift
	var sway = .08+deg_to_rad(cfg.stilt_sway)*shoes.lift/cfg.stilt_lift
	if not fall.active():
		body.rotation.y = -lerpf(balance.facing,balance.locked.get("yaw",balance.facing),t)
	body.rotation.z = 0.0 if shoes.kind==9 else (sway if side else -sway)*sin(t*PI)
	hero.animate(t)
	if not fall.active():
		follow_player()

func follow_player():
	park.follow()
	var blend = sweeper.camera_progress()
	cam.size = cfg.zoom+blend*1.25
	cam.position = Vector3(0,10,body.position.z+5.65+blend*2.7)
	if encounter and not encounter.volley.is_empty():
		encounter.frame_fork(self)
	elif flock.watch_entry>=0 or flock.fork_entry>=0:
		flock.frame_approach()

func align_legs():
	park.follow()
	hero.solve_legs()

# Check the circular base against each landing sole on the road plane.
# The course controls where items spawn. A sole may overlap the near edge.
func floor_items(p,both):
	var hits = []
	var soles = shoes.carriers if shoes.kind else shoes.bare
	for item in objects:
		for i in (2 if both else 1):
			var foot = jump_foot(p,i) if both else p
			var delta = item.global_position-foot
			var half = soles[i if both else side].size*.5
			var offset = (Vector2(delta.x,delta.z).abs()-half).max(Vector2.ZERO)
			if offset.length_squared()<=.25:
				hits.append(item)
				break
	return hits

func reach():
	return cfg.max_step+shoes.bonus()

func jump_foot(center,i):
	return center+Vector3((i*2-1)*.17,0,0)

func dirty_landing():
	if shoes.kind==9:
		return ground.at(jump_foot(target,0))!=null or ground.at(jump_foot(target,1))!=null
	return ground.at(target)!=null

func aim_angle(base,mouse,angle=null):
	var point = Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(mouse),cam.project_ray_normal(mouse))
	var diff = point-base
	var limit = deg_to_rad(cfg.angle if angle==null else angle)
	return clampf(atan2(diff.x,maxf(.001,-diff.z))*cfg.sense*menu.sensitivity,-limit,limit)

func preview(launch=false):
	var base = jump_center if shoes.kind==9 else feet[1-side].position
	if fall.active():
		base = fall.center
	var theta = aim_angle(base,get_viewport().get_mouse_position(),cfg.b_angle if fall.active() else cfg.angle)
	if launch:
		if journal.replay:
			theta = journal.angles.pop_front()
		else:
			journal.angles.append(theta)
	if fall.active():
		fall.preview(self,theta)
		return
	var length = lerpf(cfg.min_step,reach(),maxf(charge,0))
	target = base+Vector3(sin(theta),0,-cos(theta))*length
	var intended = target
	target = road.move(cfg,base,target,shoes.kind==9,length)
	balance.predict(self,base,intended,launch)
	update_marker()

func update_marker():
	# Offset toward the camera along the sightline, preserving the exact screen point.
	aim.position = target+cam.global_basis.z*.1
	sole_marks[1].visible = shoes.kind==9
	sole_marks[0].position.x = -.17 if shoes.kind==9 else 0.0
	sole_marks[1].position.x = .17
	ring.material_override = marker_material(MINT)
	for mark in sole_marks:
		if mark.visible:
			mark.material_override = marker_material(RED if ground.at(target+mark.position) else "ffffff")
	update_overlap()
	balance.draw_hint(self)

func marker_material(tint):
	if not mats.has("ring"+tint):
		var marker = paint(tint).duplicate()
		marker.no_depth_test = true
		marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marker.render_priority = 10 if tint==MINT else 11
		mats["ring"+tint] = marker
	return mats["ring"+tint]

# Sample the rim independently of the actual contact points inside it.
func update_overlap():
	var nearby = []
	for patch in ground.patches:
		var d = patch.node.global_position-target
		if absf(d.x)<=.45+patch.size.x*.5 and absf(d.z)<=.45+patch.size.y*.5:
			nearby.append(patch)
	var mesh = overlap.mesh
	mesh.clear_surfaces()
	overlap.visible = false
	if nearby.is_empty():
		return
	const N = 96
	for i in N:
		var angle = TAU*(i+.5)/N
		var axis = Vector3(cos(angle),0,sin(angle))
		for patch in nearby:
			if not ground.contains(patch,target+axis*.3915):
				continue
			if not overlap.visible:
				overlap.show()
				mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,marker_material(RED))
			var a = Vector3(cos(TAU*i/N),0,sin(TAU*i/N))
			var b = Vector3(cos(TAU*(i+1)/N),0,sin(TAU*(i+1)/N))
			for v in [a*.36,a*.51,b*.51,a*.36,b*.51,b*.36]:
				mesh.surface_add_vertex(v)
			break
	if overlap.visible:
		mesh.surface_end()

func _input(e):
	if encounter and menu.screen=="over" and not menu.moving and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F1:
		move_child(panel,-1)
		panel.visible = not panel.visible
		if not panel.visible:
			panel.cancel()
		get_viewport().set_input_as_handled()
		return
	if encounter and not panel.visible and not menu.moving and not menu.visible and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_R:
		get_viewport().set_input_as_handled()
		get_tree().set_meta("play_now",true)
		get_tree().call_deferred("reload_current_scene")
		return
	if encounter and panel.visible and menu.visible and not (e is InputEventKey and e.keycode==KEY_ESCAPE):
		return
	if journal.replay or menu.moving or (dead and not menu.visible):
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
		if hud.PAUSE.has_point(e.position):
			menu.open("pause")
		elif not dead and held!=0:
			activate()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and not e.echo:
		if e.keycode==KEY_F1 and e.pressed and panel.developer_build():
			if panel.visible:
				panel.cancel()
			else:
				panel.show()
			get_viewport().set_input_as_handled()
			return
		if panel.visible:
			return
		if e.keycode==KEY_F2 and e.pressed and panel.developer_build():
			show_input = not show_input
			get_viewport().set_input_as_handled()
			return
		if encounter and encounter.complete:
			return
		if not dead and (e.keycode==KEY_SPACE or e.physical_keycode==KEY_SPACE):
			stride_input(e.pressed)
			get_viewport().set_input_as_handled()

func record(kind,value=""):
	journal.event(self,kind,value)

func stride_input(down):
	journal.command("down" if down else "up")
	record("press" if down else "release")
	record("input",stride.input(self,down))

func reconcile_input():
	if stride.held and not Input.is_key_pressed(KEY_SPACE):
		stride_input(false)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not journal.replay:
		if not dead and not menu.visible and not panel.visible:
			menu.open("pause")

func _exit_tree():
	journal.close_run(self,"abandoned")

func step():
	preview(true)
	if fall.active():
		fall.launch(self)
		return
	record("step","%.6f %.6f"%[target.x,-target.z])
	last_charge = charge
	origin = feet[side].position
	if shoes.kind==9:
		sound.play("hop")
		jump_starts = [feet[0].position,feet[1].position]
		gathering = 0
	swing = 0
	charge = -1
	aim.visible = shoes.kind==9

func reward(k,screen_origin=null):
	rewards.reward(k,screen_origin)

func activate():
	if not held:
		return
	hud.release_item(held,hud.ACTIVE_SLOT,"use")
	journal.command("use")
	record("use",held)
	sound.play("scan" if held==13 else "use")
	if held==CLOCK:
		slow_left = cfg.duration
		blink("a421ff")
	elif held==13:
		scan_left = cfg.scan_time
		feedback = "橙红是现有污物，紫色是预测"
	elif held==12:
		stop_left = cfg.stop_seconds
		radar.reset()
		blink("42bfff")
	elif held==VACUUM:
		vacuum_left = cfg.vac_seconds
	feedback_time = 1.0 if held==13 else 0.0
	held = 0

func in_fan(p):
	return suction.contains(p)

func sweep(seconds):
	suction.drain(seconds)

func land():
	var raised = movers.landing(target,0,true)
	var dirty = dirty_landing()
	if shoes.kind==9:
		jump_center = target
	if not dirty and not raised:
		sound.play("clack" if shoes.kind==4 else ("land" if shoes.kind==9 else ("shoe" if shoes.kind else "step")))
	var base = feet[1-side].position if shoes.kind!=9 else (jump_starts[0]+jump_starts[1])*.5
	recovery.remember(self,base)
	var traveled = target.distance_to(base)
	journal.total_stride += traveled
	distance = -target.z
	record("land","%.5f %.5f"%[target.x,traveled])
	hero.landed()
	balance.land(self)
	fall.spent = land_on_floor(target,raised,shoes.kind==9,fall.event if fall.pending else 0)
	swing = -1
	side = 1-side
	if dead:
		return
	movers.payout()
	grow()
	aim.visible = not dead

func land_on_floor(p,raised,both,event=0,standing=false,spent=false):
	# Snapshot contact before shoes can wear out or be replaced by a pickup.
	var hits = [] if raised else floor_items(p,both)
	var hurt = shoes.land(side,p,raised,both,event,standing,spent)
	if not dead:
		for hit in hits:
			objects.erase(hit)
			rewards.road_pickup(hit.get_meta("kind"))
			reward(hit.get_meta("kind"),cam.unproject_position(hit.global_position))
			hit.queue_free()
	return hurt

func damage(reason):
	if dead:
		return
	change_lives(-1)
	record("hurt",reason)
	hud.release_item(3,hud.heart_position(health.hp),"break")
	if health.hp>0:
		feedback_time = 0
		return
	finish(reason)

func finish(reason,chased=false):
	if dead:
		return
	dead = true
	fall.marker.hide()
	end_reason = reason
	record("death",reason)
	if journal.replay or journal.mode=="simulation":
		return
	aim.hide()
	hud.queue_redraw()
	if encounter:
		hud.hide()
		if chased:
			movers.fx.launch_player()
		else:
			show_results()
		return
	scores.append(snappedf(furthest,.01))
	scores.sort()
	scores.reverse()
	if scores.size()>5:
		scores.resize(5)
	var file = FileAccess.open("user://balance-scores.dat",FileAccess.WRITE)
	if file:
		file.store_var(scores)
	hud.hide()
	if chased:
		movers.fx.launch_player()
	else:
		show_results()

func show_results():
	sound.play("end")
	menu.open("over")

func bird_pile(p):
	if not road.contains(cfg,p):
		return
	sound.play("drop")
	for row in rows:
		if absf(row.position.z-p.z)<=.5:
			spawn_item(row,p.x,2).global_position = p
			break

# Orthographic camera. Only scenery-side travel is stretched on wide displays.
func below_screen(node,depth,height):
	var last = node.position+Vector3(0,height,-depth)
	return cam.unproject_position(last).y>get_viewport().get_visible_rect().size.y+4

func side_edge():
	var size = get_viewport().get_visible_rect().size
	return cam.size*.5*size.x/maxf(1,size.y)+1.15

func crossing_x(x,inner,span,edge):
	var t = clampf((absf(x)-inner)/span,0,1)
	return x+signf(x)*maxf(0,edge-inner-span)*t*t

func depart(node,velocity,phase):
	movers.depart(node,velocity)
	departing.append({"node":node,"v":velocity,"phase":phase})

func exits(dt):
	for i in range(departing.size()-1,-1,-1):
		var entry = departing[i]
		var n = entry.node
		n.position += entry.v*dt
		entry.phase += dt*15
		flap(n,entry.phase)
		var below = cam.unproject_position(n.position+Vector3.UP*1.4).y>get_viewport().get_visible_rect().size.y
		if absf(n.position.x)>side_edge() or below:
			movers.remove(n)
			n.queue_free()
			departing.remove_at(i)

func flap(node,phase):
	art.flap(node,phase)

func _process(delta):
	if menu.visible or panel.visible or (encounter and encounter.complete and not dead):
		return
	impact.tick(delta)
	movers.fx.fly(delta)
	if dead:
		return
	journal.begin()
	advance(delta)
	journal.tick(delta)
	if dead:
		journal.close_run(self,end_reason)

func jump_height(t):
	return 4.0*t*(1.0-t)*cfg.jump_height

func resolve_movers(dt):
	single_bird.tick(dt)
	if not dead:
		movers.collide()
		if not recovery.active:
			movers.payout()

func advance(delta):
	hero.tick(delta)
	balance.tick(self,delta)
	pacing.tick(delta)
	scan_left = maxf(0,scan_left-delta)
	feedback_time -= delta
	var slow_dt = minf(delta,slow_left)
	recovery.burst = maxf(0.,recovery.burst-delta)
	if swing<0 and not recovery.active:
		recovery.stride_velocity *= pow(.5,delta/cfg.b_decay)
	var dt = fall.world_seconds(self,delta)*recovery.world
	var charge_dt = delta-slow_dt*(1.0-cfg.clock_charge)
	stride.advance(charge_dt)
	if encounter:
		encounter.tick(self,dt)
	movers.begin_frame()
	shoes.advance(delta)
	movers.advance_clock(delta,dt,recovery.world)
	slow_left = maxf(0,slow_left-delta)
	if vacuum_left>0:
		sweep(minf(delta,vacuum_left))
		vacuum_left = maxf(0,vacuum_left-delta)
	exits(dt)
	canine.tick(dt)
	recoil.settle(self,delta)
	if recoil.active and (recoil.hold>0 or recoil.duration<=0):
		hero.animate(0)
	if recovery.active:
		recovery.advance(self,delta,slow_dt,dt)
	elif fall.active():
		fall.advance(self,delta,charge_dt)
		if not dead:
			resolve_movers(dt)
	elif recoil.active:
		recoil.advance(self,delta)
		if dead:
			return
		resolve_movers(dt)
		if not recoil.active and not fall.begin(self) and not recoil.begin(self) and not recovery.begin(self):
			stride.landed(self)
	elif swing>=0:
		var jump = shoes.kind==9
		swing = minf(1,swing+delta/stride_duration())
		if jump:
			var height = jump_height(swing)
			for i in 2:
				var center = jump_starts[i].lerp(jump_foot(target,i),swing)
				feet[i].position = center+Vector3.UP*height
		else:
			feet[side].position = keep_inside(origin.lerp(target,smoothstep(0,1,swing)))+Vector3.UP*.43*sin(PI*swing)
		pose(swing)
		if jump:
			update_marker()
		resolve_movers(dt)
		if dead:
			return
		if swing>=1:
			if not jump:
				feet[side].position = target
			land()
			if not dead and not fall.begin(self) and not recoil.begin(self) and not recovery.begin(self):
				stride.landed(self)
	else:
		if gathering>0:
			for i in 2:
				feet[i].position = feet[i].position.lerp(jump_foot(jump_center,i),minf(1,delta/gathering))
			gathering = maxf(0,gathering-delta)
		var force_step = stride.tick(self,charge_dt)
		pose(0)
		resolve_movers(dt)
		if dead:
			return
		if not recoil.begin(self) and not recovery.begin(self):
			preview()
			if force_step:
				step()
	suction.tick(delta)
	if not dead:
		sweeper.tick(movers.electric_dt)
	if scan_left>0 and not dead:
		pacing.forecast()
		radar.update(self,delta)
	movers.fx.markers(delta)
	movers.fx.electricity(delta)
	sound.track_sources()
	hud.advance_ui(delta)
	hud.queue_redraw()
