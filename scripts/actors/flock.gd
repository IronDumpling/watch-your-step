extends RefCounted

var game
var fork_entry = -1
var fork_exit = -1
var watch_entry = -1
var next_at:
	set(value):
		next_at = value
		fork_entry = -1
		fork_exit = -1
var active = false
var age = 0.0
var direction = 1
var birds = []
var strikes = []
var wave = 0
var last_hit = -1
const SPEED = 3.4
const Air = preload("res://scripts/actors/air_route.gd")
var longitudinal = false

func setup(root):
	game = root
	schedule(game.cfg.flock_start)

# A regular wave reaches up to 4.4 m beyond its trigger, plus one stride of overshoot.
# Reserve the fork before the player can commit. Only endless runs use this schedule.
func schedule(nominal):
	next_at = nominal
	if game.encounter:
		return
	var road = game.road
	var c = game.cfg
	for row in range(maxi(0,floori(nominal)-1),ceili(nominal+c.max_step+5.)):
		if not road.divided(road.kind(c,row)):
			continue
		var first = row
		while first>0 and road.divided(road.kind(c,first-1)):
			first-=1
		var past = row+1
		while road.divided(road.kind(c,past)):
			past+=1
		next_at = maxf(0.,first-c.get("fork_lead",10.))
		fork_entry = first
		fork_exit = past
		return

func reserve_side():
	var lanes = game.road.spans(game.cfg,fork_entry)
	var occupied = [false,false]
	for patch in game.ground.patches:
		var p = patch.node.global_position
		if -p.z<fork_entry-1. or -p.z>fork_exit:
			continue
		for i in 2:
			if p.x>=lanes[i].x-.5 and p.x<=lanes[i].y+.5:
				occupied[i] = true
	if occupied[0] and occupied[1]:
		return 0
	if occupied[0] or occupied[1]:
		return -1 if occupied[0] else 1
	if not is_equal_approx(lanes[0].y-lanes[0].x,lanes[1].y-lanes[1].x):
		return 1
	return 1 if (int(game.journal.run_seed)+fork_entry)%2 else -1

# A delayed regular wave can reach the next fork after its safe window.
# Consuming another full interval here can phase-lock every wave to a fork.
func after_fork():
	var retry = game.cfg.get("flock_retry",4.)
	var target = maxf(game.distance,fork_exit)+retry
	game.single_bird.next_attack = maxf(game.single_bird.next_attack,target)
	schedule(target)

func finish_cycle():
	var base = maxf(game.distance,fork_entry)
	game.single_bird.next_attack = maxf(game.distance+game.cfg.period,fork_exit+1.)
	schedule(base+game.cfg.flock_gap)

# The middle metre belongs to the reward. Each side is its own continuous barrier.
static func blockade(x,mid,count,gap):
	var points = []
	for side in [-1,1]:
		for i in count:
			var index = count-1-i if side<0 else i
			points.append(Vector3(x,0,-mid-side*(1.+index*gap)))
	return points

func start_blockade():
	var side = reserve_side()
	var length = fork_exit-fork_entry
	if side==0 or game.furthest>=fork_entry-4 or length<5:
		after_fork()
		return
	var lane = game.road.spans(game.cfg,fork_entry)[0 if side<0 else 1]
	var mid = fork_entry+floori((length-1)*.5)
	var gap = minf(.8,(mid-fork_entry-1.)*.5)
	var points = blockade((lane.x+lane.y)*.5,mid,3,gap)
	game.grow(ceili(-points.back().z)+1)
	fork_wave(points,side,game.cfg.flock_warning,0.)

# Use the original targets even if a bird was intercepted.
func blockade_reward():
	var practice = game.encounter
	if practice and practice.id!=practice.BLOCKED:
		return
	var half = strikes.size()>>1
	var center = strikes[half-1].p.lerp(strikes[half].p,.5)
	var row_id = roundi(-center.z)
	if not practice and row_id<=game.cfg.first_item:
		return
	var kind = 11 if practice or row_id>=game.cfg.container_unlock else 6
	for row in game.rows:
		if row.position.z==-row_id:
			game.spawn_item(row,center.x,kind)
			return

func frame_approach():
	var focus = watch_entry if watch_entry>=0 else fork_entry
	if focus<0:
		return
	var left = focus+game.body.position.z
	if left< -3.:
		watch_entry = -1
		return
	var blend = smoothstep(-3.,1.,left)*(1.-smoothstep(9.,14.,left))
	var view = game.get_viewport().get_visible_rect().size
	var wide = minf(12.2,21.9*view.y/view.x)
	game.cam.size = lerpf(game.cam.size,maxf(game.cam.size,wide),blend)
	game.cam.position.z = lerpf(game.cam.position.z,game.body.position.z+3.8,blend)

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
	longitudinal = Air.selected(game,"flock",next_at)
	# Exactly one bird per mark, with a common release time and approach.
	var points = formation(side)
	for i in points.size():
		var p = points[i]
		add_bird(i,-p.z,p.x,game.cfg.flock_warning,0,p)
	align_formation()
	expires = game.cfg.flock_warning+maxf(4.75,game.cfg.fall+.1)

func formation(side):
	var c = game.cfg
	var points = []
	var edge = c.width*.5-.5
	var span = minf(c.flock_wing,edge-.5)
	var center = side*(edge-span)
	var far = game.distance+4.4
	for j in [0,-1,1,-2,2]:
		var i = absf(j)
		var x = center+signf(j)*span*[0.,.64,1.][i]
		var d = far-(2-i)*c.flock_pitch
		if not longitudinal:
			x = center+direction*span*(1-i)
			d = far-(2-j)*c.flock_cross_pitch
		if c.width<4 or game.road_limit(d)<edge:
			return narrow_line(side)
		points.append(Vector3(x,0,-d))
	return points

