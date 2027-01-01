extends RefCounted

enum { WALK, DROP, WAIT, CRAWL, RISE, SLIDE, TURN }
var slide = preload("res://scripts/player/slide.gd").new()
var motion = preload("res://scripts/player/fall_motion.gd").new()
var state = WALK
var pending = false
var event = 0
var spent = false
var age = 0.
var weight = 0.
var direction = 0.
var center = Vector3.ZERO
var start = Vector3.ZERO
var goal = Vector3.ZERO
var length = 0.
var feet = []
var contacts = []
var marker = Node3D.new()
var marks = []
var from_points = []
var points = []
var planted = false
var lead = 0
const PLANT = .48

# Hand i travels with the opposite knee. Keep the other diagonal planted.
func phase(i,t):
	return smoothstep(0.,PLANT,t) if i==lead or i==3-lead else smoothstep(.52,1.,t)

func setup(g):
	slide.setup(g)
	motion.setup(g)
	g.add_child(marker)
	marker.hide()
	for i in 4:
		var size = g.cfg.b_hand_size if i<2 else g.cfg.b_knee_size
		contacts.append(g.ground.carrier(stamp.bind(g,size,i<2),Vector2.ONE*size,int(g.cfg.b_loss)))
		if i<2:
			var n = g.group(marker,Vector3.ZERO)
			stamp(n,"ffffff",g,.26,true)
			for piece in n.get_children():
				piece.material_override = g.marker_material("16384c")
				piece.material_override.render_priority = 9
			stamp(n,"ffffff",g,.19,true)
			marks.append(n)

func stamp(n,tint,g,size,hand):
	g.part(n,Vector3.ZERO,Vector3(size*.9,.023,size*(.78 if hand else 1.)),tint,1)
	if hand:
		for j in 4:
			g.part(n,Vector3((j-1.5)*size*.22,0,-size*.43),Vector3(size*.18,.024,size*.42),tint,1)

# Integrate the overlap of the clock, drop and EMP in real seconds.
func world_seconds(g,dt,skip=0.):
	var slow = minf(dt,g.slow_left)
	var end = clampf(motion.duration-age,0.,dt) if state==DROP else 0.
	var clock_loss = 1.-g.cfg.slow
	var elapsed = dt-skip-maxf(0.,slow-skip)*clock_loss
	var falling = maxf(0.,end-skip)-maxf(0.,minf(end,slow)-skip)*clock_loss
	return maxf(0.,elapsed-falling*(1.-g.cfg.b_drop_world))

func active():
	return state!=WALK

func waiting():
	return state==WAIT

func busy():
	return active() and not waiting()

func label():
	return ["",motion.label(),"爬一步","爬行","起身","滑行","撑起"][state]

func request(sign_x,momentum=Vector3.ZERO,stance={}):
	momentum.y = 0.
	motion.axis = momentum.normalized() if momentum.length()>.001 else Vector3(sign_x,0,-1.).normalized()
	motion.cause = stance.duplicate()
	pending = true
	direction = motion.axis.x
	event += 1

func supports(g,p):
	var result = []
	for i in 4:
		var x = g.cfg.b_hand_x if i<2 else g.cfg.b_knee_x
		var z = g.cfg.b_palm if i<2 else g.cfg.b_knee
		var q = p+Vector3(x*(2*(i%2)-1),0,-z)
		q = g.road.project(g.cfg,q,contacts[i].size.x*.5,p.x)
		result.append(q)
	return result

func begin(g):
	if not pending or g.dead:
		return false
	pending = false
	state = DROP
	slide.reset()
	g.recoil.pending_hold = 0.
	g.aim.hide()
	g.gathering = 0.
	age = 0.
	length = 0.
	start = g.body.position
	var landing = g.road.project(g.cfg,Vector3(start.x,0,-g.distance),.5,g.target.x if g.road.divided(g.road.kind(g.cfg,g.distance)) and absf(g.target.z+g.distance)<.01 else start.x)
	center = g.road.project(g.cfg,landing+Vector3.RIGHT*direction*g.cfg.b_shift,.5,landing.x)
	points = supports(g,center)
	feet = [g.feet[0].position,g.feet[1].position]
	motion.prepare(g,self)
	g.record("fall","%s %.4f %.4f"%[motion.label(),motion.axis.x,motion.axis.z])
	return true

func preview(g,theta):
	if not waiting():
		return
	var reach = lerpf(g.cfg.b_min,g.cfg.b_max,maxf(0,g.charge))
	goal = center+Vector3(sin(theta),0,-cos(theta))*reach
	# Stop before a narrowing if moving sideways to fit would exceed the crawl.
	for i in range(1,13):
		var raw = center.lerp(goal,i/12.)
		var q = g.road.project(g.cfg,raw,.5,center.x)
		if q.distance_to(center)>reach+.0001 or absf(q.x-raw.x)>reach:
			goal = center.lerp(goal,(i-1)/12.)
			break
	goal = g.road.move(g.cfg,center,goal,false,reach)
	length = center.distance_to(goal)
	g.target = goal
	marker.show()
	var next = supports(g,goal)
	for i in 2:
		marks[i].visible = g.charge>=0
		marks[i].position = next[i]+g.cam.global_basis.z*.12
		var mat = g.marker_material(g.RED if g.ground.at(next[i]) else g.MINT)
		for j in range(5,10):
			marks[i].get_child(j).material_override = mat

