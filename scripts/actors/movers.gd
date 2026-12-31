extends RefCounted

# All positions are in road space. Path callbacks take future simulation seconds.
var wallet_path = "user://balance-wallet.cfg"
var game
var fx = preload("res://scripts/view/mover_fx.gd").new()
var actors = []
var controllers = []
var electric_dt = 0.0
var balance = 0
var earned = 0
var contacts = 0
var last_contact = ""
var payout_rng = RandomNumberGenerator.new()
var emp_at_start = 0.
var slow_at_start = 0.
var frame_seconds = 0.
var pending = []
var previous_body
var previous_floor
var previous_phase
var raised_this_step = false

func setup(root):
	game = root
	fx.game = root
	payout_rng.seed = game.journal.run_seed+47
	var file = ConfigFile.new()
	if game.journal.mode in ["human","custom"] and file.load(wallet_path)==OK:
		balance = maxi(0,int(file.get_value("wallet","tokens",0)))

# A custom controller owns animation and contact sampling. Automatic movers
# use their forecast as the actual movement law, including EMP time.
func add_controller(controller,electric=false):
	controllers.append([controller,electric])

func register(node,label,radius,bottom,top,path:Callable,options={}):
	var a = {"node":node,"coins":options.get("coins",1),"push_scale":options.get("push_scale",1.),"impact_sound":options.get("impact_sound","hit_default"),"mass":options.get("mass",1.0),"label":label,"radius":radius,"bottom":bottom,"top":top,
		"path":path,"before":node.position,"paid":false,"interrupt":options.get("interrupt",Callable()),"marker":null,
		"automatic":options.get("automatic",true),"electric":options.get("electric",false),"air":options.get("air",false),
		"lateral":options.get("lateral",false),"half_length":options.get("half_length",0.0),"carrier":null,"sample":null}
	# Feet and wheels can supply their own contact pattern. Otherwise sample the base.
	if not options.get("custom_contacts",false):
		a.carrier = game.ground.carrier(game.ground.sole,Vector2(.27,.46),int(game.cfg.foot_loss))
	if a.electric:
		fx.device(node,Vector3.UP*(top+.045))
	actors.append(a)
	game.record("target",label)
	return a

func wallet_total():
	# Non-standard runs preview gains without writing to the player's wallet.
	return balance if game.journal.mode=="human" else balance+earned

func outbound(t,node,velocity):
	return node.position+velocity*t

func depart(node,velocity):
	for a in actors:
		if a.node==node:
			a.path = outbound.bind(node,velocity)
			return

func remove(node):
	for a in actors:
		if a.node==node:
			actors.erase(a)
			return

func advance_clock(delta,dt,world=1.):
	emp_at_start = game.stop_left
	slow_at_start = game.slow_left
	frame_seconds = delta
	var frozen = minf(delta,game.stop_left)
	game.stop_left -= frozen
	electric_dt = (delta-frozen-maxf(0,minf(delta,game.slow_left)-frozen)*(1-game.cfg.slow))*world
	for a in actors:
		if a.automatic:
			a.node.position = a.path.call(electric_dt if a.electric else dt)
	for entry in controllers:
		entry[0].tick(electric_dt if entry[1] else dt)

func delay():
	return game.stop_left-minf(game.stop_left,game.slow_left)*(1-game.cfg.slow)

func future(a,t):
	return a.path.call(maxf(0,t-delay()) if a.electric else t)

func begin_frame():
	actors = actors.filter(func(a):return is_instance_valid(a.node) and not a.node.is_queued_for_deletion())
	previous_body = game.body.position
	previous_floor = game.foot_level()
	previous_phase = game.swing
	for a in actors:
		a.before = a.node.position

# Upright volumes with rounded ends along the road. A landing uses the
# sole point; body contacts include the player's horizontal radius.
func contact_offset(a,q,p):
	var axis = Vector3.RIGHT if a.get("lateral",false) else Vector3.BACK
	if a.has("axis_at"):
		axis = a.axis_at.call(q)
	var offset = p-q
	return offset-axis*clampf(offset.dot(axis),-a.half_length,a.half_length)

