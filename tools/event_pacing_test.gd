extends "res://tools/encounter_test.gd"

func check(ok,label):
	total += 1
	if not ok:
		errors += 1
		print("FAIL ",label)

func run():
	if "--simulation" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(1)
		return
	var g = fixture({"id":-1})
	var p = g.pacing
	var c = g.cfg
	for key in ["intro_thin","thin_until","thin_end","protect_balance","protect_fall","protect_tail","flock_retry"]:
		check(g.panel.inputs.has(key),key)
	for d in [50,60,90,120]:
		var skipped = 0
		for seed_id in range(1,10001):
			g.journal.run_seed = seed_id
			if not p.allow("bike",d):
				skipped += 1
		print("Skipped at ",d," m: ",skipped," / 10000")
		check(absf(skipped*.0001-p.reduction(d))<.02,"density "+str(d))
	c.intro_thin = 100
	check(not p.allow("bird",42) and not p.allow("walker",39) and not p.allow("bike",48),"all ordinary")
	check(p.allow("dog",25) and p.allow("fork",60) and p.allow("bike",120),"protected slots")
	c.intro_thin = 0
	g.distance = 30.
	g.grow()
	g.canine.tick(.01)
	var dog = g.canine.dog
	var old = dog.position
	g.scan_left = 3.
	p.forecast()
	g.scan_left = 0.
	g.balance.unstable = true
	p.tick(.1)
	g.distance = 36.
	g.walker.tick(.01)
	g.canine.tick(.1)
	check(g.walker.actor!=null and dog.position!=old,"announced walker and moving dog")
	g.distance = 45.
	g.grow()
	g.traffic.tick(.01)
	check(not g.traffic.bike and g.traffic.next_crossing>48,"unannounced bike consumed")
	g.balance.unstable = false
	g.recovery.active = true
	check(p.guarded(),"recovery")
	g.recovery.active = false
	for state in [g.fall.DROP,g.fall.WAIT,g.fall.TURN,g.fall.SLIDE,g.fall.CRAWL,g.fall.RISE]:
		g.fall.state = state
		check(p.guarded(),"fall "+str(state))
	c.protect_fall = 0
	check(not p.guarded(),"fall switch")
	c.protect_fall = 1
	g.single_bird.next_attack = 45.
	g.single_bird.tick(.01)
	check(not g.single_bird.warning and g.single_bird.next_attack>45.,"bird not queued")
	g.fall.state = g.fall.WALK
	p.tick(.25)
	check(not p.allow("car",145.),"grace")
	p.tick(.26)
	g.traffic.tick(.01)
	check(p.allow("car",145.) and not g.traffic.bike,"no catch-up")
	c.protect_balance=0
	g.balance.unstable = true
	check(not p.guarded(),"balance switch")
	g.free()
	g = fixture({"id":-1})
	g.cfg.intro_thin = 0
	g.distance = 126.64
	g.furthest = g.distance
	g.flock.next_at = 125.
	g.single_bird.next_attack = 130.
	g.flock.tick(.05)
	check(not g.flock.active and g.flock.next_at==141.,"retry after fork instead of 197")
	g.distance = g.flock.next_at
	g.furthest = g.distance
	g.flock.tick(.05)
	check(g.flock.active and not g.flock.scripted,"regular flock resumes")
	g.free()
	print("PACING ",total," errors ",errors)
	quit(int(errors>0))
