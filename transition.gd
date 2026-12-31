extends RefCounted

# Match the camera, pose and plain ground on both sides of the scene handoff.
const TITLE_POS = Vector3(-1.19,4.14,5.52)
var g
var menu
var floor_node
var tracks = []
var terrain = []

func setup(root):
	g = root
	menu = g.menu

func floor_at(anchor):
	if not floor_node:
		floor_node = g.part(g,anchor+Vector3.DOWN*.13,Vector3(100,.2,100),g.course.PATHS[0])

func title_floor():
	floor_at(Vector3.ZERO)
	for row in g.rows:
		row.hide()

func begin():
	menu.moving = true
	menu.screen = "transition"
	menu.show()
	g.aim.hide()
	g.fall.marker.hide()
	g.flash.hide()

func collect():
	tracks.clear()
	# Launched models are no longer world actors. Scale their camera-space
	# pivot once, preserving the tumble and squash at the point of interruption.
	for flight in g.movers.fx.flights:
		var pivot = flight.pivot
		if is_instance_valid(pivot) and pivot.visible and not pivot.is_queued_for_deletion():
			tracks.append([pivot,pivot.basis,0.0])
	for n in g.get_children():
		if not n is Node3D or n==g.body or n in g.feet or n in g.legs or n in g.park.feet:
			continue
		if n is Camera3D or n is Light3D or n==floor_node or n==menu.showcase or n==g.aim:
			continue
		if not n.visible or n.is_queued_for_deletion():
			continue
		var delay = clampf(absf(n.position.z-g.body.position.z)*.038,0,.32)
		if n in g.rows:
			for child in n.get_children():
				if not child.visible or child.is_queued_for_deletion():
					continue
				if child.has_meta("terrain"):
					var original = child.material_override
					child.material_override = original.duplicate()
					terrain.append([child,original])
				else:
					tracks.append([child,child.basis,delay])
		else:
			tracks.append([n,n.basis,delay])

func world(t,leaving=false):
	# Keep the road continuous while props grow from their own origins.
	var ground = smoothstep(0,.55,t)
	for entry in terrain:
		entry[0].material_override.albedo_color = Color(g.course.PATHS[0]).lerp(entry[1].albedo_color,ground)
	for entry in tracks:
		var n = entry[0]
		if not is_instance_valid(n):
			continue
		var f = smoothstep(entry[2],entry[2]+.68,t)
		if leaving:
			# Shrink nearby objects before zooming. Stagger distant props slightly.
			var delay = entry[2]*.28
			f = 1.-smoothstep(.045+delay,.55+delay,1.-t)
		else:
			f -= .045*sin(f*TAU)
		n.visible = f>0
		n.basis = entry[1]*maxf(.001,f)

func display(alpha):
	g.hud.position.y = 76*(1-alpha)
	g.hud.modulate.a = alpha
	g.hud.queue_redraw()

func title_props(t):
	for n in menu.showcase.get_children():
		if n==menu.title_bird:
			continue
		if not n.has_meta("base_scale"):
			n.set_meta("base_scale",n.scale)
			n.set_meta("base_position",n.position)
		n.scale = n.get_meta("base_scale")*maxf(.001,t)
		n.position.y = n.get_meta("base_position").y*t
		n.visible = t>0
	var bird = menu.title_bird
	bird.position = Vector3(.9,2.42,-.42)+Vector3(4,2,-2)*(1-t)
	g.flap(bird,menu.time*11+(1-t)*12)

func character(anchor,yaw,phase):
	g.body.rotation.y = yaw
	g.body.position = anchor+Vector3.UP*(.89+.045*absf(sin(phase)))
	for i in 2:
		var foot = g.feet[i]
		foot.position = anchor+Vector3((i*2-1)*.19,.12*maxf(0,sin(phase)*(1 if i else -1)),0).rotated(Vector3.UP,yaw)
		foot.rotation.y = yaw
	g.hero.animate(0)
	g.park.follow()

