extends "res://tools/balance_test.gd"

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for dir in [0,-1,1]:
		var g = fixture()
		var h = g.canine
		g.cfg.hare_start = 0
		g.cfg.hare_scatter = 0
		g.cfg.hare_rate = 100
		if dir==-1:
			g.cfg.hare_gap = 1.5
		h.next_dog = 0
		h.plan_dog()
		h.dog_dir = dir
		h.dog_x = .5
		h.tick(0)
		assert(h.hare and h.dog and h.paws.size()==4)
		var a = g.movers.actors.back()
		assert(a.label=="野兔" and a.mass==g.cfg.hare_mass)
		var t = h.DOG_ENTRY+(h.dog_trail+.1)/h.speed()
		var forecast = h.dog_future(t)
		g.radar.paws(g)
		var births = g.radar.contacts.filter(func(c):return not c[2])
		assert(not births.is_empty())
		for i in 120:
			h.tick(t/120.)
		assert(h.dog.position.distance_to(forecast)<.001)
		var piles = g.ground.patches.filter(func(p):return p.node.has_meta("pellets"))
		assert(piles.size()==1)
		var pile = piles.front()
		var p = pile.node.global_position
		assert(p.distance_to(births.front()[1])<.001 and pile.amount==g.cfg.hare_load)
		assert(g.ground.contains(pile,p+Vector3.RIGHT*.49) and not g.ground.contains(pile,p+Vector3.RIGHT*.51))
		if dir==-1:
			h.tick(g.cfg.hare_gap/h.speed())
			var next = g.ground.at(p+h.dog_axis()*g.cfg.hare_gap)
			assert(next and next.node.has_meta("pellets"))
			assert(not g.ground.at(p+h.dog_axis()*g.cfg.hare_gap*.5))
		g.ground.touch(h.paws[0],p)
		assert(h.paws[0].amount>0 and pile.amount+h.paws[0].amount==pile.initial)
		g.movers.resolve_contact(a,h.dog.position,-1.,null,true)
		g.movers.payout()
		assert(h.dog==null and a.paid and g.movers.earned==g.cfg.strike_hare)
		g.ground.reduce(pile,pile.amount)
		assert(not pile in g.ground.patches)
		g.free()
		print("PASS hare route ",dir)
	quit()
