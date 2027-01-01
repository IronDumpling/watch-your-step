extends RefCounted

var game
var route = preload("res://scripts/actors/ground_route.gd").new()
var crossing
var direction = 1
var actor
var shoes = []
var legs = []
var arms = []
var half
var progress = 0.0
var step_index = 0
const RUN_IN = 4.4
var edge

func lead():
	return 3.5+RUN_IN*.8/game.cfg.walker_speed

func setup(root):
	game = root
	crossing = game.cfg.walker_start

func build():
	route.begin(game,"walker",crossing)
	half = game.width_at(crossing)*.5
	progress = -RUN_IN
	edge = game.side_edge()
	step_index = -10
	if route.longitudinal:
		progress = 0.
		step_index = 0
	actor = game.group(game,route.at(0.) if route.longitudinal else Vector3(-direction*maxf(half+1+RUN_IN,edge),0,-crossing))
	game.movers.register(actor,"行人",.40,0,game.art.WALKER.y,future,{"profile":"walker","impact_sound":"hit_walker","mass":game.cfg.walker_mass,"interrupt":interrupt,"automatic":false,"custom_contacts":true})
	actor.rotation.y = yaw(0.)
	legs.clear()
	arms.clear()
	shoes.clear()
	var m = game.art
	var vest = m.joint(actor,"Vest",Vector3(0,.69,0))
	for j in 3:
		m.solid(vest,Vector3(0,.094+j*.168,0),Vector3(.534,.209,.405),.093,["ee7024","ff8326","ff9427"][j])
	m.solid(vest,Vector3(0,.56,0),Vector3(.49,.142,.4),.069,"fb7f1e")
	m.solid(vest,Vector3(0,.281,-.202),Vector3(.019,.52,.018),.009,"c35821")
	m.solid(vest,Vector3(0,.831,0),Vector3(.55,.511,.52),.129,"efa575")
	m.solid(vest,Vector3(0,1.033,.015),Vector3(.607,.254,.647),.11,"392942")
	m.solid(vest,Vector3(0,.89,.186),Vector3(.556,.267,.182),.09,"392942")
	m.solid(vest,Vector3(0,.734,-.26),Vector3(.083,.027,.027),.012,m.INK).name = "Mouth"
	for side in [-1,1]:
		m.solid(vest,Vector3(side*.108,.83,-.259),Vector3(.042,.076,.021),.011,m.INK)
		m.ball(vest,Vector3(side*.27,.791,0),Vector3(.086,.115,.105),"efa575")
		var arm = m.joint(vest,"Arm"+str(side),Vector3(side*.303,.435,0))
		m.rod(arm,Vector3.ZERO,Vector3(0,-.33,-.048),.185,"9662df")
		m.solid(arm,Vector3(0,-.34,-.06),Vector3(.181,.076,.177),.034,"7944bb")
		m.ball(arm,Vector3(0,-.438,-.082),Vector3.ONE*.177,"ffb781")
		arms.append(arm)
		var leg = game.group(actor,Vector3(side*.13,.7,0))
		m.solid(leg,Vector3(0,-.27,0),Vector3(.201,.635,.211),.067,m.INK)
		m.solid(leg,Vector3(0,-.501,0),Vector3(.212,.087,.219),.03,"324967")
		var foot = m.solid(leg,Vector3(0,-.61,-.048),Vector3(.223,.18,.361),.069,"fff9ec")
		legs.append(leg)
		shoes.append(game.ground.moving_carrier(game.ground.sole,Vector2(.27,.46),int(game.cfg.foot_loss),foot,Vector3(0,-.04,-.093),Vector3(.235,.091,.183)))

	for shoe in shoes:
		shoe.yaw = actor.rotation.y

func yaw(distance):
	return PI+route.heading(distance) if route.longitudinal else -direction*PI*.5

func foot_position(index):
	if route.longitudinal:
		var d = index*.44
		return route.at(d)+Vector3((posmod(index,2)*2-1)*.13,0,-.28).rotated(Vector3.UP,yaw(d))
	var x = game.crossing_x(index*.44-half-1,half+1,RUN_IN,edge)+.28
	return Vector3(direction*x,0,-crossing+direction*(posmod(index,2)*2-1)*.13)

func future(t):
	if route.longitudinal:
		return route.at(progress+t*game.cfg.walker_speed)
	var p = actor.position
	p.x = direction*game.crossing_x(progress+t*game.cfg.walker_speed-half-1,half+1,RUN_IN,edge)
	return p

func interrupt():
	actor = null
	direction *= -1
	crossing += game.cfg.walker_gap

func tick(dt):
	if not actor:
		crossing = game.road.crossing(game.cfg,crossing)
		if game.distance<crossing-lead():
			return
		if not game.pacing.allow("walker",crossing):
			crossing += game.cfg.walker_gap
			return
		build()
	progress+=dt*game.cfg.walker_speed
	if not route.longitudinal and progress>half+1:
		edge = maxf(edge,game.side_edge())
	actor.position = future(0)
	if route.longitudinal:
		actor.rotation.y = yaw(progress)
	var beat = progress*PI/.44
	actor.get_node("Vest").position.y = .69+.035*pow(sin(beat),2)
	actor.get_node("Vest").rotation.y = .11*cos(beat)
	for i in 2:
		var phase = beat+i*PI
		legs[i].rotation.x=cos(phase)*.4
		legs[i].position.y=.7-.05*pow(cos(phase),2)+.088*maxf(0,-sin(phase))
		shoes[i].stain.rotation.x = -legs[i].rotation.x+.21*maxf(0,-sin(phase))
		arms[i].rotation.x=-legs[i].rotation.x
	while step_index*.44<=progress:
		var i=posmod(step_index,2)
		var p = foot_position(step_index)
		if (step_index+1)*.44>progress:
			game.sound.cue("shoe",p.x/half,actor)
		shoes[i].yaw = yaw(step_index*.44)
		game.movers.touch(shoes[i],p)
		step_index+=1
	var exited = game.below_screen(actor,.5,game.art.WALKER.y) if route.longitudinal else (progress>=half*2+2+RUN_IN and actor.position.x*direction>=game.side_edge())
	if exited:
		game.movers.remove(actor)
		actor.queue_free()
		interrupt()
