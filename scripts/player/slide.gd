extends RefCounted

# A single skid owns its time budget, accumulated path and ground damage.
var pending = Vector3.ZERO
var velocity = Vector3.ZERO
var grace = 0.
var hold = 0.
var elapsed = 0.
var travel = 0.
var anchor = Vector3.ZERO
var heading = Vector3.ZERO
var speed = 0.
var sample_index = 1
var remaining = 0.
var origin = Vector3.ZERO
var resume = 0
var initial_weight = 1.
var rise_age = 0.
var chest = []
var rolling = false
var roll_progress = 0.
var roll_distance = 0.
var roll_start = 0.
var last_hit = ""

func setup(g):
	for i in 3:
		var size = g.cfg.b_chest/3.
		chest.append(g.ground.carrier(smear.bind(g,size),Vector2(size,.24),int(g.cfg.b_loss)))

func smear(node,tint,g,width):
	g.part(node,Vector3(0,.018,0),Vector3(width,.027,.24),tint,1)

func reset():
	pending = Vector3.ZERO
	rolling = false
	roll_progress = 0.
	grace = 0.
	velocity = Vector3.ZERO

func impulse(c,mass,relative,normal):
	relative.y = 0.
	var approach = relative.length()
	if approach<.00001:
		return Vector3.ZERO
	var incoming = relative/approach
	normal.y = 0.
	var axis = normal.normalized() if normal.length_squared()>.000001 else incoming
	var closing = incoming.dot(axis)
	if closing<=0.:
		return Vector3.ZERO
	var ratio = pow(mass/c.player_mass,c.b_mass)
	var kick = approach*c.b_velocity*2.*ratio/(1.+ratio)/c.b_resist
	return incoming.lerp(axis*closing,c.b_normal)*kick

func hit(g,a,q,p,relative):
	var f = g.fall
	var c = g.cfg
	var normal = g.movers.contact_offset(a,q,p)
	var kick = impulse(c,a.mass,relative,normal)*(c.bump_push*.01)
	if f.motion.resting(f):
		kick *= f.motion.skid_scale(g)
	var strength = kick.length()
	var feedback = clampf(strength/c.b_interrupt,.08,1.)
	if grace>0 or strength<=c.b_min_hit:
		return feedback
	if f.state in [f.DROP,f.TURN]:
		# Let the original foot, hand and knee contacts finish exactly once.
		if strength>pending.length():
			pending = kick
	else:
		begin(g,kick)
	return feedback

func begin_pending(g):
	if pending.is_zero_approx():
		return false
	begin(g,pending)
	pending = Vector3.ZERO
	return true

func begin(g,kick):
	var c = g.cfg
	var f = g.fall
	if f.state!=f.SLIDE:
		rise_age = f.age if f.state==f.RISE else 0.
		resume = f.WAIT if f.state==f.WAIT else f.RISE
		if g.charge>=0:
			g.stride.queue.push_front({"time":g.elapsed,"released":not g.stride.held})
			g.charge = -1.
		f.marker.hide()
		f.state = f.SLIDE
		f.age = 0.
		f.length = 0.
		f.spent = false
		initial_weight = f.weight
		elapsed = 0.
		travel = 0.
		origin = f.center
		velocity = Vector3.ZERO
		f.motion.traces.clear()
		rolling = false
		roll_progress = 0.
		hold = c.b_pause*c.bump_pause*.01 if kick.length()>=c.b_pause_hit else 0.
	if kick.length()>=c.b_interrupt:
		resume = f.WAIT
	# Only the unspent momentum is carried into the next segment.
	velocity = (velocity+kick).limit_length(sqrt(2.*c.b_drag*maxf(0.,c.b_limit-travel)))
	anchor = f.center
	heading = velocity.normalized()
	speed = velocity.length()
	remaining = speed/c.b_drag
	sample_index = 1
	if resume==f.WAIT and not rolling and f.motion.kind!=f.motion.FRONT and speed>=c.b_roll_hit and absf(heading.x)>=c.b_roll_side:
		rolling = true
		roll_distance = maxf(.15,minf(c.b_roll_distance,speed*speed/(2.*c.b_drag)))
		roll_start = travel
		f.motion.roll_side = signf(heading.x)
		f.motion.begin_turn()
	last_hit = "冲击 %.2f 米/秒" % kick.length()
	g.record("slide_hit","%.4f %.4f %.4f"%[kick.x,kick.z,travel])

