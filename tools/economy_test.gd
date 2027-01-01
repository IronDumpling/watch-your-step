extends "res://tools/movers_test.gd"

var errors = 0

func check(ok,detail):
	if not ok:
		print("FAIL ",detail)
		errors += 1

func at(g,d):
	for obj in g.objects:
		if is_equal_approx(-obj.global_position.z,float(d)):
			return obj.get_meta("kind")
	return -1

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for take in [true,false]:
		var g = fixture()
		g.cfg.first_item = 15
		g.cfg.intro_span = 10
		g.distance = 30
		g.grow()
		check(g.course.intro_slots==[30,52],g.course.intro_slots)
		check(at(g,30)==11 and at(g,52)==-1,"opening")
		if take:
			g.reward(11)
		g.distance = 36
		g.grow()
		var next = at(g,52)
		check(next==(3 if take else 11),["second",next])
		if next>0:
			g.reward(next)
		check(g.health.capacity==2 and g.health.hp==(2 if take else 1),"state")
		for i in 100:
			g.reward(11)
		check(g.health.capacity==102 and g.hud.heart_position(101).x==470,"unbounded")
		g.free()
	var g = fixture()
	g.cfg.first_item = 15
	g.cfg.intro_span = 10
	var pool = g.course
	var cfg = g.cfg
	var totals = [0,0,0]
	for label in pool.WEIGHTS:
		pool.last_heart = -1000
		pool.last_shoe = -1000
		for i in 10000:
			var d = 150+i*100
			var k = pool.reward(cfg,d,true,label)
			if k not in [6,13]:
				check(false,"basic")
				break
			k = pool.reward(cfg,d,false,label)
			totals[0 if k in pool.TOOL_IDS else (1 if k in [4,8,9] else 2)] += 1
			if label in ["狗狗","野兔"] and k==12:
				check(false,"dog EMP")
				break
	print("Full-pool independent draws ",totals)
	var draws = pool.WEIGHTS.size()*10000
	check(abs(totals[1]-draws*.10)<300 and abs(totals[2]-draws*.05)<250,"distribution")
	g.course.intro_slots = [30,52]
	cfg.heart_chance = 1.
	g.distance = 130
	g.rewards.road_pickup(11)
	check(g.rewards.collision_prize(131) in pool.TOOL_IDS,"shared cooldown")
	check(g.rewards.collision_prize(162)==11,"reopen")
	check(g.rewards.collision_prize(24)==-1,"intro")
	cfg.heart_chance = 0.
	cfg.shoe_chance = 1.
	g.rewards.road_pickup(8)
	check(g.rewards.collision_prize(142) in pool.TOOL_IDS,"road shoe cooldown")
	check(g.rewards.collision_prize(156) in g.shoes.TYPES,"shoe cooldown ends")
	cfg.shoe_chance = 0.
	for basic in [true,false]:
		g.distance = 200
		g.rewards.collision_prize(200,basic)
		var row = g.group(g,Vector3(0,0,-220))
		g.course.plan[220] = [[0.,6]]
		var size = g.objects.size()
		g.course.populate(g,row,220)
		check(g.objects.size()==size,"reduce future supply")
		g.course.plan[226] = [[0.,6]]
		row.position.z = -226
		g.course.populate(g,row,226)
		check(g.objects.size()==size+1,"resume future supply")
		g.course.latest_tool = -1000.
	g.free()
	print("Economy failures ",errors)
	quit(1 if errors else 0)
