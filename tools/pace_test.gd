extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		set_meta("play_now",true)
		var g = load("res://Main.tscn").instantiate()
		root.add_child(g)
		g.set_process(false)
		g.journal.close_run(g,"fixture")
		g.journal.replay = true
		g.sound.muted = true
		g.ground.clean(func(_p):return true)
		for p in g.objects:
			p.hide()
		g.objects.clear()
		for d in [0,100,290,400,700,1300]:
			g.furthest = d
			var factor = 1.+.9*clampf((d-100.)/600.,0,1)
			for length in [.3,.45,.55,.65,1.,1.4]:
				g.target = g.feet[1-g.side].position+Vector3.FORWARD*length
				var expected = .38 if length<=.45 else (.28/factor if length>=.65 else (.38+.28/factor)*.5)
				assert(is_equal_approx(g.stride_duration(),expected))
			assert(is_equal_approx(g.stride.charge_duration(g),.85/factor))
		g.cfg.short_on = 0
		assert(is_equal_approx(g.stride.walk_seconds(g.cfg,.45,1.9),.28/1.9))
		g.cfg.short_on = 1
		g.cfg.short_bonus = .5
		assert(is_equal_approx(g.stride.walk_seconds(g.cfg,.45,1.9),.38/1.45))
		g.cfg.short_bonus = 0.
		g.distance=0
		assert(is_equal_approx(g.stride.pace(g),1.9))
		g.reward(9)
		assert(is_equal_approx(g.stride_duration(),.48))
		g.shoes.discard(false)
		g.gathering = 0
		g.stride_input(true)
		g.advance(g.stride.charge_duration(g)+.119)
		assert(g.charge==1. and g.swing<0)
		g.journal.angles = [0.]
		g.advance(.002)
		assert(g.swing==0)
		g.stride_input(false)
		g.advance(.3)
		var start = g.distance
		var frames = 0
		# No input buffer, no shoes. Straight, clear road and no post-landing wait.
		for i in 8:
			g.journal.angles.append(0.)
			g.stride_input(true)
			for j in roundi(.316*fps):
				g.advance(1./fps)
				frames+=1
			g.stride_input(false)
			while g.swing>=0:
				g.advance(1./fps)
				frames+=1
		var speed = (g.distance-start)*fps/frames
		print("Clear road, ",fps," fps, ",speed," m/s")
		assert(speed>g.cfg.speed_cap)
		g.cfg.sweeper_on = false
		start = g.distance
		frames = 0
		for i in 6:
			g.journal.angles.append(0.)
			g.stride_input(true)
			g.stride_input(false)
			while g.swing>=0:
				g.advance(1./fps)
				frames+=1
		speed = (g.distance-start)*fps/frames
		print("PASS short steps ",fps," fps, ",speed," m/s")
		assert(speed>1.1 and speed<1.19)
		g.free()
	print("PASS pace, cap, no slowdown on recoil, jump timing, full-charge grace and clear-road escape")
	quit()
