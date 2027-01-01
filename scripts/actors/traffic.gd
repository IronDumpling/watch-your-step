extends RefCounted

var game
var route = preload("res://scripts/actors/ground_route.gd").new()
var next_crossing
var bike
var direction = 1
var wheels = []
var dirty = false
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

func lead():
	return game.cfg.bike_lead+RUN_IN*.8/game.cfg.bike_speed

func build(row):
	route.begin(game,"bike",-row.position.z)
	half_width = game.width_at(-row.position.z)*.5
	dirty = false
	direction = -direction
	wheels.clear()
	tires.clear()
	rider_legs.clear()
	travel_x = -half_width-1.7-RUN_IN
	edge = game.side_edge()
	rang_near = false
	next_sample = floori(minf(travel_x,-edge)/game.ground.WHEEL_STEP)*game.ground.WHEEL_STEP
	if route.longitudinal:
		travel_x = 0.
		next_sample = 0.
		bike = game.group(game,route.at(0.))
		bike.rotation.y = route.heading(0.)-PI*.5
	else:
		bike = game.group(game,Vector3(direction*minf(travel_x,-edge),0,row.position.z))
		if direction<0:
			bike.rotation.y = PI
	ring()
	game.movers.register(bike,"自行车",game.cfg.bike_radius,0,game.art.BIKE.y,future,{"profile":"bike","impact_sound":"hit_bike","mass":game.cfg.bike_mass,"interrupt":interrupt,"automatic":false,"custom_contacts":true})
	var m = game.art
	var rear = Vector3(-.57,.33,0)
	var front = Vector3(.57,.33,0)
	var seat = Vector3(-.22,.9,0)
	var fork = Vector3(.4,.88,0)
	var hub = Vector3(0,.32,0)
	for p in [rear,front]:
		var wheel = game.group(bike,p)
		wheels.append(wheel)
		var tire = game.part(wheel,Vector3.ZERO,Vector3(.66,.54,.66),"202338",3)
		tire.rotation.x = PI/2
		tires.append(game.ground.moving_carrier(game.ground.tread,Vector2(game.ground.WHEEL_STEP,game.cfg.smear),int(game.cfg.tire_loss),tire,Vector3(0,0,.466),Vector3(.292,.205,.127)))
		for i in 4:
			game.part(wheel,Vector3.ZERO,Vector3(.024,.55,.024),"d2f2fa").rotation.z = PI*i/4
		game.part(wheel,Vector3.ZERO,Vector3(.1,.1,.14),game.GOLD)
	for pair in [[rear,seat],[rear,hub],[hub,fork],[seat,fork],[seat,hub],[front,fork]]:
		m.rod(bike,pair[0],pair[1],.066,"0096a0")
	m.solid(bike,seat,Vector3(.295,.088,.211),.044,m.INK)
	m.rod(bike,fork,Vector3(.44,1.04,0),.055,m.INK)
	m.solid(bike,Vector3(.44,1.04,0),Vector3(.08,.065,.7),.032,m.INK)
	pedals = game.group(bike,hub)
	for i in [-1,1]:
		var z = i*.15
		var hip = Vector3(-.2,.961,z)
		var foot = game.group(pedals,Vector3(.14*i,0,z))
		var thigh = m.solid(bike,Vector3.ZERO,Vector3.ONE,.35,m.INK)
		var shin = m.solid(bike,Vector3.ZERO,Vector3.ONE,.42,"ffad78")
		m.solid(foot,Vector3(.03,0,0),Vector3(.252,.116,.137),.05,m.MILK)
		m.rod(pedals,Vector3.ZERO,foot.position,.043,m.INK)
		rider_legs.append([hip,foot,thigh,shin])
		var shoulder = Vector3(.063,1.288,i*.185)
		var elbow = Vector3(.211,1.109,i*.247)
		var hand = Vector3(.435,1.058,i*.274)
		m.rod(bike,shoulder,elbow,.166,"fc542d")
		m.rod(bike,elbow,hand,.108,"ffb783")
		m.ball(bike,hand,Vector3.ONE*.139,"ffb783")
	m.solid(bike,Vector3(-.201,.967,0),Vector3(.333,.268,.414),.119,m.INK)
	m.solid(bike,Vector3(-.056,1.196,0),Vector3(.327,.516,.413),.131,"ff552d").rotation.z = -.734
	var head = m.joint(bike,"Helmet",Vector3(.193,1.504,0))
	m.solid(head,Vector3.ZERO,Vector3(.417,.39,.44),.118,"ffb57a")
	m.solid(head,Vector3(-.133,.058,0),Vector3(.198,.291,.461),.079,"523134")
	m.solid(head,Vector3(.191,.031,0),Vector3(.099,.141,.456),.047,"192e49")
	m.solid(head,Vector3(.092,.041,0),Vector3(.197,.048,.471),.021,"192e49")
	m.solid(head,Vector3(.209,-.083,0),Vector3(.021,.026,.079),.01,m.INK)
	m.solid(head,Vector3(-.015,.212,0),Vector3(.562,.257,.522),.123,"ffbf0a")
	m.solid(head,Vector3(.18,.132,0),Vector3(.253,.061,.426),.03,"ffb311")
	for i in [-1,1]:
		m.ball(head,Vector3(0,-.005,i*.219),Vector3(.094,.113,.055),"ffae7c")
		m.solid(head,Vector3(-.03,.333,i*.078),Vector3(.205,.022,.04),.011,"be751c")
	animate(0)

