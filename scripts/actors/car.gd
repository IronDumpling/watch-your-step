extends RefCounted

var game
var node
var next_at
var wheels = []
var tires = []
var lights = []
var indicators = []
var side = 0
var junction_d = 0
var last_cross = -1
var next_z
const TRACK = .615
const AXLE = .91

func setup(root):
	game = root
	next_at = game.cfg.car_start

func build(direction=0,d=0,bend=false):
	side = direction
	turning = direction!=0 and bend
	junction_d = d
	var top = Plane(Vector3.UP,0).intersects_ray(game.cam.project_ray_origin(Vector2.ZERO),game.cam.project_ray_normal(Vector2.ZERO))
	node = game.group(game,Vector3(0,0,top.z-game.art.CAR.z*.5-.1))
	if game.encounter and not side:
		node.position.z = minf(node.position.z,-game.encounter.center-2.)
	if side:
		node.position = Vector3(-side*(game.side_edge()+1.55),0,-d)
		node.rotation.y = side*PI*.5
	next_z = side*node.position.x if side else node.position.z
	progress = next_z
	var entry = frame_at(progress)
	node.position = entry.origin
	node.rotation.y = entry.basis.get_euler().y
	wheels.clear()
	tires.clear()
	lights.clear()
	indicators.clear()
	var m = game.art
	var cab = m.joint(node,"Cab",Vector3(0,.581,0))
	m.solid(cab,Vector3.ZERO,Vector3(1.377,.643,2.85),.197,"14b5b7")
	m.solid(cab,Vector3(0,.444,-.157),Vector3(1.235,.696,1.855),.168,"213956")
	m.solid(cab,Vector3(0,.795,-.304),Vector3(1.271,.148,1.568),.073,"ebc588")
	m.solid(cab,Vector3(0,.867,-.31),Vector3(.87,.016,.69),.008,"41687a")
	m.solid(cab,Vector3(0,.876,-.05),Vector3(.76,.006,.047),.003,"7498a0")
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
		if turning and side==-self.side:
			for end in [-1,1]:
				indicators.append(m.ball(cab,Vector3(side*.56,.08,end*1.436),Vector3(.145,.13,.1),"ffac16"))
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
	var actor = game.movers.register(node,"汽车",.70,0,game.art.CAR.y,future,{"lateral":side!=0,"profile":"car","impact_sound":"hit_car","push_scale":game.cfg.car_push,"mass":game.cfg.car_mass,"interrupt":interrupt,"automatic":false,"electric":true,"half_length":game.art.CAR.z*.5-.70,"custom_contacts":true})
	if turning or not side:
		actor.axis_at = axis_at

func stamp(n,tint):
	n.rotation.y = PI*.5
	game.ground.tread(n,tint)

var turning = false
var progress = 0.
const RADIUS = 2.1

# Signed distance from the virtual centre of the intersection on entry.
# The quarter circle is tangent to both roads. Use path length throughout.
func route(u):
	if not side:
		return Vector3(game.road.lane(game.cfg,-u),0,u)
	if not turning or u<=-RADIUS:
		return Vector3(side*u,0,-junction_d)
	var angle = minf(PI*.5,(u+RADIUS)/RADIUS)
	var exit_length = maxf(0.,u+RADIUS-RADIUS*PI*.5)
	var z = -junction_d+RADIUS*(1.-cos(angle))+exit_length
	return Vector3(side*RADIUS*(sin(angle)-1.)+game.road.lane(game.cfg,-z)*smoothstep(0.,2.,exit_length),0,z)

# The centre of each axle follows the guide. Fit the fixed-length wheelbase
# to its chord instead of sliding an unrotated car sideways across the road.
func frame_at(u):
	var half = AXLE
	var front = route(u+half)
	var rear = route(u-half)
	for i in 3:
		var length = front.distance_to(rear)
		if absf(length-2.*AXLE)<.0001:
			break
		half *= 2.*AXLE/length
		front = route(u+half)
		rear = route(u-half)
	var axis = front-rear
	var center = (front+rear)*.5
	if not side:
		center.z = u
	return Transform3D(Basis(Vector3.UP,atan2(axis.x,axis.z)),center)

