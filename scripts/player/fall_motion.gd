extends RefCounted

# Directions are in road space. The walker's facing is -Z even while sidestepping.
enum { FRONT, SIDE, SPLIT, TRIP, BACK }
const NAMES = ["前扑","侧扑","劈叉","绊倒","后摔"]
var kind = FRONT
var axis = Vector3.FORWARD
var cause = {}
var side = 1.
var duration = .50
var carriers = []
var next_contact = 0
var stages = []
const PACK_PAD = Vector3(0,-.11,.211)

func label():
	return NAMES[kind]

func setup(g):
	var width = g.cfg.b_body_patch
	for i in 6:
		carriers.append(g.ground.carrier(stamp.bind(g,width),Vector2(width,.26),int(g.cfg.b_loss)))

func stamp(n,tint,g,width):
	g.part(n,Vector3.ZERO,Vector3(width,.025,.26),tint,1)

func classify(c):
	var angle = rad_to_deg(Vector3.FORWARD.angle_to(axis))
	if angle>=180.-c.b_back_cone:
		return BACK
	var wide = cause.get("wide",0.)
	var cross = cause.get("cross",0.)
	if maxf(wide,cross)>=c.b_pose_min and cause.get("pose",0.)>cause.get("force",0.):
		return SPLIT if wide>cross else TRIP
	return SIDE if angle>=c.b_side_angle else FRONT

func prepare(g,f):
	var c = g.cfg
	kind = classify(c)
	side = signf(axis.x) if absf(axis.x)>.04 else (1. if f.center.x<0 else -1.)
	if kind==BACK:
		# Roll toward the available side of this deck, including split roads.
		var room = g.road.project(c,f.center+Vector3.RIGHT*side*.42,.18,f.center.x)
		if absf(room.x-f.center.x)<.32:
			side = -side
	duration = [c.b_drop,c.b_side_sec,c.b_split_sec,c.b_trip_sec,c.b_back_sec][kind]
	turn_time = [0.,c.b_side_up,c.b_split_up,c.b_trip_up,c.b_back_time][kind]
	next_contact = 0
	stages = [.5,1.] if kind==BACK else [1.]
	roll_side = side
	traces.clear()
	contacted.clear()

var from_prone = false
var turn_time = 0.
var roll_side = 1.
var traces = {}
var contacted = {}
var turn_index = 0
const HIP = 7
const PACK = 8
const SHOULDER = 9
const ELBOW = 10
const LEG_L = 11
const LEG_R = 12

func resting(f):
	return f.state in [f.DROP,f.WAIT,f.TURN] or (f.state==f.SLIDE and f.slide.resume==f.WAIT)

func transition(f,t):
	if f.state==f.TURN:
		return t
	if f.state==f.SLIDE:
		return f.slide.roll_progress
	return 0.

func extension(f,t):
	return smoothstep(0.,1.,t) if f.state==f.DROP else 1.-smoothstep(0.,1.,transition(f,t))

func idle(g,f):
	if f.state!=f.WAIT:
		return 0.
	return sin(TAU*f.age*g.cfg.b_idle_hz)*g.cfg.b_idle*smoothstep(0.,.23,f.age)

func brace(f,t):
	return smoothstep(.26,1.,t) if f.state==f.DROP else 1.

func deck(g,p,offset):
	return g.road.project(g.cfg,p+offset,.13,p.x)

func leg_end(g,p,i):
	var s = i*2-1
	match kind:
		BACK:
			return deck(g,p,Vector3(s*.19,0,-g.cfg.b_back_reach))
		SPLIT:
			return deck(g,p,Vector3(s*g.cfg.b_split_width,0,0))
		TRIP:
			return deck(g,p,Vector3(-s*g.cfg.b_trip_cross,0,.24+s*side*.08))
		SIDE:
			return deck(g,p,Vector3(-side*.49,.08 if s!=side else 0.,.29+s*.12))
	return deck(g,p,Vector3(.24*s,0,g.cfg.b_prone_legs))

func foot(g,f,i,t,home):
	var s = i*2-1
	var p = leg_end(g,f.center,i)
	if f.state==f.DROP:
		var arrive = .50 if kind==BACK else .8
		p = f.feet[i].lerp(p,smoothstep(0.,arrive,t))
		if kind==TRIP and s==side:
			p.y += g.cfg.b_trip_lift*sin(PI*t)
	else:
		var u = smoothstep(0.,1.,transition(f,t))
		p = p.lerp(home,u)
		if kind==BACK:
			p.x += roll_side*.23*sin(PI*u)
			p.y += (.19+.06*s*roll_side)*sin(PI*u)+maxf(0.,s*idle(g,f))*.12
		if kind==SPLIT:
			p.y += .08*sin(PI*u)+.018*absf(idle(g,f))
	return g.road.project(g.cfg,p,.13,f.center.x)