func overlaps(a,q,p,low,high,radius):
	if high<q.y+a.bottom or low>q.y+a.top:
		return false
	var offset = contact_offset(a,q,p)
	var r = a.radius+radius
	return offset.x*offset.x+offset.z*offset.z<=r*r

func body_overlap(a,q,p,low):
	return overlaps(a,q,p,low,p.y+lerpf(game.crown_height,game.cfg.b_top,game.fall.weight),game.cfg.body_radius)

func sole_overlap(a,q,p):
	return overlaps(a,q,p,p.y,p.y+.08,0.0)

func on_landing_path(a):
	if game.fall.active():
		return false
	if game.recovery.active:
		return sole_overlap(a,future(a,maxf(0.,game.recovery.duration-game.recovery.age)*game.recovery.world),game.target)
	var duration = game.stride_duration()
	var remaining = duration*(1.0-maxf(0,game.swing))
	var time = remaining-minf(remaining,game.slow_left)*(1-game.cfg.slow)
	var q = future(a,time)
	return sole_overlap(a,q,game.target)

func landing(p,after=0.0,claim=false):
	var raised = claim and raised_this_step
	if claim:
		raised_this_step = false
	for a in actors.duplicate() if claim else actors:
		var q = future(a,after) if after>0 else a.node.position
		if not sole_overlap(a,q,p):
			continue
		raised = true
		if claim:
			resolve_contact(a,p,-1.,null,not game.recovery.active and not game.fall.active())
	return raised

func touch(carrier,p):
	return game.ground.touch(carrier,p)

func trace(a):
	if not a.carrier:
		return
	var steps = maxi(1,ceili(a.before.distance_to(a.node.position)/.14))
	for i in range(1,steps+1):
		var p = a.before.lerp(a.node.position,float(i)/steps)
		p.y += a.bottom
		if p.y>game.ground.CONTACT_EPSILON:
			a.sample = null
		elif a.sample==null or a.sample.distance_to(p)>=.35:
			touch(a.carrier,p)
			a.sample = p

# Only deliberate movement can earn the strike profile. A side swipe while
# charging or missing the landing stays a bump, as do automatic recovery steps.
func in_stride():
	return game.swing>=0 and not game.fall.active() and not game.recovery.active and not game.recoil.active

func collide():
	var floor_now = game.foot_level()
	var span = maxf(0,game.swing-previous_phase) if previous_phase>=0 else 0.0
	for a in actors.duplicate():
		trace(a)
		if a.paid:
			continue
		var start = previous_body-a.before
		var end = game.body.position-a.node.position
		var stepping = in_stride() and span>0.
		var steps = maxi(1,maxi(ceili(start.distance_to(end)/.09),ceili(span*20)))
		for i in range(steps+1):
			var t = float(i)/steps
			var p = previous_body.lerp(game.body.position,t)
			var low = lerpf(previous_floor,floor_now,t)
			var phase = previous_phase+span*t
			if span>0 and i>0 and i<steps:
				# Retain the arc between frames even when a frame spans the apex.
				var arc = game.stride_rise(phase)-lerpf(game.stride_rise(previous_phase),game.stride_rise(game.swing),t)
				low += arc
				p.y += arc+game.torso_height(phase,0)-lerpf(game.torso_height(previous_phase,0),game.torso_height(game.swing,0),t)
			var q = a.before.lerp(a.node.position,t)
			var foot_hit = false
			if stepping and phase>0. and game.stride_rise(phase)<=0. and i>0:
				var foot = game.keep_inside(game.origin.lerp(game.target,smoothstep(0.,1.,phase)))+Vector3.UP*.43*sin(PI*phase)
				var forward = game.target-game.origin
				forward.y = 0.
				foot_hit = forward.dot(q-game.origin)>0. and sole_overlap(a,q,foot)
			if foot_hit or body_overlap(a,q,p,low) or game.fall.overlap(game,a,q):
				# Removing a moving platform early must not expose a planned
				# landing to the deposit underneath it.
				var contact_point = q
				var rise = game.stride_rise(phase) if stepping and phase>0. else 0.
				var strike = foot_hit or (rise>0. and q.y+a.bottom>p.y+game.crown_height-rise)
				if (game.swing>=0 or game.recovery.active) and on_landing_path(a):
					raised_this_step = true
					contact_point = game.target
					# The torso can reach a tall target before the stepping foot.
					# Preserve that hit only if the same target is on the actual landing path.
					strike = strike or (stepping and phase>0. and not body_overlap(a,a.before,previous_body,previous_floor))
				resolve_contact(a,contact_point,t,p,strike)
				break