func axis_at(p):
	if node and p.is_equal_approx(node.position):
		return node.basis.z.normalized()
	if not side:
		return frame_at(p.z).basis.z
	# Swept and predicted contacts arrive as world positions. Project
	# along the arc tangent to recover the corresponding chassis direction.
	var radial = p-Vector3(-side*RADIUS,0,-junction_d+RADIUS)
	var angle = atan2(maxf(0.,side*radial.x),maxf(0.,-radial.z))
	var u = RADIUS*(angle-1.)
	for i in 3:
		var pose = frame_at(u)
		u += (p-pose.origin).dot(pose.basis.z)
	return frame_at(u).basis.z

func cursor():
	return progress if side else node.position.z

func future(t):
	return frame_at(cursor()+game.cfg.car_speed*t).origin

# Both passes use the same rigid transform. Forecasting never rotates a live carrier.
func roll(radar=null):
	var step = game.ground.WHEEL_STEP
	var z = next_z
	var delay = game.movers.delay()
	var current = cursor()
	var limit = current
	if radar:
		limit += (radar.HORIZON-delay)*game.cfg.car_speed
	while z+step*.5<=limit+.00001:
		var u = z+step*.5
		var pose = frame_at(u)
		var yaw = pose.basis.get_euler().y
		for i in wheels.size():
			var wheel = wheels[i].position
			var p = pose*Vector3(wheel.x,0,wheel.z)
			if radar:
				radar.sample(delay+(u-current)/game.cfg.car_speed,p,tires[i],yaw)
			else:
				tires[i].yaw = yaw
				game.movers.touch(tires[i],p)
		z += step
	if not radar:
		next_z = z

func interrupt():
	node = null
	if not side:
		next_at = game.distance+game.cfg.car_gap
	side = 0
	turning = false

func can_turn(d):
	var c = game.cfg
	if c.width<4:
		return false
	for j in range(3,10):
		if game.road.kind(c,d-j)!=game.road.FULL:
			return false
	return true

# Shared trigger selection for the detector and actual entry. A long lead
# can begin in the preceding section, particularly with custom short gaps.
func upcoming(ahead):
	var c = game.cfg
	var r = game.road
	if not c.road_on or not c.road_car or not c.road_junction:
		return {}
	var start = maxi(0,r.section(c,game.distance))
	for i in range(start,start+2+ceili((ahead+c.road_lead)/c.narrow_gap)):
		var d = r.junction(c,i)
		if d-c.road_lead>game.distance+ahead:
			break
		if d<c.road_car_start or d<=last_cross or d<=game.distance or r.kind(c,d)!=r.JUNCTION:
			continue
		var index = int(i/c.road_every)
		var bend = c.road_route==2 or (c.road_route==0 and index%2==0)
		return {"d":d,"side":1 if index%4 in [0,1] else -1,"turn":bend and can_turn(d)}
	return {}

func tick(dt):
	if not node:
		if game.encounter:
			return
		var c = game.cfg
		var r = game.road
		var entry = upcoming(0.)
		if not entry.is_empty():
			last_cross = entry.d
			if not game.pacing.allow("junction",entry.d):
				return
			build(entry.side,entry.d,entry.turn)
		elif game.distance>=next_at:
			for j in range(-7,14):
				if r.divided(r.kind(c,game.distance+j)):
					return
			if not game.pacing.allow("car",next_at):
				next_at = game.distance+c.car_gap
				return
			build()
		else:
			return
	for light in lights:
		light.material_override = game.paint("495276" if game.stop_left>0 else "fff59e")
	progress = cursor()+dt*game.cfg.car_speed
	var pose = frame_at(progress)
	node.position = pose.origin
	node.rotation.y = pose.basis.get_euler().y
	for lamp in indicators:
		lamp.visible = game.stop_left<=0 and absf(node.rotation.y)>.01 and fposmod(progress,1.65)<.94
	node.get_node("Cab").position.y = .581+.018*sin(progress*4.)
	for wheel in wheels:
		wheel.rotation.x += dt*game.cfg.car_speed/.307
	roll()
	if (side and not turning and side*node.position.x>game.side_edge()+1.55) or game.below_screen(node,game.art.CAR.z*.5,game.art.CAR.y):
		game.movers.remove(node)
		node.queue_free()
		interrupt()