func constrained(g,p,q):
	# At a narrowing the lip blocks forward motion, never pull sideways
	# through the verge. Stay on the same connected piece of road.
	q.z = minf(0.,q.z)
	q = g.road.move(g.cfg,p,q,false,p.distance_to(q)+.0001)
	return q if g.ground.support(q) else p

func sample(g,p):
	var f = g.fall
	var c = g.cfg
	if f.weight<.75:
		# During a late rise the soles support the slide.
		f.spent = g.shoes.land(g.side,p,false,true,f.event,true,f.spent)
		return
	f.motion.sample(g,f,p,roll_progress)

func roll_to(g,p,distance):
	if not rolling:
		return
	var f = g.fall
	roll_progress = clampf((distance-roll_start)/roll_distance,0.,1.)
	var saved = f.center
	f.center = p
	f.motion.sweep_turn(g,f,roll_progress)
	f.center = saved

func advance(g,dt):
	var f = g.fall
	var c = g.cfg
	dt = minf(dt,maxf(0.,c.b_lock-elapsed))
	elapsed += dt
	if resume==f.WAIT:
		f.weight = lerpf(initial_weight,1.,smoothstep(0.,minf(.15,c.b_lock),elapsed))
	var paused = minf(dt,hold)
	hold -= paused
	var move = minf(remaining,dt-paused)
	remaining = maxf(0.,remaining-move)
	var u = remaining*c.b_drag
	velocity = heading*u
	# Integrate friction analytically. Sample at fixed path distances so
	# the number of deposits and the transferred masses do not depend on FPS.
	var d = maxf(0.,(speed*speed-u*u)/(2.*c.b_drag))
	var done = remaining<=.00001 or elapsed>=c.b_lock-.00001
	var spacing = c.b_sample
	while sample_index*spacing<=d+.000001:
		var point = constrained(g,anchor,anchor+heading*spacing)
		if not point.is_equal_approx(anchor):
			roll_to(g,point,travel+point.distance_to(f.center))
			if not g.dead:
				sample(g,point)
		anchor = point
		sample_index += 1
		if g.dead:
			return
	# A hard stop should release control immediately. Glancing hits can
	# continue along a rail, but never spend the remaining distance in place.
	if not done and paused<dt and constrained(g,anchor,anchor+heading*spacing).is_equal_approx(anchor):
		done = true
		remaining = 0.
	var next = constrained(g,anchor,anchor+heading*maxf(0.,d-(sample_index-1)*spacing))
	roll_to(g,next,travel+next.distance_to(f.center))
	if g.dead:
		return
	if done and not next.is_equal_approx(anchor):
		sample(g,next)
		if g.dead:
			return
	f.center = next
	f.length = origin.distance_to(next)
	travel += move*(u+.5*c.b_drag*move)
	g.distance = -f.center.z
	f.points = f.supports(g,f.center)
	f.pose(g,0.)
	if not done:
		return
	if rolling and roll_progress>=.999:
		f.motion.finish_turn()
	rolling = false
	roll_progress = 0.
	velocity = Vector3.ZERO
	grace = c.b_grace
	f.state = resume
	f.age = rise_age if resume==f.RISE else 0.
	f.length = 0.
	g.grow()
	last_hit += "   位移 %.2f 米"%origin.distance_to(f.center)
	g.record("slide_end","%.4f %.4f %d"%[f.center.x,-f.center.z,resume])
	if f.waiting():
		g.stride.landed(g)

func lean(g):
	var k = g.cfg.b_feedback*minf(1.,velocity.length()/g.cfg.b_interrupt)
	var h = g.hero
	h.chest.rotation.y += .37*k*heading.x
	h.chest.rotation.z -= .21*k*heading.x
	h.chest.rotation.x -= .16*k*heading.z
	h.pelvis.position.y -= .08*k
	h.neck.rotation.x += .22*k*heading.z
	h.pack.rotation.z += .16*k*heading.x

func camera_lag(g):
	var fade = smoothstep(0.,.24,minf(remaining,g.cfg.b_lock-elapsed))
	return clampf(origin.z-g.fall.center.z,-.62,.62)*fade
