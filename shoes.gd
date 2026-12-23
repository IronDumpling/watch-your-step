extends RefCounted

const TYPES = [4,7,8,9,10]
const NAMES = {0:"光脚",4:"高跟鞋",7:"运动鞋",8:"雨靴",9:"弹簧鞋",10:"拖鞋"}
const COLORS = {4:"ffb21e",7:"fa4936",8:"2dc681",9:"8d54fa",10:"16b4ec"}
const WEAR = {4:"heels",7:"runners",8:"boots",9:"spring",10:"slides"}
var game
var kind = 0
var remaining = 0
var saved_hits = 0
var bare = []
var carriers = []
var models = []

func setup(root):
	game = root
	for f in game.feet:
		var skin = game.group(f,Vector3.ZERO)
		var pad = game.part(skin,Vector3(0,.082,0),Vector3(.26,.16,.41),"ffb880",1)
		for j in 4:
			game.part(skin,Vector3((j-1.5)*.059,.064,-.176),Vector3(.065,.095,.105),"ffb880",1)
		bare.append(game.ground.carrier(game.ground.sole,Vector2(.26,.42),int(game.cfg.foot_loss),pad))

func capacity():
	return int(game.cfg[WEAR[kind]]) if kind else 0

func bonus():
	if kind==4:
		return game.cfg.bonus
	return game.cfg.jump_bonus if kind==9 else 0.0

func charge_time():
	return game.cfg.time+(game.cfg.runner_time if kind==7 else 0.0)

func turn_angle():
	return minf(87,game.cfg.angle+(game.cfg.slide_angle if kind==10 else 0.0))

func effect():
	match kind:
		4: return "步幅 +%.2f 米"%bonus()
		7: return "蓄力 +%.2f 秒"%game.cfg.runner_time
		8: return "额外防污 ×%d"%saved_hits
		9: return "弹跳 +%.2f 米"%bonus()
		10: return "转向 %.0f°"%turn_angle()
	return "注意脚下"

func equip(k):
	var same = kind==k
	if not same:
		discard(false)
		kind = k
		for i in 2:
			bare[i].stain.get_parent().hide()
			var shoe = game.group(game.feet[i],Vector3.ZERO)
			models.append(shoe)
			var color = COLORS[k]
			var sole = game.part(shoe,Vector3(0,.045,0),Vector3(.31,.08,.5),"fff4d5")
			if k==4:
				sole.scale.z = .24
				sole.position.z = -.13
				game.part(shoe,Vector3(0,.10,.18),Vector3(.085,.2,.08),"773125")
				game.part(shoe,Vector3(0,.16,0),Vector3(.30,.16,.49),color).rotation.x = -.33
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

func discard(toss):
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

func land(side,p):
	var c = carriers[side] if kind else bare[side]
	var reason = game.ground.touch(c,p)
	if not kind:
		if reason!="":
			game.damage(reason)
		return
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
