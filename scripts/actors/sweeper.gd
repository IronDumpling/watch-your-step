extends RefCounted

var game
var vehicle
var brushes = []
var tires = []
var warning
var arms = []
var tips = []
var barrier
var stripe
var second_stripe
var speed = 0.0
var span = 0.0
var gap = 0.0
var front = 0.0
var camera_blend = 0.0
var clock = 0.0

const INK = "1a3348"
const CAB = "ff9225"
const WHITE = "fff3cf"
const GLASS = "235976"

func block(parent,x,y,z,w,h,d,color):
	return game.art.solid(parent,Vector3(x,y,z),Vector3(w,h,d),minf(.155,minf(w,minf(h,d))*.4),color)

func build():
	vehicle = game.group(game,Vector3.ZERO)
	game.movers.fx.device(vehicle,Vector3(0,game.art.TRUCK.y+.055,1.12))
	block(vehicle,0,.38,1.51,1.48,.34,1.92,INK)
	block(vehicle,0,.909,2.04,1.524,1.06,1.22,"16b3ac")
	block(vehicle,0,1.423,2.04,1.14,.084,.85,"169994")
	for i in 4:
		block(vehicle,0,1.48,1.75+i*.18,.94,.045,.07,INK)
	block(vehicle,0,.75,.96,1.51,.54,1.04,CAB)
	block(vehicle,0,1.24,1.01,1.39,.63,.85,GLASS)
	block(vehicle,0,1.59,1.06,1.59,.185,1.023,CAB)
	block(vehicle,0,1.69,1.34,1.24,.035,.12,INK)
	for stripe in 6:
		block(vehicle,(stripe-2.5)*.2,1.716,1.34,.09,.022,.13,WHITE).rotation.y = -.38
	block(vehicle,0,1.26,.57,.06,.61,.06,INK)
	block(vehicle,0,.6,.39,1.64,.16,.18,WHITE)
	block(vehicle,0,.82,.428,.55,.18,.05,INK)
	for i in [-1,1]:
		block(vehicle,i*.56,.85,.42,.24,.14,.065,"fff9bd")
		block(vehicle,i*.69,1.24,.61,.07,.62,.1,CAB)
		block(vehicle,i*.75,.87,1.92,.06,.15,.83,WHITE)
		block(vehicle,i*.84,1.25,.75,.2,.09,.09,INK)
		block(vehicle,i*.917,1.27,.73,.166,.29,.16,INK)
		for z in [.83,2.13]:
			var tire = game.group(vehicle,Vector3(i*.75,.295,z))
			tires.append(tire)
			game.art.disc(tire,Vector3.ZERO,.295,.31,INK)
			game.art.disc(tire,Vector3(i*.16,0,0),.186,.034,WHITE)
			block(tire,i*.18,0,0,.04,.183,.075,"d6973b")
	block(vehicle,0,1.714,.968,.37,.078,.37,INK)
	warning = game.group(vehicle,Vector3(0,1.845,.968))
	block(warning,0,0,0,.26,.21,.26,"ff880d")
	block(warning,0,.003,0,.12,.14,.264,"fff265")
	block(vehicle,0,1.05,2.631,.85,.18,.031,WHITE)
	for i in [-1,1]:
		block(vehicle,i*.53,.681,2.616,.21,.14,.067,"ff5432")
		block(vehicle,i*.574,1.566,.552,.22,.124,.094,WHITE)
	block(vehicle,0,.25,.34,1.65,.18,.23,INK)
	barrier = game.group(vehicle,Vector3(0,1.69,.58))
	for side in [-1,1]:
		block(barrier,side*.46,.82,0,.035,1.64,.1,INK)
	for i in 4:
		var y = .19+i*.42
		block(barrier,0,y,0,1,.2,.11,CAB)
		for j in 8:
			block(barrier,(j-3.5)*.118,y,.06,.046,.19,.024,INK).rotation.z = -.32
	stripe = block(vehicle,0,.034,0,1,.034,.065,"ff5028")
	second_stripe = block(vehicle,0,.034,0,1,.034,.065,"ff5028")
	second_stripe.hide()
	for side in [-1,1]:
		var arm = game.group(vehicle,Vector3.ZERO)
		arms.append(arm)
		block(arm,0,.29,.36,1,.16,.23,INK)
		block(arm,0,.388,.36,1,.045,.21,"ffaf17")
		for j in 4:
			block(arm,(j-1.5)*.23,.418,.36,.085,.025,.22,INK).rotation.y = .27*side
		var tip = game.group(vehicle,Vector3.ZERO)
		tips.append(tip)
		block(tip,0,.33,.36,.14,.35,.25,CAB)
		block(tip,0,.54,.36,.15,.09,.22,"ff352b")
	for i in 4:
		var head = game.group(vehicle,Vector3.ZERO)
		brushes.append(head)
		for j in 10:
			var a = TAU*j/10
			var tuft = block(head,sin(a)*.32,.088,cos(a)*.32,.15,.13,.31,"106375" if j%2 else "1aa29e")
			tuft.rotation.y = a
			tuft.rotate_object_local(Vector3.RIGHT,-.23)
		game.part(head,Vector3(0,.156,0),Vector3(.7,.19,.7),CAB,1)
		game.part(head,Vector3(0,.22,0),Vector3(.29,.12,.29),WHITE,1)

