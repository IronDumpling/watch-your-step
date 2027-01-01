extends Control

const INK = Color("122c41f5")
const WHITE = Color("fffdf3")
const MUTED = Color("b3cdd9")
const MINT = Color("25e2bc")
const GOLD = Color("ffc43d")
const VIOLET = Color("d6aaff")
var game
const ACTIVES = {5:"闹钟",6:"吸尘器",12:"EMP",13:"粪便探测器"}
var items = {}
var heart
var coin

func setup(root):
	game = root
	if game.cfg.hit_reteach==0 and FileAccess.file_exists(LESSON_PATH):
		lessons.load(LESSON_PATH)
		for key in lessons.get_section_keys("seen") if lessons.has_section("seen") else []:
			learned[key] = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heart = game.heart_shape()
	coin = svg_icon("""
<circle cx="64" cy="66" r="59" fill="#a85711"/>
<circle cx="64" cy="60" r="55" fill="#ffbf20" stroke="#fff490" stroke-width="6"/>
<circle cx="64" cy="60" r="40" fill="#ff9910" stroke="#d7780b" stroke-width="5"/>
<path fill="#ffe852" d="M64 22L76 46L103 50L83 69L88 96L64 83L40 96L45 69L25 50L52 46Z"/>
<path fill="#fffdd2" d="M34 9L39 22L52 27L39 32L34 45L29 32L16 27L29 22Z"/>
""")
	items[3] = svg_icon("""
<path fill="#ff385a" stroke="#9f233c" stroke-width="6" d="M64 112 L15 61 C-9 28 30 -4 64 29 C98 -4 137 28 113 61Z"/>
<path stroke="#ffdfda" stroke-width="7" stroke-linecap="round" fill="none" d="M23 44 Q22 30 36 29"/>
""")
	items[5] = make_alarm()
	items[13] = svg_icon("""
<circle cx="64" cy="64" r="56" fill="#0b4345" stroke="#23edab" stroke-width="8"/>
<circle cx="64" cy="64" r="35" fill="none" stroke="#28ad89" stroke-width="4"/>
<path d="M64 64L64 13A51 51 0 0 1 108 39Z" fill="#1dd790"/>
<path d="M64 64L103 30" stroke="#edffe6" stroke-width="6"/>
<circle cx="40" cy="48" r="9" fill="#ffb023"/>
<circle cx="81" cy="85" r="8" fill="#ffdd62"/>
<circle cx="64" cy="64" r="6" fill="white"/>
""")
	items[11] = svg_icon("""
<path fill="#253747" stroke="#ffcb44" stroke-width="12" d="M64 112 L15 61 C-9 28 30 -4 64 29 C98 -4 137 28 113 61Z"/>
<path stroke="#fff4ad" stroke-width="10" d="M44 59H84M64 39V79"/>
""")
	items[12] = svg_icon("""
<circle cx="64" cy="64" r="59" fill="#194577" stroke="#61ecff" stroke-width="7"/>
<path d="M36 30Q4 64 36 98M92 30Q124 64 92 98" stroke="#77fdff" stroke-width="8" fill="none"/>
<path fill="#ffdf51" d="M67 12L34 72H60L50 116L94 52H69L83 12Z"/>
""")
	items[7] = svg_icon("""
<path fill="#ff4d36" stroke="#632d30" stroke-width="6" d="M10 47L27 54L51 40L83 67Q117 69 120 91L109 102H11Z"/>
<path stroke="#fffbe9" stroke-width="10" d="M12 92H113 M44 64L60 50 M59 74L74 60"/>
""")
	items[8] = svg_icon("""
<path fill="#30d98e" stroke="#164739" stroke-width="6" d="M22 19H76V68Q116 69 117 100H19Z"/>
<path stroke="#ffdd44" stroke-width="12" d="M19 27H79 M18 102H116"/>
<path stroke="white" stroke-width="6" d="M35 43V70"/>
""")
	items[9] = svg_icon("""
<path fill="#a55bfb" stroke="#40297b" stroke-width="6" d="M14 19L37 29L51 17L82 43Q115 42 119 65H12Z"/>
<path stroke="#43359e" fill="none" stroke-width="9" d="M28 67L96 79L28 92L96 103 M12 109H117"/>
<path stroke="#ffffff" stroke-width="6" d="M19 54H97"/>
""")
	items[10] = svg_icon("""
<rect x="34" y="6" width="62" height="115" rx="30" fill="#5ddfff" stroke="#11578b" stroke-width="6" transform="rotate(24 65 64)"/>
<path stroke="#175992" stroke-width="15" fill="none" d="M40 48L78 32L90 74"/>
<path stroke="#ffffff" stroke-width="6" fill="none" d="M40 48L78 32L90 74"/>
""")
	items[4] = svg_icon("""
<path stroke="#811837" stroke-width="6" fill="#ee304a" stroke-linejoin="round" d="M31 10L62 14L67 35L99 46Q119 51 113 68H68L44 46L40 113H26L24 38Z"/>
<path fill="#ffd356" stroke="#84352d" stroke-width="4" d="M20 50H47V63H20ZM15 105H52V119H15Z"/>
<path fill="#fff5c9" d="M31 18L58 21L60 29L30 26ZM79 46L99 52L102 58L78 53Z"/>
""")
	items[6] = svg_icon("""
<path d="M26 83 C-4 27 35 4 62 20 C80 31 80 58 93 82" stroke="#123753" stroke-width="15" fill="none"/>
<path d="M26 83 C-4 27 35 4 62 20 C80 31 80 58 93 82" stroke="#77efff" stroke-width="6" fill="none"/>
<path stroke="#123753" stroke-width="14" d="M65 26 L100 93"/>
<path stroke="#e9ffff" stroke-width="6" d="M65 26 L100 93"/>
<rect x="8" y="55" width="58" height="53" rx="19" fill="#07d6ec" stroke="#123753" stroke-width="6"/>
<circle cx="28" cy="99" r="15" fill="#213853"/><circle cx="28" cy="99" r="7" fill="white"/>
<rect x="24" y="65" width="23" height="9" rx="4" fill="white"/>
<path fill="#16e0ed" stroke="#123753" stroke-width="6" stroke-linejoin="round" d="M79 92 L110 79 L124 93 L78 114Z"/>
""")

