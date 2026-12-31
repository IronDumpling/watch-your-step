extends RefCounted

# Only the renderer receives the offset. Gameplay raycasts, marker projection,
# edge spawning and replay checks all use the unchanged Camera3D.
var age = 0.0
var duration = 0.0
var amplitude = 0.0
var direction = 1.0
var applied = false

func pulse(g,strength,side=0.0,length_scale=1.):
	if not g.menu.shake or g.cfg.shake_px<=0:
		return
	strength = clampf(strength,0.,1.)
	var remaining = maxf(0.,1.-age/maxf(.001,duration))
	if strength<amplitude*remaining*remaining:
		return
	amplitude = strength
	age = 0.
	duration = lerpf(.075,.23,strength)*length_scale
	direction = signf(side) if absf(side)>.001 else -direction

func contact(g,a,factor=1.,strike=false):
	var weight = a.mass/g.cfg.player_mass
	var strength = clampf(.09+.48*weight,.1,1.)
	pulse(g,strength*sqrt(factor),a.node.position.x-a.before.x,g.cfg.strike_shake if strike else g.cfg.bump_shake)

func audio(g,a,strike):
	g.sound.play(a.impact_sound,false,null,1.14 if strike else .88,g.cfg.hit_material)
	g.sound.play("strike_pop" if strike else "bump_thud",false,null,1.,g.cfg.strike_volume if strike else g.cfg.bump_volume)

func fall(g):
	pulse(g,g.cfg.b_shake)
	g.sound.play("fall")

func tick(dt):
	age = minf(duration,age+dt)

func offset(g):
	if age>=duration or not g.menu.shake or g.menu.visible or g.panel.visible:
		return Vector2.ZERO
	var fade = 1.-age/duration
	var axes = Vector2(.55*direction*cos(age*TAU*13.),cos(age*TAU*17.+.33))
	return axes.limit_length()*fade*fade*amplitude*g.cfg.shake_px

func render(g):
	var pixels = offset(g)
	if pixels==Vector2.ZERO and not applied:
		return
	var xform = g.cam.get_camera_transform()
	var units = g.cam.size/g.get_viewport().get_visible_rect().size.y
	xform.origin += (xform.basis.x*pixels.x+xform.basis.y*pixels.y)*units
	RenderingServer.camera_set_transform(g.cam.get_camera_rid(),xform)
	applied = pixels!=Vector2.ZERO
