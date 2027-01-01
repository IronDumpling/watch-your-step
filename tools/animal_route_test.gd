extends "res://tools/balance_test.gd"

func sequence(g,dog_pct,hare_pct):
	g.cfg.dog_cross_pct = dog_pct
	g.cfg.hare_cross_pct = hare_pct
	g.cfg.hare_rate = 50
	g.cfg.hare_start = 0
	var h = preload("res://scripts/actors/dog.gd").new()
	h.setup(g)
	var rows = [[],[]]
	for i in 1000:
		rows[int(h.hare)].append([h.dog_number,h.dog_dir,h.dog_x])
		h.plan_dog()
	return rows

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var g = fixture()
	assert(g.cfg.animal_split==1 and g.canine.dog_dir==0)
	# Use a full deck to isolate the quotas. The normal 25+3 m slot is a junction.
	g.cfg.dog = 28
	var a = sequence(g,25,80)
	assert(a==sequence(g,25,80))
	assert(a[0]==sequence(g,25,0)[0])
	assert(a[1]==sequence(g,100,80)[1])
	for i in 2:
		var count = a[i].filter(func(row):return row[1]!=0).size()
		assert(count==floori(a[i].size()*[.25,.8][i]))
		print("species ",i," crossed ",count," / ",a[i].size())
	var limits = sequence(g,0,100)
	assert(limits[0].all(func(row):return row[1]==0))
	assert(limits[1].all(func(row):return row[1]!=0))
	var h = g.canine
	g.cfg.dog_cross_pct = 100
	g.cfg.hare_cross_pct = 100
	for k in [g.road.FORK,g.road.BRIDGE,g.road.UNEVEN,g.road.JUNCTION]:
		g.cfg.practice_tiles = {28:k}
		h.next_dog = 25
		h.plan_dog()
		assert(not h.dog_dir)
	g.cfg.erase("practice_tiles")
	h.next_dog = 28
	g.cfg.animal_split = 0
	g.cfg.dog_cross = 3
	for i in 12:
		h.plan_dog()
		assert((h.dog_dir!=0)==(h.dog_number%3==0))
	g.cfg.dog_cross = 0
	h.plan_dog()
	assert(not h.dog_dir)
	g.cfg.animal_split = 1
	g.cfg.hare_rate = 100
	g.cfg.hare_cross_pct = 100
	h.next_dog = 0
	h.plan_dog()
	assert(h.hare and h.dog_dir)
	h.tick(0.)
	assert(g.movers.actors.size()==1 and g.movers.actors[0].label=="野兔")
	g.free()
	print("PASS independent routes, identical other species, terrain veto and legacy cadence")
	quit()
