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
	g.journal.close_run(g,"fixture")
	g.sound.muted=true
	var hero = g.hero
	var bounds = AABB()
	for n in [g.body]+g.legs+g.feet:
		for m in n.find_children("*","MeshInstance3D",true,false):
			for v in m.mesh.get_faces():
				bounds = bounds.expand(m.global_transform*v)
	print("Standing width, height, depth ",bounds.size)
	assert(bounds.size.x<=.96 and bounds.size.z<=1.01)
	assert(absf(bounds.end.y-g.body.position.y-g.crown_height)<.002)
	var pose = g.body.position
	hero.tick(1.13)
	hero.animate(0)
	assert(eyes_closed(hero))
	hero.tick(.14)
	hero.animate(0)
	assert(not eyes_closed(hero))
	g.charge = 1.
	g.pose(0)
	assert(hero.chest.rotation.x<-.3 and hero.pelvis.position.x>0)
	g.charge = -1.
	g.pose(0)
	assert(g.body.position.is_equal_approx(pose))
	hero.soiled(0)
	hero.tick(.22)
	hero.animate(0)
	assert(hero.soles[0].position.y>.065 and g.feet[0].position.y==0.)
	hero.tick(1.)
	hero.animate(0)
	assert(hero.soles[0].position.y==0.)
	for kind in [0,8,9,4]:
		if kind:
			g.reward(kind)
		g.shoes.advance(1.)
		for side in 2:
			g.side = side
			for dir in [-1.,0.,1.]:
				var start = Vector3((side*2-1)*.19,0,0)
				g.feet[1-side].position = -start
				g.swing = 0.
				for frame in 25:
					var t = frame/24.
					g.swing = t
					g.feet[side].position = start.lerp(-start+Vector3(sin(dir),0,-cos(dir))*g.reach(),smoothstep(0,1,t))+Vector3.UP*.43*sin(PI*t)
					var support = g.feet[1-side].position
					g.pose(t)
					assert(support==g.feet[1-side].position)
					for i in 2:
						var bones = hero.knees[i]
						assert(bones[0].transform.is_finite() and bones[1].transform.is_finite())
						var ankle = g.feet[i].position+Vector3.UP*(.148+g.shoes.lift+hero.soles[i].position.y)
						assert(bones[4].position.is_equal_approx(ankle))
						assert(bones[1].position.is_equal_approx((bones[2].position+ankle)*.5))
				g.swing = -1
	print("PASS model bounds, blink, windup, sticky sole, planted foot and 600 IK samples")
	g.free()
	quit()

func eyes_closed(hero):
	return hero.eyes[0].scale.y<.025
