extends RefCounted

# Practice controls never enter the normal save or the random course generator.
const BLOCKED = 15
const SPARSE = 151
const TITLES = {-1:"关闭 · 随机无尽",0:"E00  汇合喘息",2:"E02  绕一步",4:"E04  提前选岸",6:"E06  追车尾",8:"E08  抢路口",11:"E11  白脚印过街",12:"E12  走车辙中间",13:"E13  回头印",14:"E14  借来的双车辙",BLOCKED:"E15A  提前封路",SPARSE:"E15B  隔格鸟袭"}
const TASKS = {0:"从支路汇合，调整步姿",2:"绕开单侧污染",4:"提前选岸，鞋子可选",6:"绕过或截停自行车",8:"让过车尾或抢行",11:"观察犬印如何变成车辙",12:"走两辙之间或从外侧绕行",13:"观察车辙如何传回犬爪",14:"在汽车到达前截断横辙",BLOCKED:"走净路，或清障拿生命容器",SPARSE:"进桥后看红圈，长短步交替"}
const OPTIONS = {
	"id":["遭遇练习",TITLES],
	"zone":["区域", {0:"晴日公园",1:"枫叶大道",2:"海滨栈道",3:"雪松山口",4:"霓虹街区"}],
	"mirror":["镜像", {1:"原方向",-1:"左右互换"}],
	"seed":["固定种子",407,0,9999999,1],
	"leg":["先迈脚", {0:"左脚",1:"右脚"}],
	"x":["入口横偏 · 米",0,-1.5,1.5,.05],
	"pace":["入口动作速率 ×",1,.6,2,.05],
	"start":["准备段 · 米",6,5,10,1],
	"exit":["恢复段 · 米",6,4,12,1],
	"trigger":["首次触发里程 · 米",1,0,4,.1],
	"chase":["练习追击起点 · 米",0,0,10,.5],
	"prize_d":["练习碰撞奖励里程 · 米",150,0,1000,5],
	"item":["起始主动道具",{0:"无",6:"吸尘器",5:"闹钟",12:"EMP",13:"探测器"}],
	"approach":["分岔起点 · 米",8,7,10,1],
	"bank":["鸟袭支路 · 镜像前",{1:"右支路",-1:"左支路"}],
	"block_n":["封路每侧落点数",3,3,5,1],
	"block_gap":["封路间隔 · 米",.8,.6,.9,.05],
	"block_warn":["封路预警 · 秒",1.25,.8,2.5,.05],
	"inside":["进路后触发深度 · 米",0,0,2,.25],
	"lead":["首个落点前距 · 米",3,2,5,1],
	"empty":["每次落粪后空几格",1,1,3,1],
	"drops":["稀疏落点数",3,2,5,1],
	"spacing":["错峰间隔 · 秒",.45,.1,1,.05],
	"sparse_warn":["稀疏预警 · 秒",1.6,.7,3,.1],
	"shoe":["E04 支路奖励",{8:"雨靴",4:"高跷鞋",9:"弹簧鞋"}],
	"fork":["E04 支路长度 · 米",5,3,9,1],
	"source":["单侧污源横偏 · 米",1.35,.6,1.8,.05],
	"stagger":["E12 双堆纵向错位 · 米",.6,0,1.5,.05],
	"dog_x":["犬路线横偏 · 米",.65,-1.3,1.3,.05],
	"dog_z":["犬脚步纵向微调 · 米",0,-.35,.35,.01],
	"order":["E11 先后顺序",{0:"狗 → 自行车",1:"自行车 → 狗"}],
	"late_dog":["E11 车先行时犬延迟 · 秒",1.8,0,5,.05],
	"dog_delay":["E11 犬延迟 · 秒",0,0,5,.05],
	"return_delay":["E13 犬延迟 · 秒",.9,0,5,.05],
	"bike_delay":["自行车延迟 · 秒",0,0,5,.05],
	"car_delay":["E08 汽车延迟 · 秒",0,0,5,.05],
	"twin_delay":["E12 汽车延迟 · 秒",2.25,0,6,.05],
	"relay_delay":["E14 汽车延迟 · 秒",2.7,0,6,.05],
}
const RELEVANT = {
	"start":[2,4,6,8,11,12,13,14],"trigger":[6,8,11,12,13,14],
	"approach":[BLOCKED,SPARSE],"bank":[BLOCKED,SPARSE],
	"block_n":[BLOCKED],"block_gap":[BLOCKED],"block_warn":[BLOCKED],
	"inside":[SPARSE],"lead":[SPARSE],"empty":[SPARSE],"drops":[SPARSE],
	"spacing":[SPARSE],"sparse_warn":[SPARSE],
	"shoe":[4],"fork":[4],"source":[2,6,11,14],"stagger":[12],
	"dog_x":[11,13],"dog_z":[11,13],"order":[11],"late_dog":[11],"dog_delay":[11],
	"return_delay":[13],"bike_delay":[6,11,13,14],"car_delay":[8],"twin_delay":[12],"relay_delay":[14]
}
var opt
var id
var sign_x
var center
var finish
var time = -1.
var sent = {}
var complete = false
var volley = []
var attack_at = 0.
var last_drop = 0.
var end_fork = 0
var banner