func svg_icon(content):
	var image = Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128">'+content+'</svg>')
	return ImageTexture.create_from_image(image)

func make_alarm():
	var image = Image.create(128,128,false,Image.FORMAT_RGBA8)
	var ink = Color("452680")
	var purple = Color("9742ef")
	for y in 128:
		for x in 128:
			var p = Vector2(x-64,y-70)
			var q = Vector2(absf(p.x),p.y)
			var c = Color.TRANSPARENT
			if q.distance_to(Vector2(37,-45))<22:
				c = purple
			if q.distance_to(Vector2(33,45))<11:
				c = ink
			if p.length()<53:
				c = ink
			if p.length()<49:
				c = purple
			if p.length()<39:
				c = WHITE
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2.ZERO,Vector2(0,-28)))<5 or p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2.ZERO,Vector2(21,10)))<5:
				c = ink
			if p.length()<6:
				c = purple
			image.set_pixel(x,y,c)
	return ImageTexture.create_from_image(image)

func box(x,y,w,h,c,r=15):
	if w<=0:
		return
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(x,y,w,h))

func words(s,x,y,px=18,c=WHITE,w=-1):
	draw_string(game.font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func icon(x,y,sz,full=true):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*sz)
	draw_colored_polygon(heart,Color("ff385a") if full else Color("ecf5ff"))
	if not full:
		draw_set_transform(Vector2(x,y),0,Vector2.ONE*sz*.68)
		draw_colored_polygon(heart,Color("21374a"))
	draw_set_transform(Vector2.ZERO)

func draw_sweeper():
	var car = game.sweeper
	if not game.cfg.sweeper_on or not car.vehicle:
		return
	var near = car.gap<=2
	var color = Color("ff705e") if near else GOLD
	box(26,88,156,48,Color("9f313a").lerp(INK,.3+.3*sin(Time.get_ticks_msec()*.009)) if near else INK,23)
	box(45,101,32,19,Color("ff982d"),4)
	box(49,103,24,9,Color("245471"),2)
	for x in [50,72]:
		draw_circle(Vector2(x,122),5,MINT)
	words("暂停" if game.stop_left>0 else "%.1f 米"%car.gap,82,119,18,WHITE,86)
	for deck in game.road.spans(game.cfg,car.front):
		var a = game.cam.unproject_position(Vector3(deck.x,.04,-car.front))
		var b = game.cam.unproject_position(Vector3(deck.y,.04,-car.front))
		if a.y<606:
			draw_line(a,b,Color("6b281ebb"),6,true)
			draw_dashed_line(a,b,color,4,11,true,true)

func forecast_line(a,b,color):
	var start = game.cam.unproject_position(a)
	var end = game.cam.unproject_position(b)
	if start.distance_to(end)<2 or maxf(start.y,end.y)<0:
		return
	var axis = (end-start).normalized()
	var tip = start.lerp(end,.72)
	draw_dashed_line(start,end,INK,5,11)
	draw_dashed_line(start,end,color,3,11)
	if tip.y>0:
		for i in [-1,1]:
			draw_line(tip,tip-axis.rotated(i*.55)*14,color,4,true)

func trigger_eta(at):
	if game.swing>=0 and -game.target.z>=at:
		var duration = game.stride_duration()
		return "%.1f 秒"%((1-game.swing)*duration)
	return "%.1f 米"%maxf(0,at-game.distance)

