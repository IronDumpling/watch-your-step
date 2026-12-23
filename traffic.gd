extends RefCounted

var game
var next_crossing
var bike
var direction = 1
var wheels = []
var dirty = false
var cursor_x
var wheel_offset
var tracks = []
var lane
var half_width
var pedals
var rider_legs = []
var mark
var phase = 0.0

func setup(root):
	game = root
	next_crossing = int(game.cfg.crossing)

func bar(parent,a,b,r,c):
	var n = game.part(parent,(a+b)*.5,Vector3(r,a.distance_to(b),r),c)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return n

func build(row):
	lane = row
	half_width = game.width_at(-row.position.z)*.5
	dirty = false
	direction = -direction
	wheels.clear()
	rider_legs.clear()
	bike = game.group(game,Vector3(-direction*(half_width+1.7),0,row.position.z))
	if direction<0:
		bike.rotation.y = PI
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
	mark = game.group(row,Vector3.ZERO)
	for i in [-1,1]:
		for j in int(half_width*4):
			game.part(mark,Vector3(i*(j+.5)*.25,.025,0),Vector3(.15,.025,.065),"ffac20")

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

func find_contact(old):
	# Measure along the travel direction, so the first contact wins even on long frames.
	var first = INF
	for n in game.objects:
		if n.get_meta("kind")>=3:
			continue
		var p = n.global_position
		var dz = absf(p.z-bike.position.z)
		if dz>.5:
			continue
		var span = sqrt(.25-dz*dz)
		for offset in [.55,-.55]:
			var center = (p.x-old)*direction-offset
			var travel = maxf(0,center-span)
			if center+span>=0 and travel<=absf(bike.position.x-old) and travel<first:
				first = travel
				wheel_offset = offset
	if first<INF:
		dirty = true
		cursor_x = clampf(old+direction*(first+wheel_offset),-half_width,half_width)

func spread():
	# Emit short independent pieces so cleaning never redraws the old trail.
	var end = clampf(bike.position.x+direction*wheel_offset,-half_width,half_width)
	while (end-cursor_x)*direction>.0001:
		var length = minf(.125,absf(end-cursor_x))
		if length<.1249 and absf(end)<half_width:
			break
		var middle = cursor_x+direction*length*.5
		cursor_x += direction*length
		var piece = game.group(lane,Vector3(middle,0,0))
		tracks.append(piece)
		game.part(piece,Vector3(0,.038,0),Vector3(1,.075,game.cfg.smear),"673424")
		for i in [-1,1]:
			game.part(piece,Vector3(0,.081,i*game.cfg.smear*.29),Vector3(1,.018,.045),"9e6041")
		piece.scale.x = length

func clean():
	for n in tracks.duplicate():
		if is_instance_valid(n) and game.in_fan(n.global_position):
			tracks.erase(n)
			n.queue_free()

func on_track(p):
	for n in tracks:
		if is_instance_valid(n) and absf(p.z-n.global_position.z)<=game.cfg.smear*.5 and absf(p.x-n.global_position.x)<=n.scale.x*.5:
			return true
	return false

func tick(dt):
	tracks = tracks.filter(func(t): return is_instance_valid(t))
	if not bike:
		if next_crossing-game.distance>4.2:
			return
		for row in game.rows:
			if -row.position.z==next_crossing:
				build(row)
				break
		next_crossing += int(game.cfg.cross_gap)
		if not bike:
			return
	if not is_instance_valid(lane):
		bike.queue_free()
		bike = null
		return
	var old = bike.position.x
	bike.position.x += direction*game.cfg.bike_speed*dt
	animate(dt)
	if not dirty:
		find_contact(old)
	if dirty:
		spread()
	if bike.position.x*direction>half_width+1.7:
		mark.queue_free()
		bike.queue_free()
		bike = null
