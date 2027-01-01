extends "res://tools/fall_motion_test.gd"

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [15,60]:
		for car in [false,true]:
			var g = fixture()
			place(g)
			var f = g.fall
			g.health.capacity = 4
			g.health.hp = 4
			f.request(0.,Vector3.BACK)
			f.begin(g)
			var ratio = g.cfg.b_drop_world
			check(is_equal_approx(f.world_seconds(g,.5),ratio*.5),"drop")
			g.slow_left = .2
			check(is_equal_approx(f.world_seconds(g,.5,.1),ratio*(.3+.1*g.cfg.slow)),"EMP and clock")
			g.slow_left = 0.
			for i in fps:
				g.advance(1./fps)
			check(f.waiting() and is_equal_approx(f.world_seconds(g,1.),1.),"normal wait")
			if car:
				g.car.build(1,g.distance)
				var rolled = false
				for i in 6*fps:
					g.advance(1./fps)
					rolled = rolled or f.slide.rolling
					if rolled and f.waiting():
						break
				check(rolled and f.waiting() and f.motion.kind==f.motion.FRONT,"broadside roll "+str(fps))
			else:
				var p = f.center+Vector3(f.motion.roll_side*g.cfg.b_turn_arc,0,-.05)
				g.ground.register(g.group(g,p),250,Vector2.ONE*.14,"test",Color.WHITE)
				g.advance(.1)
				check(g.health.hp==4,"clean rest")
				g.journal.angles = [0.]
				g.stride_input(true)
				g.stride_input(false)
				check(f.state==f.TURN,"turn on release")
				for i in 3*fps:
					g.advance(1./fps)
				check(g.health.hp==3 and not f.active(),"shoulder sweep "+str(fps))
			g.free()
	print("Contact failures ",failures)
	quit(int(failures>0))
