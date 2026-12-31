extends "res://tools/junction_test.gd"

# Start with fully dirty wheels to inspect only the deposited strips.
func lay(g,d,side,turn):
	place(g,0.,d)
	var car = g.car
	car.build(side,d,turn)
	var first = -5. if side else -d-6.
	if side:
		car.progress = first
	car.node.position = car.route(first)
	car.next_z = first
	for t in car.tires:
		t.amount = int(g.cfg.carry_mass)
		t.tint = g.ground.COLORS[0]
	car.tick(11./g.cfg.car_speed)
	if car.node:
		g.movers.remove(car.node)
		car.node.queue_free()
		car.node = null
	assert(g.ground.patches.size()>40)

# Distance from a guide sample to the closest stamped rectangle in any
# direction. This also covers two-foot landings aligned to world X.
func clearance(patches,p):
	var result = 1.
	for patch in patches:
		var delta = p-patch.node.global_position
		if absf(delta.z)>1.4 or absf(delta.x)>1.4:
			continue
		if patch.has("angle"):
			delta = delta.rotated(Vector3.UP,-patch.angle)
		var outside = (Vector2(delta.x,delta.z).abs()-patch.size*.5).max(Vector2.ZERO)
		result = minf(result,outside.length())
	return result

func walk_route(g,d,side,turn,fps):
	g.cfg.sweeper_on = false
	g.car.next_at = 999.
	g.cfg.road_car = 0
	g.traffic.next_crossing = 999
	g.canine.next_dog = 999
	g.walker.crossing = 999
	g.flock.next_at = 999
	g.single_bird.next_attack = 999
	var start = d-3. if not side else d-2.4
	var center = Vector3(g.road.lane(g.cfg,start),0,-start)
	for i in 2:
		g.feet[i].position = g.jump_foot(center,i)
	g.distance = start
	g.pose(0)
	var steps = [1.2,0.,-1.2,-2.4] if side else [2.4,1.8,1.2,.6,0.,-.6,-1.2,-1.8,-2.4,-3.]
	if turn:
		steps = [1.65,.96,-.23,-1.4]
	for offset in steps:
		var p = Vector3(g.road.lane(g.cfg,d-offset),0,-d+offset)
		if turn and offset>0:
			var r = g.car.RADIUS
			p.x = side*maxf(-.25,sqrt(r*r-pow(r-offset,2))-r)
		var target = g.jump_foot(p,g.side)
		var v = target-g.feet[1-g.side].position
		var angle = atan2(v.x,-v.z)
		assert(absf(angle)<=deg_to_rad(g.cfg.angle))
		assert(v.length()>=g.cfg.min_step and v.length()<=g.reach())
		g.charge = inverse_lerp(g.cfg.min_step,g.reach(),v.length())
		g.journal.angles = [angle]
		g.step()
		assert(g.target.distance_to(target)<.001)
		for j in fps:
			g.advance(1./fps)
			if g.swing<0:
				break
		assert(not g.dead and not g.balance.unstable and not g.fall.active() and g.swing<0,str([target,g.end_reason,g.balance.unstable]))
		assert(g.feet[1-g.side].position.distance_to(target)<.001)
		assert(g.shoes.bare[1-g.side].amount==0)
	return true

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for d in [20,35,41,83,89,74,122]:
		for direction in ([-1,1] if d in [74,122] else [0]):
			var g = fixture()
			var car = g.car
			var turn = d==122
			lay(g,d,direction,turn)
			var gap = car.TRACK*2.-g.cfg.smear
			assert(is_equal_approx(gap,.69))
			var toe = g.jump_foot(Vector3.ZERO,1).x
			var min_clearance = 1.
			for i in range(-300,301):
				var u = i*.01 if direction else i*.01-d
				var p = car.route(u)
				min_clearance = minf(min_clearance,clearance(g.ground.patches,p))
				var normal = car.frame_at(u).basis.x
				for x in [-toe,0.,toe]:
					assert(not g.ground.at(p+normal*x))
			assert(min_clearance>=toe+.10) # reserve 10 cm beyond the outer sole centre
			assert(walk_route(g,d,direction,turn,60))
			if d==20:
				var z = -d+.06
				assert(g.ground.at(Vector3(gap*.5+.001,0,z)))
				assert(not g.ground.at(Vector3(gap*.5-.001,0,z)))
				var hit = Vector3(-car.TRACK,0,z)
				assert(g.ground.at(hit))
				assert(g.shoes.land(0,hit) and g.dead)
			print("PASS clean tread corridor and barefoot steps ",d," direction ",direction," min clearance ",min_clearance)
			g.free()
	quit()
