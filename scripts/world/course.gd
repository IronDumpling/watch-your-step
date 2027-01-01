extends RefCounted

const BLOCK = 30
var zone_length = 100
const NAMES = ["晴日公园","枫叶大道","海滨栈道","雪松山口","霓虹街区"]
const PATHS = ["efd39e","edbd85","efdbaf","c5dfea","9295af"]
const BANKS = ["83cb78","b0bd64","61cfcd","e0f1f5","414666"]
const LEAVES = [["269773","46aa59"],["de5735","ee9225"],["169974","38aa77"],["337477","275767"],["9274bc","536da1"]]
var rng = RandomNumberGenerator.new()
var decoration = RandomNumberGenerator.new()
var plan = {}

func shuffle_rows(rows):
	for i in range(rows.size()-1,0,-1):
		var j = rng.randi_range(0,i)
		var tmp = rows[i]
		rows[i] = rows[j]
		rows[j] = tmp

static func width_for(cfg,d):
	var spans = preload("res://scripts/world/road.gd").spans(cfg,d)
	return spans.back().y-spans.front().x
var last_shoe = -1000
var last_heart = -1000

func tier(d):
	return clampi(floori(d/BLOCK),0,NAMES.size()-1)

func chapter(d):
	return maxi(0,floori(float(d)/zone_length))

var fixed_zone = -1

func environment(d):
	if fixed_zone>=0:
		return fixed_zone
	return chapter(d)%NAMES.size()

func random_start(cfg):
	return cfg.first_item+cfg.intro_span

func pool(cfg,d):
	var kinds = []
	if d<random_start(cfg):
		return kinds
	kinds.append(6)
	if d>=cfg.clock_unlock:
		kinds.append(5)
	if d>=cfg.scan_unlock:
		kinds.append(13)
	if d>=cfg.stop_unlock and (d>=cfg.car_start or (cfg.sweeper_on and d>=cfg.sweeper_start)):
		kinds.append(12)
	return kinds

# Columns follow TOOL_IDS. Filter locked items before normalizing the row.
const TOOL_IDS = [6,5,13,12]
const WEIGHTS = {
	"野兔":[60,25,15,0], "狗狗":[60,25,15,0], "行人":[20,50,30,0], "自行车":[45,15,10,30],
	"飞鸟":[10,25,55,10], "迁徙鸟":[10,25,55,10], "汽车":[10,30,10,50]
}
var intro_slots = []
var latest_tool = -1000.
var scanner_row = -1

func tool(cfg,d,basic=false,label=""):
	var available = pool(cfg,d)
	var weights = WEIGHTS.get(label,[1,1,1,1])
	var choices = []
	var odds = PackedFloat32Array()
	for i in TOOL_IDS.size():
		var id = TOOL_IDS[i]
		if id in available and (not basic or id in [6,13]) and weights[i]>0:
			choices.append(id)
			odds.append(weights[i])
	if choices.is_empty():
		return -1
	return choices[rng.rand_weighted(odds)]

func shoe(cfg,d):
	var footwear = []
	if d>=cfg.boot_unlock:
		footwear.append(8)
	if d>=cfg.stilt_unlock:
		footwear.append(4)
	if d>=cfg.spring_unlock:
		footwear.append(9)
	if footwear.is_empty() or d-last_shoe<cfg.shoe_spacing:
		return -1
	last_shoe = d
	return footwear[rng.randi_range(0,footwear.size()-1)]

func health_kind(cfg,d):
	last_heart = d
	return 11 if rng.randf()<cfg.container_share else 3

func first_health(cfg):
	return maxi(int(random_start(cfg)),int(cfg.container_unlock))

func reward(cfg,d,basic=false,label="",health_ready=true):
	if d<random_start(cfg):
		return -1
	if not basic:
		var roll = rng.randf()
		if roll<cfg.heart_chance:
			if health_ready and d>=first_health(cfg)+cfg.health_gap and d-last_heart>=cfg.heart_spacing:
				return health_kind(cfg,d)
		elif roll<cfg.heart_chance+cfg.shoe_chance:
			var k = shoe(cfg,d)
			if k>=0:
				return k
	return tool(cfg,d,basic,label)

func road_reward(cfg,d):
	var total = cfg.road_heart+cfg.road_shoe+cfg.road_tool
	if total<=0:
		return -1
	var roll = rng.randf()*total
	if roll<cfg.road_heart:
		if intro_slots.size()==2 and d>intro_slots[1] and d-last_heart>=cfg.heart_spacing:
			return health_kind(cfg,d)
		return -1
	if roll<cfg.road_heart+cfg.road_shoe:
		return shoe(cfg,d)
	return tool(cfg,d)

