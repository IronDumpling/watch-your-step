extends "res://tools/fall_test.gd"

var failures = 0

func check(ok,what):
	if not ok:
		failures += 1
		print("FAIL ",what)

func place(g,x=0.):
	g.cfg.sweeper_on = false
	g.distance = 6.
	g.grow()
	g.jump_center = Vector3(x,0,-6)
	g.target = g.jump_center
	for i in 2:
		g.feet[i].position = g.jump_foot(g.jump_center,i)
	g.pose(0.)

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var axes = [Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT,Vector3.LEFT,Vector3.BACK]
	var causes = [{},{},{"wide":1.,"pose":1.},{"cross":1.,"pose":1.},{}]
	for id in axes.size():
		var g = fixture()
		place(g)
		var f = g.fall
		var a = axes[id]
		f.request(a.x,a,causes[id])
		f.begin(g)
		check(f.motion.kind==id,"direction "+str(id))
		var last = 0.
		for t in [.30,.43,.49,.70,1.]:
			g.advance((t-last)*f.motion.duration+.00001)
			last = t
			check(g.body.position.is_finite() and g.hero.chest.basis.is_finite(),"pose")
			if t==1.:
				var span = g.feet[1].position.x-g.feet[0].position.x
				if id==2:
					check(span>1.4,"split")
				if id==3:
					check(span<0,"trip")
			if "--capture" in OS.get_cmdline_user_args() and (t==1. or id==4):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://motion%d_%d.png"%[id,roundi(t*100)])
		check(f.waiting(),"waiting")
		g.advance(.34)
		check(f.motion.kind==id and f.waiting(),"rest")
		if id==4:
			check(g.hero.chest.basis.y.z>.9,"hold supine")
		if id==2:
			check(g.feet[1].position.x-g.feet[0].position.x>1.4,"hold split")
		g.journal.angles = [0.]
		g.stride_input(true)
		g.stride_input(false)
		for j in 90:
			g.advance(1./60.)
			if j==12 and id==4 and "--capture" in OS.get_cmdline_user_args():
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://turn.png")
		check(not f.active() and not g.dead,"rise")
		g.free()
	for fps in [1,30,60,120]:
		var g = fixture()
		place(g)
		g.health.capacity = 3
		g.health.hp = 3
		var f = g.fall
		f.request(0.,Vector3.BACK)
		f.begin(g)
		for z in [0.,.36,-.48]:
			g.ground.register(g.group(g,f.center+Vector3.BACK*z),300,Vector2(.63,.27),"mud",Color.WHITE)
		for i in fps:
			g.advance(1./fps)
			if f.waiting():
				break
		check(f.waiting() and g.health.hp==2 and f.spent,"shared damage "+str(fps))
		for body in f.motion.carriers.slice(0,2):
			check(body.amount>0,"hip/back transfer "+str(fps))
		g.free()
	var g = fixture()
	g.cfg.practice_tiles = {5:g.road.FORK,6:g.road.FORK,7:g.road.FORK}
	place(g,1.5)
	g.fall.request(0.,Vector3.BACK)
	g.fall.begin(g)
	for i in 50:
		g.advance(1./60.)
		for foot in g.feet:
			check(foot.position.x>=1. and foot.position.x<=2.,"fork")
	check(g.fall.waiting(),"back at edge")
	g.free()
	g = fixture()
	var b = g.balance
	var risks = []
	for k in [0,8,4]:
		if k:
			g.shoes.equip(k)
			g.shoes.advance(1.)
		var p = Vector3(-1.04,0,-.6)
		g.target = p
		b.predict(g,Vector3.ZERO,p,false)
		risks.append(b.preview.risk)
	check(risks[2]>risks[0] and risks[0]>risks[1],"shoe order")
	g.shoes.equip(9)
	g.shoes.advance(1.)
	var jumps = []
	for x in [.2,1.5,-1.5]:
		g.target = Vector3(x,0,-.75)
		b.predict(g,Vector3.ZERO,g.target,true)
		jumps.append(b.preview.risk)
		b.land(g)
		check(is_equal_approx(b.last.risk,jumps.back()),"prediction")
	check(jumps[0]==0. and jumps[1]<g.cfg.b_enter and jumps[2]>=g.cfg.b_enter,"reversal")
	print("Risk bare/boots/stilts ",risks," spring straight/side/reverse ",jumps)
	g.free()
	print("Motion failures ",failures)
	quit(1 if failures else 0)