func elbow(g,f):
	return deck(g,f.center,Vector3(side*g.cfg.b_side_reach,0,-.38))

func joint(g,f,i,t):
	var base = f.points[i]
	var p = f.center
	var s = (i%2)*2-1
	var local = base
	var off = idle(g,f)
	match kind:
		BACK:
			local = deck(g,p,Vector3(.56*s,.025,.23))
			if i>=2:
				local = p.lerp(leg_end(g,p,i-2),.53)+Vector3.UP*(.18+.055*s*off)
		SPLIT:
			local = deck(g,p,Vector3(s*.36,.02,.15))
			if i>=2:
				local = p.lerp(leg_end(g,p,i-2),.58)+Vector3.UP*(.028+.019*s*off)
		TRIP:
			if i<2:
				local = deck(g,p,Vector3(.23*s,.17+.035*off,-.30))
		SIDE:
			if i<2:
				local = deck(g,p,Vector3(side*(g.cfg.b_side_reach-.18),0.,-.58))
				if s!=side:
					local = deck(g,p,Vector3(side*.08,.31+.04*off,-.37))
			else:
				local = deck(g,p,Vector3(-side*.37,.14 if s!=side else .015,-.08))
	var u = smoothstep(.12,1.,transition(f,t))
	return local.lerp(base,u)+Vector3.UP*.10*sin(PI*u)

func torso(g,f,t):
	var c = g.cfg
	var h = g.hero
	var u = transition(f,t)
	var tuck = sin(PI*u)
	var amount = extension(f,t)
	var breath = idle(g,f)
	var pitch = -1.39
	var level = c.b_low
	var nod = .52
	var twist = 0.
	var roll = 0.
	match kind:
		BACK:
			var sit = smoothstep(0.,.50,t) if f.state==f.DROP else 1.
			var lie = smoothstep(.50,1.,t) if f.state==f.DROP else 1.
			pitch = lerpf(.26,deg_to_rad(c.b_back_pitch),lie)
			level = lerpf(f.start.y,.13,sit)+.22*lie
			nod = .38*lie+.06*breath
			roll = -roll_side*deg_to_rad(c.b_roll)*tuck
			twist = roll_side*.66*tuck
		SPLIT:
			level = .126
			pitch = -.17+.05*breath
			roll = .035*breath
			nod = -.23
		TRIP:
			level = .36
			pitch = -.61+.06*breath
			twist = side*.12
			nod = -.18
		SIDE:
			level = .30
			pitch = -1.39
			twist = -side*deg_to_rad(c.b_side_roll)
			nod = .24+.08*breath
		FRONT:
			level = .27
			pitch = -1.53+.04*breath
	if kind==TRIP and f.state==f.DROP:
		pitch -= .54*sin(PI*t)
	if kind==SPLIT and f.state==f.DROP:
		pitch -= .18*sin(PI*t)
	var target = Basis.from_euler(Vector3(pitch,twist if kind!=BACK else 0.,0.))
	if kind==SIDE:
		target = target*Basis(Vector3.UP,side*1.32)
	var rest = amount if f.state!=f.DROP else 1.
	var forward = Basis(Vector3.RIGHT,-1.39)
	var end = forward.slerp(target,rest)
	if f.state==f.DROP:
		end = Basis.IDENTITY.slerp(target,smoothstep(0.,1.,t) if kind!=BACK else smoothstep(0.,.5,t))
	if kind==BACK:
		end = Basis(Vector3.UP,twist)*end
	elif kind!=FRONT:
		roll -= roll_side*tuck*.41
	h.chest.basis = Basis(Vector3.BACK,roll)*end
	h.neck.rotation.x = lerpf(.52,nod,rest)
	var y = lerpf(c.b_low,level,amount)+.10*tuck
	if f.state==f.DROP:
		y = level if kind==BACK else lerpf(f.start.y,level,amount)
	if kind==BACK:
		var press = smoothstep(.5,1.,t) if f.state==f.DROP else 1.-smoothstep(0.,.24,u)
		var pad = h.pack.to_global(PACK_PAD)
		y = lerpf(y,g.body.position.y+.015-pad.y,press)
	if f.state==f.DROP:
		var rebound = clampf((f.age/duration-c.b_landing)/(1.-c.b_landing),0.,1.)
		y += c.b_bounce*sin(PI*rebound)*(1.-rebound)
		for i in 2:
			var arm = h.arms[i]
			arm[0].rotation.z += (i*2-1)*sin(t*PI)*.75
			arm[0].rotation.x += sin(t*PI)*(-.96 if kind==BACK else 1.22)
	g.body.position.y = y

