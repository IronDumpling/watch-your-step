extends RefCounted

var game
var node
var next_at
var wheels = []
var tires = []
var lights = []
var side = 0
var junction_d = 0
var last_cross = -1
var next_z
const TRACK = .615
const AXLE = .91

func setup(root):
	game = root
	next_at = game.cfg.car_start

func build(direction=0,d=0):
	side = direction
	junction_d = d
	var top = Plane(Vector3.UP,0).intersects_ray(game.cam.project_ray_origin(Vector2.ZERO),game.cam.project_ray_normal(Vector2.ZERO))
	node = game.group(game,Vector3(0,0,top.z-game.art.CAR.z*.5-.1))
	if side:
		node.position = Vector3(-side*(game.side_edge()+1.55),0,-d)
		node.rotation.y = side*PI*.5
	next_z = side*node.position.x if side else node.position.z
	wheels.clear()
	tires.clear()
	lights.clear()
	var m = game.art
	var cab = m.joint(node,"Cab",Vector3(0,.581,0))
	m.solid(cab,Vector3.ZERO,Vector3(1.377,.643,2.85),.197,"14b5b7")
	m.solid(cab,Vector3(0,.444,-.157),Vector3(1.235,.696,1.855),.168,"213956")
	m.solid(cab,Vector3(0,.795,-.304),Vector3(1.271,.148,1.568),.073,"fff0bf")
	for end in [-1,1]:
		m.solid(cab,Vector3(0,-.211,end*1.404),Vector3(1.321,.161,.192),.08,m.INK)
		m.solid(cab,Vector3(0,-.216,end*1.483),Vector3(.344,.097,.033),.015,m.MILK)
	for i in 2:
		m.solid(cab,Vector3(0,.011+i*.105,1.425),Vector3(.324,.057,.039),.019,m.INK)
	# Spread the front tyres' finite load over a full screen of travel.
	var span = game.cam.size/.777+3.0
	var front_loss = maxi(1,mini(int(game.cfg.tire_loss),floori(game.cfg.carry_mass*game.ground.WHEEL_STEP/span)))
	for side in [-1,1]:
		m.solid(cab,Vector3(side*.609,.5,-.126),Vector3(.05,.437,.086),.024,m.TEAL)
		m.solid(cab,Vector3(side*.685,.342,.49),Vector3(.23,.144,.156),.064,"ffbd16")
		m.solid(cab,Vector3(side*.69,.196,-.12),Vector3(.029,.047,.162),.014,m.MILK)
		m.solid(cab,Vector3(side*.409,.047,-1.418),Vector3(.201,.162,.073),.036,"fa4634")
		lights.append(m.ball(cab,Vector3(side*.431,.092,1.403),Vector3(.26,.26,.132),"fff59e"))
		for axle in [1,-1]:
			var wheel = game.group(node,Vector3(side*TRACK,.307,axle*AXLE))
			var rubber = m.disc(wheel,Vector3.ZERO,.307,.247,m.INK)
			m.disc(wheel,Vector3(side*.124,0,0),.174,.032,m.MILK)
			m.disc(wheel,Vector3(side*.142,.072,0),.033,.013,"d0b992")
			wheels.append(wheel)
			tires.append(game.ground.moving_carrier(stamp,Vector2(game.cfg.smear,game.ground.WHEEL_STEP),front_loss if axle==1 else int(game.cfg.tire_loss),rubber,Vector3(-.28,0,0),Vector3(.081,.271,.181)))
	game.movers.register(node,"汽车",.70,0,game.art.CAR.y,future,{"lateral":side!=0,"impact_sound":"hit_car","push_scale":game.cfg.car_push,"mass":game.cfg.car_mass,"interrupt":interrupt,"automatic":false,"electric":true,"half_length":game.art.CAR.z*.5-.70,"custom_contacts":true})

func stamp(n,tint):
	n.rotation.y = 0. if side else PI*.5
	game.ground.tread(n,tint)

func future(t):
	if side:
		return node.position+Vector3.RIGHT*side*game.cfg.car_speed*t
	var p = node.position+Vector3.BACK*game.cfg.car_speed*t
	p.x = game.road.lane(game.cfg,-p.z)
	return p

# The live pass and non-mutating detector pass visit identical contact points.
func roll(radar=null):
	var step = game.ground.WHEEL_STEP
	var z = next_z
	var delay = game.movers.delay()
	var current = node.position.x*side if side else node.position.z
	var limit = current
	if radar:
		limit += (radar.HORIZON-delay)*game.cfg.car_speed
	while z+step*.5<=limit+.00001:
		for i in wheels.size():
			var wheel = wheels[i].position
			var p = Vector3(wheel.x+game.road.lane(game.cfg,-z),0,z+step*.5+wheel.z)
			if side:
				p = Vector3(side*(z+step*.5+wheel.z),0,-junction_d-side*wheel.x)
			if radar:
				radar.sample(delay+(z+step*.5-current)/game.cfg.car_speed,p,tires[i])
			else:
				game.movers.touch(tires[i],p)
		z += step
	if not radar:
		next_z = z

func interrupt():
	node = null
	if not side:
		next_at = game.distance+game.cfg.car_gap
	side = 0

func tick(dt):
	if not node:
		var c = game.cfg
		var r = game.road
		var i = r.section(c,game.distance+c.road_lead)
		var d = r.junction(c,i)
		if c.road_car and d>=c.road_car_start and d>last_cross and r.kind(c,d)==r.JUNCTION and game.distance>=d-c.road_lead and game.distance<d:
			last_cross = d
			build(1 if int(i/c.road_every)%2 else -1,d)
		elif game.distance>=next_at:
			for j in range(-7,14):
				if r.divided(r.kind(c,game.distance+j)):
					return
			build()
		else:
			return
	for light in lights:
		light.material_override = game.paint("495276" if game.stop_left>0 else "fff59e")
	node.position = future(dt)
	node.get_node("Cab").position.y = .581+.018*sin(node.position.z*4.)
	for wheel in wheels:
		wheel.rotation.x += dt*game.cfg.car_speed/.307
	roll()
	if (side and side*node.position.x>game.side_edge()+1.55) or game.below_screen(node,game.art.CAR.z*.5,game.art.CAR.y):
		game.movers.remove(node)
		node.queue_free()
		interrupt()
