extends SceneTree
const LAB = preload("res://scripts/world/encounter.gd")
var errors = 0
var total = 0
var brief = false
func _initialize():
	run.call_deferred()

func fixture(settings):
	set_meta("play_now",true)
	set_meta("practice",settings)
	var g = load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	g.journal.replay = true # Supply launch angles only. All simulation remains live.
	return g

func advance(g,seconds):
	while seconds>.000001 and not g.dead:
		var dt = minf(seconds,1./30.)
		g.advance(dt)
		seconds -= dt

func stride_to(g,v):
	if v.length()>g.reach()+.001 or v.length()<g.cfg.min_step or absf(atan2(v.x,-v.z))>deg_to_rad(g.cfg.angle):
		return false
	var low = 0.
	var high = 1.
	for i in 20:
		var mid = (low+high)*.5
		if g.panel.curve(mid,g.cfg)<inverse_lerp(g.cfg.min_step,g.reach(),v.length()):
			low = mid
		else:
			high = mid
	g.stride_input(true)
	advance(g,high*g.stride.charge_duration(g))
	g.journal.angles = [atan2(v.x,-v.z)]
	g.stride_input(false)
	advance(g,g.stride_duration()+.002)
	return true

func thread_tires(g,side):
	# Wait on the outside, cross one track and walk between the two dirty tires.
	var route = [[.11,1.],[.74,2.],[.98,3.],[1.05,3.85],[.27,4.7],[.265,5.22],[.0,6.55],[.16,7.65]]
	for j in 7:
		route.append([-.16 if j%2==0 else .16,8.75+j*1.1])
	for p in route:
		if p[1]==4.7:
			advance(g,maxf(0.,5.4-g.encounter.time))
		var v = Vector3(side*p[0],0,-p[1])-g.feet[1-g.side].position
		if not stride_to(g,v) or g.dead or g.movers.contacts or g.fall.active() or g.recovery.active or absf(g.distance-p[1])>.005:
			print("THREAD fail ",p," ",g.end_reason," ",g.distance," ",g.movers.contacts," ",g.balance.last)
			return false
	return g.encounter.complete and g.sweeper.gap>0 and not g.journal.stats.hurt

func walk_fork(g,mirror,attacked):
	var e = g.encounter
	var lane = mirror*e.opt.bank*(1. if attacked else -1.)
	var points = []
	for d in range(1,e.center+1):
		points.append(float(d))
	var last = float(e.center)
	if attacked:
		for p in e.volley:
			var near = -p.z-.65
			var n = ceili((near-last)/1.25)
			for i in range(1,n+1):
				points.append(lerpf(last,near,float(i)/n))
			last = -p.z+.65
			points.append(last)
	while last<e.finish+1:
		last+=1.
		points.append(last)
	var first_dirty = -1.
	var got_trigger = false
	for d in points:
		if attacked and d>-e.volley[0].z and g.distance < -e.volley[0].z:
			advance(g,maxf(0.,e.opt.sparse_warn+g.cfg.fall+.03-g.flock.age))
		var base = g.feet[1-g.side].position
		var x = lerpf(e.opt.x,1.46*lane,minf(1.,d/(e.center-1)))+(.15 if g.side else -.15)
		x = clampf(x,-1.48,1.48)
		if d>=e.center-1:
			x = 1.46*lane
		if not stride_to(g,Vector3(x,0,-d)-base):
			return "reach "+str(d)
		if not g.ground.patches.is_empty() and first_dirty<0:
			first_dirty = g.distance
		if g.flock.active:
			if g.distance<e.attack_at:
				return "early volley"
			got_trigger = true
		if g.dead or g.movers.contacts or g.recovery.active or g.fall.active() or absf(g.distance-d)>.02 or g.journal.stats.hurt:
			return str(d," landed ",g.distance," ",g.end_reason," ",g.balance.last.get("risk",0))
	if first_dirty<0 or not got_trigger or (e.id==LAB.BLOCKED and first_dirty>e.center-3):
		return "timing "+str(first_dirty)
	if not e.complete or g.sweeper.gap<=0 or g.shoes.kind or g.journal.stats.use:
		return "exit"
	return ""

