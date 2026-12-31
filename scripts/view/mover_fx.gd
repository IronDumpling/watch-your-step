extends RefCounted

var game
var devices = []

func device(node,offset):
	devices.append({"node":node,"offset":offset,"phase":fposmod(devices.size()*.317,1),"arc":null,"active":false,"age":0.0,"next":0.0})

func build_arc(d):
	d.arc = game.group(d.node,d.offset)
	for i in 15:
		var part = game.part(d.arc,Vector3.ZERO,Vector3.ONE,["197de5","fff072","d8ffff"][i/5])
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat = part.material_override.duplicate()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		part.material_override = mat

func animate(d):
	var t = d.age+d.phase
	var jitter = .02 if game.menu.reduced_flash else .075
	var p = Vector3(-.49,.04,0)
	for i in 5:
		var q = Vector3(-.49+.196*(i+1),.04,0)
		if i<4:
			q.y += .23+(.135 if i%2 else -.105)+jitter*sin(t*28+i*4)
			q.x += jitter*sin(t*21+i*2)
			q.z = jitter*cos(t*19+i)
		var bolt = d.arc.get_child(i)
		bolt.position = (p+q)*.5
		bolt.basis = Basis(Quaternion(Vector3.UP,(q-p).normalized())).scaled_local(Vector3(.081,p.distance_to(q)+.034,.081))
		var core = d.arc.get_child(i+10)
		core.position = bolt.position+Vector3(0,.054,.043)
		core.basis = bolt.basis.scaled_local(Vector3(.44,1,.44))
		p = q
	for i in 5:
		var spark = d.arc.get_child(i+5)
		var u = fposmod(t*2+i*.37,1)
		var axis = Vector3(cos(i*2.5),.68,sin(i*2.5)).normalized()
		spark.position = Vector3.UP*.15+axis*(.38+.5*u)
		spark.basis = Basis(Quaternion(Vector3.UP,axis)).scaled_local(Vector3(.04,.15,.04)*maxf(.01,1-u))

func electricity(dt):
	for i in range(devices.size()-1,-1,-1):
		var d = devices[i]
		if not is_instance_valid(d.node) or d.node.is_queued_for_deletion():
			devices.remove_at(i)
			continue
		var on = game.stop_left>0
		if on!=d.active:
			d.active = on
			d.age = 0.0
			d.next = .58+d.phase
			if not d.arc:
				build_arc(d)
			d.arc.visible = on
			game.sound.device_cue("short" if on else "restart",d.node)
		if on:
			d.age += dt
			if d.age>=d.next:
				d.next += .76
				game.sound.device_cue("spark",d.node)
			animate(d)

func world_time(seconds):
	return seconds-minf(seconds,game.slow_left)*(1-game.cfg.slow)

var cue_wait = 0.
var bursts = []

func targeted(a):
	return game.movers.predict_strike(a)

# World-space sparks stay on the target. Dust carries the incoming momentum.
func burst(a,strike,factor):
	var cfg = game.cfg
	game.hud.teach("strike" if strike else "bump")
	var size = (cfg.strike_fx if strike else cfg.bump_fx)*lerpf(.72,1.22,clampf(a.mass/3.,0.,1.))*sqrt(factor)
	if size<=0:
		return
	var center = a.node.position+Vector3.UP*(a.bottom+a.top)*.5 if strike else game.body.position
	if not strike:
		center.y = game.foot_level()+.12
	var node = game.group(game,center)
	var delta = a.node.position-a.before
	var drift = Vector3(delta.x,0,delta.z).normalized()
	var count = (8 if strike else 7) if not game.menu.reduced_flash else 4
	for i in count:
		var color = ("ffcd34" if i%2 else "fff6cd") if strike else ("e4bb8f" if i%2 else "eedbcc")
		var bit = game.part(node,Vector3.ZERO,Vector3.ONE,color,0 if strike else 1)
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if strike:
			bit.material_override = bit.material_override.duplicate()
			bit.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bit.scale = Vector3.ONE*.001
	bursts.append({"root":node,"strike":strike,"age":0.,"size":size,"dir":drift})

func animate_bursts(dt):
	for b in bursts.duplicate():
		b.age += dt
		var t = minf(1.,b.age/game.cfg.hit_fx_time)
		if t>=1.:
			b.root.queue_free()
			bursts.erase(b)
			continue
		var count = b.root.get_child_count()
		for i in count:
			var bit = b.root.get_child(i)
			var angle = TAU*i/count+.17
			var axis = Vector3(cos(angle),0,sin(angle))
			var fade = maxf(.001,sin(PI*sqrt(t)))*b.size
			if b.strike:
				axis = game.cam.basis*Vector3(cos(angle),sin(angle),0)
				bit.position = axis*b.size*(.19+.92*sqrt(t))+game.cam.basis.z*.23
				bit.basis = Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(.085,.42 if i%2 else .27,.085)*fade)
			else:
				bit.position = ((axis*.45+b.dir*.74)*sqrt(t)+Vector3.UP*t*(.18+.12*(i%3)))*b.size
				bit.scale = Vector3(.38,.27,.38)*fade

