extends RefCounted

var game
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
	half = game.width_at(crossing)*.5
	progress = -RUN_IN
	edge = game.side_edge()
	step_index = -10
	actor = game.group(game,Vector3(-direction*maxf(half+1+RUN_IN,edge),0,-crossing))
	game.movers.register(actor,"行人",.42,0,1.7,future,{"impact_sound":"hit_walker","mass":game.cfg.walker_mass,"interrupt":interrupt,"automatic":false,"custom_contacts":true})
	actor.rotation.y = -direction*PI*.5
	legs.clear()
	arms.clear()
	shoes.clear()
	game.part(actor,Vector3(0,.84,0),Vector3(.5,.53,.37),"6844bc")
	game.part(actor,Vector3(0,1.33,0),Vector3(.46,.48,.45),"e99a65")
	game.part(actor,Vector3(0,1.56,0),Vector3(.55,.28,.55),"342b3d",1)
	game.part(actor,Vector3(0,1.38,-.23),Vector3(.46,.11,.04),game.NAVY)
	game.part(actor,Vector3(0,.87,.24),Vector3(.4,.43,.18),"ff8c2c")
	for side in [-1,1]:
		var arm = game.group(actor,Vector3(side*.305,1.03,0))
		game.part(arm,Vector3(0,-.185,0),Vector3(.13,.39,.15),"9566d2")
		game.part(arm,Vector3(0,-.42,0),Vector3.ONE*.155,"efaa79",1)
		arms.append(arm)
		var leg = game.group(actor,Vector3(side*.13,.62,0))
		game.part(leg,Vector3(0,-.26,0),Vector3(.17,.52,.19),game.NAVY)
		var foot = game.part(leg,Vector3(0,-.55,-.045),Vector3(.205,.13,.31),"fff3ed")
		legs.append(leg)
		shoes.append(game.ground.carrier(game.ground.sole,Vector2(.27,.46),int(game.cfg.foot_loss),foot))

func future(t):
	var p = actor.position
	p.x = direction*game.crossing_x(progress+t*game.cfg.walker_speed-half-1,half+1,RUN_IN,edge)
	return p

func interrupt():
	actor = null
	direction *= -1
	crossing += game.cfg.walker_gap

func tick(dt):
	if not actor:
		if game.distance<crossing-lead():
			return
		build()
	progress+=dt*game.cfg.walker_speed
	if progress>half+1:
		edge = maxf(edge,game.side_edge())
	actor.position = future(0)
	for i in 2:
		legs[i].rotation.x=cos(progress*PI/.44+i*PI)*.42
		arms[i].rotation.x=-legs[i].rotation.x
	while step_index*.44<=progress:
		var i=posmod(step_index,2)
		var x=direction*(step_index*.44-half-.72)
		if (step_index+1)*.44>progress:
			game.sound.cue("shoe",x/half,actor)
		if absf(x)<=half-.12:
			game.movers.touch(shoes[i],Vector3(x,0,-crossing+direction*(i*2-1)*.13))
		step_index+=1
	if progress>=half*2+2+RUN_IN and actor.position.x*direction>=game.side_edge():
		game.movers.remove(actor)
		actor.queue_free()
		interrupt()
