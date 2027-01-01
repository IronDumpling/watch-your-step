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

func sample(t,p,carrier=null,yaw=0.):
	if t<=HORIZON:
		contacts.append([t,Vector3(p.x,0,p.z),carrier,yaw])

func crossing(g):
	if g.car.node:
		g.car.roll(self)
	var w = g.walker
	if w.actor:
		var i = w.step_index
		var end = w.progress+HORIZON*g.cfg.walker_speed
		if not w.route.longitudinal:
			end = minf(w.half*2+2+w.RUN_IN,end)
		while i*.44<=end:
			sample((i*.44-w.progress)/g.cfg.walker_speed,w.foot_position(i),w.shoes[posmod(i,2)],w.yaw(i*.44))
			i+=1
	if g.traffic.bike:
		g.traffic.roll(self)

func paws(g):
	if not g.canine.dog:
		return
	var progress = (g.canine.dog.position-g.canine.dog_route_start()).dot(g.canine.dog_axis())
	var trail = g.canine.dog_trail-progress
	var emitted = g.canine.emitted
	var pair = g.canine.dog_pair
	var stride = g.canine.dog_stride
	while true:
		var ahead = minf(stride,trail)
		var t = ahead/g.canine.speed()
		if g.canine.dog_entry>0:
			# Invert the quadratic run-in used by dog_future.
			var remaining = -progress-ahead
			t = g.canine.dog_entry-remaining/g.canine.speed()
			if remaining>0:
				var a = g.canine.dog_extra/(g.canine.DOG_ENTRY*g.canine.DOG_ENTRY)
				t = g.canine.dog_entry-2*remaining/(g.canine.speed()+sqrt(g.canine.speed()*g.canine.speed()+4*a*remaining))
		if t>HORIZON:
			break
		t = maxf(0,t)
		var center = g.canine.dog_future(t)
		if stride<=trail:
			for i in g.canine.foot_pair(pair):
				var foot = g.canine.paws[i]
				var p = g.canine.dog_paw(center,foot)
				sample(t,p,foot)
			pair = 1-pair
			stride += .35
		else:
			var p = g.canine.drop_position(center)
			if g.canine.dog_drop_allowed(p):
				sample(t,p,null,g.cfg.hare_diameter if g.canine.scattered() else 0.)
			emitted += 1
			trail = INF if g.canine.clusters and emitted>=g.canine.clusters else trail+g.canine.drop_gap()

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
		if not g.ground.support(p):
			continue
		var patch = g.ground.at(p)
		if not c:
			if not patch:
				marks.append([p,true,false,event[3]] if event[3]>0 else [p,true,false])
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
		if state[0]>0:
			marks.append([p,false,is_equal_approx(c.size.x,g.ground.WHEEL_STEP) or is_equal_approx(c.size.y,g.ground.WHEEL_STEP),c.size.y<c.size.x,event[3]])
			state[0]=maxi(0,state[0]-c.loss)
	contacts.clear()
