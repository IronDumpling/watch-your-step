extends "res://tools/recovery_test.gd"

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for fps in [30,60,120]:
		for local in [0,1]:
			var g = fresh()
			g.cfg.b_local = local
			stride(g,fps,-22.)
			stride(g,fps,-22.)
			var s = g.balance.last
			print(fps," local ",local," w ",s.world_w," -> ",s.w," risk ",s.risk)
			assert(g.recovery.active==(local==0))
			g.free()
		var g = fresh()
		cross(g,fps)
		g.stride_input(true)
		assert(g.recovery.grade=="")
		for i in fps:
			frame(g,1./fps)
			if g.recovery.cued:
				break
		g.stride_input(true)
		assert(g.recovery.cued and g.recovery.grade=="")
		g.stride_input(false)
		tap(g)
		assert(g.recovery.grade in ["perfect","good"])
		g.free()
		g = fresh()
		g.cfg.b_first_grace = 0.
		cross(g,fps)
		tap(g)
		assert(g.recovery.grade=="early")
		g.free()
	var g = fresh()
	for key in g.panel.SPEC:
		assert(is_equal_approx(g.panel.values[key],g.panel.SPEC[key][1]),key)
	var m = g.movers
	g.distance = 155.
	g.held = 5
	var rng = g.rewards.bonus_pool.rng.state
	var latest = g.course.latest_tool
	var draw = m.payout_rng.state
	g.cfg.bump_item = 50
	m.collect({"paid":false,"label":"狗狗"},null,false)
	assert(m.pending.is_empty() and g.rewards.bonus_pool.rng.state==rng and g.held==5)
	assert(m.payout_rng.state==draw)
	g.cfg.bump_item = 100
	g.held = 0
	for i in 2:
		m.collect({"paid":false,"label":"狗狗"},null,false)
	assert(m.pending.size()==1)
	g.held = 13
	m.payout()
	assert(g.held==13 and g.course.latest_tool==latest)
	g.held = 0
	m.collect({"paid":false,"label":"狗狗"},null,false)
	m.payout()
	assert(g.held in [5,6] and g.course.latest_tool==155.)
	g.held = 0
	m.pending.append([13,null,"strike_",-1.])
	m.collect({"paid":false,"label":"狗狗"},null,false)
	m.payout()
	assert(g.held==13)
	g.free()
	print("PASS local stance, first beat, held input and tool reservation")
	quit()