func narrow_line(side):
	# A V across a bottleneck could close both lanes. Follow one deck edge.
	var points = []
	for i in 5:
		var d = game.distance+4.4-i*1.15
		var spans = game.road.spans(game.cfg,d)
		var lane = spans[0 if side<0 else -1]
		var x = lane.x+.5 if side<0 else lane.y-.5
		points.append(game.keep_inside(Vector3(x,0,-d)))
	return points

func align_formation():
	var shared = 0.
	for b in birds:
		shared = maxf(shared,b.extra)
	for b in birds:
		b.extra = shared
		b.node.position = future(0.,b)

# A practice wave changes only starting geometry and release times.
# The normal mover, interrupt, radar, damage and deposit paths stay live.
var scripted = false
var expires = 0.
var warning = 0.

func fork_wave(points,heading,lead,stagger):
	longitudinal = false
	scripted = true
	active = true
	age = 0.
	last_hit = -1
	wave = 0
	direction = heading
	warning = lead
	for i in points.size():
		var p = points[i]
		var delay = lead+i*stagger
		add_bird(i,-p.z,p.x,delay,i,p)
		expires = delay+game.cfg.fall+1.
	if is_zero_approx(stagger):
		align_formation()

func add_bird(j,d,x,delay,lane,p):
	var bird = game.group(game,Vector3.ZERO)
	game.art.gull(bird,game.cfg.flock_thickness,1 if longitudinal else direction,true,j==0)
	if p!=null:
		var ring = game.group(game,p)
		game.part(ring,Vector3.UP*.08,Vector3(1.23,.3,1.23),game.RED,3)
		var drop = game.part(game,Vector3.ZERO,Vector3(.29,.46,.29),"ffffff",1)
		drop.hide()
		strikes.append({"source":bird,"p":p,"ring":ring,"drop":drop,"time":delay,"wave":lane,"done":false})
	var offset = x-direction*SPEED*delay
	var extra = maxf(0,game.side_edge()+direction*offset)
	bird.position = Vector3(offset-direction*extra,game.cfg.flock_height,-d)
	var point = Vector3(x,game.cfg.flock_height,-d)
	if longitudinal:
		if p!=null:
			point = p+Vector3.UP*game.cfg.flock_height
		extra = Air.approach(game,point,delay,game.cfg.flock_cruise)
		bird.position = Air.position_at(point,0.,delay,game.cfg.flock_cruise,extra)
		bird.rotation.y = -PI*.5
	if (scripted and birds.is_empty()) or (not scripted and j==0):
		game.sound.cue("bird",game.sound.bearing(bird.position-game.body.position) if longitudinal else -direction,bird)
	birds.append({"node":bird,"point":point,"offset":offset,"extra":extra,"delay":delay,"index":j})
	game.movers.register(bird,"迁徙鸟",game.cfg.flock_radius,-game.cfg.flock_thickness*.5,game.cfg.flock_thickness*.5,future.bind(birds.back()),{"profile":"bird","impact_sound":"hit_bird","mass":game.cfg.bird_mass,"interrupt":interrupt.bind(bird),"automatic":false,"air":true})

func cancel_pending():
	for strike in strikes:
		if not strike.done:
			strike.done = true
			strike.ring.queue_free()
			strike.drop.queue_free()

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
	if longitudinal:
		return Air.position_at(b.point,age+t,b.delay,game.cfg.flock_cruise,b.extra)
	var remaining = maxf(0,1-(age+t)/b.delay)
	var p = b.node.position
	p.x = b.offset+direction*(SPEED*(age+t)-b.extra*remaining*remaining)
	return p

func tick(dt):
	if not active:
		if game.distance<next_at or game.single_bird.warning:
			return
		if fork_entry>=0:
			if not game.pacing.allow("fork",fork_entry):
				after_fork()
				return
			watch_entry = fork_entry
			start_blockade()
			if not active:
				return
		else:
			# A previous single bird or a long leap may have delayed the actual spawn.
			var nominal = next_at
			schedule(game.distance)
			if fork_entry>=0:
				after_fork()
				return
			next_at = nominal
			if not game.pacing.allow("flock",nominal):
				finish_cycle()
				return
			start()
	if scripted and fork_entry>=0 and wave==0 and game.furthest>=fork_entry-4:
		cancel_pending()
	age += dt
	for b in birds:
		b.node.position = future(0,b)
		game.flap(b.node,age*14+b.index*.7)
	for s in strikes:
		if s.done:
			continue
		s.ring.visible = age>=s.time-(warning if scripted else game.cfg.flock_warning)
		var t = (age-s.time)/game.cfg.fall
		if t<0:
			continue
		s.drop.show()
		s.drop.position = s.p+Vector3.UP*maxf(0,game.cfg.flock_height*(1-t))
		if t<1:
			continue
		s.done=true
		if scripted and wave==0:
			blockade_reward()
		wave=maxi(wave,s.wave+1)
		s.ring.queue_free()
		s.drop.queue_free()
		var delta = game.body.position-s.p
		if not game.dead and last_hit!=s.wave and Vector2(delta.x,delta.z).length()<.615:
			last_hit=s.wave
			game.damage("被迁徙鸟群击中")
		game.bird_pile(s.p)
	if age>expires:
		for b in birds:
			game.depart(b.node,Vector3.BACK*game.cfg.flock_cruise if longitudinal else Vector3.RIGHT*direction*SPEED,age*14+b.index*.7)
		birds.clear()
		strikes.clear()
		active=false
		if scripted and game.encounter:
			next_at = 100000
			scripted = false
			return
		scripted = false
		if fork_entry>=0 and wave==0:
			after_fork()
		else:
			finish_cycle()