# Joint indices 0..3 use the palm/knee carriers. 4..6 are the chest.
# Other contacts stay attached to the same body part across pose changes.
func pads(g,f,p,u=0.):
	var c = g.cfg
	var result = {}
	var supports = f.supports(g,p)
	if kind==FRONT or u>=1.:
		for i in 4:
			result[i] = supports[i]
		if kind==FRONT:
			for i in 3:
				result[4+i] = deck(g,p,Vector3((i-1)*c.b_chest/3.,0,-(c.b_palm+c.b_knee)*.5))
		return result
	if u<.42 and kind!=TRIP:
		result[HIP] = p
	match kind:
		BACK:
			if u<.39:
				var pitch = deg_to_rad(c.b_back_pitch)
				var reach = .266*sin(pitch)+.449*cos(pitch)
				result[PACK] = deck(g,p,Vector3(roll_side*u*.27,0,reach))
		SPLIT:
			if u<.6:
				for i in 2:
					result[LEG_L+i] = p.lerp(leg_end(g,p,i),.58*(1.-smoothstep(0.,1.,u)))
		SIDE:
			if u<.52:
				result[SHOULDER] = deck(g,p,Vector3(side*c.b_side_reach*(1.-u),0,-.26))
				result[ELBOW] = deck(g,p,Vector3(side*c.b_side_reach,0,-.38))
				result[int(side>0)] = deck(g,p,Vector3(side*(c.b_side_reach-.18),0,-.58))
		TRIP:
			result[2] = supports[2]
			result[3] = supports[3]
	if u>=.24 and u<.82 and kind in [BACK,SIDE]:
		var across = smoothstep(.24,.82,u)
		result[SHOULDER] = deck(g,p,Vector3(roll_side*c.b_turn_arc*sin(PI*across),0,lerpf(.30 if kind==BACK else -.26,-.40,across)))
	if u>=.76:
		result[2] = supports[2]
		result[3] = supports[3]
	return result

func sample(g,f,p,u=0.,still=false,only_hip=false):
	var positions = {HIP:p} if only_hip else pads(g,f,p,u)
	var harm = ""
	for i in positions:
		var q = positions[i]
		if not g.road.contains(g.cfg,q):
			continue
		var carrier = f.contacts[i] if i<4 else (f.slide.chest[i-4] if i<7 else carriers[i-HIP])
		var patch = g.ground.at(q,f.event)
		if still and (not patch or carrier.last_source==patch.node.get_instance_id()):
			continue
		if not patch and traces.has(i) and traces[i].distance_to(q)<g.cfg.b_smear:
			carrier.last_source = -1
			continue
		if i>=4 and f.state==f.SLIDE:
			carrier.yaw = atan2(f.slide.heading.x,f.slide.heading.z)
		var before = carrier.amount
		var hit = g.ground.touch(carrier,q,f.event)
		if carrier.amount<before:
			traces[i] = q
		if hit!="" and not contacted.has(carrier.last_source):
			contacted[carrier.last_source] = true
			harm = hit
	if harm!="" and (not f.spent or still):
		f.spent = true
		g.sound.play("splat")
		g.damage(harm)

func stationary(g,f):
	sample(g,f,f.center,0.,true)

func drop(g,f,t):
	var progress = minf(1.,t/g.cfg.b_landing)
	while next_contact<stages.size() and progress>=stages[next_contact]:
		var stage = stages[next_contact]
		f.weight = smoothstep(0.,.88,stage)
		f.pose(g,stage)
		if next_contact==0:
			g.impact.fall(g)
		sample(g,f,f.center,0.,false,stage<1.)
		if kind==SPLIT:
			for i in 2:
				if not g.dead:
					f.spent = g.shoes.land(i,g.feet[i].position,false,false,f.event,true,f.spent)
		next_contact += 1
		if g.dead:
			return
	f.weight = smoothstep(0.,.88,progress)
	f.pose(g,progress)

func begin_turn():
	turn_index = 1

func sweep_turn(g,f,u):
	# Sample at fixed intervals so a long frame cannot tunnel past a thin stain.
	var count = ceili((1.6+g.cfg.b_turn_arc*PI)/g.cfg.b_sample)
	while turn_index<=count and float(turn_index)/count<=u+.000001:
		sample(g,f,f.center,float(turn_index)/count)
		turn_index += 1
		if g.dead:
			return

func turn(g,f,u):
	sweep_turn(g,f,u)
	if not g.dead:
		f.pose(g,u)

func finish_turn():
	kind = FRONT
	turn_time = 0.

func skid_scale(g):
	var c = g.cfg
	return [c.b_front_skid,c.b_side_skid,c.b_split_skid,c.b_trip_skid,c.b_back_skid][kind]
