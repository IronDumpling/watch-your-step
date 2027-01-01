extends RefCounted

var game
const Air = preload("res://scripts/actors/air_route.gd")
var longitudinal = false
var release_point = Vector3.ZERO
var extra = 0.
var bird_start_x
var bird
var warning
var drop
var clock = 0.0
var next_attack = 18.0

func setup(root):
	game = root
	next_attack = game.cfg.bird

func bird_future(t):
	if longitudinal:
		return Air.position_at(release_point,clock+t,game.cfg.flight,game.cfg.bird_cruise,extra)
	var p = bird.position
	p.x = bird_start_x+(clock+t)*(warning.position.x-bird_start_x)/game.cfg.flight
	return p

func interrupt_bird(source):
	if bird!=source:
		return
	bird = null
	if clock<game.cfg.flight:
		clear_attack()

func clear_attack():
	warning.queue_free()
	drop.queue_free()
	warning = null
	drop = null
	next_attack = game.distance+game.cfg.period

func tick(dt):
	game.flock.tick(dt)
	if game.flock.active:
		return
	if not warning and game.distance>=next_attack:
		if not game.pacing.allow("bird",next_attack):
			next_attack = game.distance+game.cfg.period
			return
		clock = 0
		longitudinal = Air.selected(game,"bird",next_attack)
		bird_start_x = -game.side_edge()
		bird = game.group(game,Vector3(bird_start_x,game.cfg.bird_height,game.body.position.z))
		game.movers.register(bird,"飞鸟",game.cfg.bird_radius,-game.cfg.bird_thickness*.5,game.cfg.bird_thickness*.5,bird_future,{"profile":"bird","impact_sound":"hit_bird","mass":game.cfg.bird_mass,"interrupt":interrupt_bird.bind(bird),"automatic":false,"air":true})
		warning = game.group(game,Vector3(game.body.position.x,0,game.body.position.z))
		if longitudinal:
			warning.position = game.keep_inside(warning.position)
			release_point = warning.position+Vector3.UP*game.cfg.bird_height
			extra = Air.approach(game,release_point,game.cfg.flight,game.cfg.bird_cruise)
			bird.position = bird_future(0.)
			bird.rotation.y = -PI*.5
		game.sound.cue("bird",game.sound.bearing(bird.position-game.body.position) if longitudinal else -1,bird)
		game.part(warning,Vector3.UP*.06,Vector3(game.cfg.radius*2,.28,game.cfg.radius*2),game.RED,3)
		game.art.gull(bird,game.cfg.bird_thickness,1)
		drop = game.part(game,Vector3.ZERO,Vector3(.25,.46,.25),"ffffff",1)
		drop.hide()
	if not warning:
		return
	clock += dt
	var speed = (warning.position.x-bird_start_x)/game.cfg.flight
	if bird:
		bird.position = bird_future(0)
		game.flap(bird,clock*16)
	if clock>=game.cfg.flight:
		drop.show()
		drop.position = warning.position+Vector3.UP*game.cfg.bird_height*(1-(clock-game.cfg.flight)/game.cfg.fall)
	if clock>=game.cfg.flight+game.cfg.fall:
		var p = warning.position
		p = game.keep_inside(p)
		if Vector2(game.body.position.x-p.x,game.body.position.z-p.z).length()<game.cfg.radius:
			game.damage("被鸟粪击中")
		game.bird_pile(p)
		if bird:
			game.depart(bird,Vector3.BACK*game.cfg.bird_cruise if longitudinal else Vector3.RIGHT*speed,clock*16)
			bird = null
		clear_attack()