# Direct landings use current timers. Swept contacts use time within the frame.
func impact_factor(a,phase=-1.):
	var stopped = game.stop_left>0 if phase<0 else emp_at_start>phase*frame_seconds
	var slowed = game.slow_left>0 if phase<0 else slow_at_start>phase*frame_seconds
	if a.electric and stopped:
		return game.cfg.emp_impact
	return game.cfg.clock_impact if slowed else 1.

func resolve_contact(a,point,phase=-1.,player=null,strike=false):
	if a.paid:
		return
	var profile = "strike_" if strike else "bump_"
	var cfg = game.cfg
	var risk = cfg[profile+"risk"]*.01
	game.hero.collision(a,strike)
	var factor = impact_factor(a,phase)
	if game.fall.active() and game.cfg.b_slide:
		var step = maxf(.00001,frame_seconds)
		var speed = (a.node.position-a.before)/step
		var player_speed = (game.body.position-previous_body)/step if previous_body!=null else Vector3.ZERO
		# Displacements already include EMP and clock time. Do not scale twice.
		var force = game.fall.slide.hit(game,a,point,game.body.position if player==null else player,speed-player_speed)
		game.impact.pulse(game,force*game.cfg.b_feedback,a.node.position.x-a.before.x)
		game.sound.play(a.impact_sound)
	else:
		game.impact.contact(game,a,factor,strike)
	if not game.fall.active():
		game.recovery.impact(game,a,risk)
	if not game.fall.active() and not game.recovery.active:
		game.recoil.contact(cfg,a.mass,factor,a.push_scale*cfg[profile+"push"]*.01,cfg[profile+"pause"]*.01)
		game.balance.contact(game,a,factor,risk)
	collect(a,game.cam.unproject_position(point),strike)
	launch(a)

func launch(a):
	actors.erase(a)
	if a.marker:
		a.marker.hide()
	if a.interrupt.is_valid():
		a.interrupt.call()
	game.departing = game.departing.filter(func(entry):return entry.node!=a.node)
	game.radar.reset()
	fx.launch(a)

# Round a fractional coin stochastically. Neither this roll nor the item gate
# consumes the course or prize generator, so level placement remains reproducible.
func coin_count(base,percent):
	var units = int(base)*int(percent)
	return floori(units*.01)+int(units%100>0 and payout_rng.randi_range(0,99)<units%100)

func collect(a,origin=null,strike=true):
	if a.paid:
		return
	a.paid = true
	contacts += 1
	a.strike = strike
	var prefix = "strike_" if strike else "bump_"
	var coins = coin_count(a.get("coins",1),game.cfg[prefix+"coins"])
	earned += coins
	game.record("token",earned)
	if game.journal.mode=="human" and coins>0:
		balance += coins
		var file = ConfigFile.new()
		file.set_value("wallet","tokens",balance)
		if file.save(wallet_path)!=OK:
			push_warning("装扮代币保存失败")
	var d = game.distance
	var chance = game.cfg[prefix+"item"]
	var prize = -1
	if chance>=100 or (chance>0 and payout_rng.randi_range(0,99)<chance):
		prize = game.rewards.collision_prize(d,not strike and game.cfg.bump_basic>0,a.get("label",""))
	last_contact = "%s · %s   +%d 金币   %s"%["主动" if strike else "被动",a.get("label","目标"),coins,"获得道具" if prize>=0 else "无道具"]
	if game.encounter:
		game.encounter.show_contact(last_contact)
	game.record("contact","%s %s coins=%d prize=%d"%[prefix,a.get("label","目标"),coins,prize])
	if origin!=null:
		for i in coins:
			game.hud.fly_coin(origin)
	if prize>=0:
		pending.append([prize,origin,prefix])

func payout():
	# Never change the footwear or launch origin during a stride.
	if game.swing>=0:
		return
	for entry in pending:
		game.record("award",entry[2]+str(entry[0]))
		game.reward(entry[0],entry[1])
	pending.clear()
