extends RefCounted

var game
var bonus_pool = preload("res://scripts/world/course.gd").new()

func setup(root):
	game = root
	bonus_pool.rng.seed = game.journal.run_seed+3

func collision_prize(d,basic=false,label="",defer_tool=false):
	if game.encounter and game.encounter.opt.prize_d>0:
		d = maxf(d,game.encounter.opt.prize_d)
	var slots = game.course.intro_slots
	var ready = game.course.fixed_zone>=0 or (slots.size()==2 and d>=slots[1]+game.cfg.heart_spacing)
	var prize = bonus_pool.reward(game.cfg,d,basic,label,ready)
	if not defer_tool and prize in bonus_pool.TOOL_IDS:
		game.course.latest_tool = maxf(game.course.latest_tool,d)
	return game.health.resolve(prize,d,game.cfg)

func road_pickup(kind):
	game.record("award","road_"+str(kind))
	# A road offer counts against collision cooldowns only if actually collected.
	if kind in [3,11]:
		bonus_pool.last_heart = maxf(bonus_pool.last_heart,game.distance)
	elif kind in game.shoes.TYPES:
		bonus_pool.last_shoe = maxf(bonus_pool.last_shoe,game.distance)

func spawn_item(row,x,k,pellets=false,portion=0):
	k = game.health.resolve(k,-row.position.z,game.cfg)
	game.record("spawn","%d %.5f %.5f"%[k,x,-row.position.z])
	var n = game.group(row,Vector3(x,0,0))
	n.set_meta("kind",k)
	if pellets:
		# One deposit per cluster. Its real diameter also drives suction and markers.
		var diameter = game.cfg.hare_diameter if portion>0 else 1.
		game.ground.register(n,portion if portion>0 else int(game.cfg.hare_load),Vector2.ONE*diameter,"踩到了野兔粪堆",Color("583322"),true)
		n.set_meta("pellets",true)
	elif k<3:
		n.scale = Vector3(1.20,1,1.20)
		game.ground.pile(n,k)
	else:
		game.objects.append(n)
	if k==2:
		for i in range(5):
			game.part(n,Vector3(cos(i*2.5)*.21,.045,sin(i*2.5)*.21),Vector3(.47,.12,.43),"fffefa",1)
		game.part(n,Vector3(0,.09,0),Vector3(.35,.12,.33),"575746",1)
	elif pellets:
		if portion>0:
			game.art.scatter(n,game.cfg.hare_diameter,int(game.cfg.hare_grains))
		else:
			game.art.pellets(n)
	elif k<2:
		for i in range(3):
			var w = .83-i*.2
			game.part(n,Vector3(.065*i,.14+i*.16,0),Vector3(w,.35,w),"81442c" if k==0 else "513128",1 if k==0 else 2)
	elif k==3:
		game.heart_pickup(n)
	else:
		var c = game.shoes.COLORS.get(k,{5:game.PURPLE,6:"0ed9ef",11:game.GOLD,12:"38cfff",13:"00c887"}.get(k,game.GOLD))
		game.part(n,Vector3(0,.04,0),Vector3(.99,.25,.99),c,3)
		var sprite = Sprite3D.new()
		n.add_child(sprite)
		sprite.texture = game.hud.items[k]
		sprite.pixel_size = .0072
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.position.y = .55
	if game.course.environment(-row.position.z)==0:
		var shadow = game.cfg.hare_diameter if portion>0 else 1.
		game.park.shade(n,1.1*shadow,shadow)
	return n

func reward(k,screen_origin=null,strike=false):
	game.record("pickup",k)
	var animate = screen_origin!=null
	game.feedback = ""
	if k==11:
		game.health.expand()
		game.sound.play("get")
		game.blink("ffc43d")
		game.record("expand",game.health.capacity)
	elif k==3:
		var before = game.health.hp
		game.change_lives(int(game.cfg.extra))
		animate = animate and game.health.hp>before
		if game.health.hp==before:
			game.feedback = "红心已满"
	elif k in game.shoes.TYPES:
		game.shoes.equip(k)
		if k==9:
			game.jump_center = Vector3(game.body.position.x,0,game.body.position.z)
			game.gathering = .19
	else:
		if game.held:
			game.record("unused_swap",game.held)
			game.hud.release_item(game.held,game.hud.ACTIVE_SLOT,"swap")
		game.held = k
	if animate:
		game.hud.fly_item(k,screen_origin,strike)
	if k not in [3,11]:
		game.sound.play("get")
	game.feedback_time = 1.3 if game.feedback!="" else 0
