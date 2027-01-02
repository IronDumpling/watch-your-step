extends "res://tools/encounter_test.gd"

func cross(g,m):
	var e = g.encounter
	var bike = e.segments[0 if e.opt.series_mode==2 else 1]
	var d = 0.
	var x = 0.
	var vehicle
	while d<e.finish+.1 and not e.complete:
		var t = d-bike.start_m
		d += 1. if t<4 else (1.35 if t>5 and t<6 else 1.1)
		var lane = .5 if d<=bike.start_m else (-.35 if d<=bike.end_m else -1.1)
		x = move_toward(x,lane*m,.16)
		var p = Vector3(x+(.16 if g.side else -.16),0,-d)
		if not stride_to(g,p-g.feet[1-g.side].position):
			return "reach "+str(p)
		if g.dead or g.journal.stats.hurt or g.movers.contacts or g.fall.active() or g.recovery.active or absf(g.distance-d)>.02:
			return str(p," ",g.distance," ",g.end_reason," ",g.movers.contacts)
		if vehicle and vehicle!=g.sweeper.vehicle:
			return "pursuer replaced"
		vehicle = g.sweeper.vehicle
		if g.shoes.kind or g.held or g.journal.stats.use:
			return "reward required"
	advance(g,.05)
	if not e.complete or not vehicle or g.sweeper.gap<=0 or e.current!=e.segments.size()-1:
		return "exit "+str(g.distance)
	if not e.deposits.has("pile>tread") or (e.opt.series_mode!=1 and not e.deposits.has("pile>paw>tread")):
		return "transfer "+str(e.deposits)
	return ""

func interrupt(g,m,fps):
	var e = g.encounter
	g.cfg.strike_item = 100
	g.distance = 9.
	g.body.position.z = -9.
	g.follow_player()
	g.grow()
	var hit = false
	for i in 6*fps:
		e.tick(g,1./fps)
		g.movers.begin_frame()
		g.movers.advance_clock(1./fps,1./fps)
		if e.deposits.has("pile>tread"):
			for a in g.movers.actors:
				if a.node==g.traffic.bike:
					g.movers.resolve_contact(a,a.node.global_position,-1.,null,true)
					g.movers.payout()
					hit = true
					break
			break
	if not hit or not g.movers.earned:
		return "intercept"
	var trail = g.ground.patches.filter(func(p):return p.get("via","")=="pile>tread")
	var before = [g.side,g.feet[0].position,g.feet[1].position,g.held,g.shoes.kind,g.shoes.remaining,g.movers.earned]
	for d in [16.,13.,16.,22.]:
		g.distance = d
		e.tick(g,0.)
		if e.current<2 or g.traffic.bike or not g.ground.patches.has(trail[0]):
			return "restarted or lost print"
	if before!=[g.side,g.feet[0].position,g.feet[1].position,g.held,g.shoes.kind,g.shoes.remaining,g.movers.earned]:
		return "reset"
	g.distance = 23.
	g.body.position.z = -23.
	g.follow_player()
	g.grow()
	var cut = false
	for i in 6*fps:
		e.tick(g,1./fps)
		g.movers.begin_frame()
		g.movers.advance_clock(1./fps,1./fps)
		g.canine.tick(1./fps)
		if not cut and e.time>.96:
			for a in g.movers.actors:
				if a.node==g.canine.dog:
					g.movers.launch(a)
					cut = true
					break
	if not cut or e.segments[3].sent.get("bike")!="spawned" or e.deposits.has("pile>paw>tread"):
		return "dog cut"
	return ""

func run():
	if "--simulation" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(1)
		return
	for mode in [0,1,2]:
		for m in [1,-1]:
			for foot in [0,1]:
				var g = fixture({"id":LAB.SERIES,"series_mode":mode,"mirror":m,"leg":foot})
				var result = cross(g,m)
				if result:
					print("FAIL ",mode," ",m," ",foot," ",result)
					errors+=1
				total+=1
				g.free()
				await process_frame
	for fps in [30,60,120]:
		for m in [1,-1]:
			var g = fixture({"id":LAB.SERIES,"mirror":m,"chain_shoe":8,"item":12,"x":-1.4*m})
			var result = interrupt(g,m,fps)
			if result:
				print("FAIL intercept ",m," ",fps," ",result)
				errors+=1
			total+=1
			g.free()
			await process_frame
	print("SERIES ",total," errors ",errors)
	quit(1 if errors else 0)