func ground_notice(notices,controller,kind,label,active,d,lead,direction,tint):
	var route = controller.route
	var long_path = route.longitudinal if active else route.selected(game,kind,d)
	var side = "左 → 右" if direction>0 else "右 → 左"
	var status = "横穿中" if active else "%.1f 米"%maxf(0,d-lead-game.distance)
	if long_path:
		var x = route.lane if active else route.offset(game,kind,d)
		side = ("左侧" if x<-.25 else ("右侧" if x>.25 else "中间"))+"迎面"
		if active:
			status = "行进中"
		else:
			for i in 6:
				forecast_line(route.point(game.cfg,x,-d+i),route.point(game.cfg,x,-d+i+1),tint)
	elif not active:
		var edge = game.width_at(d)*.5*direction
		forecast_line(Vector3(-edge,.1,-d),Vector3(edge,.1,-d),tint)
	notices.append([label+"  "+side,status,tint])

func air_notice(notices,kind,label,d,direction,tint):
	var longitudinal = preload("res://scripts/actors/air_route.gd").selected(game,kind,d)
	var heading = "前方迎面" if longitudinal else ("左 → 右" if direction>0 else "右 → 左")
	notices.append([label+"  "+heading,trigger_eta(d),tint])
	# Only the direction is known before the target locks.
	if not longitudinal:
		forecast_line(Vector3(-direction*2,0,-d),Vector3(direction*2,0,-d),tint)

