extends RefCounted

var game
var node
var next_at
var wheels = []
var tires = []
var lights = []
var next_z
const TRACK = .54
const AXLE = .61

func setup(root):
	game = root
	next_at = game.cfg.car_start

func build():
	var top = Plane(Vector3.UP,0).intersects_ray(game.cam.project_ray_origin(Vector2.ZERO),game.cam.project_ray_normal(Vector2.ZERO))
	node = game.group(game,Vector3(0,0,top.z-1.3))
	next_z = node.position.z
	wheels.clear()
	tires.clear()
	lights.clear()
	game.part(node,Vector3(0,.44,0),Vector3(1.19,.46,1.94),"15aeba")
	game.part(node,Vector3(0,.76,-.14),Vector3(1.03,.52,1.12),"244467")
	game.part(node,Vector3(0,1.05,-.14),Vector3(1.13,.12,1.21),"fff0b0")
	game.part(node,Vector3(0,.32,.99),Vector3(1.23,.12,.11),game.NAVY)
	game.part(node,Vector3(0,.47,.98),Vector3(.38,.13,.04),"fff9cf")
	# Spread the front tyres' finite load over a full screen of travel.
	var span = game.cam.size/.777+3.0
	var front_loss = maxi(1,mini(int(game.cfg.tire_loss),floori(game.cfg.carry_mass*game.ground.WHEEL_STEP/span)))
	for side in [-1,1]:
		game.part(node,Vector3(side*.53,.86,-.1),Vector3(.04,.4,.075),"15aeba")
		game.part(node,Vector3(side*.63,.76,.36),Vector3(.23,.12,.14),"ffd452")
		lights.append(game.part(node,Vector3(side*.42,.53,.98),Vector3(.23,.19,.09),"fff59e",1))
		for axle in [1,-1]:
			var wheel = game.part(node,Vector3(side*TRACK,.215,axle*AXLE),Vector3(.215,.43,.43),game.NAVY,1)
			game.part(wheel,Vector3(side*.495,0,0),Vector3(.11,.52,.52),"fff4d9",1)
			wheels.append(wheel)
			tires.append(game.ground.carrier(stamp,Vector2(game.cfg.smear,game.ground.WHEEL_STEP),front_loss if axle==1 else int(game.cfg.tire_loss),wheel))
	game.movers.register(node,"汽车",.68,0,1.11,future,{"impact_sound":"hit_car","mass":game.cfg.car_mass,"interrupt":interrupt,"automatic":false,"electric":true,"half_length":.52,"custom_contacts":true})

func stamp(n,tint):
	n.rotation.y = PI*.5
	game.ground.tread(n,tint)

func future(t):
	return node.position+Vector3.BACK*game.cfg.car_speed*t

# The live pass and non-mutating detector pass visit identical contact points.
func roll(radar=null):
	var step = game.ground.WHEEL_STEP
	var z = next_z
	var delay = game.movers.delay()
	var limit = node.position.z
	if radar:
		limit += (radar.HORIZON-delay)*game.cfg.car_speed
	while z+step*.5<=limit+.00001:
		for i in wheels.size():
			var wheel = wheels[i].position
			var p = Vector3(wheel.x,0,z+step*.5+wheel.z)
			if radar:
				radar.sample(delay+(z+step*.5-node.position.z)/game.cfg.car_speed,p,tires[i])
			else:
				game.movers.touch(tires[i],p)
		z += step
	if not radar:
		next_z = z

func interrupt():
	node = null
	next_at = game.distance+game.cfg.car_gap

func tick(dt):
	if not node:
		if game.distance<next_at:
			return
		build()
	for light in lights:
		light.material_override = game.paint("495276" if game.stop_left>0 else "fff59e")
	node.position = future(dt)
	for wheel in wheels:
		wheel.rotation.x += dt*game.cfg.car_speed/.215
	roll()
	if game.below_screen(node,1.1,1.14):
		game.movers.remove(node)
		node.queue_free()
		interrupt()
