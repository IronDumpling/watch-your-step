extends RefCounted

const TYPES = [4,8,9]
const NAMES = {0:"光脚",4:"高跷鞋",7:"运动鞋",8:"雨靴",9:"弹簧鞋",10:"拖鞋"}
const COLORS = {4:"ef334e",7:"fa4936",8:"2dc681",9:"8d54fa",10:"16b4ec"}
const WEAR = {4:"heels",7:"runners",8:"boots",9:"spring",10:"slides"}
var game
var kind = 0
var remaining = 0
var saved_hits = 0
var bare = []
var carriers = []
var models = []
var lift = 0.0
var lift_from = 0.0
var lift_to = 0.0
var lift_elapsed = 0.0
var lift_duration = .1
var stilts = []

func setup(root):
	game = root
	for f in game.feet:
		var skin = game.group(f,Vector3.ZERO)
		game.hero.soles.append(skin)
		var pad = game.hero.solid(skin,Vector3(0,.079,.023),Vector3(.26,.158,.366),.065,"ffb27e")
		for j in 4:
			game.part(skin,Vector3((j-1.5)*.061,.064,-.166),Vector3(.073,.104,.11),"ffb27e",1)
		bare.append(game.ground.carrier(game.ground.sole,Vector2(.26,.42),int(game.cfg.foot_loss),pad))

func capacity():
	return int(game.cfg[WEAR[kind]]) if kind else 0

func bonus():
	if kind==4:
		return game.cfg.stilt_bonus
	return game.cfg.jump_bonus if kind==9 else 0.0

func set_lift(value,duration):
	lift_from = lift
	lift_to = value
	lift_elapsed = 0.0
	lift_duration = duration

func height_after(seconds):
	return lerpf(lift_from,lift_to,smoothstep(0,lift_duration,lift_elapsed+seconds))

func advance(dt):
	lift_elapsed = minf(lift_duration,lift_elapsed+dt)
	lift = height_after(0)*(1.-game.fall.weight)
	for pair in stilts:
		pair[0].scale.y = maxf(.001,lift)
		pair[1].position.y = lift

func build_stilt(shoe,sole):
	sole.scale = Vector3(.28,.09,.37)
	sole.material_override = game.paint("8b2038")
	var post = game.group(shoe,Vector3.ZERO)
	var upper = game.group(shoe,Vector3.ZERO)
	stilts.append([post,upper])
	game.part(post,Vector3(0,.52,.085),Vector3(.115,.96,.115),"bc183d")
	game.part(post,Vector3(0,.54,.02),Vector3(.045,.84,.025),"ff7984")
	for y in [.15,.77]:
		game.part(post,Vector3(0,y,.085),Vector3(.17,.075,.16),"ffc238")
	game.part(upper,Vector3(0,.067,.035),Vector3(.32,.18,.42),COLORS[4]).rotation.x = -.22
	game.part(upper,Vector3(0,.04,-.22),Vector3(.35,.19,.38),COLORS[4],1)
	game.part(upper,Vector3(0,.21,.07),Vector3(.335,.10,.29),"b7193c")
	game.part(upper,Vector3(0,.21,-.088),Vector3(.105,.092,.05),"ffe575")
	post.scale.y = maxf(.001,lift)
	upper.position.y = lift

func effect():
	if kind==4:
		return "增高长步"
	if kind==8:
		return "额外防污 ×%d"%saved_hits
	return "双脚弹跳" if kind==9 else "注意脚下"