func forecast():
	for mark in game.radar.marks:
		var center = game.cam.unproject_position(mark[0]+Vector3.UP*.08)
		if mark[2]:
			var half = Vector2(0,game.cfg.smear*.777*360/game.cam.size)
			if mark[3]:
				half = Vector2(half.y/.777,0)
			half = Vector2(half.x,half.y/.777).rotated(-mark[4])*Vector2(1,.777)
			draw_line(center-half,center+half,Color("ac52f690"),6)
			continue
		var r = maxf(4.,mark[3]*360./game.cam.size) if mark[1] and mark.size()>3 else (13 if mark[1] else 4)
		draw_circle(center,r+1.5,Color("37135a"),false,3,true)
		draw_circle(center,r,Color("e7a4ff"),false,2,true)
	var range_m = game.cfg.scan_ahead
	var w = game.walker
	var notices = []
	var d = game.distance
	var gold = Color("ffad25")
	var cyan = Color("00ced8")
	var pink = Color("ee4679")
	for a in game.movers.actors:
		var lift = Vector3.UP*(.08 if not a.air else 0.0)
		var p = a.node.position+lift
		var tint = pink if a.air else MINT
		var samples = 12 if a.has("axis_at") or a.get("profile","") in ["walker","bike"] else 3
		for i in samples:
			var q = game.movers.future(a,(i+1)*3./samples)+lift
			if samples==3 or i%4==3:
				forecast_line(p,q,tint)
			else:
				draw_dashed_line(game.cam.unproject_position(p),game.cam.unproject_position(q),tint,3,11)
			p = q
	var car = game.car
	var entry = {} if car.node else car.upcoming(range_m)
	var gate = game.pacing
	if car.node:
		notices.append(["汽车  转入" if car.turning else ("汽车  横穿" if car.side else "汽车  迎面"),"短路中" if game.stop_left>0 else "行驶中",MINT])
	elif not entry.is_empty() and gate.allow("junction",entry.d) and entry.d-game.cfg.road_lead<=maxf(d,car.next_at):
		var incoming = "左侧" if entry.side>0 else "右侧"
		notices.append(["汽车  "+incoming+("转入" if entry.turn else "横穿"),"%.1f 米"%maxf(0.,entry.d-game.cfg.road_lead-d),MINT])
		forecast_line(Vector3(-entry.side*4,.1,-entry.d),Vector3(0 if entry.turn else entry.side*4,.1,-entry.d),MINT)
		if entry.turn:
			forecast_line(Vector3(0,.1,-entry.d),Vector3(0,.1,3-entry.d),MINT)
	elif car.next_at-d<=range_m and gate.allow("car",car.next_at):
		notices.append(["汽车  迎面","%.1f 米"%maxf(0,car.next_at-d),MINT])
		forecast_line(Vector3(0,.1,-car.next_at-5),Vector3(0,.1,-car.next_at),MINT)
	if w.actor or (w.crossing-w.lead()-d<=range_m and gate.allow("walker",w.crossing)):
		ground_notice(notices,w,"walker","行人",w.actor!=null,w.crossing,w.lead(),w.direction,gold)
	var b = game.traffic
	var road = -b.bike.position.z if b.bike else b.next_crossing
	if b.bike or (road-b.lead()-d<=range_m and gate.allow("bike",road)):
		ground_notice(notices,b,"bike","自行车",b.bike!=null,road,b.lead(),b.direction if b.bike else -b.direction,MINT)
	if game.canine.dog_dir!=0 and (game.canine.dog or (game.canine.next_dog-d<=range_m and gate.allow("dog",game.canine.next_dog))):
		var route = game.canine.dog_route_start()
		notices.append([("野兔  " if game.canine.hare else "狗  ")+("左 → 右" if game.canine.dog_dir>0 else "右 → 左"),"横穿中" if game.canine.dog else "%.1f 米"%maxf(0,game.canine.next_dog-d),cyan])
		if not game.canine.dog:
			forecast_line(route,Vector3(-route.x,0,route.z),cyan)
	elif game.canine.dog or (game.canine.next_dog-d<=range_m and gate.allow("dog",game.canine.next_dog)):
		var p = game.canine.dog.position if game.canine.dog else game.canine.dog_route_start()
		var where = "左侧" if p.x<-.25 else ("右侧" if p.x>.25 else "中间")
		notices.append([("野兔  " if game.canine.hare else "狗  ")+where+"迎面","已出现" if game.canine.dog else "%.1f 米"%maxf(0,game.canine.next_dog-d),cyan])
		for i in range(0 if game.canine.dog else 6):
			var a = game.canine.on_route(p+Vector3.BACK*i)
			var end_point = game.canine.on_route(p+Vector3.BACK*(i+1))
			if -a.z<d-.6:
				break
			forecast_line(a,end_point,cyan)
	var flock = game.flock
	if flock.active:
		var soon = INF
		for s in flock.strikes:
			if not s.done:
				var eta = game.radar.seconds(game,s.time+game.cfg.fall-flock.age)
				soon = minf(soon,eta)
				var point = game.cam.unproject_position(s.p)
				draw_circle(point,10,pink,false,3)
				time_label(point,eta)
		if soon<INF:
			notices.append(["迎面鸟群  落地" if flock.longitudinal else "鸟群  下次落地","%.1f 秒"%soon,pink])
	elif game.single_bird.warning:
		var eta = game.radar.seconds(game,game.cfg.flight+game.cfg.fall-game.single_bird.clock)
		notices.append(["迎面单鸟  落地" if game.single_bird.longitudinal else "单鸟  落地","%.1f 秒"%eta,pink])
		time_label(game.cam.unproject_position(game.single_bird.warning.position),eta)
	elif flock.fork_entry>=0 and gate.allow("fork",flock.fork_entry) and flock.next_at<=game.single_bird.next_attack and flock.next_at-d<=range_m:
		notices.append(["鸟群  前方分岔",trigger_eta(flock.next_at),pink])
	elif flock.fork_entry<0 and gate.allow("flock",flock.next_at) and flock.next_at<=game.single_bird.next_attack and flock.next_at-d<=range_m:
		air_notice(notices,"flock","鸟群",flock.next_at,-flock.direction,pink)
	elif game.single_bird.next_attack-d<=range_m and gate.allow("bird",game.single_bird.next_attack):
		air_notice(notices,"bird","单鸟",game.single_bird.next_attack,1,pink)
	var y = 286
	box(994,y,266,75+maxi(1,notices.size())*28,INK)
	words("距触发点   /   前方 %.0f 米"%range_m,1010,y+30,17,MINT)
	words("橙红 现有污物    紫色 预计污染",1010,y+53,15,VIOLET)
	if notices.is_empty():
		words("暂未发现移动目标",1010,y+80,16,MUTED)
	for i in notices.size():
		var item=notices[i]
		var line=y+80+i*28
		words(item[0],1010,line,16,item[2])
		words(item[1],1173,line,16,WHITE,74)

func time_label(point,eta):
	box(point.x-28,point.y-43,56,23,INK,8)
	words("%.1fs"%maxf(0,eta),point.x-28,point.y-26,14,WHITE,56)

func draw_scan():
	if game.scan_left<=0:
		return
	var cam = game.cam
	for patch in game.ground.patches:
		if not is_instance_valid(patch.node):
			continue
		var p = patch.node.global_position
		var center = cam.unproject_position(p+Vector3.UP*.07)
		if center.y< -50 or center.y>730:
			continue
		var radius = patch.size*Vector2(1,.777)*360.0/cam.size
		if not patch.round and is_equal_approx(minf(patch.size.x,patch.size.y),game.ground.WHEEL_STEP):
			var vertical = patch.size.x>patch.size.y
			var half = Vector2(radius.x,0) if vertical else Vector2(0,radius.y)
			var along = Vector2(0,radius.y) if vertical else Vector2(radius.x,0)
			if patch.has("angle"):
				half = Vector2(half.x,half.y/.777).rotated(-patch.angle)*Vector2(1,.777)
				along = Vector2(along.x,along.y/.777).rotated(-patch.angle)*Vector2(1,.777)
			draw_line(center-half,center+half,Color("ff573e75"),along.length()*2)
			for edge in [half,-half]:
				draw_line(center+edge-along,center+edge+along,Color("ff592e"),3)
			continue
		var outline = PackedVector2Array()
		if patch.round:
			for i in 32:
				outline.append(center+Vector2.from_angle(i*TAU/32)*radius)
		else:
			for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				outline.append(center+v*radius)
		draw_colored_polygon(outline,Color("ff492953"))
		outline.append(outline[0])
		draw_polyline(outline,Color("4a2236"),5,true)
		draw_polyline(outline,Color("ff693e"),2.5,true)
		if patch.round and patch.size.x>=.7:
			var tip=center-Vector2(0,radius.y+17+3*sin(game.scan_left*6))
			draw_circle(tip,12,Color("b22d29"))
			words("!",tip.x-10,tip.y+7,19,WHITE,20)