# Diagnostic provenance only. A mixed carrier remembers its last positive pickup.
var sources = {}
var deposits = {}
var transfers = {}
func pickup(c,patch,p):
	var name = str(c.stamp.get_method())
	var chain = patch.get("via","pile")
	if not chain.ends_with(">"+name):
		chain += ">"+name
	sources[c.get_instance_id()] = chain
	if not transfers.has(chain):
		transfers[chain] = p

func deposit(c,patch,p):
	var chain = sources.get(c.get_instance_id(),"")
	patch.via = chain
	if not deposits.has(chain):
		deposits[chain] = p

func configure(g,settings):
	opt = settings
	id = int(opt.id)
	sign_x = opt.mirror
	center = int(opt.start)
	finish = center+int(opt.exit)+1
	var c = g.cfg
	g.journal.mode = "practice"
	g.journal.run_seed = int(opt.seed)
	g.course.fixed_zone = int(opt.zone)
	c.width = 4
	c.practice_tiles = {}
	c.practice_pace = opt.pace
	c.road_car = 0
	c.sweeper_start = opt.chase
	if id==0:
		center = 1
	if id in [BLOCKED,SPARSE]:
		center = int(opt.approach)
		var dense = id==BLOCKED
		attack_at = 0. if dense else center-.5+opt.inside
		var x = sign_x*opt.bank*1.5
		if dense:
			var count = int(opt.block_n)
			var mid = center+ceili(1.+(count-1)*opt.block_gap)
			volley = g.flock.blockade(x,mid,count,opt.block_gap)
		else:
			for i in int(opt.drops):
				volley.append(Vector3(x,0,-center-opt.inside-opt.lead-i*(opt.empty+1.)))
		last_drop = -volley.back().z
		end_fork = maxi(center+5,ceili(last_drop+2.))
		for j in range(center,end_fork):
			c.practice_tiles[j] = g.road.FORK
		finish = end_fork+int(opt.exit)
	elif id in [0,4]:
		var first = -4 if id==0 else center
		var past = 1 if id==0 else center+int(opt.fork)
		for j in range(first,past):
			c.practice_tiles[j] = g.road.FORK
		finish = past+int(opt.exit)
	elif id in [8,14]:
		for j in range(center-2,center+3):
			c.practice_tiles[j] = g.road.JUNCTION
		finish += 2

func start(g):
	g.walker.crossing = 100000
	g.canine.next_dog = 100000
	g.car.next_at = 100000
	g.traffic.next_crossing = 100000
	g.single_bird.next_attack = 100000
	g.flock.next_at = 100000
	g.side = int(opt.leg)
	g.held = int(opt.item)
	var x = opt.x if id!=0 else sign_x*1.5+clampf(opt.x,-.16,.16)
	g.jump_center = Vector3(x,0,0)
	for i in 2:
		g.feet[i].position = g.keep_inside(g.jump_foot(g.jump_center,i))
	banner = Label.new()
	banner.position = Vector2(22,154)
	banner.size = Vector2(320,110)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	banner.add_theme_font_override("font",g.font)
	banner.add_theme_font_size_override("font_size",18)
	banner.add_theme_color_override("font_color",Color("fffce7"))
	banner.add_theme_color_override("font_outline_color",Color("142d43"))
	banner.add_theme_constant_override("outline_size",7)
	g.hud.add_child(banner)
	status()