func launch(g):
	if not waiting():
		return
	marker.hide()
	motion.from_prone = motion.turn_time<=0.
	state = TURN if motion.turn_time>0. else CRAWL
	planted = false
	event += 1
	spent = false
	g.charge = -1
	age = 0.
	start = center
	lead = g.side if absf(goal.x-start.x)<.03 else int(goal.x>start.x)
	points = supports(g,center)
	from_points = points
	if state==CRAWL:
		points = supports(g,goal)
	else:
		motion.begin_turn()
	g.record("crawl","%.5f %.5f"%[goal.x,-goal.z])

func touch(g,indices):
	var harm = ""
	for i in indices:
		var c = contacts[i]
		var before = c.last_source
		if state==CRAWL and points[i].is_equal_approx(from_points[i]):
			continue
		var hit = g.ground.touch(c,points[i],event)
		if hit!="" and before!=c.last_source and not motion.contacted.has(c.last_source):
			motion.contacted[c.last_source] = true
			harm = hit
	if not spent and harm!="":
		spent = true
		g.sound.play("splat")
		g.damage(harm)

func overlap(g,a,q):
	if motion.resting(self) and motion.kind==motion.BACK:
		var pack = g.hero.pack.global_position
		if g.movers.overlaps(a,q,pack,pack.y-.20,pack.y+.20,.24):
			return true
	if motion.resting(self) and weight>.55:
		for part in [g.hero.chest.to_global(Vector3.UP*.45),g.hero.neck.global_position,g.feet[0].position,g.feet[1].position]:
			if g.movers.overlaps(a,q,part,part.y-.15,part.y+.18,.16):
				return true
	if motion.resting(self) and weight>=.75:
		for pad in motion.pads(g,self,center,motion.transition(self,age/maxf(.01,motion.turn_time))).values():
			if g.movers.overlaps(a,q,pad,0.,.18,.1):
				return true
	if weight<.75:
		return false
	for i in 4:
		var p = g.hero.arms[i%2][1].get_node("Palm").global_position if i<2 else g.hero.knees[i%2][2].position
		var r = contacts[i].size.x*.5
		if g.movers.overlaps(a,q,p,p.y-r,p.y+r,r):
			return true
	return false

func advance(g,dt,charge_dt):
	var c = g.cfg
	age += dt
	slide.grace = maxf(0.,slide.grace-dt)
	match state:
		SLIDE:
			slide.advance(g,dt)
		DROP:
			var t = minf(1.,age/motion.duration)
			motion.drop(g,self,t)
			if t>=1 and not g.dead:
				state = WAIT
				age = 0.
				if not g.dead and not slide.begin_pending(g):
					g.stride.landed(g)
		WAIT:
			var release = g.stride.tick(g,charge_dt)
			pose(g,0.)
			motion.stationary(g,self)
			if g.dead:
				return
			g.preview()
			if release:
				g.step()
		TURN:
			var progress = minf(1.,age/motion.turn_time)
			motion.turn(g,self,progress)
			if progress>=1. and not g.dead:
				motion.finish_turn()
				state = WAIT
				age = 0.
				if not slide.begin_pending(g):
					state = CRAWL
					points = supports(g,goal)
		CRAWL:
			var t = minf(1.,age/c.b_crawl)
			# Reach, load the planted palm, then pull the hips through.
			var travel = .35*smoothstep(.04,PLANT,t)+.65*smoothstep(.42,.96,t)
			center = g.keep_inside(start.lerp(goal,travel))
			pose(g,t)
			if not planted and t>=PLANT:
				planted = true
				touch(g,[lead,3-lead])
			if t>=1 and not g.dead:
				g.distance = -goal.z
				g.grow()
				touch(g,[1-lead,2+lead])
				state = RISE
				age = 0.
		RISE:
			var t = minf(1.,age/c.b_stand)
			weight = 1.-smoothstep(0.,1.,t)
			pose(g,t)
			if t>=1:
				state = WALK
				g.jump_center = center
				g.balance.previous = Vector2.ZERO
				g.balance.reset_heading()
				g.balance.last_jump_x = 0.
				g.balance.recover(g)
				g.aim.show()
				g.gathering = 0.
				g.pose(0)
				g.land_on_floor(center,false,true,event,true,spent)
				if not g.dead:
					g.record("stand",g.distance)
					g.stride.landed(g)