const PAUSE = Rect2(1200,24,54,54)
var equip_time = 0.0
var outgoing = []
var zone = 0
var zone_left = 0.0

func change_shoe(previous,breaking):
	if previous:
		release_item(previous,SHOE_SLOT,"break" if breaking else "swap")
	equip_time = .36

const SHOE_SLOT = Vector2(390,650)
const ACTIVE_SLOT = Vector2(890,649)
const COIN = -1
const POP_TIME = .17
const HOVER = .07
const FLY_TIME = .32
const FLIGHT_START = POP_TIME+HOVER
const PULSE_TIME = .20
var pickups = []
var pulses = {}
var in_transit = 0

func distance_width():
	var text = "%.1f 米"%game.distance
	return maxf(156,game.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x+40)

func wallet_center():
	return Vector2(60+distance_width(),52)

func visible_balance():
	return game.movers.wallet_total()-in_transit

func fly_coin(origin,strike=false):
	in_transit += 1
	add_pickup(COIN,origin,wallet_center(),strike)

func fly_item(kind,origin,strike=false):
	var dest = ACTIVE_SLOT
	if kind in game.shoes.TYPES:
		dest = SHOE_SLOT
	elif kind in [3,11]:
		var count = game.health.hp if kind==3 else game.health.capacity
		dest = heart_position(count-1)
	add_pickup(kind,origin,dest,strike)

func heart_position(index):
	return Vector2(470+22*(0 if game.health.capacity>5 else index),642)

func add_pickup(kind,origin,dest,strike=false):
	# Stagger arrivals at the same slot, including simultaneous contacts.
	var delay = 0.0
	for flight in pickups:
		if flight.dest==dest:
			delay = maxf(delay,.085-flight.age)
	pickups.append({"pop":game.cfg.strike_pop if strike else 1.,"kind":kind,"origin":origin,"dest":dest,"age":-delay})

func release_item(kind,slot,action):
	# Replacing or using an incoming item redirects it from its current position.
	var start = slot
	for flight in pickups.duplicate():
		if flight.dest==slot and flight.kind==kind:
			start = pickup_position(flight,maxf(0,flight.age))
			pickups.erase(flight)
	pulses.erase(slot)
	if outgoing.size()>=12:
		outgoing.pop_front()
	outgoing.append({"kind":kind,"start":start,"action":action,"age":0.0,"duration":.28 if action=="use" else .46})

func bounce(dest):
	return sin(PI*pulses.get(dest,0.0)/PULSE_TIME)

func draw_outgoing():
	for f in outgoing:
		var t = clampf(f.age/f.duration,0,1)
		var alpha = 1-smoothstep(.58,1,t)
		if f.action=="use":
			var target = game.cam.unproject_position(game.body.position+Vector3.UP*.35)
			var p = f.start.lerp(target,smoothstep(0,1,t))+Vector2.UP*62*sin(PI*t)
			sprite(f.kind,p,25*(1-.72*t),alpha)
		elif f.action=="swap":
			var side = -1 if f.start.x<640 else 1
			draw_set_transform(f.start+Vector2(side*98*t,190*t*t-96*t),side*t*4,Vector2.ONE)
			sprite(f.kind,Vector2.ZERO,23,alpha)
			draw_set_transform(Vector2.ZERO)
		else:
			var heart_loss = f.kind==3
			var r = 15.0 if heart_loss else 23.0
			var p = f.start+Vector2(0,132*t*t-128*t)
			var split = smoothstep(.18,1,t)
			for i in 4:
				var cell = Vector2(i%2,i/2)
				var dir = cell*2-Vector2.ONE
				draw_set_transform(p+dir*(r*.5+26*split),dir.x*split*1.45,Vector2.ONE)
				draw_texture_rect_region(items[f.kind],Rect2(-Vector2.ONE*r*.5,Vector2.ONE*r),Rect2(cell*64,Vector2.ONE*64),Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)