func enter(quick):
	begin()
	floor_at(Vector3.ZERO)
	for row in g.rows:
		row.show()
	collect()
	g.hud.show()
	var yaw = g.body.rotation.y
	var animate = func(t):
		var f = smoothstep(.08,.91,t)
		if not quick:
			var slide = smoothstep(0,.36,t)
			menu.card.position.x = 86-560*slide
			menu.card.modulate.a = 1-slide
			title_props(1-smoothstep(.08,.51,t))
			g.cam.position = TITLE_POS.lerp(Vector3(0,10,5.65),f)
			g.cam.rotation_degrees.x = lerpf(-28,-51,f)
			g.cam.size = lerpf(3.8,g.cfg.zoom,f)
			character(Vector3.ZERO,yaw*(1-f),TAU*f)
		world(smoothstep(0.0 if quick else .32,.94,t))
		display(smoothstep(.32 if quick else .74,1,t))
	animate.call(0.0)
	await menu.create_tween().tween_method(animate,0.0,1.0,.22 if quick else 1.0).finished
	tracks.clear()
	for entry in terrain:
		entry[0].material_override = entry[1]
	terrain.clear()
	if not quick:
		menu.showcase.queue_free()
		menu.showcase = null
	floor_node.queue_free()
	floor_node = null
	g.pose(0)
	g.preview()
	g.aim.show()
	g.flash.show()
	menu.moving = false
	menu.resume()

func leave(quick):
	begin()
	for part in [g.body]+g.legs+g.feet:
		part.show()
	var actor = g.body
	var anchor = Vector3(actor.position.x,0,actor.position.z)
	floor_at(anchor)
	collect()
	var pos = g.cam.position
	var size = g.cam.size
	var pitch = g.cam.rotation_degrees.x
	var body_start = actor.position
	var rot = actor.rotation
	var feet_start = [g.feet[0].position,g.feet[1].position]
	var foot_yaw = [g.feet[0].rotation.y,g.feet[1].rotation.y]
	var dest = anchor+(Vector3(0,10,5.65) if quick else TITLE_POS)
	var card_y = menu.card.position.y
	var animate = func(t):
		menu.card.position.y = card_y-52*smoothstep(0,.5,t)
		var f = smoothstep(.34,1,t)
		var out = smoothstep(0,.28,t)
		menu.card.modulate.a = 1-out
		display(1-out)
		world(1.-t,true)
		g.cam.position = pos.lerp(dest,f)
		g.cam.rotation_degrees.x = lerpf(pitch,-51 if quick else -28,f)
		g.cam.size = lerpf(size,g.cfg.zoom if quick else 3.8,f)
		var yaw = lerpf(rot.y,0 if quick else 2.8,f)
		character(anchor,yaw,0 if quick else TAU*f)
		actor.position = body_start.lerp(actor.position,f)
		actor.rotation.z = rot.z*(1-f)
		for i in 2:
			var foot = g.feet[i]
			foot.position = feet_start[i].lerp(foot.position,f)
			foot.rotation.y = lerpf(foot_yaw[i],yaw,f)
		for shoe in g.shoes.models:
			shoe.scale = Vector3.ONE*maxf(.001,1-out)
		if g.shoes.kind:
			for bare in g.shoes.bare:
				bare.stain.get_parent().visible = out>.6
		g.align_legs()
	await menu.create_tween().tween_method(animate,0.0,1.0,.18 if quick else .80).finished
	var tree = g.get_tree()
	var next = load("res://Main.tscn").instantiate()
	next.menu.arrival = "restart" if quick else "home"
	g.hide()
	menu.hide()
	g.hud.hide()
	tree.root.add_child(next)
	tree.current_scene = next
	next.cam.make_current()
	g.queue_free()

func reveal_home():
	begin()
	var animate = func(t):
		var f = smoothstep(0,1,t)
		title_props(f)
		menu.card.position.x = 86-560*(1-f)
		menu.card.modulate.a = f
	animate.call(0.0)
	await menu.create_tween().tween_method(animate,0.0,1.0,.35).finished
	menu.moving = false
	menu.screen = "home"
	g.flash.show()
