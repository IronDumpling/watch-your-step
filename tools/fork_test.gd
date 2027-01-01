extends "res://tools/encounter_test.gd"

func check(ok,label):
	total+=1
	if not ok:
		errors+=1
		print("FAIL ",label)

func endless():
	for speed in [1.,2.,2.7]:
		var g = fixture({"id":-1})
		check(not g.encounter and g.flock.next_at==50,"endless approach")
		var hit_at = -1.
		var starts = 0
		var before = []
		for i in range(ceili(18.*30./speed)):
			g.distance = 49.+i*speed/30.
			g.body.position.z = -g.distance
			g.follow_player()
			g.grow()
			var active = g.flock.active
			if hit_at<0:
				before = g.objects.duplicate()
			g.flock.tick(1./30.)
			if not active and g.flock.active:
				starts+=1
			if hit_at<0 and g.flock.wave>0:
				hit_at=g.distance
				var extra = g.objects.filter(func(n):return n not in before)
				check(g.flock.strikes.size()==6 and extra.size()==1 and -extra[0].global_position.z==62 and not g.ground.at(extra[0].global_position) and extra[0].get_meta("kind")==11 and extra[0].global_position.x==g.flock.strikes[0].p.x,"endless reward")
		check(starts==1 and hit_at>=50 and hit_at<56,"one early volley or safe cutoff at "+str(speed))
		g.free()
	for late in [false,true]:
		var g = fixture({"id":-1})
		g.distance = 50
		g.grow()
		g.ground.clean(func(_p):return true)
		if late:
			g.single_bird.warning = Node3D.new()
		g.flock.tick(.01)
		if late:
			g.single_bird.warning.free()
			g.single_bird.warning=null
		g.distance = 57
		for i in 120:
			g.flock.tick(1./30.)
		check(not g.flock.active and g.flock.next_at>65 and g.ground.patches.is_empty(),"cancel delayed fork")
		g.free()

func run():
	if "--simulation" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(1)
		return
	endless()
	for bank in [-1,1]:
		var route = fixture({"id":LAB.BLOCKED,"bank":bank,"item":6})
		var initial = route.health.capacity
		for d in range(1,16):
			if d==8:
				route.activate()
				advance(route,.5)
			var x = 1.46*bank*minf(1.,d/7.)
			if d<7:
				x += .15 if route.side else -.15
			var ok = stride_to(route,Vector3(x,0,-d)-route.feet[1-route.side].position)
			if not ok or route.dead:
				break
		check(route.distance>14.9 and route.health.capacity==initial+1 and route.health.hp==1 and not route.journal.stats.hurt,"vacuum crossing "+str(bank))
		route.free()
	for zone in 5:
		for bank in [-1,1]:
			var g = fixture({"id":LAB.BLOCKED,"bank":bank,"zone":zone,"block_gap":.9})
			var e = g.encounter
			advance(g,2.)
			check(g.ground.patches.size()==6,"early deposits")
			check(g.objects.size()==1,"one reward")
			var prize = g.objects.front()
			var p0 = prize.global_position
			check(prize.get_meta("kind")==11 and p0.x==bank*1.5 and p0.z==e.volley[2].z-1. and p0.z==e.volley[3].z+1. and not g.ground.at(p0),"reward between barriers")
			check(not g.floor_items(Vector3(-p0.x,0,p0.z),false).has(prize),"no opposite pickup")
			var blocked = true
			for i in range(362):
				var d = -e.volley[0 if i<181 else 3].z+(i%181)*.01
				for x in [1.31,1.5,1.69]:
					if not g.ground.at(Vector3(bank*x,0,-d)) or g.ground.at(Vector3(-bank*x,0,-d)):
						blocked = false
			check(blocked,"one closed lane "+str(zone,bank))
			g.body.position = e.volley[0]+Vector3.BACK*1.2
			g.suction.drain(3.)
			g.body.position = p0
			g.suction.drain(3.)
			check(g.ground.patches.is_empty() and g.floor_items(p0,false).has(prize),"vacuum route")
			advance(g,5.)
			check(not g.flock.active and g.flock.strikes.is_empty() and g.single_bird.next_attack==100000,"no repeat")
			g.free()
			await process_frame
	var fast = fixture({"id":LAB.BLOCKED,"block_warn":2.5,"pace":2.,"approach":7})
	for i in range(1,5):
		stride_to(fast,Vector3(0,0,-i)-fast.feet[1-fast.side].position)
	advance(fast,2.)
	check(fast.encounter.sent.has("aborted") and fast.ground.patches.is_empty() and fast.objects.is_empty(),"late blockade")
	fast.free()
	for gaps in [1,2,3]:
		var g = fixture({"id":LAB.SPARSE,"empty":gaps,"drops":5,"lead":5,"inside":2,"bank":-1,"approach":10})
		var e = g.encounter
		advance(g,4.)
		check(not g.flock.active,"no volley before choice")
		g.distance = e.attack_at
		g.grow()
		advance(g,4.)
		check(g.objects.is_empty(),"no sparse premium")
		check(g.ground.patches.size()==5,"all deposits")
		for p in e.volley:
			check(g.ground.at(p)!=null and not g.ground.at(p+Vector3.FORWARD),"clean space")
		g.free()
		await process_frame
	print("FORK CHECKS ",total," errors ",errors)
	quit(1 if errors else 0)
