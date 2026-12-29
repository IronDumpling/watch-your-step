extends RefCounted

# All positions are in road space. Path callbacks take future simulation seconds.
var wallet_path = "user://wardrobe.cfg"
var game
var fx = preload("res://mover_fx.gd").new()
var actors = []
var controllers = []
var electric_dt = 0.0
var balance = 0
var earned = 0
var pending = []
var previous_body
var previous_floor
var previous_phase
var raised_this_step = false

func setup(root):
	game = root
	fx.game = root
	var file = ConfigFile.new()
	if game.journal.mode in ["human","custom"] and file.load(wallet_path)==OK:
		balance = maxi(0,int(file.get_value("wallet","tokens",0)))

# A custom controller owns animation and contact sampling. Automatic movers
# use their forecast as the actual movement law, including EMP time.
func add_controller(controller,electric=false):
	controllers.append([controller,electric])

func register(node,label,radius,bottom,top,path:Callable,options={}):
	var a = {"node":node,"label":label,"radius":radius,"bottom":bottom,"top":top,
		"path":path,"before":node.position,"paid":false,"interrupt":options.get("interrupt",Callable()),"marker":null,
		"automatic":options.get("automatic",true),"electric":options.get("electric",false),"air":options.get("air",false),
		"half_length":options.get("half_length",0.0),"carrier":null,"sample":null}
	# Feet and wheels can supply their own contact pattern. Otherwise sample the base.
	if not options.get("custom_contacts",false):
		a.carrier = game.ground.carrier(game.ground.sole,Vector2(.27,.46),int(game.cfg.foot_loss))
	if a.electric:
		fx.device(node,Vector3.UP*(top+.045))
	actors.append(a)
	return a

func wallet_total():
	# Non-standard runs preview gains without writing to the player's wallet.
	return balance if game.journal.mode=="human" else balance+earned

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

func on_landing_path(a):
	var duration = game.cfg.jump_time if game.shoes.kind==9 else game.cfg.swing
	var remaining = duration*(1.0-maxf(0,game.swing))
	var time = remaining-minf(remaining,game.slow_left)*(1-game.cfg.slow)
	var q = future(a,time)
	return q.y+a.bottom<=.08 and inside(a,game.target-q)

func landing(p,after=0.0,claim=false):
	var raised = claim and raised_this_step
	if claim:
		raised_this_step = false
	for a in actors.duplicate() if claim else actors:
		var q = future(a,after) if after>0 else a.node.position
		if q.y+a.bottom>.08 or not inside(a,p-q):
			continue
		raised = true
		if claim:
			resolve_contact(a,p)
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

func jump_overlaps(a,y,phase):
	var low = game.jump_height(phase)
	var high = .9+low-.13*sin(PI*phase)+1.45
	return (not a.air or low>=.1) and high>=y+a.bottom and low<=y+a.top

func collide():
	var jumping = game.shoes.kind==9 and previous_phase>=0
	var floor_now = minf(game.feet[0].position.y,game.feet[1].position.y)
	for a in actors.duplicate():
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
			var hit = offset.y+y+1.45>=y+a.bottom and lerpf(previous_floor,floor_now,t)<=y+a.top
			if jumping:
				hit = jump_overlaps(a,y,lerpf(previous_phase,game.swing,t))
			if hit:
				# Removing a moving platform early must not expose a planned
				# landing to the deposit underneath it.
				var contact_point = a.before.lerp(a.node.position,t)
				if game.swing>=0 and not a.air and on_landing_path(a):
					raised_this_step = true
					contact_point = game.target
				resolve_contact(a,contact_point)
				break

func resolve_contact(a,point):
	if a.paid:
		return
	collect(a,game.cam.unproject_position(point))
	launch(a)

func launch(a):
	actors.erase(a)
	if a.marker:
		a.marker.hide()
	if a.interrupt.is_valid():
		a.interrupt.call()
	game.departing = game.departing.filter(func(entry):return entry.node!=a.node)
	game.radar.reset()
	fx.launch(a)

func collect(a,origin=null):
	if a.paid:
		return
	a.paid = true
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
	if origin!=null:
		game.hud.fly_coin(origin)
	pending.append([a.label,prize if prize>=0 else game.VACUUM,origin])

func payout():
	# Never change the footwear or launch origin during a stride.
	if game.swing>=0:
		return
	for entry in pending:
		game.reward(entry[1],entry[2])
		game.feedback = entry[0]+" · "+game.feedback
	pending.clear()