func markers(dt):
	cue_wait = maxf(0.,cue_wait-dt)
	var ground_lock = false
	for a in game.movers.actors:
		var show = targeted(a)
		ground_lock = ground_lock or (show and game.movers.on_landing_path(a))
		if not a.marker:
			if not show:
				continue
			var base_size = maxf(.98,2*a.radius+.24)
			var y = a.bottom-.085 if a.air else .055
			var ring = game.part(a.node,Vector3.UP*y,Vector3(base_size,.19,base_size+2*a.half_length),game.GOLD,3)
			ring.mesh.inner_radius = .453
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat = ring.material_override.duplicate()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color("ffcf38",0)
			ring.material_override = mat
			a.marker = ring
		if show and not a.get("locked",false):
			a.lock_age = 0.
			if game.charge>=0 and cue_wait<=0. and not a.get("cued",false):
				game.sound.play("aim_tick",false,null,1.,game.cfg.aim_volume)
				cue_wait = game.cfg.aim_repeat
				a.cued = true
		if game.charge<0:
			a.cued = false
		a.locked = show
		a.lock_age = a.get("lock_age",0.)+dt
		var zoom = lerpf(game.cfg.aim_size,1.,smoothstep(0.,game.cfg.aim_snap,a.lock_age))
		var diameter = maxf(.98,2*a.radius+.24)
		a.marker.scale = Vector3(diameter*zoom,.19,(diameter+2*a.half_length)*zoom)
		var material = a.marker.material_override
		var alpha = move_toward(material.albedo_color.a,.94 if show else 0,dt*(1.5/game.cfg.aim_snap if show else 1./game.cfg.aim_fade))
		material.albedo_color.a = alpha
		a.marker.visible = alpha>0
	game.ring.visible = not ground_lock

# Camera-relative animation for an orthographic view. The real model leaves
# gameplay immediately, then tumbles, squashes against the lens and slips off.
var flights = []

func launch(a):
	game.art.startled(a.node)
	for d in devices.duplicate():
		if d.node==a.node:
			if d.arc:
				d.arc.hide()
			devices.erase(d)
	var center = a.node.position+Vector3.UP*(a.top+a.bottom)*.5
	var size = maxf(a.top-a.bottom,2*(a.radius+a.half_length))
	if a.node.has_node("Glide"):
		size = game.art.GULL.z
	throw_model([a.node],center,size,false,a.mass,a.get("strike",false))

func launch_player():
	game.impact.pulse(game,1.)
	game.sound.play("hit_sweeper")
	for f in flights:
		f.pivot.queue_free()
	flights.clear()
	game.hero.startled()
	var parts = []
	for n in [game.body]+game.legs+game.feet:
		var copy = n.duplicate()
		game.add_child(copy)
		parts.append(copy)
		n.hide()
	for shadow in game.park.feet:
		shadow.hide()
	throw_model(parts,game.body.position+Vector3.UP*.26,2.36,true)

func throw_model(parts,center,size,player,mass=1.0,strike=false):
	var pivot = game.group(game.cam,game.cam.to_local(center))
	for n in parts:
		n.reparent(pivot,true)
		for mesh in n.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side = -1 if pivot.position.x<0 else 1
	var height = game.cam.size
	var viewport = game.get_viewport().get_visible_rect().size
	var scale_factor = height*(.58 if player else .34)/maxf(.7,size)
	var destination = Vector3(0 if player else side*height*minf(.38,.29*viewport.x/viewport.y),height*.055,-height*.42)
	flights.append({"pivot":pivot,"from":pivot.position,"to":destination,"age":0.0,
		"flight":.38 if player else game.cfg.launch_time*clampf(pow(mass/game.cfg.player_mass,.18),.68,1.4),
		"player":player,"strike":strike,"mass":mass,"side":side,"zoom":scale_factor,"height":height,"hit":false})
	game.sound.play("launch")

func fly(dt):
	animate_bursts(dt)
	for f in flights.duplicate():
		f.age += dt
		var flight = f.flight
		var t = minf(1,f.age/flight)
		var hold = .19 if f.player else .095
		var slide = clampf((f.age-flight-hold)/(.59 if f.player else .43),0,1)
		var pivot = f.pivot
		var h = f.height
		var squash = sin(PI*clampf((f.age-flight)/.13,0,1))
		var zoom = lerpf(1,f.zoom,t*t)
		pivot.position = f.from.lerp(f.to,t)
		pivot.position.y += h*(.18*4*t*(1-t)-1.08*slide*slide)
		pivot.position.x += f.side*h*.045*slide
		var yaw = PI if f.player else .59*f.side
		if not f.player:
			yaw *= clampf(game.cfg.player_mass/maxf(.01,f.mass),.35,1.65)
		var spin = Basis(Vector3.BACK,f.side*(.16*t+.27*slide))
		if not f.player and not f.strike:
			spin = spin*Basis(Vector3.BACK,f.side*TAU*game.cfg.bump_roll*t)
		var pitch = .12 if f.player else .37
		var turn = Basis(Vector3.RIGHT,(TAU+pitch)*t)*Basis(Vector3.UP,yaw*t)
		var view = Basis(Vector3.RIGHT,game.cam.rotation.x*t)
		pivot.basis = (spin*turn*view).scaled(Vector3(1+.15*squash,1-.14*squash,1-.55*squash)*zoom)
		if f.strike and t<.43:
			var crush = game.cfg.strike_squash*sin(PI*t/.43)
			pivot.basis = pivot.basis.scaled(Vector3(1.+crush*.42,1.-crush,1.+crush*.3))
		if t>=1 and not f.hit:
			f.hit = true
			game.impact.pulse(game,.86 if f.player else minf(.38,.08+.12*f.mass/game.cfg.player_mass),f.side)
			game.sound.play("bonk")
		if slide>=1:
			flights.erase(f)
			pivot.queue_free()
			if f.player:
				game.show_results()
