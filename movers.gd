extends RefCounted

# All positions are in road space. Path callbacks take future simulation seconds.
var wallet_path = "user://wardrobe.cfg"
var game
var actors = []
var controllers = []
var electric_dt = 0.0
var balance = 0
var earned = 0
var pending = []
var previous_body
var previous_floor
var previous_phase

func setup(root):
	game = root
	var file = ConfigFile.new()
	if game.journal.mode=="human" and file.load(wallet_path)==OK:
		balance = maxi(0,int(file.get_value("wallet","tokens",0)))

# A custom controller owns animation and contact sampling. Automatic movers
# use their forecast as the actual movement law, including EMP time.
func add_controller(controller,electric=false):
	controllers.append([controller,electric])

func register(node,label,radius,bottom,top,path:Callable,options={}):
	var a = {"node":node,"label":label,"radius":radius,"bottom":bottom,"top":top,
		"path":path,"before":node.position,"paid":false,"marker":options.get("marker"),
		"automatic":options.get("automatic",true),"electric":options.get("electric",false),"air":options.get("air",false),
		"half_length":options.get("half_length",0.0),"carrier":null,"sample":null}
	# Feet and wheels can supply their own contact pattern. Otherwise sample the base.
	if not options.get("custom_contacts",false):
		a.carrier = game.ground.carrier(game.ground.sole,Vector2(.27,.46),int(game.cfg.foot_loss))
	actors.append(a)
	return a

func outbound(t,node,velocity):
	return node.position+velocity*t

func depart(node,velocity):
	for a in actors:
		if a.node==node:
			a.path = outbound.bind(node,velocity)
			return

func remove(node):
	for a in actors:
		if a.node==node:
			actors.erase(a)
			return

func advance_clock(delta,dt):
	var frozen = minf(delta,game.stop_left)
	game.stop_left -= frozen
	electric_dt = delta-frozen-maxf(0,minf(delta,game.slow_left)-frozen)*(1-game.cfg.slow)
	for a in actors:
		if a.automatic:
			a.node.position = a.path.call(electric_dt if a.electric else dt)
	for entry in controllers:
		entry[0].tick(electric_dt if entry[1] else dt)

func delay():
	return game.stop_left-minf(game.stop_left,game.slow_left)*(1-game.cfg.slow)

func future(a,t):
	return a.path.call(maxf(0,t-delay()) if a.electric else t)

func begin_frame():
	actors = actors.filter(func(a):return is_instance_valid(a.node) and not a.node.is_queued_for_deletion())
	previous_body = game.body.position
	previous_floor = minf(game.feet[0].position.y,game.feet[1].position.y)
	previous_phase = game.swing
	for a in actors:
		a.before = a.node.position

func inside(a,offset):
	var z = maxf(0,absf(offset.z)-a.half_length)
	return offset.x*offset.x+z*z<=a.radius*a.radius

func landing(p,after=0.0,claim=false):
	var raised = false
	for a in actors:
		var q = future(a,after) if after>0 else a.node.position
		if q.y+a.bottom>.08 or not inside(a,p-q):
			continue
		raised = true
		if claim:
			collect(a)
	return raised

func touch(carrier,p):
	return game.ground.touch(carrier,p)

func trace(a):
	if not a.carrier:
		return
	var steps = maxi(1,ceili(a.before.distance_to(a.node.position)/.14))
	for i in range(1,steps+1):
		var p = a.before.lerp(a.node.position,float(i)/steps)
		if p.y+a.bottom>.05:
			a.sample = null
		elif a.sample==null or a.sample.distance_to(p)>=.35:
			touch(a.carrier,p)
			a.sample = p

func collide():
	var jumping = game.shoes.kind==9 and previous_phase>=0
	var floor_now = minf(game.feet[0].position.y,game.feet[1].position.y)
	for a in actors:
		trace(a)
		if a.paid or (a.air and not jumping):
			continue
		var start = previous_body-a.before
		var end = game.body.position-a.node.position
		var steps = maxi(1,ceili(start.distance_to(end)/.09))
		if jumping:
			steps = maxi(steps,ceili((game.swing-previous_phase)*20))
		for i in range(steps+1):
			var t = float(i)/steps
			var offset = start.lerp(end,t)
			if not inside(a,offset):
				continue
			var y = lerpf(a.before.y,a.node.position.y,t)
			var low = lerpf(previous_floor,floor_now,t)
			var high = offset.y+y+1.45
			if jumping:
				var phase = lerpf(previous_phase,game.swing,t)
				low = game.jump_height(phase)
				high = .9+low-.13*sin(PI*phase)+1.45
			if a.air and low<.1:
				continue
			if high>=y+a.bottom and low<=y+a.top:
				collect(a)
				break

func collect(a):
	if a.paid:
		return
	a.paid = true
	if a.marker:
		a.marker.hide()
	earned += 1
	game.record("token",earned)
	if game.journal.mode=="human":
		balance += 1
		var file = ConfigFile.new()
		file.set_value("wallet","tokens",balance)
		if file.save(wallet_path)!=OK:
			push_warning("装扮代币保存失败")
	var d = game.distance
	var prize = game.health.resolve(game.bonus_pool.reward(game.cfg,d),d,game.cfg)
	pending.append([a.label,prize if prize>=0 else game.VACUUM])

func payout():
	# Never change the footwear or launch origin during a stride.
	if game.swing>=0:
		return
	for entry in pending:
		game.reward(entry[1])
		game.feedback = entry[0]+" · 代币 +1  "+game.feedback
	pending.clear()