func hazard_kind(d):
	return rng.randi_range(0,2 if d>=18 else (1 if d>=6 else 0))

func plan_block(game,start):
	plan.clear()
	var cfg = game.cfg
	zone_length = int(cfg.zone_length)
	var first = int(cfg.first_item)
	var level = tier(start)
	var count = int(cfg["piles"+str(level)])+rng.randi_range(-1,1)
	var loot = int(cfg["loot"+str(level)])+rng.randi_range(0,1)
	var candidates = []
	var gifts = []
	var paired = []
	var rest = start+rng.randi_range(13,16)
	for d in range(start,start+BLOCK):
		if d==first:
			continue
		var crossing = d>=cfg.crossing and (d-int(cfg.crossing))%int(cfg.cross_gap)==0
		var terrain = game.road.kind(cfg,d)
		if terrain==game.road.JUNCTION or (terrain!=game.road.kind(cfg,d-1) or terrain!=game.road.kind(cfg,d+1)) and d>=random_start(cfg):
			continue
		if not crossing and d>=random_start(cfg):
			gifts.append(d)
		# Reserve two clear, unsplit rows before choosing hazards or random loot.
		var due = first_health(cfg) if intro_slots.is_empty() else intro_slots[0]+int(cfg.health_gap)
		if intro_slots.size()<2 and d>=due and d in gifts and terrain in [game.road.FULL,game.road.CENTER]:
			intro_slots.append(d)
			continue
		if game.road.divided(terrain):
			continue
		var width = game.width_at(d)
		var local = d%zone_length
		if d<cfg.first_pile or local>=zone_length-cfg.zone_rest or abs(d-first)<=1:
			continue
		if d<first and (d-int(cfg.first_pile))%int(cfg.intro_gap)!=0:
			continue
		if d>=random_start(cfg) and (d>=start+BLOCK-2 or d in [rest,rest+1]):
			continue
		if game.width_at(d+1)!=width or game.width_at(d-1)!=width:
			continue
		candidates.append(d)
		if width>=4 and not crossing and level>=2 and local>=zone_length*cfg.zone_pairs*.01:
			paired.append(d)
	shuffle_rows(candidates)
	shuffle_rows(paired)
	var occupied = {}
	var pairs = mini(paired.size(),maxi(0,level-1))
	var selected = []
	# Prefer a clear opening, then more gates and a denser final quarter.
	for d in [int(cfg.first_pile),int(cfg.first_pile)+int(cfg.intro_gap),first+3]:
		if d in candidates:
			selected.append(d)
	for d in candidates:
		if d%zone_length>=zone_length*cfg.zone_peak*.01 and rng.randf()<.5:
			selected.append(d)
	selected.append_array(paired.slice(0,pairs))
	selected.append_array(candidates)
	for d in selected:
		if count<=0:
			break
		if occupied.has(d):
			continue
		if (occupied.has(d-1) and occupied.has(d+1)) or (occupied.has(d-1) and occupied.has(d-2)) or (occupied.has(d+1) and occupied.has(d+2)):
			continue
		var narrow = game.width_at(d)<cfg.width
		if narrow and (occupied.has(d-1) or occupied.has(d+1)):
			continue
		var split = d in paired and pairs>0 and count>=2
		occupied[d] = 2 if split else 1
		if split:
			pairs -= 1
		count -= occupied[d]
	# Fill a missed quota with two-sided gates, never by blocking the entrance.
	for d in paired:
		if count<=0:
			break
		if occupied.get(d)==1:
			occupied[d]=2
			count-=1
	shuffle_rows(gifts)
	var drops = {}
	if first>=start and first<start+BLOCK:
		drops[first] = true
	for slot in intro_slots:
		if slot>=start and slot<start+BLOCK:
			drops[slot] = true
	for spacing in [2,1]:
		for d in gifts:
			if drops.size()>=loot:
				break
			if occupied.has(d) or drops.has(d) or intro_slots.any(func(slot):return abs(d-slot)<=2):
				continue
			if spacing==2 and (drops.has(d-1) or drops.has(d+1)):
				continue
			drops[d]=true
	var side = 1 if rng.randi()%2 else -1
	var route = 0.0
	var snow_pickup = -1
	# Only offer the pre-snow scanner at the actual entrance, once per cycle.
	var boundary = (chapter(start)+1)*zone_length
	if boundary<=start+BLOCK and environment(boundary)==3:
		for d in drops:
			if d<boundary and d!=first and d not in intro_slots and d>=cfg.scan_unlock:
				snow_pickup = maxi(snow_pickup,d)
	scanner_row = snow_pickup
	for d in range(start,start+BLOCK):
		var edge = (game.width_at(d)-1)*.5
		if d==first:
			plan[d]=[[0.0,6]]
		elif d in intro_slots:
			last_heart = d
			plan[d]=[[0.,11 if d==intro_slots[0] else 3]]
		elif occupied.get(d)==2:
			plan[d]=[[-edge*.86,hazard_kind(d)],[edge*.86,hazard_kind(d)]]
			route=0
		elif occupied.has(d):
			if not occupied.has(d-1) and rng.randf()<.65:
				side *= -1
			var x = side*edge*(1.0 if edge<1 else rng.randf_range(.55,.94))
			plan[d]=[[x,hazard_kind(d)]]
			route = -side*minf(.45,edge)
		elif drops.has(d):
			var item = 13 if d==snow_pickup else road_reward(cfg,d)
			if item<0:
				continue
			plan[d]=[[clampf(route+rng.randf_range(-.16,.16),-edge,edge),item]]

