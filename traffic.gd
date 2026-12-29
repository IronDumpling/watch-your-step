extends RefCounted

var game
var next_crossing
var bike
var direction = 1
var wheels = []
var dirty = false
var claimed = false
var marker
var tires = []
var next_sample
var half_width
var pedals
var rider_legs = []
var travel_x
var edge
var rang_near
const RUN_IN = 5.8
var phase = 0.0

func setup(root):
	game = root
	next_crossing = int(game.cfg.crossing)

func bar(parent,a,b,r,c):
	var n = game.part(parent,(a+b)*.5,Vector3(r,a.distance_to(b),r),c)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return n

func lead():
	return game.cfg.bike_lead+RUN_IN*.8/game.cfg.bike_speed

func build(row):
	half_width = game.width_at(-row.position.z)*.5
	dirty = false
	claimed = false
	direction = -direction
	wheels.clear()
	tires.clear()
	next_sample = 0.0
	rider_legs.clear()
	travel_x = -half_width-1.7-RUN_IN
	edge = game.side_edge()
	rang_near = false
	bike = game.group(game,Vector3(direction*minf(travel_x,-edge),0,row.position.z))
	game.sound.cue("bell",-direction,bike)
	if direction<0:
		bike.rotation.y = PI
	marker = game.part(bike,Vector3.UP*.09,Vector3(game.cfg.bike_radius*2,.26,game.cfg.bike_radius*2),game.GOLD,3)
	var rear = Vector3(-.55,.33,0)
	var front = Vector3(.55,.33,0)
	var seat = Vector3(-.22,.9,0)
	var fork = Vector3(.4,.88,0)
	var hub = Vector3(0,.32,0)
	for p in [rear,front]:
		var wheel = game.group(bike,p)
		wheels.append(wheel)
		var tire = game.part(wheel,Vector3.ZERO,Vector3(.66,.54,.66),"202338",3)
		tire.rotation.x = PI/2
		tires.append(game.ground.carrier(game.ground.tread,Vector2(game.ground.WHEEL_STEP,game.cfg.smear),int(game.cfg.tire_loss),tire))
		for i in 4:
			game.part(wheel,Vector3.ZERO,Vector3(.024,.55,.024),"d2f2fa").rotation.z = PI*i/4
		game.part(wheel,Vector3.ZERO,Vector3(.1,.1,.14),game.GOLD)
	for pair in [[rear,seat],[rear,hub],[hub,fork],[seat,fork],[seat,hub],[front,fork]]:
		bar(bike,pair[0],pair[1],.067,"0086ae")
	game.part(bike,seat,Vector3(.3,.09,.19),game.NAVY)
	bar(bike,fork,Vector3(.44,1.04,0),.055,game.NAVY)
	game.part(bike,Vector3(.44,1.04,0),Vector3(.08,.065,.52),game.NAVY)
	pedals = game.group(bike,hub)
	for i in [-1,1]:
		var z = i*.15
		var hip = Vector3(-.2,.98,z)
		var foot = game.group(pedals,Vector3(.14*i,0,z))
		var thigh = game.part(bike,Vector3.ZERO,Vector3.ONE,game.NAVY)
		var shin = game.part(bike,Vector3.ZERO,Vector3.ONE,"ffad78")
		rider_legs.append([hip,foot,thigh,shin])
		bar(bike,Vector3(.06,1.3,z),Vector3(.44,1.04,z),.105,"ffad78")
	bar(bike,Vector3(-.21,.96,0),Vector3(.1,1.39,0),.36,"fc582e")
	game.part(bike,Vector3(.18,1.53,0),Vector3(.39,.41,.38),"ffb57a",1)
	game.part(bike,Vector3(.15,1.68,0),Vector3(.57,.29,.48),game.GOLD,1)
	game.part(bike,Vector3(.33,1.54,0),Vector3(.13,.09,.38),game.NAVY)

func move_leg(n,a,b):
	n.position = (a+b)*.5
	n.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(.125,a.distance_to(b),.125))

func animate(dt):
	phase -= dt*game.cfg.bike_speed/.33
	for w in wheels:
		w.rotation.z = phase
	pedals.rotation.z = phase*.55
	for leg in rider_legs:
		var a = leg[0]
		var b = bike.to_local(leg[1].global_position)
		var knee = (a+b)*.5+Vector3(.22,.08,0)
		move_leg(leg[2],a,knee)
		move_leg(leg[3],knee,b)

func roll():
	# Sample both wheel paths in travel order, independent of frame time.
	var step = game.ground.WHEEL_STEP
	var start = -half_width-1.7
	var traveled = travel_x-start
	while next_sample+step<=traveled+.00001:
		var center = start+next_sample+step*.5
		for i in [1,0]:
			var x = (center+wheels[i].position.x)*direction
			if absf(x)<=half_width:
				game.ground.touch(tires[i],Vector3(x,0,bike.position.z))
				if tires[i].amount>0:
					dirty = true
		next_sample += step

func hit(p,after=0.0):
	if not bike or claimed:
		return false
	var center = bike.position
	center.x = direction*(travel_x+game.cfg.bike_speed*after)
	return center.distance_to(p)<=game.cfg.bike_radius

func claim():
	claimed = true
	marker.hide()

func tick(dt):
	if not bike:
		if next_crossing-game.distance>lead():
			return
		for row in game.rows:
			if -row.position.z==next_crossing:
				build(row)
				break
		next_crossing += int(game.cfg.cross_gap)
		if not bike:
			return
	if travel_x>0:
		edge = maxf(edge,game.side_edge())
	var previous = bike.position.x
	travel_x += dt*game.cfg.bike_speed
	bike.position.x = direction*game.crossing_x(travel_x,half_width+1.7,RUN_IN,edge)
	animate(absf(bike.position.x-previous)/game.cfg.bike_speed)
	if not rang_near and travel_x>=-half_width:
		rang_near = true
		if (RUN_IN+1.7)/game.cfg.bike_speed>1.25:
			game.sound.cue("bell",-direction,bike)
	roll()
	if travel_x>=half_width+1.7+RUN_IN and bike.position.x*direction>=game.side_edge():
		bike.queue_free()
		bike = null