func advance_pickups(dt):
	for i in range(outgoing.size()-1,-1,-1):
		outgoing[i].age += dt
		if outgoing[i].age>=outgoing[i].duration:
			outgoing.remove_at(i)
	for dest in pulses.keys():
		pulses[dest] -= dt
		if pulses[dest]<=0:
			pulses.erase(dest)
	for flight in pickups.duplicate():
		flight.age += dt
		if flight.age+.000001<FLIGHT_START+FLY_TIME:
			continue
		pickups.erase(flight)
		if flight.kind==COIN:
			in_transit -= 1
			flight.dest = wallet_center()
		pulses[flight.dest] = PULSE_TIME

func pickup_position(flight,age):
	var coin_flight = flight.kind==COIN
	var dest = wallet_center() if coin_flight else flight.dest
	var side = -1 if coin_flight else 1
	var peak = flight.origin+Vector2(side*42,-minf(98,flight.origin.y*.67))*flight.get("pop",1.)
	if age<POP_TIME:
		return flight.origin.lerp(peak,1-pow(1-age/POP_TIME,2))
	var t = smoothstep(0,1,(age-FLIGHT_START)/FLY_TIME)
	var bend = Vector2(-40,-95) if coin_flight else Vector2(95,-26)
	return peak.lerp(dest,t)+bend*(4*t*(1-t))

func draw_pickups():
	for dest in pulses:
		var t = 1-pulses[dest]/PULSE_TIME
		var color = GOLD if dest==wallet_center() else WHITE
		draw_arc(dest,15+23*t,0,TAU,36,Color(color,.7*(1-t)),3*(1-t)+.1,true)
	for flight in pickups:
		if flight.age<0:
			continue
		var t = smoothstep(0,1,(flight.age-FLIGHT_START)/FLY_TIME)
		var cash = flight.kind==COIN
		var tint = GOLD if cash else MINT
		for i in range(4,0,-1):
			var tail = pickup_position(flight,maxf(0,flight.age-.017*i))
			draw_circle(tail,(5-i)*2,Color(tint,.5*(1-t)))
		var p = pickup_position(flight,flight.age)
		var radius = lerpf(26,16 if cash else 22,t)*(.45+.55*smoothstep(0,.1,flight.age))
		draw_circle(p+Vector2.DOWN*2,radius+2,Color("12314f80"))
		if cash:
			var sz = Vector2(radius*(.38+.62*absf(cos(t*TAU))),radius)
			draw_texture_rect(coin,Rect2(p-sz,sz*2),false)
		else:
			var pop = minf(1,flight.age/FLIGHT_START)
			draw_set_transform(p,.32*sin(TAU*pop),Vector2.ONE*(1+.14*sin(PI*pop)))
			sprite(flight.kind,Vector2.ZERO,radius)
			draw_set_transform(Vector2.ZERO)

func draw_wallet():
	var center = wallet_center()
	var text = str(visible_balance())
	var width = game.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var pop = sin(PI*pulses.get(center,0.0)/PULSE_TIME)
	box(center.x-24,31,width+62,42,INK,21)
	draw_set_transform(center,0,Vector2.ONE*(1+.19*pop))
	draw_texture_rect(coin,Rect2(-16,-16,32,32),false)
	draw_set_transform(center+Vector2(23,0),0,Vector2.ONE*(1+.18*pop))
	words(text,0,7,20,GOLD.lerp(WHITE,pop))
	draw_set_transform(Vector2.ZERO)

const LESSON_PATH = "user://impact_lessons.cfg"
const LESSONS = {
	"aim":"按住空格瞄准，出现金圈时松开踩目标",
	"strike":"主动命中！获得金币，冲击更轻",
	"bump":"被撞了！瞄准金圈主动踩中，能减轻冲击"
}
var lessons = ConfigFile.new()
var learned = {}
var lesson = ""
var lesson_left = 0.

func teach(key):
	if game.cfg.hit_hint<=0 or game.journal.mode in ["simulation","replay","practice"]:
		return
	if learned.has(key):
		return
	learned[key] = true
	lesson = key
	lesson_left = game.cfg.hit_hint

func advance_ui(dt):
	if not game.recovery.active and not game.fall.active():
		lesson_left = maxf(0.,lesson_left-dt)
		if game.cfg.hit_hint>0 and lesson_left<=0 and not learned.has("aim") and game.journal.mode in ["human","custom"]:
			for a in game.movers.actors:
				if a.get("profile","") in ["dog","hare"] and game.body.position.distance_to(a.node.position)<game.reach()+2.:
					teach("aim")
					break
	advance_pickups(dt)
	equip_time = maxf(0,equip_time-dt)
	zone_left = maxf(0,zone_left-dt)
	var current = game.course.chapter(game.distance)
	if current>zone:
		zone = current
		zone_left = game.cfg.zone_notice