func placement_x(cfg,d,seed_id,offset):
	var spans = preload("res://scripts/world/road.gd").spans(cfg,d)
	var s = spans.back() if spans.size()>1 and (d+int(seed_id))%2 else spans.front()
	return clampf(offset+(s.x+s.y)*.5,s.x+.5,s.y-.5)

func populate(game,row,d):
	if fixed_zone>=0:
		game.encounter.populate(game,row,d)
		return
	if d<0:
		return
	if d%BLOCK==0:
		plan_block(game,d)
	for entry in plan.get(d,[]):
		var x = placement_x(game.cfg,d,game.journal.run_seed,entry[0])
		var kind = entry[1]
		var bonus = game.rewards.bonus_pool
		# Only suppress future road offers. Never remove a visible pickup.
		if d!=int(game.cfg.first_item) and d not in intro_slots:
			if kind in [3,11] and d-bonus.last_heart<game.cfg.heart_spacing:
				continue
			if kind in [4,8,9] and d-bonus.last_shoe<game.cfg.shoe_spacing:
				continue
			if kind in TOOL_IDS and d-latest_tool<game.cfg.tool_gap and d!=scanner_row:
				continue
		# Keep the middle of a scheduled blockade clear without rerolling the course.
		var flock = game.get("flock")
		if kind>=3 and flock and flock.fork_exit-flock.fork_entry>=5 and d==flock.fork_entry+floori((flock.fork_exit-flock.fork_entry-1)*.5):
			continue
		game.spawn_item(row,x,kind)

func scenery(g,row,d,side,edge):
	# Keep the crossing clear of trees, buildings and street furniture.
	if d>=g.cfg.crossing and (d-int(g.cfg.crossing))%int(g.cfg.cross_gap)==0:
		return
	if d>=g.cfg.walker_start and (d-int(g.cfg.walker_start))%int(g.cfg.walker_gap)==0:
		return
	var zone = environment(d)
	var x = side*(edge+2.85)
	var color = LEAVES[zone][0 if side<0 else 1]
	if zone==4:
		if (d+side)%4==0:
			g.part(row,Vector3(x,1.05,0),Vector3(1.9,2.1,2.7),"343351")
			g.part(row,Vector3(x,2.12,0),Vector3(2,.13,2.8),color)
			for j in [-1,0,1]:
				g.part(row,Vector3(x-side,1.45,j*.78),Vector3(.1,.67,.43),"ff97ca" if side<0 else "64eaea")
		elif d%2==0:
			g.part(row,Vector3(side*(edge+1.05),.41,0),Vector3(.1,.88,.1),"292943")
			g.part(row,Vector3(side*(edge+1.05),.93,0),Vector3(.32,.26,.32),"ffd176",1)
	elif (d+side)%5==0:
		g.part(row,Vector3(x,.78,0),Vector3(.34,1.6,.34),"976042")
		if zone==2:
			for j in 6:
				var a=j*TAU/6
				var leaf=g.part(row,Vector3(x+sin(a)*.62,1.78,cos(a)*.62),Vector3(.48,.3,1.75),color,1)
				leaf.rotation=Vector3(.25,a,0)
		elif zone==3:
			g.part(row,Vector3(x,1.45,0),Vector3(2.1,2.5,2.1),color,2)
			g.part(row,Vector3(x,2.2,0),Vector3(1.5,1.7,1.5),"f9ffff",2)
		else:
			g.part(row,Vector3(x,2,0),Vector3(2.2,2.7,2.2),color,1)
	elif zone==2:
		g.part(row,Vector3(x,.015,0),Vector3(decoration.randf_range(.5,1.7),.025,.09),"bafff2")
	else:
		var px=side*(edge+decoration.randf_range(1.1,3.5))
		g.part(row,Vector3(px,.09,0),Vector3(.52,.48,.55),color,1)
		g.part(row,Vector3(px,.34,0),Vector3.ONE*.15,"fff2bd",1)
