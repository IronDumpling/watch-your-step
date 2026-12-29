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

func setup(root):
	game = root
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heart = game.heart_shape()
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
<path fill="#fbb526" stroke="#6b291d" stroke-width="6" stroke-linejoin="round" d="M11 25 Q20 31 34 25 C53 45 59 82 76 81 L102 73 Q122 80 122 96 Q116 108 75 108 C57 106 47 62 29 61 L24 105 H15 L17 64 Q6 46 11 25Z"/>
<path fill="none" stroke="#fff2ac" stroke-width="6" d="M18 36 Q21 44 32 44 M82 91 L102 84"/>
<path fill="#cc3952" d="M37 58 Q49 65 63 90 Q69 101 78 101 H116 Q111 107 75 107 Q62 107 54 90Z"/>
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

func fan_point(angle,r):
	var p = game.body.position
	p.y = .12
	p += Vector3(sin(angle),0,-cos(angle))*r
	return game.cam.unproject_position(p)

func draw_fan():
	var limit = deg_to_rad(game.cfg.vac_angle*.5)
	var radius = game.cfg.vac_range
	var points = PackedVector2Array([fan_point(0,0)])
	for i in 41:
		points.append(fan_point(lerpf(-limit,limit,i/40.0),radius))
	draw_colored_polygon(points,Color("23eafa30"))
	points.append(points[0])
	draw_polyline(points,Color("04b7d4cc"),2,true)
	for i in 21:
		var angle = lerpf(-limit,limit,(i+.5)/21.0)
		var r = radius*fposmod(game.vacuum_left*.85+i*.618,1)
		draw_line(fan_point(angle,r),fan_point(angle,minf(r+.23,radius)),Color("ffffffcc"),3,true)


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
	var half_road = game.width_at(car.front)*.5
	var a = game.cam.unproject_position(Vector3(-half_road,.04,-car.front))
	var b = game.cam.unproject_position(Vector3(half_road,.04,-car.front))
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

func forecast():
	for mark in game.radar.marks:
		var center = game.cam.unproject_position(mark[0]+Vector3.UP*.08)
		if mark[2]:
			var half = Vector2(0,game.cfg.smear*.777*360/game.cam.size)
			if mark[3]:
				half = Vector2(half.y/.777,0)
			draw_line(center-half,center+half,Color("ac52f690"),6)
			continue
		var r = 13 if mark[1] else 4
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
		for i in 3:
			var q = game.movers.future(a,i+1)+lift
			forecast_line(p,q,tint)
			p = q
	var car = game.car
	if car.node:
		notices.append(["汽车  迎面","短路中" if game.stop_left>0 else "行驶中",MINT])
	elif car.next_at-d<=range_m:
		notices.append(["汽车  迎面","%.1f 米"%maxf(0,car.next_at-d),MINT])
		forecast_line(Vector3(0,.1,-car.next_at-5),Vector3(0,.1,-car.next_at),MINT)
	if w.actor or w.crossing-w.lead()-d<=range_m:
		var side = "左 → 右" if w.direction>0 else "右 → 左"
		notices.append(["行人  "+side,"横穿中" if w.actor else "%.1f 米"%maxf(0,w.crossing-w.lead()-d),gold])
		var offset = game.width_at(w.crossing)*.5*w.direction
		if not w.actor:
			forecast_line(Vector3(-offset,.1,-w.crossing),Vector3(offset,.1,-w.crossing),gold)
	var b = game.traffic
	var road = -b.bike.position.z if b.bike else b.next_crossing
	if b.bike or road-b.lead()-d<=range_m:
		var dir = b.direction if b.bike else -b.direction
		var edge = game.width_at(road)*.5*dir
		if not b.bike:
			forecast_line(Vector3(-edge,.1,-road),Vector3(edge,.1,-road),MINT)
		var status = "横穿中" if b.bike else "%.1f 米"%maxf(0,road-b.lead()-d)
		notices.append(["自行车  "+("左 → 右" if dir>0 else "右 → 左"),status,MINT])
	if game.dog or game.next_dog-d<=range_m:
		var p = game.dog.position if game.dog else Vector3(game.dog_x,0,-game.next_dog-6)
		var where = "左侧" if p.x<-.25 else ("右侧" if p.x>.25 else "中间")
		notices.append(["狗  "+where+"迎面","已出现" if game.dog else "%.1f 米"%maxf(0,game.next_dog-d),cyan])
		for i in range(0 if game.dog else 6):
			var a = game.keep_inside(p+Vector3.BACK*i)
			var end_point = game.keep_inside(a+Vector3.BACK)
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
			notices.append(["鸟群  下次落地","%.1f 秒"%soon,pink])
	elif game.bird:
		var eta = game.radar.seconds(game,game.cfg.flight+game.cfg.fall-game.clock)
		notices.append(["单鸟  已锁定","%.1f 秒"%eta,pink])
		time_label(game.cam.unproject_position(game.warning.position),eta)
	elif flock.next_at<=game.next_attack and flock.next_at-d<=range_m:
		notices.append(["鸟群  "+("左 → 右" if flock.direction<0 else "右 → 左"),"%.1f 米"%maxf(0,flock.next_at-d),pink])
		forecast_line(Vector3(flock.direction*2,0,-flock.next_at),Vector3(-flock.direction*2,0,-flock.next_at),pink)
	elif game.next_attack-d<=range_m:
		notices.append(["单鸟  左 → 右","%.1f 米"%maxf(0,game.next_attack-d),pink])
		forecast_line(Vector3(-2,0,-game.next_attack),Vector3(2,0,-game.next_attack),pink)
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
		if patch.round:
			var tip=center-Vector2(0,radius.y+17+3*sin(game.scan_left*6))
			draw_circle(tip,12,Color("b22d29"))
			words("!",tip.x-10,tip.y+7,19,WHITE,20)

