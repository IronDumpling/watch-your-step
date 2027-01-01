extends RefCounted

# Road coordinates: +x right, -z forward. Each beat owns one button edge.
var active = false
var first_elapsed = 0.
var axis = Vector3.FORWARD
var cause = {}
var kick = Vector3.ZERO
var stride_velocity = Vector3.ZERO
var load_left = 0.
var number = 0
var age = 0.
var duration = 0.
var window = 0.
var grade = ""
var cued = false
var anchor = Vector3.ZERO
var starts = []
var both = false
var step_size = 0.
var ideal = Vector3.ZERO
var burst = 0.
var burst_at = Vector3.ZERO
var perfect = false
var result = ""
var world = 1.

func enabled(g):
	return g.cfg.b_chain and g.cfg.b_mode==2

func remember(g,base):
	var v = (g.target-base)/maxf(.01,g.stride_duration())
	stride_velocity = stride_velocity.lerp(v,1.-g.cfg.b_memory) if not stride_velocity.is_zero_approx() else v
	stride_velocity.y = 0.

func impact(g,a,risk_scale=1.):
	if not enabled(g) or g.movers.frame_seconds<=0.:
		return
	# The actor displacement already includes the clock and electrical stoppage.
	var v = (a.node.position-a.before)/g.movers.frame_seconds
	v.y = 0.
	var j = v*(2.*a.mass/(a.mass+g.cfg.player_mass))*g.cfg.b_force*risk_scale*g.balance.impact_scale(g)
	kick = (kick+j).limit_length(g.cfg.b_load)

func begin(g):
	if not enabled(g) or g.dead or active:
		return false
	var b = g.balance
	var c = g.cfg
	var force = kick
	kick = Vector3.ZERO
	if not b.unstable and force.length()<c.b_enter:
		return false
	var s = b.last
	var run = Vector3.ZERO
	var risk = 0.
	if b.unstable and not s.is_empty():
		run = s.target-s.base
		run.y = 0.
		risk = s.height*(s.pose+c.b_turn_weight*s.turn)
	cause = s.duplicate() if risk>force.length() else {}
	var inertia = run.normalized()*risk+stride_velocity*c.b_momentum+force
	stride_velocity = Vector3.ZERO
	load_left = minf(c.b_load,maxf(c.b_enter,inertia.length()))
	axis = inertia.normalized() if inertia.length()>.001 else Vector3(b.direction,0,-.5).normalized()
	active = true
	first_elapsed = 0.
	b.unstable = true
	b.tries = 0
	b.notice_left = 0.
	b.locked = {}
	b.impulse = 0.
	g.gathering = 0.
	if g.charge>=0:
		g.stride.queue.push_front({"time":g.elapsed,"released":not g.stride.held})
		g.charge = -1.
	number = 0
	g.record("recovery_begin","%.5f %.5f %.5f"%[axis.x,axis.z,load_left])
	start_beat(g)
	return true

func start_beat(g):
	var c = g.cfg
	number += 1
	age = 0.
	grade = ""
	cued = false
	both = g.shoes.kind==9
	g.gathering = 0.
	starts = [g.feet[0].position,g.feet[1].position]
	anchor = (starts[0]+starts[1])*.5 if both else starts[1-g.side]
	anchor.y = 0.
	var intensity = clampf(load_left/c.b_load,0.,1.)
	step_size = lerpf(c.b_short,c.b_far,intensity)
	duration = maxf(.24,c.b_beat-c.b_hectic*intensity)
	window = minf(duration*.8,minf(c.b_widest,c.b_window+c.b_ease*(number-1)))
	world = minf(1.,c.b_slow+(number-1)*c.b_faster)
	g.balance.direction = axis.x
	g.aim.show()
	ideal = landing(g,0.)
	g.target = ideal
	mark(g)

func landing(g,angle):
	var offset = axis.rotated(Vector3.UP,angle)*step_size
	# Keep space for the free foot when the momentum points straight ahead.
	if not both:
		offset.x += (1 if g.side else -1)*.29*absf(axis.z)
	var p = anchor+offset
	p.z = minf(0.,p.z)
	# A narrowing stops a sideways stumble at its lip.
	return g.road.move(g.cfg,anchor,p,both,offset.length())

func steering(g):
	if g.journal.replay:
		return g.journal.angles.pop_front()
	var mouse = g.get_viewport().get_mouse_position()
	var q = Plane(Vector3.UP,0).intersects_ray(g.cam.project_ray_origin(mouse),g.cam.project_ray_normal(mouse))
	var aim = q-anchor
	if not both:
		aim.x -= (1 if g.side else -1)*.29*absf(axis.z)
	aim.y = 0.
	var limit = deg_to_rad(g.cfg.b_steer)
	var turn = clampf(axis.signed_angle_to(aim.normalized(),Vector3.UP)*g.cfg.sense*g.menu.sensitivity,-limit,limit) if aim.length()>.03 else 0.
	g.journal.angles.append(turn)
	return turn

