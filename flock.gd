extends RefCounted

var game
var next_at
var active = false
var age = 0.0
var direction = 1
var birds = []
var strikes = []
var wave = 0
var last_hit = -1
const SPEED = 3.4

func setup(root):
	game = root
	next_at = game.cfg.flock_start

func start():
	active = true
	age = 0
	wave = 0
	last_hit = -1
	direction *= -1
	var side = 1 if game.body.position.x>=0 else -1
	var center = game.distance+1.9
	# Favor the side that is already less passable, especially in bottlenecks.
	var crowded = 0
	for patch in game.ground.patches:
		var q = patch.node.global_position
		if absf(-q.z-center)<3:
			crowded += signf(q.x)
	if crowded!=0:
		side = signf(crowded)
	for j in range(-4,5):
		var bird = game.group(game,Vector3.ZERO)
		var plumage = "ff9938" if j==0 else "fffdf5"
		game.part(bird,Vector3.ZERO,Vector3(.72,game.cfg.flock_thickness,.39),plumage,1)
		game.part(bird,Vector3(.38*direction,0,0),Vector3(.24,.13,.18),"ff9018")
		for i in [-1,1]:
			game.part(bird,Vector3(0,.06,i*.34),Vector3(.31,.07,.64),"3f4763")
		var d = center-j*1.25
		var lane = absf(j)
		var x = 0.0
		var delay = game.cfg.flock_warning+lane*.47
		if lane<=2:
			# Aim at a single side, leaving the opposite side clear of this volley.
			var limit = game.road_limit(d)
			x = side*minf(1.2,limit)*(.92 if lane!=1 else .66)
			var p = Vector3(x,0,-d)
			var ring = game.group(game,p)
			game.part(ring,Vector3.UP*.08,Vector3(1.23,.3,1.23),game.RED,3)
			var drop = game.part(game,Vector3.ZERO,Vector3(.29,.46,.29),"ffffff",1)
			drop.hide()
			strikes.append({"source":bird,"p":p,"ring":ring,"drop":drop,"time":delay,"wave":lane,"done":false})
		var offset = x-direction*SPEED*delay
		var extra = maxf(0,game.side_edge()+direction*offset)
		bird.position = Vector3(offset-direction*extra,game.cfg.flock_height,-d)
		if j==0:
			game.sound.cue("bird",-direction,bird)
		birds.append({"node":bird,"offset":offset,"extra":extra,"delay":delay,"index":j})
		game.movers.register(bird,"迁徙鸟",game.cfg.flock_radius,-game.cfg.flock_thickness*.5,game.cfg.flock_thickness*.5,future.bind(birds.back()),{"impact_sound":"hit_bird","mass":game.cfg.bird_mass,"interrupt":interrupt.bind(bird),"automatic":false,"air":true})

func interrupt(node):
	for b in birds:
		if b.node==node:
			birds.erase(b)
			break
	for strike in strikes:
		if strike.source==node and not strike.done and age<strike.time:
			strike.done = true
			strike.ring.queue_free()
			strike.drop.queue_free()

func future(t,b):
	var remaining = maxf(0,1-(age+t)/b.delay)
	var p = b.node.position
	p.x = b.offset+direction*(SPEED*(age+t)-b.extra*remaining*remaining)
	return p

func tick(dt):
	if not active:
		if game.distance<next_at or game.warning:
			return
		start()
	age += dt
	for b in birds:
		b.node.position = future(0,b)
		for i in [2,3]:
			b.node.get_child(i).rotation.x = sin(age*14+b.index*.7)*(.65 if i==2 else -.65)
	for s in strikes:
		if s.done:
			continue
		s.ring.visible = age>=s.time-game.cfg.flock_warning
		var t = (age-s.time)/game.cfg.fall
		if t<0:
			continue
		s.drop.show()
		s.drop.position = s.p+Vector3.UP*maxf(0,game.cfg.flock_height*(1-t))
		if t<1:
			continue
		s.done=true
		wave=maxi(wave,s.wave+1)
		s.ring.queue_free()
		s.drop.queue_free()
		var delta = game.body.position-s.p
		if not game.dead and last_hit!=s.wave and Vector2(delta.x,delta.z).length()<.615:
			last_hit=s.wave
			game.damage("被迁徙鸟群击中")
		game.bird_pile(s.p)
	if age>game.cfg.flock_warning+4.75:
		for b in birds:
			game.depart(b.node,Vector3.RIGHT*direction*SPEED,age*14+b.index*.7)
		birds.clear()
		strikes.clear()
		active=false
		next_at=game.distance+game.cfg.flock_gap
		game.next_attack=game.distance+game.cfg.period