const PAUSE = Rect2(1200,24,54,54)
var equip_time = 0.0
var old_shoe = 0
var broken = false
var zone = 0
var zone_left = 0.0

func change_shoe(previous,breaking):
	old_shoe = previous
	broken = breaking
	equip_time = .36

func advance_ui(dt):
	equip_time = maxf(0,equip_time-dt)
	zone_left = maxf(0,zone_left-dt)
	var current = int(game.distance/30)
	if current!=zone:
		zone = current
		zone_left = 1.7

func sprite(id,center,r):
	draw_texture_rect(items[id],Rect2(center-Vector2.ONE*r,Vector2.ONE*r*2),false)

func equipment():
	var shoe = game.shoes
	var center = Vector2(390,650)
	var t = 1-equip_time/.36
	if old_shoe and equip_time>0:
		if broken:
			for i in 4:
				var dir = Vector2(i%2,i/2)
				var p = center+((dir-Vector2.ONE*.5)*(22+42*t))+Vector2.DOWN*32*t*t
				draw_texture_rect_region(items[old_shoe],Rect2(p-Vector2.ONE*11,Vector2.ONE*22),Rect2(dir*64,Vector2.ONE*64),Color(1,1,1,1-t))
		elif t<.45:
			sprite(old_shoe,center,22*(1-t/.45))
	if shoe.kind:
		var enter = smoothstep(.39 if old_shoe else 0.0,1.0,t)
		if enter>.001:
			var ratio = float(shoe.remaining)/shoe.capacity()
			var color = Color("ff972f") if ratio<.25 else MINT
			if shoe.remaining<=3:
				color = Color("ff4054").lerp(Color("ffb3a0"),.45+.45*sin(Time.get_ticks_msec()*.009))
			draw_set_transform(center,0,Vector2.ONE*enter)
			box(-39,-37,78,78,INK,26)
			draw_arc(Vector2.ZERO,30,0,TAU,64,Color("415d70"),5,true)
			draw_arc(Vector2.ZERO,30,-PI/2,TAU*ratio-PI/2,64,color,5,true)
			sprite(shoe.kind,Vector2.ZERO,21)
			box(-28,24,56,23,INK,11)
			words(("%d 跳" if shoe.kind==9 else "%d 步")%shoe.remaining,-28,41,15,color,56)
			draw_set_transform(Vector2.ZERO)
	if game.held:
		box(851,613,78,78,INK,27)
		sprite(game.held,Vector2(890,649),26)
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
	for i in game.health.capacity:
		icon(470+i*22,642,21,i<game.health.hp)
	var label = "弹跳" if shoe.kind==9 else ("右脚" if game.side else "左脚")
	if game.charge>=1 and game.slow_left<=0:
		label = "即将起跳" if shoe.kind==9 else "即将迈步"
	words(label,583,649,17,GOLD if game.charge>=1 else MUTED,110)
	words("%.2f 米"%stride,706,649,19,WHITE,105)
	box(x,662,length,10,Color("415d70"),5)
	if shoe.bonus()>0:
		box(x+base,662,length-base,10,Color("98712d"),5)
	box(x,662,minf(stride*scale_px,base),10,GOLD if f>.94 and game.slow_left<=0 else MINT,5)
	if stride>cfg.max_step:
		box(x+base,662,(stride-cfg.max_step)*scale_px,10,GOLD,5)
	if shoe.bonus()>0:
		draw_line(Vector2(x+base,660),Vector2(x+base,674),WHITE,2)

func _draw():
	if not game or game.dead:
		return
	if not game.menu.moving:
		draw_scan()
		if game.vacuum_left>0:
			draw_fan()
		if game.scan_left>0:
			forecast()
		draw_sweeper()
	var dist = "%.1f 米"%game.distance
	var width = maxf(156,game.font.get_string_size(dist,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x+40)
	box(26,24,width,56,INK,28)
	words(dist,26,62,30,WHITE,width)
	box(PAUSE.position.x,PAUSE.position.y,54,54,INK,27)
	for x in [1218,1230]:
		box(x,41,6,20,WHITE,3)
	status()
	equipment()
	var msg = game.feedback if game.feedback_time>0 else ""
	var alert = game.flock.active and game.flock.wave<3
	if game.movers.earned>0:
		box(26,192,122,32,INK,16)
		words("本局  %d 币"%game.movers.earned,26,214,16,Color("ffcd64"),122)
	if alert:
		msg = "迁徙鸟群   %d / 3"%(game.flock.wave+1)
	elif game.bird:
		msg = "鸟袭！"
	elif msg=="" and zone_left>0:
		msg = "%02d   %s"%[zone+1,game.course.NAMES[game.course.environment(game.distance)]]
	if msg!="":
		var w = game.font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+38
		box(26,146,w,39,Color("9f313af7") if alert or game.bird else INK,19)
		words(msg,26,172,17,WHITE,w)
	if game.show_input:
		box(20,379,308,190,INK,14)
		words("F2   输入记录    排队 %d"%game.stride.queue.size(),34,405,16,MINT)
		for i in game.journal.recent.size():
			words(game.journal.recent[i],34,429+i*24,14,WHITE)
