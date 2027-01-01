extends "res://tools/movers_test.gd"

var failures = 0
func check(ok,label):
	if not ok:
		failures += 1
		print("FAIL ",label)

func track(t,node,velocity):
	return node.position+velocity*t

func trial(kind,fps):
	var g = fixture()
	var m = g.movers
	var p = Vector3(0.,0.,-1.1)
	var velocity = Vector3.ZERO
	match kind:
		"idle","charging","side":
			p = Vector3(-.85,0.,-.04)
			velocity = Vector3.RIGHT*4.
		"jump":
			g.reward(9)
			p = Vector3(0.,2.7,-.5)
	var n = g.group(g,p)
	var a = m.register(n,kind,.23,0.,.82,track.bind(n,velocity),{"custom_contacts":true})
	if kind=="charging":
		g.stride_input(true)
	elif kind!="idle":
		g.step()
		g.target = Vector3(0.,0.,-1.1)
	var forecast = m.predict_strike(a)
	check(forecast==(kind in ["foot","jump"]),str(["forecast",kind,fps,forecast]))
	for i in fps:
		g.advance(1./fps)
		if a.paid:break
	var strike = kind in ["foot","jump"]
	check(a.paid and a.get("strike")==strike and m.contacts==1,str([kind,fps,m.last_contact]))
	check(m.earned==int(strike) and m.fx.flights[0].strike==strike,"contact profile")
	check(not m.fx.bursts.is_empty() and m.fx.bursts[0].strike==strike,"burst profile")
	m.fx.fly(1.)
	check(m.fx.bursts.is_empty(),"effect lifetime")
	var amount = m.earned
	m.resolve_contact(a,n.position)
	check(m.contacts==1 and m.earned==amount,"dedup")
	g.free()

func run():
	if "--simulation" not in OS.get_cmdline_user_args():quit(1);return
	for fps in [30,60,120]:
		for kind in ["foot","jump","side","charging","idle"]:
			trial(kind,fps)
	var g = fixture()
	var m = g.movers
	var awards = {"dog":1,"walker":1,"bike":2,"bird":3,"car":3}
	for profile in awards:
		var actor = {"profile":profile}
		check(m.coin_count(actor,true)==awards[profile] and m.coin_count(actor,false)==0,profile)
	g.cfg.bump_car = 2
	check(m.coin_count({"profile":"car"},false)==2,"custom payout")
	g.cfg.bump_car = 0
	g.distance = 155.
	g.course.intro_slots = [30,52]
	g.cfg.heart_chance = 1.
	g.cfg.container_share = 1.
	g.cfg.bump_replace = 1 # Exercise legacy multi-award behavior.
	for i in 12:
		m.collect({"paid":false,"label":"bump"},null,false)
	check(m.pending.size()==12 and m.earned==0,"items without coins")
	for prize in m.pending:
		check(prize[0] in [6,13],"filtered pool")
	m.pending.clear()
	m.collect({"paid":false},null,true)
	check(m.pending.size()==1 and m.pending[0][0]==11 and m.earned==1,"full strike pool")
	g.distance += 200.
	g.cfg.bump_basic = 0
	m.collect({"paid":false},null,false)
	check(m.pending.size()==2 and m.pending[1][0]==11,"unrestricted bump pool")
	g.cfg.strike_item = 0
	m.collect({"paid":false},null,true)
	check(m.pending.size()==2 and m.earned==2,"coins without item")
	g.free()
	g = fixture()
	g.walker.build()
	var walker = g.movers.actors.back()
	walker.before = walker.node.position-Vector3.RIGHT*.02
	var fixed = g.feet[0].position
	var poses = []
	for side in [-1,0,1]:
		g.swing = -1. if side<0 else .3
		g.side = maxi(side,0)
		g.hero.collision(walker,false)
		g.hero.animate(0.)
		poses.append(g.hero.chest.rotation.z)
	check(poses[0]<0 and poses[2]<poses[1] and poses[1]<poses[0],"support side "+str(poses))
	walker.before = walker.node.position+Vector3.RIGHT*.02
	g.hero.collision(walker,false)
	g.hero.animate(0.)
	check(g.hero.chest.rotation.z>0 and g.feet[0].position==fixed,"reverse and anchors")
	g.hero.collision(walker,true)
	g.hero.animate(0.)
	check(is_zero_approx(g.hero.chest.rotation.z),"active posture")
	g.sound.muted = false
	for strike in [true,false]:
		g.impact.audio(g,walker,strike)
		var v = g.sound.voices[g.sound.cursor-1]
		check(v.stream==g.sound.clips["strike_pop" if strike else "bump_thud"],"audio profile")
	g.free()
	var baseline = []
	for strike in [false,true]:
		g = fixture()
		g.car.build()
		var a = g.movers.actors.back()
		a.before = a.node.position-Vector3.RIGHT*.04
		g.movers.frame_seconds = .02
		g.swing = .4
		g.movers.resolve_contact(a,a.node.position,-1.,null,strike)
		var results = [g.recoil.pending,g.recoil.pending_hold,g.balance.impulse,g.recovery.kick.length()]
		if strike:
			for j in results.size():
				check(baseline[j]>0 and is_equal_approx(results[j],baseline[j]*.6),str([baseline,results,j]))
		else:
			baseline = results
		g.free()
	print("STRIKE tests failures ",failures)
	quit(1 if failures else 0)
