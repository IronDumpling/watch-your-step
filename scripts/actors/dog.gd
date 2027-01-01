extends RefCounted

var game
var paws = []
var dog_stride = 0.0
var dog_pair = 0
var dogs = RandomNumberGenerator.new()
var dog
var dog_x = 0.0
var next_dog
var dog_entry = 0.0
var dog_number = 0
var crossing_credit = [0,0]
var dog_dir = 0
var dog_extra = 0.0
var dog_called = false
const DOG_ENTRY = 1.6
var dog_trail
var hare = false
var clusters = 0
var emitted = 0

func scattered():
	return hare and game.cfg.get("hare_scatter",0)>0

func plan_trail(start):
	clusters = 0
	emitted = 0
	var width = game.width_at(-start.z)
	dog_trail = width*.5+rear_offset() if dog_dir else 1.4
	if scattered():
		clusters = int(game.cfg.hare_count)
		if dog_dir:
			clusters = mini(clusters,1+floori((width-game.cfg.hare_diameter)/drop_gap()))
			dog_trail -= (clusters-1)*drop_gap()*.5
	elif hare and dog_dir and drop_gap()<=width-1.:
		dog_trail -= drop_gap()*.5

func portion():
	if not scattered():
		return 0
	var total = int(game.cfg.hare_load)
	return floori(float(total)/clusters)+int(emitted<total%clusters)

func drop_position(center):
	return on_route(center-dog_axis()*rear_offset())

func speed():
	return game.cfg.hare_speed if hare else game.cfg.speed

func drop_gap():
	return game.cfg.hare_spacing if scattered() else (game.cfg.hare_gap if hare else game.cfg.trail)

func rear_offset():
	return .47 if hare else .86

func foot_pair(pair):
	return ([[0,2],[1,3]] if hare else [[0,3],[1,2]])[pair]

func animate():
	var phase = TAU*(dog_stride/.7)+PI*dog_pair
	if hare:
		game.art.bound_hare(dog,phase)
	else:
		game.art.trot(dog,phase)

func setup(root):
	game = root
	dogs.seed = game.journal.run_seed+2
	next_dog = game.cfg.dog
	plan_dog()

# Count planned slots, not frames. Terrain and pacing vetoes never create a debt.
func wants_crossing():
	var c = game.cfg
	if not c.get("animal_split",0):
		return c.dog_cross>0 and dog_number%int(c.dog_cross)==0
	var species = int(hare)
	crossing_credit[species] += int(c.hare_cross_pct if hare else c.dog_cross_pct)
	if crossing_credit[species]<100:
		return false
	crossing_credit[species] -= 100
	return true

func plan_dog():
	dog_number += 1
	# One slot and one route RNG for both species. Selection never rerolls the route.
	var rate = game.cfg.get("hare_rate",0)
	hare = not game.encounter and rate>0 and next_dog>=game.cfg.hare_start and posmod(hash([game.journal.run_seed,dog_number,"hare"]),100)<rate
	dog_dir = 0
	if wants_crossing():
		# Changing one species' quota must not perturb later lane or side draws.
		var roll = hash([game.journal.run_seed,dog_number,"animal_side"]) if game.cfg.get("animal_split",0) else dogs.randi()
		dog_dir = 1 if roll%2 else -1
	if dog_dir and game.road.kind(game.cfg,next_dog+game.cfg.dog_ahead)!=game.road.FULL:
		dog_dir = 0
	var edge = game.road_limit(next_dog+6)
	dog_x = dogs.randf_range(-edge,edge)

func interrupt_dog():
	dog = null
	next_dog = 100000 if game.encounter else game.distance+game.cfg.repeat
	plan_dog()

# Contact spacing and deposits use distance along the same path in either direction.
func dog_axis():
	return Vector3.RIGHT*dog_dir if dog_dir else Vector3.BACK

func dog_route_start():
	if dog_dir:
		var d = next_dog+game.cfg.dog_ahead
		return Vector3(-dog_dir*game.width_at(d)*.5,0,-d)
	return on_route(Vector3(dog_x,0,-next_dog-6))

# Choose the same branch before and after entry. A longitudinal path
# interpolates its lateral position on solid ground, never over a gap.
func on_route(p):
	if dog_dir:
		return p
	p.x = dog_x
	var c = game.cfg
	var road = game.road
	var d = -p.z
	for offset in [0,-1,1,-2,2,-3,3]:
		var row = floori(d+.5)+offset
		if road.kind(c,row) in [road.FULL,road.JUNCTION]:
			continue
		var lane = road.project(c,Vector3(dog_x,0,-row),.38,dog_x)
		p.x = lerpf(lane.x,dog_x,smoothstep(.9,3.,absf(d-row)))
		break
	return p