func walk(g,side,bonus):
	var e = g.encounter
	var dx = {0:side*1.5,2:side*.5,4:side*(1.5 if bonus else -1.5),6:-side*.35,8:0.,11:-side*1.1,12:1.46*side,13:-side*1.1,14:1.46*side}[e.id]
	if e.id==11 and e.opt.order:
		dx = -.6*side
	var d = 0.
	var path = []
	var held = false
	while d<e.finish+1:
		var base = g.feet[1-g.side].position
		d += 1. if d<4 else (1.35 if d>5 and d<6 else 1.1)
		var x = lerpf(e.opt.x,dx,minf(1.,d/5.)) + (.16 if g.side else -.16)
		if e.id==0:
			x = side*clampf(side*g.jump_foot(g.jump_center,g.side).x,1.34,1.48)
		elif e.id==4 and d>=5:
			x = clampf(dx+(.15 if g.side else -.15),-1.49,1.49)
		else:
			x = clampf(x,-1.48,1.48)
		if e.id==14 and d>4 and not held:
			advance(g,maxf(0.,3.65-e.time))
			held = true
		if e.id==8 and d>3 and not held:
			advance(g,maxf(0.,4.5-e.time))
			held = true
		var v = Vector3(x,0,-d)-base
		if not stride_to(g,v):
			return "reach "+str(v)
		path.append([snappedf(g.distance,.01),snappedf(g.feet[1-g.side].position.x,.01)])
		if g.dead or g.movers.contacts or g.fall.active() or g.recovery.active or g.journal.stats.hurt or absf(g.distance-d)>.02:
			return str(g.end_reason," ",g.balance.last.get("risk",0)," ",g.distance," contacts ",g.movers.contacts," ",path)
		if bonus and g.shoes.kind==8:
			held = true
		if not bonus and (g.shoes.kind or g.journal.stats.use):
			return "not barefoot"
	if bonus and not held:
		return "reward missed"
	if not e.complete or not g.sweeper.vehicle or g.sweeper.gap<=0:
		return "exit"
	return ""

func run():
	if "--simulation" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(1)
		return
	brief = "--brief" in OS.get_cmdline_user_args()
	for id in LAB.TITLES:
		if id<0 or id==LAB.SERIES:continue # Continuous routes have a dedicated integration suite.
		var args = OS.get_cmdline_user_args()
		if "--part" in args and str(id) not in args:continue
		for mirror in [1,-1]:
			if id==12:
				var mid = fixture({"id":12,"mirror":mirror,"leg":0 if mirror==1 else 1})
				if not thread_tires(mid,mirror):errors+=1
				mid.free()
				total+=1
				if "--thread" in args:continue
			for leg in ([0] if brief else [0,1]):
				for trial in ([[0.,1.,5.]] if brief else [[0.,1.,5.],[.32,1.25,3.],[-.32,.9,7.]]):
					for bonus in ([false,true] if id in [4,11,LAB.SPARSE] else [false]):
						var g = fixture({"id":id,"drops":4 if "--four" in args else 3,"mirror":mirror,"leg":leg,"order":int(id==11 and bonus),"x":mirror*trial[0],"pace":trial[1]})
						g.cfg.sweeper_gap = trial[2]
						var result = walk_fork(g,mirror,bonus) if id in [LAB.BLOCKED,LAB.SPARSE] else walk(g,mirror,bonus and id==4)
						total += 1
						if result!="":
							errors+=1
							print("FAIL ",id," ",mirror," ",leg," ",trial," ",bonus," ",result)
						elif brief:
							print("PASS ",id," ",mirror," ",g.encounter.deposits)
						g.free()
						await process_frame
		print("checked ",LAB.TITLES[id]," ",total," errors ",errors)
	print("RESULT ",total," errors ",errors)
	quit(1 if errors else 0)
