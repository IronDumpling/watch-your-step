extends RefCounted

var game
var vehicle
var brushes = []
var tires = []
var warning
var bar
var gap = 0.0
var front = 0.0
var camera_blend = 0.0
var clock = 0.0

const INK = "1a3348"
const CAB = "ff9225"
const WHITE = "fff3cf"
const GLASS = "235976"

func block(parent,x,y,z,w,h,d,color):
	return game.part(parent,Vector3(x,y,z),Vector3(w,h,d),color)

func build():
	vehicle = game.group(game,Vector3.ZERO)
	block(vehicle,0,.38,1.51,1.48,.34,1.92,INK)
	block(vehicle,0,.83,2.02,1.48,.85,1.18,"31a198")
	block(vehicle,0,1.29,2.04,1.34,.12,1.08,"87d9bf")
	for i in 4:
		block(vehicle,0,1.37,1.75+i*.18,.94,.045,.07,INK)
	block(vehicle,0,.75,.96,1.51,.54,1.04,CAB)
	block(vehicle,0,1.24,1.01,1.39,.63,.85,GLASS)
	block(vehicle,0,1.59,1.06,1.55,.13,.91,"ed7721")
	block(vehicle,0,1.67,1.34,1.24,.035,.12,INK)
	for stripe in 6:
		block(vehicle,(stripe-2.5)*.2,1.70,1.34,.09,.022,.13,WHITE).rotation.y = -.38
	block(vehicle,0,1.26,.57,.06,.61,.06,INK)
	block(vehicle,0,.6,.39,1.64,.16,.18,WHITE)
	block(vehicle,0,.82,.428,.55,.18,.05,INK)
	for i in [-1,1]:
		block(vehicle,i*.56,.85,.42,.24,.14,.065,"fff9bd")
		block(vehicle,i*.69,1.24,.61,.07,.62,.1,CAB)
		block(vehicle,i*.75,.87,1.92,.06,.15,.83,WHITE)
		block(vehicle,i*.84,1.25,.75,.2,.09,.09,INK)
		block(vehicle,i*.93,1.27,.73,.13,.23,.12,GLASS)
		for z in [.83,2.13]:
			var tire = game.group(vehicle,Vector3(i*.75,.295,z))
			tires.append(tire)
			game.part(tire,Vector3.ZERO,Vector3(.31,.59,.59),INK,1)
			block(tire,i*.15,0,0,.04,.28,.1,WHITE)
	warning = game.group(vehicle,Vector3(0,1.72,1.0))
	block(warning,0,0,0,.39,.14,.22,"eb4515")
	block(warning,0,.032,0,.13,.13,.24,"fff580")
	bar = block(vehicle,0,.245,.3,1,.115,.13,INK)
	for i in 4:
		var head = game.group(vehicle,Vector3.ZERO)
		brushes.append(head)
		for j in 10:
			var a = TAU*j/10
			var tuft = block(head,sin(a)*.32,.075,cos(a)*.32,.15,.13,.31,INK if j%2 else "257d85")
			tuft.rotation.y = a
		game.part(head,Vector3(0,.156,0),Vector3(.7,.19,.7),CAB,1)
		game.part(head,Vector3(0,.22,0),Vector3(.29,.12,.29),WHITE,1)

func animate(dt):
	clock += dt
	vehicle.position.z = -front
	var width = game.width_at(front)
	bar.scale.x = width*.81
	for i in 4:
		var head = brushes[i]
		head.position = Vector3(width*((i+.5)/4.0-.5),0,width*.125)
		head.scale = Vector3(width*.25,1,width*.25)
		head.rotation.y += dt*(12 if i%2 else -12)
		tires[i].rotation.x -= dt*game.cfg.sweeper_speed/.295
	warning.rotation.y = clock*10

func tick(dt):
	if not game.cfg.sweeper_on:
		return
	var player = -game.body.position.z
	if not vehicle:
		if game.distance<=0 or game.distance<game.cfg.sweeper_start:
			return
		front = player-game.cfg.sweeper_gap
		build()
		dt = 0.0
	var previous = front
	front = minf(player,front+dt*game.cfg.sweeper_speed)
	gap = maxf(0,player-front)
	# Sweep the whole traveled strip, including long frames. Never clean behind the vehicle again.
	game.ground.clean(func(p): return -p.z>=previous-.025 and -p.z<=front+.025)
	animate(dt)
	camera_blend = move_toward(camera_blend,1.0,dt*1.2)
	if gap<=0:
		game.blink("ff162f")
		game.finish("被扫地车追上了")