func dog_paw(center,foot):
	var offset = dog.basis*foot.stain.position
	return center+Vector3(offset.x,0,offset.z)

func dog_drop_allowed(p):
	if scattered():
		var radius = game.cfg.hare_diameter*.5
		for edge in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
			if not game.road.contains(game.cfg,p+edge*radius):
				return false
	return game.road.contains(game.cfg,p) and not game.objects.any(func(n):return n.global_position.distance_to(p)<1)

func dog_contacts(old_pos):
	var travel = (dog.position-old_pos).dot(dog_axis())
	while dog_stride<=travel:
		var center = old_pos.lerp(dog.position,dog_stride/maxf(.00001,travel))
		for i in foot_pair(dog_pair):
			var foot = paws[i]
			var p = dog_paw(center,foot)
			game.movers.touch(foot,p)
		dog_pair = 1-dog_pair
		dog_stride += .35
	dog_stride -= travel

func dog_future(t):
	var p = dog.position
	if dog_entry>0:
		var left = maxf(0,dog_entry-t)
		p = dog_route_start()-dog_axis()*(left*speed()+dog_extra*pow(left/DOG_ENTRY,2))
		t = maxf(0,t-dog_entry)
	p += dog_axis()*t*speed()
	return on_route(p)

func tick(dt,launch=false):
	if not dog and (launch or (not game.encounter and game.distance>=next_dog)):
		if not launch and not game.pacing.allow("dog",next_dog):
			interrupt_dog()
			return
		game.record("animal_route",("hare" if hare else "dog")+(" crossing" if dog_dir else " oncoming"))
		dog_entry = DOG_ENTRY
		dog_called = false
		var top = Plane(Vector3.UP,0).intersects_ray(game.cam.project_ray_origin(Vector2.ZERO),game.cam.project_ray_normal(Vector2.ZERO))
		var start = dog_route_start()
		var span = game.side_edge()-absf(start.x) if dog_dir else start.z-top.z+1.2
		dog_extra = maxf(0,span-DOG_ENTRY*speed())
		dog = game.group(game,on_route(start-dog_axis()*(DOG_ENTRY*speed()+dog_extra)))
		dog.rotation.y = dog_dir*PI*.5
		game.sound.cue("hare" if hare else "dog",clampf(dog.position.x/maxf(.5,game.road_limit(-start.z)),-1,1),dog)
		plan_trail(start)
		paws.clear()
		dog_stride = 0
		dog_pair = 0
		if hare:
			game.art.hare(dog)
		else:
			game.art.puppy(dog)
		for foot in paws:
			foot.yaw = dog.rotation.y
		# Align the approach gait with the original first pair at the road edge.
		var approach = (start-dog.position).dot(dog_axis())
		var strides = floori(approach/.35)
		dog_stride = approach-strides*.35
		dog_pair = strides%2
		var radius = game.cfg.hare_radius if hare else game.cfg.precision
		var height = game.art.HARE.y if hare else game.art.DOG.y
		game.movers.register(dog,"野兔" if hare else "狗狗",radius,0,height,dog_future,
			{"profile":"hare" if hare else "dog","impact_sound":"hit_dog","mass":game.cfg.hare_mass if hare else game.cfg.dog_mass,"interrupt":interrupt_dog,"automatic":false,"custom_contacts":true})
	if dog:
		if dog_entry>0:
			var elapsed = minf(dt,dog_entry)
			var entry_from = dog.position
			dog.position = dog_future(elapsed)
			dog_contacts(entry_from)
			dog_entry -= elapsed
			dt -= elapsed
			if dog_entry>0:
				animate()
				return
		if not dog_called and (dog_dir!=0 or dog.position.z>=game.body.position.z-3):
			dog_called = true
			game.sound.cue("hare" if hare else "dog",dog.position.x/maxf(.5,game.road_limit(-dog.position.z)),dog)
		var old_pos = dog.position
		dog.position = dog_future(dt)
		dog_contacts(old_pos)
		animate()
		var travel = (dog.position-dog_route_start()).dot(dog_axis())
		while travel>=dog_trail:
			var p = drop_position(dog.position-dog_axis()*(travel-dog_trail))
			var units = portion()
			emitted += 1
			dog_trail = INF if clusters and emitted>=clusters else dog_trail+drop_gap()
			if dog_drop_allowed(p) and not game.ground.at(p):
				for row in game.rows:
					if absf(row.position.z-p.z)<=.5:
						game.rewards.spawn_item(row,p.x,1,hare,units).global_position = p
						break
		if (dog_dir and dog.position.x*dog_dir>=game.side_edge()) or game.below_screen(dog,.62,1.14):
			game.movers.remove(dog)
			dog.queue_free()
			interrupt_dog()
