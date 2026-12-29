extends Control

const INK = Color("122c41f5")
const WHITE = Color("fffdf3")
const MUTED = Color("b3cdd9")
const MINT = Color("25e2bc")
const GOLD = Color("ffc43d")
const VIOLET = Color("d6aaff")
var game
const ACTIVES = {5:"闹钟",6:"吸尘器",12:"扫地车暂停器",13:"粪便探测器"}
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
<path fill="#fa4924" stroke="#75233b" stroke-width="5" d="M39 5H89L123 39V89L89 123H39L5 89V39Z"/>
<path fill="white" d="M38 34H55V94H38ZM73 34H90V94H73Z"/>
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
	var cfg = game.cfg
	if not cfg.sweeper_on:
		return
	var active = car.vehicle!=null
	var near = active and car.gap<=2
	var color = Color("ff705e") if near else GOLD
	box(1030,78,230,91,Color("5b2634f7") if near else INK)
	# Miniature front view of the cab.
	box(1050,100,36,23,Color("ff982d"),4)
	box(1054,101,28,11,Color("245471"),2)
	box(1063,95,10,5,color,2)
	for x in [1053,1076]:
		box(x,115,7,4,WHITE,1)
		draw_circle(Vector2(x+3,126),7,MINT)
	words("追近！" if near else "扫地车",1094,107,15,color)
	if active:
		words("暂停 %.1fs"%game.stop_left if game.stop_left>0 else "%.2f 米/秒"%car.speed,1149,107,14,WHITE)
		var half_road = game.width_at(car.front)*.5
		var a = game.cam.unproject_position(Vector3(-half_road,.04,-car.front))
		var b = game.cam.unproject_position(Vector3(half_road,.04,-car.front))
		if a.y<584:
			draw_line(a,b,Color("6b281ebb"),6,true)
			draw_dashed_line(a,b,Color("ff6937") if near else GOLD,4,11,true,true)
		words("相距 %.2f 米"%car.gap,1100,134,19,WHITE)
		box(1049,146,192,7,Color("516276"),3)
		box(1049,146,192*clampf(car.gap/cfg.sweeper_gap,0,1),7,color,3)
	else:
		var start = "%.0f 米处出发"%cfg.sweeper_start if cfg.sweeper_start>0 else "首步后出发"
		words(start,1100,134,17,WHITE)
		words("被追上即结束",1049,157,14,MUTED)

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
	if w.actor or w.crossing-w.lead()-d<=range_m:
		var side = "左 → 右" if w.direction>0 else "右 → 左"
		notices.append(["行人  "+side,"横穿中" if w.actor else "%.1f 米"%maxf(0,w.crossing-w.lead()-d),gold])
		var offset = game.width_at(w.crossing)*.5*w.direction
		forecast_line(Vector3(-offset,.1,-w.crossing),Vector3(offset,.1,-w.crossing),gold)
	var b = game.traffic
	var road = -b.bike.position.z if b.bike else b.next_crossing
	if b.bike or road-b.lead()-d<=range_m:
		var dir = b.direction if b.bike else -b.direction
		var edge = game.width_at(road)*.5*dir
		forecast_line(Vector3(-edge,.1,-road),Vector3(edge,.1,-road),MINT)
		var status = "横穿中" if b.bike else "%.1f 米"%maxf(0,road-b.lead()-d)
		notices.append(["车  "+("左 → 右" if dir>0 else "右 → 左"),status,MINT])
	if game.dog or game.next_dog-d<=range_m:
		var p = game.dog.position if game.dog else Vector3(game.dog_x,0,-game.next_dog-6)
		var where = "左侧" if p.x<-.25 else ("右侧" if p.x>.25 else "中间")
		notices.append(["狗  "+where+"迎面","已出现" if game.dog else "%.1f 米"%maxf(0,game.next_dog-d),cyan])
		for i in 6:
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
		var p = game.warning.position
		forecast_line(p+Vector3.LEFT*2.2,p,pink)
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
		if not patch.round and is_equal_approx(patch.size.x,game.ground.WHEEL_STEP):
			var half = Vector2(0,radius.y)
			draw_line(center-half,center+half,Color("ff573e75"),radius.x*2+1)
			for edge in [half,-half]:
				draw_line(center+edge-Vector2(radius.x,0),center+edge+Vector2(radius.x,0),Color("ff592e"),3)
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