func pose(g,t):
	var h = g.hero
	g.shoes.advance(0)
	var custom = motion.resting(self)
	for i in 2:
		var foot = g.jump_foot(center,i)
		var back = g.keep_inside(foot+Vector3.BACK*.29)
		if custom:
			foot = motion.foot(g,self,i,t,back)
		elif state==CRAWL:
			var u = phase(2+i,t)
			var trailing = start.lerp(goal,u)+Vector3.BACK*.29
			foot = g.keep_inside(g.jump_foot(trailing,i))+Vector3.UP*g.cfg.b_lift*sin(PI*u)
			if motion.from_prone:
				foot = motion.leg_end(g,start,i).lerp(foot,smoothstep(0.,.38,t))
		elif state==RISE or (state==SLIDE and slide.resume==RISE):
			var u = smoothstep(.23*i,.74+.23*i,t if state==RISE else slide.rise_age/g.cfg.b_stand)
			foot = back.lerp(foot,u)+Vector3.UP*.12*sin(PI*u)
		else:
			foot = back
		g.feet[i].position = foot
	g.pose(0)
	var p = center+Vector3.UP*(g.cfg.b_low+.008*sin(h.time*5.))
	if state==DROP:
		p = start.lerp(p,weight)
	elif state==RISE or state==SLIDE:
		p = g.body.position.lerp(p,weight)
	g.body.position = p
	g.body.rotation = Vector3.ZERO
	h.pelvis.position *= 1.-weight
	h.chest.rotation = h.chest.rotation.lerp(Vector3(-1.39,0,0),weight)
	h.neck.rotation.x += (.52+.12*sin(h.time*3.))*weight
	if custom:
		motion.torso(g,self,t)
	if state==CRAWL:
		var lift = 1.-smoothstep(0.,.35,t) if motion.from_prone else 0.
		g.body.position.y -= lift*(g.cfg.b_low-.27)
		h.chest.rotation.x -= .14*lift
		var swing = sin(TAU*t)
		var side = float(lead*2-1)
		var turn = atan2(goal.x-start.x,start.z-goal.z) if length>.001 else 0.
		var reach = sin(PI*t)
		var roll = deg_to_rad(g.cfg.b_twist)
		# Load the supporting side. The shoulders lead and the hips counter-rotate.
		h.pelvis.position.x = -side*g.cfg.b_sway*swing
		h.pelvis.position.y = -.06*absf(swing)+.036*reach
		h.chest.rotation.y = -.42*turn*reach+side*roll*sin(PI*smoothstep(.04,.91,t))
		h.chest.rotation.z = side*roll*swing
		h.chest.rotation.x -= .12*absf(swing)
		h.neck.rotation.x += .15*swing
		h.pack.rotation.z -= side*.15*swing
		g.body.rotation.y = -side*roll*.56*reach
	if state==SLIDE:
		slide.lean(g)
	h.solve_legs()
	g.follow_player()
	if motion.resting(self) and motion.kind==motion.BACK:
		# Keep the cap clear of the stride bar while the head swings back.
		g.cam.position.z += g.cfg.b_back_camera*motion.extension(self,t)
	if state==SLIDE:
		g.cam.position.z += slide.camera_lag(g)
	if state==CRAWL:
		# Ease camera travel across the pull instead of pinning the hips on screen.
		g.cam.position.z += lerpf(start.z,goal.z,smoothstep(.29,1.,t))-center.z
	var brace = motion.brace(self,t) if custom else weight
	for i in 4:
		var j = i%2
		var target = motion.joint(g,self,i,t) if custom else points[i]
		if state==CRAWL:
			var u = phase(i,t)
			var lift = g.cfg.b_lift*sin(PI*u)
			target = from_points[i].lerp(target,u)+Vector3((2*j-1)*lift*(.85 if i<2 else .38),lift,0)
		if i<2:
			var arm = h.arms[j]
			var shoulder = arm[0].global_position
			var palm = arm[1].get_node("Palm").global_position.lerp(target+Vector3.UP*.075,brace)
			var delta = palm-shoulder
			var pole = Vector3(j*2-1,0,.65).slide(delta.normalized()).normalized()
			var elbow = shoulder+delta*.44+pole*sqrt(maxf(0.,.243*.243-delta.length_squared()*.194))
			if custom and motion.kind==motion.SIDE and j==int(motion.side>0):
				elbow = elbow.lerp(motion.elbow(g,self)+Vector3.UP*.08,motion.extension(self,t))
			aim_bone(arm[0],elbow,.243)
			aim_bone(arm[1],palm,.309)
		else:
			var n = h.knees[j]
			var hip = g.body.transform*(h.pelvis.position+Vector3((j*2-1)*h.HIP,.035,0))
			var knee = n[2].position.lerp(target+Vector3.UP*.093,brace)
			h.segment(n[0],hip,knee)
			h.segment(n[1],knee,n[4].position)
			n[2].position = knee
			n[3].position = n[4].position+(knee-n[4].position).normalized()*.072
			n[3].quaternion = n[1].quaternion

func aim_bone(node,end,size):
	var axis = end-node.global_position
	node.global_basis = Basis(Quaternion(Vector3.DOWN,axis.normalized())).scaled_local(Vector3(1,axis.length()/size,1))
