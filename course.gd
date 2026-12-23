extends RefCounted

# Accumulate spacing by distance, not by frame or by footfall.
var hazard_credit = 0.0
var loot_credit = 0.0
var previous_hazard = -10
var previous_pickup = -10
var run = 0
var side = 1
var pattern = 0
var section_start = 8
var section_size = 0
var rewards = []
var last_reward = 9
var route = 0.0

func reward():
	if rewards.is_empty():
		rewards = [3,5,6,8,9]
		rewards.shuffle()
		if rewards.back()==last_reward:
			rewards.push_front(rewards.pop_back())
	last_reward = rewards.pop_back()
	return last_reward

func populate(game,row,d):
	if d<2:
		return
	var cfg = game.cfg
	var edge = (game.width_at(d)-1)*.5
	if d<=7:
		# Teach one mechanic at a time before the variable sections.
		if d==2 or d==4:
			game.spawn_item(row,0 if d==2 else -.25,9 if d==2 else 6)
			previous_pickup = d
		elif d==3 or d==7:
			game.spawn_item(row,edge*.85 if d==3 else -edge*.65,randi()%3)
			previous_hazard = d
		return
	var level = clampf((d-7.0)/cfg.ramp_distance,0,1)
	if d>=section_start+section_size:
		section_start = d
		section_size = randi_range(16,21)
		pattern = (pattern+randi_range(1,2))%3
		side = -side
	var beat = d-section_start
	var narrow = game.width_at(d)<cfg.width
	var transition = game.width_at(d-1)!=game.width_at(d) or game.width_at(d+1)!=game.width_at(d)
	var rest = beat>=section_size-3
	var rhythm = 1.22 if beat>=8 and not rest else .95
	var spacing = lerpf(cfg.easy_gap,minf(cfg.easy_gap,cfg.hard_gap),level)
	var interval = lerpf(cfg.loot_start,minf(cfg.loot_start,cfg.loot_end),level)
	hazard_credit = minf(1.5,hazard_credit+rhythm/spacing)
	loot_credit = minf(1.5,loot_credit+1.0/interval)
	var crossing = d>=cfg.crossing and (d-int(cfg.crossing))%int(cfg.cross_gap)==0
	var place = hazard_credit>=1 or (crossing and hazard_credit>=.7)
	if place and not transition and not rest and (not narrow or d-previous_hazard>=2) and (run<2 or d-previous_hazard>1):
		hazard_credit -= 1
		run = run+1 if d-previous_hazard==1 else 1
		previous_hazard = d
		if run==1 and (pattern==0 or (pattern==1 and beat>=8) or randf()<.28):
			side *= -1
		var x = side*edge*(1.0 if narrow else randf_range(.48,.95))
		var split = level>.45 and edge>=1.45 and run==1 and not crossing and randf()<.55*level
		if split:
			game.spawn_item(row,-edge*.88,randi()%3)
			game.spawn_item(row,edge*.88,randi()%3)
			route = 0
		else:
			game.spawn_item(row,x,randi()%3)
			route = -side*minf(.48,edge)
	elif loot_credit>=1 and d-previous_pickup>=2 and not crossing:
		loot_credit -= 1
		previous_pickup = d
		var x = clampf(route+randf_range(-.12,.12),-edge,edge)
		if narrow or transition:
			x = 0
		game.spawn_item(row,x,reward())
