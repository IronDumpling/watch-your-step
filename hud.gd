extends Control

const INK = Color("122c41f5")
const WHITE = Color("fffdf3")
const MUTED = Color("b3cdd9")
const MINT = Color("25e2bc")
const GOLD = Color("ffc43d")
const VIOLET = Color("d6aaff")
var game
var alarm
var heart

func setup(root):
	game = root
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heart = game.heart_shape()
	alarm = make_alarm()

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

func icon(x,y,sz):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*sz)
	draw_colored_polygon(heart,Color("ff385a"))
	draw_set_transform(Vector2.ZERO)

func _draw():
	if not game:
		return
	box(20,20,277,202,INK)
	words("鼠标",39,53,18,MINT)
	words("控制落脚方向",112,53)
	words("空格",39,81,18,MINT)
	words("按住蓄力，松开迈步",112,81)
	var hint = "首步后自动蓄力，满蓄出脚" if game.cfg.start_auto==0 else "%d 米后自动蓄力，满蓄出脚"%game.cfg.start_auto
	words(hint,39,109,16,MUTED)
	draw_line(Vector2(39,121),Vector2(278,121),Color("415969"),1)
	icon(52,144,21)
	words("红心回血",77,150,17)
	words("»",41,181,29,GOLD)
	words("临时加大步幅",77,178,17)
	draw_texture_rect(alarm,Rect2(39,187,25,25),false)
	words("子弹时间",77,207,17)
	box(1092,20,168,48,INK)
	words("F1    开发者调参",1092,51,18,WHITE,168)
	if game.dead:
		return
	var cfg = game.cfg
	var scale_px = minf(340.0/cfg.max_step,536.0/(cfg.max_step+cfg.bonus))
	var base = cfg.max_step*scale_px
	var length = game.reach()*scale_px
	var x = 640-length*.5
	box(350,582,580,120,INK,20)
	var count = game.lives if game.lives<=9 else 1
	for i in count:
		icon(383+i*22,609,20)
	if game.lives>9:
		words("× %d"%game.lives,400,616,19)
	words("%.2f 米"%game.distance,578,619,24,WHITE,166)
	words("下一步  %s脚"%("右" if game.side else "左"),786,616,18,MUTED)
	var f = maxf(0,game.charge) if game.swing<0 else game.last_charge
	var stride = lerpf(cfg.min_step,game.reach(),f)
	box(x,634,length,14,Color("415d70"),7)
	if game.boost_left>0:
		box(x+base,634,length-base,14,Color("98712d"),5)
	box(x,634,minf(stride*scale_px,base),14,MINT,7)
	if stride>cfg.max_step:
		box(x+base,634,(stride-cfg.max_step)*scale_px,14,GOLD,5)
	if game.boost_left>0:
		draw_line(Vector2(x+base,631),Vector2(x+base,651),WHITE,2)
	words("步幅 %.2f / %.2f 米"%[stride,game.reach()],371,683,16)
	var state = "按住空格起步" if game.distance==0 else "自由迈步"
	if game.swing>=0:
		state = "迈步中"
	elif game.charge>=0:
		state = "满蓄" if game.charge>=1 else ("自动蓄力中" if game.auto_charge else "松开空格迈步")
	elif game.wait_limit()>=0:
		var left = maxf(0,game.wait_limit()-game.idle)
		var slow_part = minf(game.slow_left,left/cfg.slow)
		state = "%.1f 秒后蓄力"%(left+slow_part*(1-cfg.slow))
	words(state,590,683,16,MUTED,130)
	var effects = ""
	if game.boost_left>0:
		effects += "大步 %.1fs  "%game.boost_left
	if game.slow_left>0:
		effects += "慢速 %.1fs"%game.slow_left
	words(effects,721,683,16,VIOLET if game.slow_left>0 else GOLD,200)
	var msg = game.feedback if game.feedback_time>0 else ""
	if game.dog and msg=="":
		msg = "踩中狗脚下的金圈可获得道具"
	if game.traffic.bike and msg=="":
		msg = "跨过棕色脏车辙！" if game.traffic.dirty else "自行车横穿，留意轮迹"
	elif msg=="" and game.width_at(game.distance+2)<cfg.width:
		msg = "橙色路沿处收窄，注意落脚"
	if game.bird:
		msg = "鸟袭！快走出红圈"
	if msg!="":
		box(20,232,277,45,INK)
		words(msg,20,261,16,WHITE,277)