func _draw():
	if not game:
		return
	draw_scan()
	if game.vacuum_left>0 and not game.dead:
		draw_fan()
	box(20,20,277,294,INK)
	words("鼠标",39,53,18,MINT)
	words("控制落脚方向",112,53)
	words("空格",39,81,18,MINT)
	words("按住蓄力，松开起跳" if game.shoes.kind==9 else "按住蓄力，松开迈步",112,81)
	var hint = "手动蓄力，满蓄后自动出脚"
	words(hint,39,109,16,MUTED)
	draw_line(Vector2(39,121),Vector2(278,121),Color("415969"),1)
	icon(52,144,21)
	words("回血",77,150,16)
	draw_texture_rect(items[11],Rect2(136,129,28,28),false)
	words("扩容不回血",173,150,15,GOLD)
	for k in [4,5,6]:
		draw_texture_rect(items[9 if k==4 else k],Rect2(37,158+(k-4)*30,29,29),false)
	words("鞋子       弹簧鞋跳跃，雨靴防污",77,178,14,GOLD)
	words("闹钟       减速免强制",77,208,16,VIOLET)
	words("吸尘器   清理前方粪便",77,238,16,MINT)
	draw_texture_rect(items[13],Rect2(37,247,29,29),false)
	words("探测器   显影污迹，预判落点",77,268,16,MINT)
	words("左键使用主动道具，Esc 暂停",39,298,15,MUTED)
	box(1030,20,52,48,INK)
	box(1048,34,5,20,WHITE,2)
	box(1059,34,5,20,WHITE,2)
	box(1092,20,168,48,INK)
	words("F1    开发者调参",1092,51,18,WHITE,168)
	if game.dead:
		return
	draw_sweeper()
	if game.scan_left>0:
		forecast()
	var area = game.course.environment(game.distance)
	box(1030,178,230,46,INK)
	words("%02d    %s"%[int(game.distance/30)+1,game.course.NAMES[area]],1030,208,18,WHITE,230)
	var shoe = game.shoes
	box(194,582,142,120,INK)
	if shoe.kind:
		draw_texture_rect(items[shoe.kind],Rect2(199,588,44,44),false)
		words(shoe.NAMES[shoe.kind],249,618,18,GOLD)
		words(shoe.effect(),194,651,16,WHITE,142)
		box(210,660,110,6,Color("415d70"),3)
		box(210,660,110.0*shoe.remaining/shoe.capacity(),6,MINT,3)
		words(("剩余 %d 跳" if shoe.kind==9 else "剩余 %d 步")%shoe.remaining,194,689,15,MUTED,142)
	else:
		words("光脚",194,632,21,WHITE,142)
		words("踩污物扣心",194,668,16,MUTED,142)
	box(944,582,142,120,INK)
	if game.held:
		draw_texture_rect(items[game.held],Rect2(987,589,56,56),false)
		words(ACTIVES[game.held],944,663,17,WHITE,142)
		words("左键使用",944,688,16,MINT,142)
	else:
		words("主动道具",944,629,17,MUTED,142)
		words("空槽",944,664,19,WHITE,142)
	if game.vacuum_left>0:
		box(944,532,142,42,INK)
		words("吸尘 %.1f 秒"%game.vacuum_left,944,559,16,MINT,142)
	if game.scan_left>0:
		var y = 482 if game.vacuum_left>0 else 532
		box(944,y,142,42,INK)
		words("探测 %.1f 秒"%game.scan_left,944,y+27,16,MINT,142)
	var cfg = game.cfg
	var scale_px = minf(340.0/cfg.max_step,536.0/(cfg.max_step+cfg.jump_bonus))
	var base = cfg.max_step*scale_px
	var length = game.reach()*scale_px
	var x = 640-length*.5
	box(350,582,580,120,INK,20)
	for i in game.health.capacity:
		icon(378+i*22,609,20,i<game.health.hp)
	words("%.2f 米"%game.distance,578,619,24,WHITE,166)
	words("双脚弹跳" if shoe.kind==9 else "下一步  %s脚"%("右" if game.side else "左"),786,616,18,MUTED)
	var f = maxf(0,game.charge) if game.swing<0 else game.last_charge
	var stride = lerpf(cfg.min_step,game.reach(),f)
	box(x,634,length,14,Color("415d70"),7)
	if shoe.bonus()>0:
		box(x+base,634,length-base,14,Color("98712d"),5)
	box(x,634,minf(stride*scale_px,base),14,MINT,7)
	if stride>cfg.max_step:
		box(x+base,634,(stride-cfg.max_step)*scale_px,14,GOLD,5)
	if shoe.bonus()>0:
		draw_line(Vector2(x+base,631),Vector2(x+base,651),WHITE,2)
	words(("跳距 %.2f / %.2f 米" if shoe.kind==9 else "步幅 %.2f / %.2f 米")%[stride,game.reach()],371,683,16)
	var state = "按住空格蓄力"
	if game.swing>=0:
		state = "腾空中" if shoe.kind==9 else "迈步中"
	elif game.charge>=0:
		state = "松手起跳" if shoe.kind==9 else "松手迈步"
		if game.charge>=1 and game.slow_left<=0:
			state = "满蓄即将出脚"
	words(state,590,683,16,MUTED,130)
	var effects = ""
	if game.slow_left>0:
		effects += "满蓄可停 %.1fs"%game.slow_left
	words(effects,721,683,16,VIOLET if game.slow_left>0 else GOLD,200)
	var msg = game.feedback if game.feedback_time>0 else ""

	if game.dog and msg=="":
		msg = "踩中狗脚下的金圈可获得道具"
	if game.scan_left>0 and game.traffic.bike and game.traffic.dirty and msg=="":
		msg = "跨过沾粪的车辙！"
	elif game.traffic.bike and game.traffic.travel_x<game.traffic.half_width and msg=="" and not game.traffic.claimed:
		msg = "落点变金时出脚，踩车拿道具"
	elif msg=="" and game.width_at(game.distance+2)<cfg.width:
		msg = "橙色路沿处收窄，注意落脚"
	if game.flock.active and game.flock.wave<3:
		msg = "迁徙鸟群   %d / 3   躲开红圈！"%(game.flock.wave+1)
		box(1030,233,230,47,Color("9f313af7"))
		words("精英来袭   ·   迁徙鸟群",1030,264,18,WHITE,230)
	elif game.bird:
		msg = "鸟袭！快走出红圈"
	if msg!="":
		box(20,324,277,45,INK)
		words(msg,20,353,16,WHITE,277)
	if game.show_input:
		box(20,379,308,190,INK,14)
		words("F2   输入记录    排队 %d"%game.stride.queue.size(),34,405,16,MINT)
		for i in game.journal.recent.size():
			words(game.journal.recent[i],34,429+i*24,14,WHITE)
