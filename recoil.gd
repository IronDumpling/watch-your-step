extends RefCounted

var active = false
var pending = 0.0
var elapsed = 0.0
var origin = []
var destination = Vector3.ZERO
var recovery = 0.0

func contact(cfg,mass):
	if not cfg.push_on or mass<=cfg.player_mass:
		return
	# A 3:1 mass ratio produces the configured distance. Multiple contacts
	# in one stride use the strongest impulse instead of stacking.
	var ratio = 2.0*(mass-cfg.player_mass)/(mass+cfg.player_mass)
	pending = maxf(pending,cfg.push_distance*ratio)

func begin(g):
	if active or pending<=0 or g.dead or g.swing>=0:
		return false
	var length = minf(pending,g.distance)
	pending = 0.0
	if length<=.001:
		return false
	if g.charge>=0:
		g.stride.queue.push_front({"time":g.elapsed,"released":not g.stride.held})
		g.charge = -1
	g.gathering = 0
	g.aim.hide()
	origin = [g.feet[0].position,g.feet[1].position]
	destination = g.keep_inside(Vector3(g.body.position.x,0,-g.distance+length))
	active = true
	elapsed = 0.0
	recovery = 0.0
	g.record("knockback","%.4f"%length)
	return true

func advance(g,dt):
	elapsed = minf(g.cfg.push_time,elapsed+dt)
	var t = elapsed/g.cfg.push_time
	var height = .5*g.cfg.push_gravity*elapsed*(g.cfg.push_time-elapsed)
	for i in 2:
		var start = origin[i]
		var p = start.lerp(g.jump_foot(destination,i),t*(2-t))
		var limit = g.road_limit(-p.z)+.17
		p.x = clampf(p.x,-limit,limit)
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
	# Both feet must transfer contamination. A previous elevated hit must
	# never mask this separate ground contact.
	g.sound.play("splat" if g.ground.at(g.feet[0].position) or g.ground.at(g.feet[1].position) else "land")
	g.shoes.land(g.side,destination,false,true)
	g.aim.visible = not g.dead

func settle(g,dt):
	if recovery>0:
		recovery = maxf(0,recovery-dt)
		g.body.rotation.x = .24*smoothstep(0,.15,recovery)