var contact_left = 0.

func show_contact(label):
	status()
	banner.text += "\n"+label
	contact_left = 1.6

func status():
	var tip = "观察车辙如何变成犬印" if id==11 and opt.order else TASKS[id]
	if sent.has("aborted"):
		tip = "已接近岔口，取消迟到的封路"
	banner.text = "%s   ·   %s\n%s\nR 重试    F1 换组合    ·    练习不计分" % [TITLES[id],"已通过" if complete else "出口 %d 米"%finish,tip]

func populate(g,row,j):
	if j!=center:
		return
	if id==11 and opt.order:
		g.spawn_item(row,-sign_x*opt.source,2)
		return
	match id:
		2,6,14:
			g.spawn_item(row,-sign_x*opt.source,0)
		4:
			g.spawn_item(row,sign_x*1.5,int(opt.shoe)).position.z = -floorf(opt.fork*.5)
		11,13:
			g.spawn_item(row,sign_x*opt.dog_x,2).position.z = -1.1
		12:
			for i in [-1,1]:
				g.spawn_item(row,i*sign_x*g.car.TRACK,i+1).position.z = i*opt.stagger*.5

func due(key,delay):
	if sent.has(key) or time<delay:
		return false
	sent[key] = true
	return true

func frame_fork(g):
	# Keep the fork visible in the normal orthographic projection before committing.
	var until = center if id==BLOCKED else center+opt.inside+1.
	var look = 1.-smoothstep(until-1.,until+3.,-g.body.position.z)
	var view = g.get_viewport().get_visible_rect().size
	var width_limit = 21.9*view.y/view.x
	var size = minf(width_limit,13.3 if opt.zone==0 and id==BLOCKED else 12.2)
	g.cam.size = lerpf(g.cam.size,maxf(g.cam.size,size),look)
	var offset = 3.65 if id==BLOCKED else 4.1
	g.cam.position.z -= (g.cam.position.z-g.body.position.z-offset)*look

func tick(g,dt):
	if contact_left>0.:
		contact_left -= dt
		if contact_left<=0.:
			status()
	if not volley.is_empty():
		if id==BLOCKED and g.furthest>=center-4 and g.flock.scripted and g.flock.wave==0 and not sent.has("aborted"):
			# An unusually fast approach must not turn a committed choice into a trap.
			g.flock.cancel_pending()
			sent.aborted = true
			status()
		if g.distance<attack_at:
			return
		if not sent.has("flock"):
			sent.flock = true
			var dense = id==BLOCKED
			g.flock.fork_wave(volley,sign_x*opt.bank,opt.block_warn if dense else opt.sparse_warn,0. if dense else opt.spacing)
		time = maxf(time,0.)
	if time<0:
		if g.furthest<opt.trigger:
			return
		time = 0.
	if id in [6,11,13,14] and due("bike",opt.bike_delay):
		g.traffic.direction = -sign_x
		for row in g.rows:
			if -row.position.z==center:
				g.traffic.build(row)
				break
	var dog_time = opt.return_delay if id==13 else (opt.late_dog if opt.order else opt.dog_delay)
	if id in [11,13] and due("dog",dog_time):
		g.canine.dog_dir = 0
		g.canine.dog_x = opt.dog_x*sign_x
		g.canine.next_dog = center+.7+opt.dog_z-6.
		g.canine.tick(0.,true)
		if sign_x<0:
			g.canine.dog_pair = 1-g.canine.dog_pair
		g.canine.dog_trail = INF
	if id in [8,12,14] and due("car",{8:opt.car_delay,12:opt.twin_delay,14:opt.relay_delay}[id]):
		g.car.build(sign_x if id==8 else 0,center,false)
	time += dt
	if not complete and g.distance>=finish and not g.fall.active() and not g.recovery.active and not g.recoil.active:
		complete = true
		status()