func sprite(id,center,r,alpha=1.0):
	draw_texture_rect(items[id],Rect2(center-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(1,1,1,alpha))

func slot_alpha(kind):
	for flight in pickups:
		if flight.kind==kind:
			return .35+.65*smoothstep(.43,.56,flight.age)
	return 1.0

func equipment():
	var shoe = game.shoes
	var center = SHOE_SLOT
	var t = 1-equip_time/.36
	if shoe.kind:
		var enter = smoothstep(0,1,t)*(1+.18*bounce(SHOE_SLOT))
		if enter>.001:
			var ratio = float(shoe.remaining)/shoe.capacity()
			for flight in pickups:
				if flight.dest==SHOE_SLOT:
					ratio *= smoothstep(FLIGHT_START,FLIGHT_START+FLY_TIME,flight.age)
			var color = Color("ff972f") if ratio<.25 else MINT
			if shoe.remaining<=3:
				color = Color("ff4054").lerp(Color("ffb3a0"),.45+.45*sin(Time.get_ticks_msec()*.009))
			draw_set_transform(center,0,Vector2.ONE*enter)
			box(-39,-37,78,78,INK,26)
			draw_arc(Vector2.ZERO,30,0,TAU,64,Color("415d70"),5,true)
			draw_arc(Vector2.ZERO,30,-PI/2,TAU*ratio*smoothstep(0,1,t)-PI/2,64,color,5,true)
			sprite(shoe.kind,Vector2.ZERO,21,slot_alpha(shoe.kind))
			box(-28,24,56,23,INK,11)
			words(("%d 跳" if shoe.kind==9 else "%d 步")%shoe.remaining,-28,41,15,color,56)
			draw_set_transform(Vector2.ZERO)
	if game.held:
		box(851,613,78,78,INK,27)
		sprite(game.held,ACTIVE_SLOT,26*(1+.2*bounce(ACTIVE_SLOT)),slot_alpha(game.held))
		box(886,665,52,25,MINT,12)
		words("左键",886,683,14,INK,52)
	var x = 962 if game.held else 890
	for effect in [[5,game.slow_left,game.cfg.duration],[6,game.vacuum_left,game.cfg.vac_seconds],[13,game.scan_left,game.cfg.scan_time],[12,game.stop_left,game.cfg.stop_seconds]]:
		if effect[1]<=0:
			continue
		var p = Vector2(x,651)
		draw_circle(p,28,INK)
		draw_arc(p,23,-PI/2,TAU*effect[1]/effect[2]-PI/2,48,VIOLET if effect[0]==5 else MINT,4,true)
		sprite(effect[0],p,17)
		x += 62

func status():
	var shoe = game.shoes
	var cfg = game.cfg
	var f = maxf(0,game.charge) if game.swing<0 else game.last_charge
	var stride = lerpf(cfg.min_step,game.reach(),f)
	var scale_px = (356.0 if shoe.bonus()>0 else 336.0)/game.reach()
	var base = cfg.max_step*scale_px
	var length = game.reach()*scale_px
	var x = 640-length*.5
	box(443,613,394,78,INK,28)
	var compact = game.health.capacity>5
	if compact:
		var amount = "%d/%d"%[game.health.hp,game.health.capacity]
		words(amount,484,648,clampi(144/amount.length(),10,18),WHITE,97)
	for i in (1 if compact else game.health.capacity):
		var p = heart_position(i)
		var full = i<game.health.hp
		var size = 21*(1+.38*bounce(p))
		for flight in pickups:
			if not compact and flight.dest==p:
				if flight.kind==11:
					size *= smoothstep(FLIGHT_START,FLIGHT_START+FLY_TIME,flight.age)
				elif flight.kind==3:
					full = false
		if size>.01:
			icon(p.x,p.y,size,full)
	var label = "弹跳" if shoe.kind==9 else ("右脚" if game.side else "左脚")
	if game.recoil.active and game.recoil.duration>0:
		label = "击退"
	elif game.charge>=1 and game.slow_left<=0:
		label = "即将起跳" if shoe.kind==9 else "即将迈步"
	var balancing = game.cfg.b_mode==2 and game.balance.unstable
	if balancing and not game.recoil.active:
		label = "补救 · "+("双脚" if shoe.kind==9 else ("右脚" if game.side else "左脚"))
	if game.recovery.active:
		label = "回稳 · 第 %d 步"%game.recovery.number
		stride = game.recovery.step_size
	if game.fall.active():
		label = game.fall.label()
		stride = game.fall.length
		scale_px = length/(cfg.b_limit if game.fall.state==game.fall.SLIDE else cfg.b_max)
		base = length
	words(label,583,649,17,GOLD if balancing or game.charge>=1 else MUTED,110)
	words("%.2f 米"%stride,706,649,19,WHITE,105)
	box(x,662,length,10,Color("415d70"),5)
	if shoe.bonus()>0 and not game.fall.active():
		box(x+base,662,length-base,10,Color("98712d"),5)
	box(x,662,minf(stride*scale_px,base),10,GOLD if f>.94 and game.slow_left<=0 else MINT,5)
	if stride>cfg.max_step and not game.fall.active():
		box(x+base,662,(stride-cfg.max_step)*scale_px,10,GOLD,5)
	if shoe.bonus()>0 and not game.fall.active():
		draw_line(Vector2(x+base,660),Vector2(x+base,674),WHITE,2)

func _draw():
	if not game or game.dead:
		return
	if not game.menu.moving:
		draw_scan()
		if game.scan_left>0:
			forecast()
		draw_sweeper()
	var dist = "%.1f 米"%game.distance
	var width = distance_width()
	box(26,24,width,56,INK,28)
	words(dist,26,62,30,WHITE,width)
	box(PAUSE.position.x,PAUSE.position.y,54,54,INK,27)
	for x in [1218,1230]:
		box(x,41,6,20,WHITE,3)
	status()
	equipment()
	draw_recovery()
	var msg = game.feedback if game.feedback_time>0 else ""
	draw_wallet()
	if game.recovery.active:
		msg = "鼠标修正方向，双环重合时按空格 · 每步一次"
	if msg=="" and game.fall.waiting():
		msg = "鼠标选方向，按住空格蓄力，松开爬一步起身"
	if msg=="" and game.cfg.b_mode==2 and game.balance.notice_left>0:
		msg = game.balance.notice
	if msg=="" and lesson_left>0 and not game.fall.active():
		msg = LESSONS[lesson]
		if game.cfg.hit_reteach==0 and not lessons.has_section_key("seen",lesson):
			lessons.set_value("seen",lesson,true)
			lessons.save(LESSON_PATH)
	if msg=="" and zone_left>0:
		msg = "%02d   %s"%[zone+1,game.course.NAMES[zone%game.course.NAMES.size()]]
	if msg!="":
		var w = game.font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+38
		box(26,146,w,39,INK,19)
		words(msg,26,172,17,WHITE,w)
	if game.show_input:
		box(20,379,308,190,INK,14)
		words("F2   输入记录    排队 %d"%game.stride.queue.size(),34,405,16,MINT)
		for i in game.journal.recent.size():
			words(game.journal.recent[i],34,429+i*24,14,WHITE)
	draw_outgoing()
	draw_pickups()

func draw_recovery():
	var r = game.recovery
	if r.active:
		var p = game.cam.unproject_position(game.target)
		var radius = r.radius(game)*720./game.cam.size
		var tint = (MINT if r.exact(game) else WHITE) if r.cued else GOLD
		var label = "准备" if not r.cued else "SPACE"
		var thickness = game.cfg.b_line
		if r.grade!="":
			label = {"early":"太早了","good":"接住了","perfect":"完美！"}[r.grade]
			tint = Color("ff6a4e") if r.grade=="early" else MINT
		draw_set_transform(p,0.,Vector2(1.,.777))
		draw_arc(Vector2.ZERO,radius,0,TAU,72,Color("34270eb8"),thickness+3,true)
		draw_arc(Vector2.ZERO,radius,0,TAU,72,tint,thickness,true)
		if r.cued and r.exact(game) and r.grade=="":
			for i in 4:
				var ray = Vector2.RIGHT.rotated(i*PI*.5)
				draw_line(ray*(radius+9),ray*(radius+20),MINT,4,true)
		draw_set_transform(Vector2.ZERO)
		var x = clampf(p.x-47,8,1178)
		var y = maxf(88,p.y-game.cfg.b_ring*560/game.cam.size-43)
		var head = game.cam.unproject_position(game.hero.neck.global_position)
		if absf(head.x-p.x)<91 and absf(head.y-y)<82:
			x += 106 if p.x>=head.x else -106
			y += 28
		var ready = r.cued and r.grade==""
		box(x,y,94,34,tint if ready else INK,9)
		words(label,x,y+23,18,INK if ready else tint,94)
		if ready:
			draw_polyline(PackedVector2Array([Vector2(x+28,y+25),Vector2(x+28,y+28),Vector2(x+66,y+28),Vector2(x+66,y+25)]),INK,1.5)
	if r.burst>0. and game.cfg.b_flash>0.:
		var p = game.cam.unproject_position(r.burst_at)
		var t = 1.-r.burst/.29
		var n = 10 if r.perfect else 6
		for i in n:
			var ray = Vector2.RIGHT.rotated(TAU*i/n+.24)
			var a = p+ray*(30.+t*56.)
			var size = (12. if r.perfect else 8.)*(1.-t)*game.cfg.b_flash
			var color = GOLD if r.perfect else MINT
			draw_line(a-ray*size,a+ray*size,color,3,true)
			if r.perfect:
				draw_line(a-ray.orthogonal()*size*.55,a+ray.orthogonal()*size*.55,WHITE,2,true)