func equip(k):
	if k not in TYPES:
		return ""
	var same = kind==k
	if not same:
		game.hud.change_shoe(kind,false)
		discard(false,true)
		kind = k
		if k==4:
			set_lift(game.cfg.stilt_lift,game.cfg.stilt_rise)
		for i in 2:
			bare[i].stain.get_parent().hide()
			var shoe = game.group(game.feet[i],Vector3.ZERO)
			models.append(shoe)
			var color = COLORS[k]
			var sole = game.part(shoe,Vector3(0,.045,0),Vector3(.31,.08,.5),"fff4d5")
			if k==4:
				build_stilt(shoe,sole)
			elif k==10:
				sole.material_override = game.paint(color)
				game.part(shoe,Vector3(0,.116,0),Vector3(.26,.09,.44),"ffb880",1)
				game.part(shoe,Vector3(0,.15,-.04),Vector3(.31,.08,.15),color)
			else:
				var h = .29 if k==9 else .16
				game.part(shoe,Vector3(0,h,0),Vector3(.31,.19,.5),color)
				if k==8:
					game.part(shoe,Vector3(0,.31,.08),Vector3(.3,.31,.29),color)
					game.part(shoe,Vector3(0,.46,.08),Vector3(.32,.06,.31),"ffe244")
				if k==9:
					for j in 2:
						game.part(shoe,Vector3(0,.11+j*.069,0),Vector3(.25,.32,.25),"abc6e6",3)
				if k==7:
					game.part(shoe,Vector3(0,.25,-.09),Vector3(.29,.04,.09),"fff9e7")
			carriers.append(game.ground.carrier(game.ground.sole,Vector2(.3,.49),int(game.cfg.foot_loss),sole))
	remaining = capacity()
	saved_hits = int(game.cfg.boot_hits) if k==8 else 0
	return NAMES[k]+(" · 耐久已补满" if same else " · "+effect())

func discard(toss,replacing=false):
	game.balance.last_jump_x = 0.
	if kind and not replacing:
		game.hud.change_shoe(kind,true)
	if kind==4:
		set_lift(0,game.cfg.stilt_drop)
		if not replacing:
			for i in stilts.size():
				var upper = stilts[i][1]
				upper.reparent(game)
				var piece = game.create_tween()
				piece.tween_method(fling.bind(upper,upper.position,1-i*2),0.0,1.0,.42)
				piece.tween_callback(upper.queue_free)
		stilts.clear()
		if not replacing:
			game.sound.play("snap")
			toss = true
	for i in models.size():
		var model = models[i]
		if toss:
			model.reparent(game)
			var start = model.position
			var tween = game.create_tween()
			tween.tween_method(fling.bind(model,start,i*2-1),0.0,1.0,.56)
			tween.tween_callback(model.queue_free)
		else:
			model.hide()
			model.queue_free()
		bare[i].stain.get_parent().show()
	kind = 0
	remaining = 0
	saved_hits = 0
	carriers.clear()
	models.clear()

func fling(t,model,start,side):
	model.position = start+Vector3(side*1.6*t,3.8*t*(1-t),.45*t)
	model.rotation.z = -side*t*TAU
	model.scale = Vector3.ONE*maxf(.01,1.0-t*t*t)

func land(side,p,raised=false,both=false,event=0,standing=false,spent=false):
	var contacts = carriers if kind else bare
	var reason = ""
	var dirty_side = side
	if raised:
		pass # The landing is on an elevated target, clear of any deposit underneath.
	elif kind==9 or both:
		# Both soles transfer independently, but a jump only costs one durability.
		for i in 2:
			var hit = game.ground.touch(contacts[i],game.jump_foot(p,i),event)
			if hit!="" and not (standing and event>0 and game.fall.motion.contacted.has(contacts[i].last_source)):
				reason = hit
				dirty_side = i
	else:
		reason = game.ground.touch(contacts[side],p,event)
	if spent:
		return true
	if reason!="":
		game.hero.soiled(dirty_side)
		game.sound.play("splat")
	if not kind:
		if reason!="":
			game.damage(reason)
		return reason!=""
	if not standing:
		remaining -= 1
	if reason!="":
		if saved_hits>0:
			saved_hits -= 1
			game.feedback = "雨靴挡住了污物"
		else:
			game.feedback = NAMES[kind]+"踩脏了！已脱鞋"
			discard(true)
		game.feedback_time = 1.25
	if kind and remaining<=0:
		game.feedback = NAMES[kind]+"已磨损，恢复光脚"
		game.feedback_time = 1.25
		discard(false)
	return reason!=""
