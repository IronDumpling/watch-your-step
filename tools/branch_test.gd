extends "res://tools/junction_test.gd"

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		for shape in [4,6]:
			for dir in [-1,1]:
				var g = fixture()
				g.cfg.road_shape = shape
				g.cfg.b_chain = 1
				g.cfg.sweeper_on = false
				g.cfg.road_car = 0
				g.canine.next_dog = 999
				g.walker.crossing = 999
				g.traffic.next_crossing = 999
				g.single_bird.next_attack = 999
				var x = -1. if shape==6 and dir<0 else dir*1.5
				place(g,x,37.)
				var dt = 1./fps
				var r = g.recovery
				r.kick = Vector3(-dir*.8,0,-.4)
				assert(r.begin(g))
				for i in fps*4:
					if r.grade=="":
						g.journal.angles = [0.]
						if r.cued:
							g.stride_input(true)
							g.stride_input(false)
					g.advance(dt)
					if not r.active:
						break
				assert(not g.fall.active() and not r.active and g.body.position.x*dir>0)
				var f = g.fall
				f.request(-dir)
				assert(f.begin(g))
				for i in fps:
					g.advance(dt)
					if f.waiting():
						break
				assert(f.waiting())
				var v = Vector3(-dir*3.6,0,-1.)
				f.slide.hit(g,{"half_length":0.,"mass":3.},f.center-v,f.center,v)
				assert(f.state==f.SLIDE)
				for i in fps:
					g.advance(dt)
					assert(f.center.x*dir>0 and g.road.contains(g.cfg,f.center))
					for p in f.points:
						assert(g.road.contains(g.cfg,p))
					if f.waiting():
						break
				assert(f.waiting() and f.slide.elapsed<=g.cfg.b_lock+.001)
				g.journal.angles = [0.]
				g.stride_input(true)
				g.stride_input(false)
				for i in fps:
					g.advance(dt)
					if not f.active():
						break
				assert(not f.active() and not g.dead)
				for foot in g.feet:
					assert(foot.position.x*dir>0 and g.road.contains(g.cfg,foot.position))
				g.cfg.sweeper_on = true
				var s = g.sweeper
				s.tick(0.)
				s.front = 36.
				s.animate(dt)
				assert(s.second_stripe.visible and s.span==g.cfg.width)
				# Both branch exits and the inside lip remain connected under
				# repeated hits. Crossing the truck front is fatal on either side.
				for edge in [35.6,36.,40.,40.4]:
					var anchor = Vector3(x,0,-edge)
					for j in 60:
						anchor = f.slide.constrained(g,anchor,anchor+Vector3(-dir*.025,0,0))
						assert(g.road.contains(g.cfg,anchor) and anchor.x*dir>0)
				s.speed = g.cfg.speed_cap
				s.front = g.distance-.4
				f.request(0.)
				f.begin(g)
				for j in fps:
					g.advance(dt)
					if g.dead:
						break
				assert(g.dead and g.end_reason=="被扫地车追上了")
				g.free()
		print("PASS ",fps," fps both branches, asymmetric fork, recovery, slide, crawl, stand and sweep")
	quit()