func travel(dt):
	var a = game.cfg.acceleration
	var cap = maxf(game.cfg.speed_cap,game.cfg.sweeper_speed)
	var ramp = minf(dt,maxf(0,cap-speed)/a) if a>0 else dt
	return speed*dt+a*ramp*(dt-ramp*.5)

func animate(dt):
	clock += dt
	vehicle.position.z = -front
	vehicle.position.x = game.road.lane(game.cfg,front)
	var cfg = game.cfg
	# Anticipate the entrance with the same motion law as the truck.
	var phase = fposmod(front-(cfg.narrow_start-.5),cfg.narrow_gap)
	var narrow = minf(cfg.width,cfg.narrow_width)
	var extension = 0.0
	if phase>=cfg.narrow_len:
		var approach = maxf(.001,travel(cfg.fold_seconds))
		var leaving = maxf(.001,speed*cfg.fold_seconds)
		extension = smoothstep(0,1,minf((phase-cfg.narrow_len)/leaving,(cfg.narrow_gap-phase)/approach))
	if front<cfg.narrow_start-.5:
		extension = smoothstep(0,maxf(.001,travel(cfg.fold_seconds)),cfg.narrow_start-.5-front)
	var decks = game.road.spans(cfg,front)
	var split = decks.size()>1
	for distance in [front-phase,front-phase+cfg.narrow_gap]:
		if distance>=cfg.narrow_start-.5 and game.road.divided(game.road.kind(cfg,distance+.1)):
			if distance<=front and phase<=cfg.narrow_len+speed*cfg.fold_seconds or distance>front and distance-front<travel(cfg.fold_seconds):
				extension = 1.
	span = cfg.width if split else lerpf(narrow,cfg.width,extension)
	barrier.scale = Vector3(span,lerpf(.035,1.0,1-smoothstep(.45,3.2,gap)),1)
	second_stripe.visible = split
	for j in decks.size():
		var line = stripe if j==0 else second_stripe
		line.scale.x = decks[j].y-decks[j].x
		line.position.x = (decks[j].x+decks[j].y)*.5-vehicle.position.x
	for i in 2:
		var side = i*2-1
		var length = span*.5-.63
		arms[i].position.x = side*(.51+length*.5)
		arms[i].scale.x = length
		tips[i].position.x = side*(span*.5-.09)
		brushes[i].position = Vector3(side*(span*.5-.51 if split else .42),0,.44)
		brushes[i].scale = Vector3(.87,1,.87)
		var outer = brushes[i+2]
		var size = clampf((span-1.45)*.49,.36,1.04)
		outer.position = Vector3(side*(span*.5-size*.48),0,size*.48)
		outer.scale = Vector3(size,1,size)
		if split:
			var deck = decks[i]
			var offset = minf(.45,(deck.y-deck.x)*.25)
			brushes[i].position.x = (deck.x+deck.y)*.5-side*offset
			outer.position.x = (deck.x+deck.y)*.5+side*offset
			outer.scale = Vector3(offset*2.,1.,offset*2.)
	for i in 4:
		brushes[i].rotation.y += dt*(12 if i%2 else -12)
		tires[i].rotation.x -= dt*speed/.295
	warning.rotation.y = clock*10
	warning.visible = game.stop_left<=0

# Widen the view as the feet approach the chase. Time alone must never
# move the ground under a stationary cursor, including during a charge.
func camera_progress():
	if not game.cfg.sweeper_on:
		return 0.0
	var end = game.cfg.sweeper_start
	var span_m = minf(6.0,end)
	var lead = -minf(game.feet[0].position.z,game.feet[1].position.z)
	var progress = 1.0 if span_m<=0 else clampf((lead-end+span_m)/span_m,0,1)
	camera_blend = maxf(camera_blend,progress)
	return smoothstep(0,1,camera_blend)

func tick(dt):
	if not game.cfg.sweeper_on:
		return
	var player = -game.body.position.z
	if not vehicle:
		if game.distance<=0 or game.distance<game.cfg.sweeper_start:
			return
		speed = game.cfg.sweeper_speed
		front = player-game.cfg.sweeper_gap
		build()
		dt = 0.0
	var previous = front
	front = minf(player,front+travel(dt))
	speed = minf(maxf(game.cfg.sweeper_speed,game.cfg.speed_cap),speed+game.cfg.acceleration*dt)
	gap = maxf(0,player-front)
	# Sweep the whole traveled strip, including long frames. Never clean behind the vehicle again.
	game.ground.clean(func(p): return game.road.contains(game.cfg,p) and -p.z>=previous-.025 and -p.z<=front+.025)
	animate(dt)
	if gap<=0:
		game.blink("ff162f")
		game.finish("被扫地车追上了",true)
