extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	set_meta("play_now",true)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.cfg.heart_chance=0
	g.cfg.shoe_chance=0
	g.journal.replay=true
	g.journal.close_run(g,"fixture")
	g.sound.muted=true
	g.pose(0)
	g.canine.next_dog=0
	g.canine.dog_dir=0
	g.canine.tick(0)
	g.walker.build()
	g.traffic.next_crossing=2
	g.traffic.tick(.1)
	g.car.build()
	g.sweeper.build()
	g.sweeper.front = g.cfg.narrow_start+1
	g.sweeper.gap = 5
	g.sweeper.animate(0)
	g.single_bird.next_attack=0
	g.single_bird.tick(0)
	var pile = g.spawn_item(g.group(g,Vector3.ZERO),0,0)
	pile.get_child(-1).hide()
	var animal = g.spawn_item(g.group(g,Vector3.ZERO),0,1)
	animal.get_child(-1).hide()
	var white = g.spawn_item(g.group(g,Vector3.ZERO),0,2)
	white.get_child(-1).hide()
	var item = g.spawn_item(g.group(g,Vector3(0,0,-15)),0,6)
	item.get_child(-1).hide()
	print("Icon ",item.get_child(1).texture.get_size()*item.get_child(1).pixel_size)
	var player = g.group(g,Vector3.ZERO)
	for n in [g.body]+g.feet+g.legs:
		n.reparent(player,true)
	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(480,480)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var studio = Node3D.new()
	vp.add_child(studio)
	var camera = Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.6
	studio.add_child(camera)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffffff")
	env.ambient_light_energy=.56
	camera.environment=env
	for pair in [[Vector3(-45,-31,0),.76],[Vector3(-30,145,0),.32]]:
		var sun=DirectionalLight3D.new()
		studio.add_child(sun)
		sun.rotation_degrees=pair[0]
		sun.light_energy=pair[1]
	for data in [["player",player,180],["walker",g.walker.actor,180],["dog",g.canine.dog,0],["bird",g.single_bird.bird,-90],["bike",g.traffic.bike,-90],["car",g.car.node,0],["sweep",g.sweeper.vehicle,180],["pile",pile,0],["animal",animal,0],["white",white,0],["item",item,0]]:
		var rig=Node3D.new()
		studio.add_child(rig)
		var n=data[1]
		n.reparent(rig,false)
		n.position=Vector3.ZERO
		n.rotation_degrees=Vector3(0,data[2],0)
		var bounds=AABB()
		var first=true
		for m in n.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree(): continue
			for v in m.mesh.get_faces():
				var p = m.global_transform*v
				bounds=AABB(p,Vector3.ZERO) if first else bounds.expand(p)
				first=false
		print(data[0]," ",bounds)
		n.position=-bounds.get_center()
		if data[0]=="item":
			n.position.y=-.49
		for view in ["front","side","top","game"]:
			rig.rotation_degrees.y=90 if view=="side" else 0
			camera.rotation_degrees.x = {"game":-51,"top":-90}.get(view,0)
			camera.position = camera.basis.z*10.
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("user://"+data[0]+view+".png")
		rig.hide()
	quit()