func move_leg(n,a,b):
	n.position = (a+b)*.5
	n.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(.146,a.distance_to(b)+.054,.146))

func animate(dt):
	phase -= dt*game.cfg.bike_speed/.33
	for w in wheels:
		w.rotation.z = phase
	pedals.rotation.z = phase*.55
	bike.get_node("Helmet").rotation.x = .095*sin(pedals.rotation.z)
	for leg in rider_legs:
		var a = leg[0]
		leg[1].rotation.z = -pedals.rotation.z
		var b = bike.to_local(leg[1].global_position)
		var knee = (a+b)*.5+Vector3(.22,.08,0)
		move_leg(leg[2],a,knee)
		move_leg(leg[3],knee,b)

func path_time(x):
	# Invert crossing_x outside the road, where a wide camera stretches the approach.
	var inner = half_width+1.7
	var extra = maxf(0,edge-inner-RUN_IN)
	var u = absf(x)-inner
	if u<=0 or extra==0:
		return x
	return signf(x)*(inner+2*u/(1+sqrt(1+4*extra*u/(RUN_IN*RUN_IN))))

func ring():
	game.sound.cue("bell",bike.position.x/half_width if route.longitudinal else -direction,bike)

func roll(radar=null):
	var step = game.ground.WHEEL_STEP
	var limit = bike.position.x*direction
	if route.longitudinal:
		limit = travel_x+(radar.HORIZON*game.cfg.bike_speed if radar else 0.)
	elif radar:
		var end = minf(half_width+1.7+RUN_IN,travel_x+radar.HORIZON*game.cfg.bike_speed)
		limit = game.crossing_x(end,half_width+1.7,RUN_IN,edge)
	var cursor = next_sample
	while cursor+step<=limit+.00001:
		var center = cursor+step*.5
		var yaw = route.heading(center)-PI*.5 if route.longitudinal else 0.
		var origin = route.at(center) if route.longitudinal else Vector3(center*direction,0,bike.position.z)
		for i in [1,0]:
			var offset = wheels[i].position.x
			var p = origin+Vector3.RIGHT.rotated(Vector3.UP,yaw)*offset if route.longitudinal else origin+Vector3.RIGHT*offset*direction
			if radar:
				var along = cursor+step if route.longitudinal else path_time(cursor+step)
				radar.sample(maxf(0,along-travel_x)/game.cfg.bike_speed,p,tires[i],yaw)
			else:
				tires[i].yaw = yaw
				game.movers.touch(tires[i],p)
				dirty = dirty or tires[i].amount>0
		cursor += step
	if not radar:
		next_sample = cursor

func future(t):
	if route.longitudinal:
		return route.at(travel_x+t*game.cfg.bike_speed)
	var p = bike.position
	p.x = direction*game.crossing_x(travel_x+t*game.cfg.bike_speed,half_width+1.7,RUN_IN,edge)
	return p

func interrupt():
	bike = null

func tick(dt):
	if not bike:
		next_crossing = game.road.crossing(game.cfg,next_crossing)
		if next_crossing-game.distance>lead():
			return
		if not game.pacing.allow("bike",next_crossing):
			next_crossing += int(game.cfg.cross_gap)
			return
		for row in game.rows:
			if -row.position.z==next_crossing:
				build(row)
				break
		next_crossing += int(game.cfg.cross_gap)
		if not bike:
			return
	if not route.longitudinal and travel_x>0:
		edge = maxf(edge,game.side_edge())
	var previous = bike.position
	travel_x += dt*game.cfg.bike_speed
	bike.position = future(0)
	if route.longitudinal:
		bike.rotation.y = route.heading(travel_x)-PI*.5
	animate(bike.position.distance_to(previous)/game.cfg.bike_speed)
	var near_player = bike.position.z>=game.body.position.z-3. if route.longitudinal else travel_x>=-half_width
	if not rang_near and near_player:
		rang_near = true
		if (RUN_IN+1.7)/game.cfg.bike_speed>1.25:
			ring()
	roll()
	var exited = game.below_screen(bike,1.,game.art.BIKE.y) if route.longitudinal else (travel_x>=half_width+1.7+RUN_IN and bike.position.x*direction>=game.side_edge())
	if exited:
		game.movers.remove(bike)
		bike.queue_free()
		bike = null
