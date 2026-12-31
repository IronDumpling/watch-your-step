extends RefCounted

var active = false
var hold = 0.0
var pending_hold = 0.0
var duration = 0.0
var pending = 0.0
var elapsed = 0.0
var origin = []
var destination = Vector3.ZERO
var recovery = 0.0

func contact(cfg,mass,factor=1.,push_scale=1.,pause_scale_factor=1.):
	# Pause the player's next step, never the world or the reward.
	var pause_scale = clampf((mass/cfg.player_mass-.2)/.8,.25,1.75)
	pending_hold = maxf(pending_hold,cfg.hit_pause*pause_scale*sqrt(factor)*pause_scale_factor)
	if not cfg.push_on or mass<=cfg.player_mass:
		return
	# A 3:1 mass ratio produces the configured distance. Multiple contacts
	# in one stride use the strongest impulse instead of stacking.
	var ratio = 2.0*(mass-cfg.player_mass)/(mass+cfg.player_mass)
	pending = maxf(pending,cfg.push_distance*ratio*factor*push_scale)

func begin(g):
	if active or g.dead or g.swing>=0:
		return false
	var length = minf(pending,g.distance)
	pending = 0.0
	hold = pending_hold
	pending_hold = 0.0
	duration = g.cfg.push_time*sqrt(minf(1.,length/g.cfg.push_distance)) if length>.001 else 0.
	if duration==0 and hold<=0:
		return false
	if g.charge>=0:
		g.stride.queue.push_front({"time":g.elapsed,"released":not g.stride.held})
		g.charge = -1
	if duration>0:
		g.gathering = 0
		g.aim.hide()
	else:
		g.preview()
	origin = [g.feet[0].position,g.feet[1].position]
	destination = g.road.move(g.cfg,Vector3(g.body.position.x,0,-g.distance),Vector3(g.body.position.x,0,-g.distance+length))
	active = true
	elapsed = 0.0
	recovery = 0.0
	g.body.rotation.x = 0.0
	g.record("knockback" if duration>0 else "impact_pause","%.4f %.4f"%[length,hold])
	return true

func advance(g,dt):
	var spent = minf(dt,hold)
	hold -= spent
	dt -= spent
	if hold>0:
		if duration<=0:
			g.preview()
		return
	if duration<=0:
		active = false
		g.aim.visible = not g.dead
		return
	elapsed = minf(duration,elapsed+dt)
	var t = elapsed/duration
	var height = .5*g.cfg.push_gravity*elapsed*(duration-elapsed)
	for i in 2:
		var start = origin[i]
		var p = start.lerp(g.jump_foot(destination,i),t*(2-t))
		p = g.road.project(g.cfg,p,.14,destination.x)
		p.y = height
		g.feet[i].position = p
	g.pose(0)
	g.body.rotation.x = -.36*sin(PI*t)+.24*t*t*t
	g.align_legs()
	if t<1:
		return
	active = false
	recovery = .15
	g.distance = -destination.z
	g.jump_center = destination
	g.target = destination
	g.record("knock_land",g.distance)
	g.recovery.stride_velocity = Vector3.ZERO
	g.balance.after_push(g)
	# Both feet must transfer contamination. A previous elevated hit must
	# never mask this separate ground contact.
	if not g.ground.at(g.feet[0].position) and not g.ground.at(g.feet[1].position):
		g.sound.play("land")
	g.land_on_floor(destination,false,true)
	g.aim.visible = not g.dead

func settle(g,dt):
	if recovery>0:
		recovery = maxf(0,recovery-dt)
		g.body.rotation.x = .24*smoothstep(0,.15,recovery)
