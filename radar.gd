extends RefCounted

# Predict only committed actors. Before they spawn, the HUD reports trigger
# distances because manual movement makes the time of arrival unknown.
const HORIZON = 3.0
var marks = []
var cooldown = 0.0
var contacts = []
var amounts = {}

func reset():
	cooldown = 0
	marks.clear()
	contacts.clear()
	amounts.clear()

func seconds(g,t):
	# Simulation seconds to wall time, including clock expiry mid-flight.
	return t+minf(g.slow_left,t/g.cfg.slow)*(1-g.cfg.slow)

func sample(t,p,carrier=null):
	if t<=HORIZON:
		contacts.append([t,Vector3(p.x,0,p.z),carrier])

func crossing(g):
	if g.car.node:
		g.car.roll(self)
	var w = g.walker
	if w.actor:
		var i = w.step_index
		while i*.44<=w.half*2+2:
			var x = w.direction*(i*.44-w.half-.72)
			if absf(x)<=w.half-.12:
				sample((i*.44-w.progress)/g.cfg.walker_speed,Vector3(x,0,-w.crossing+w.direction*(i%2*2-1)*.13),w.shoes[i%2])
			i+=1
	var b = g.traffic
	if b.bike:
		var start = -b.half_width-1.7
		var traveled = b.travel_x-start
		var step = g.ground.WHEEL_STEP
		var u = b.next_sample
		while u<=-2*start and u-traveled<=HORIZON*g.cfg.bike_speed:
			for i in [1,0]:
				var x = (start+u+step*.5+b.wheels[i].position.x)*b.direction
				if absf(x)<=b.half_width:
					sample((u+step-traveled)/g.cfg.bike_speed,Vector3(x,0,b.bike.position.z),b.tires[i])
			u+=step

func paws(g):
	if not g.dog:
		return
	var pos = g.dog.position
	if g.dog_entry>0:
		pos.z = -g.next_dog-6
	var trail = g.trail_z
	var pair = g.dog_pair
	var stride = g.dog_stride
	var x = pos.x
	while minf(stride,trail-pos.z)<=HORIZON*g.cfg.speed:
		var step = stride<=trail-pos.z
		var travel = stride if step else trail-pos.z
		var z = pos.z+travel
		var t = g.dog_entry+travel/g.cfg.speed
		var limit = g.road_limit(-z)
		x = clampf(x,-limit,limit)
		if step:
			for i in [[0,3],[1,2]][pair]:
				var foot = g.paws[i]
				sample(t,Vector3(x,0,z)+foot.stain.position,foot)
			pair = 1-pair
			stride += .35
		else:
			var p = Vector3(x,0,trail-.86)
			if absf(x)<=g.road_limit(-p.z) and not g.objects.any(func(n):return n.global_position.distance_to(p)<1):
				sample(t,p)
			trail += g.cfg.trail

func update(g,delta):
	cooldown -= delta
	if cooldown>0:
		return
	reset()
	cooldown = .08
	crossing(g)
	paws(g)
	contacts.sort_custom(func(a,b):return a[0]<b[0])
	# Never call ground.touch here. Only private copies may lose contamination.
	var loads = {}
	for event in contacts:
		var p = event[1]
		var c = event[2]
		var patch = g.ground.at(p)
		if not c:
			if not patch:
				marks.append([p,true,false])
			continue
		if not loads.has(c):
			loads[c] = [c.amount,c.last_source]
		var state = loads[c]
		if patch:
			var id = patch.node.get_instance_id()
			var available = amounts.get(id,patch.amount)
			if available>0:
				if state[1]!=id:
					var take = mini(int(g.cfg.carry_mass)-state[0],ceili(available*g.cfg.pick_fraction))
					state[0]+=take
					state[1]=id
					amounts[id]=available-take
				continue
		state[1]=-1
		if state[0]>0 and absf(p.x)<=g.width_at(-p.z)*.5:
			marks.append([p,false,is_equal_approx(c.size.x,g.ground.WHEEL_STEP) or is_equal_approx(c.size.y,g.ground.WHEEL_STEP),c.size.y<c.size.x])
			state[0]=maxi(0,state[0]-c.loss)
	contacts.clear()