func mark(g):
	g.update_marker()
	g.balance.arc.hide()
	for m in g.sole_marks:
		m.rotation.y = 0.
	g.ring.material_override = g.marker_material("ffb423" if not cued else ("fff7d9" if exact(g) else "ffd45e"))

func exact(g):
	return duration-age<=g.cfg.b_exact+.000001

func radius(g):
	var left = duration-age
	if not cued:
		return lerpf(.45,g.cfg.b_ring,clampf((left-window)/(duration-window),0.,1.))
	if exact(g):
		return .3915
	return lerpf(.3915+g.cfg.b_band,.45,clampf((left-g.cfg.b_exact)/maxf(.001,window-g.cfg.b_exact),0.,1.))

func press(g):
	if not active or grade!="":
		return
	# The stride latch still owns the press until release. No buffered parry.
	if number==1 and not cued and first_elapsed+.000001<g.cfg.get("b_first_grace",0.):
		g.record("brace_ignored",first_elapsed)
		return
	grade = "early" if not cued else ("perfect" if exact(g) else "good")
	g.record("brace","%d %s %.5f"%[number,grade,duration-age])
	if grade=="early":
		g.sound.play("snap")

func advance(g,dt,slow_dt,world_dt):
	first_elapsed += dt
	var previous_age = age
	age += dt-slow_dt*(1.-1./g.cfg.b_clock)
	if grade=="" and previous_age<duration:
		g.target = landing(g,steering(g))
		if not cued and duration-age<=window+.000001:
			cued = true
			g.sound.play("brace")
	var t = minf(1.,age/duration)
	for i in 2:
		if both or i==g.side:
			var end = g.jump_foot(g.target,i) if both else g.target
			var p = starts[i].lerp(end,smoothstep(0.,1.,t))
			g.feet[i].position = (p if both else g.keep_inside(p))+Vector3.UP*g.cfg.b_foot_up*sin(PI*t)
	g.pose(t)
	mark(g)
	g.resolve_movers(world_dt)
	if not g.dead and t>=1. and (grade!="" or age>=duration+g.cfg.b_late):
		finish_beat(g)

func finish_beat(g):
	var b = g.balance
	var c = g.cfg
	var raised = g.movers.landing(g.target,0,true)
	for i in 2:
		if both or i==g.side:
			g.feet[i].position = g.jump_foot(g.target,i) if both else g.target
	g.distance = -g.target.z
	g.jump_center = g.target
	g.hero.landed()
	var success = grade in ["good","perfect"]
	var falling = not success and c.b_fall and g.distance>=c.b_intro
	if falling:
		g.fall.request(axis.x,axis*load_left+kick,cause if kick.length()<load_left else {})
	var hurt = g.land_on_floor(g.target,raised,both,g.fall.event if falling else 0)
	g.side = 1-g.side
	g.movers.payout()
	if g.dead:
		active = false
		return
	g.grow()
	if g.shoes.kind==9 and not both:
		g.jump_center = g.keep_inside((g.feet[0].position+g.feet[1].position)*.5)
		g.gathering = .19
	perfect = grade=="perfect"
	var error = minf(1.,g.target.distance_to(ideal)/step_size)
	var delta = Vector2(g.target.x-anchor.x,anchor.z-g.target.z)
	var spread = b.local_step(g,delta,b.facing).x*(-1. if g.side else 1.)
	var stance = 0. if both else maxf(b.ramp(spread,c.b_wide,c.b_wide_end),b.ramp(-spread,c.b_cross,c.b_cross_end))
	var gain = (c.b_perfect if perfect else c.b_good)*maxf(.15,1.-error*c.b_penalty-stance*c.b_support)
	var motion = g.target-anchor
	motion.y = 0.
	var residual = axis.lerp(motion.normalized(),c.b_follow).normalized()*maxf(0.,load_left-gain)+kick
	kick = Vector3.ZERO
	load_left = minf(c.b_load,residual.length())
	g.record("recovery_step","%d %s %.5f %.5f %.5f"%[number,grade if grade!="" else "miss",g.target.x,g.target.z,load_left])
	if success:
		burst_at = g.target
		burst = .29
		g.sound.play("precise" if perfect else "steady")
		g.impact.pulse(g,(.36 if perfect else .14)*c.b_flash)
		if load_left>c.b_finish:
			axis = residual.normalized()
			cause = {}
			start_beat(g)
			return
	active = false
	world = 1.
	b.unstable = false
	b.previous = Vector2.ZERO
	b.course_yaw = b.facing
	b.last_jump_x = 0.
	b.preview = {}
	if not success:
		b.failures += 1
		result = "过早" if grade=="early" else "未按"
		# A buffered walk must not silently become the player's manual crawl.
		g.stride.queue.clear()
		if falling:
			g.fall.spent = hurt
			g.fall.begin(g)
			return
		b.message(g,result+" · 免摔保护")
	else:
		result = "完美回稳" if perfect else "站稳了"
		b.message(g,result+" · %d 步"%number)
	g.stride.landed(g)

func stats():
	return "回稳 %d 步   剩余 %.2f   窗口 %d ms"%[number,load_left,roundi(window*1000)]
