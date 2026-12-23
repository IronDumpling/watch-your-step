extends Control

const FILE = "user://preferences.cfg"
const INK = Color("112c3ff8")
const TEAL = Color("38e1bb")
const CREAM = Color("fff9e8")
var game
var screen = ""
var back_to = "home"
var card
var sensitivity = 1.0
var reduced_flash = false
var time = 0.0
var showcase
var title_bird
var moving=false

func setup(root):
	game = root
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font = game.font
	theme.default_font_size = 20
	var file = ConfigFile.new()
	file.load(FILE)
	game.sound.master = file.get_value("options","master",.72)
	game.sound.steps = file.get_value("options","steps",.72)
	game.sound.muted = file.get_value("options","muted",false)
	sensitivity = file.get_value("options","aim",1.0)
	reduced_flash = file.get_value("options","reduce",false)
	if get_tree().get_meta("play_now",false):
		get_tree().remove_meta("play_now")
		resume()
	else:
		for n in game.objects:
			n.hide()
		for patch in game.ground.patches:
			patch.node.hide()
		showcase = game.group(game,Vector3.ZERO)
		for i in [-1,1]:
			for j in 6:
				var point = Vector3(i*(2.12+.32*sin(j*2)),.2,-j*1.09)
				game.part(showcase,point,Vector3(1.28,.92,1.5),"53b363" if j%2 else "288b70",1)
				game.part(showcase,point+Vector3(-i*.31,.4,.15),Vector3.ONE*.17,"fff6ce",1)
		for i in 3:
			var tuft=game.part(showcase,Vector3(-1.38+i*.11,.13,-1.38),Vector3(.065,.33,.055),"56a45f")
			tuft.rotation.z=(1-i)*.46
		var pile = game.group(showcase,Vector3(.58,0,.51))
		for i in 3:
			var w = .59-i*.14
			game.part(pile,Vector3(.04*i,.12+.14*i,0),Vector3(w,.28,w),"713820",1)
		title_bird = game.group(showcase,Vector3(.9,2.42,-.42))
		game.part(title_bird,Vector3.ZERO,Vector3(.68,.36,.45),"fffaf3",1)
		game.part(title_bird,Vector3(-.34,.01,.04),Vector3(.27,.13,.18),game.GOLD)
		for i in [-1,1]:
			game.part(title_bird,Vector3(.02,.08,i*.35),Vector3(.31,.075,.57),game.NAVY)
		game.part(title_bird,Vector3(-.2,.07,.17),Vector3.ONE*.068,game.NAVY,1)
		game.cam.size=3.8
		game.cam.rotation_degrees=Vector3(-28,0,0)
		game.cam.position=Vector3(-1.19,4.14,5.52)
		game.body.rotation.y=2.8
		game.aim.hide()
		game.hud.hide()
		for foot in game.feet:
			foot.rotation.y=2.8
		open("home")
		if get_tree().has_meta("slide_home"):
			get_tree().remove_meta("slide_home")
			card.position.x=-465
			create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(card,"position:x",86.0,.4)

func save():
	var file = ConfigFile.new()
	for pair in [["master",game.sound.master],["steps",game.sound.steps],["muted",game.sound.muted],["aim",sensitivity],["reduce",reduced_flash]]:
		file.set_value("options",pair[0],pair[1])
	file.save(FILE)

func _process(dt):
	if visible and not moving and is_instance_valid(showcase):
		time+=dt
		game.body.position.y=.89+.024*sin(time*3)
		game.body.rotation.y=2.8+.09*sin(time*1.3)
		title_bird.position.y=2.42+sin(time*3)*.065
		for i in [2,3]:
			title_bird.get_child(i).rotation.x=sin(time*11)*(.72 if i==2 else -.72)

func style(c,r=15):
	var bg=StyleBoxFlat.new()
	bg.bg_color=c
	bg.set_corner_radius_all(r)
	return bg

func word(s,x,y,w,h,px,color=CREAM):
	var l=Label.new()
	l.text=s
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	card.add_child(l)
	return l

func button(s,y,action,primary=false,x=38,w=362):
	var b=Button.new()
	b.text=s
	b.position=Vector2(x,y)
	b.size=Vector2(w,56)
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal",style(TEAL if primary else Color("21465b")))
	b.add_theme_stylebox_override("hover",style(Color("68f4cc") if primary else Color("305d74")))
	b.add_theme_stylebox_override("pressed",style(Color("ffca53")))
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,INK if primary or state=="font_pressed_color" else CREAM)
	b.pressed.connect(func():
		if moving:
			return
		game.sound.play("tap")
		action.call())
	card.add_child(b)

func slider(title,y,initial,low,high,key):
	word(title,38,y,250,31,18)
	var value=word("",306,y,90,31,18,TEAL)
	var bar=HSlider.new()
	bar.position=Vector2(38,y+33)
	bar.size=Vector2(362,24)
	bar.min_value=low
	bar.max_value=high
	bar.step=.01
	bar.value=initial
	var update=func(v):
		value.text="%d %%"%roundi(100*v)
		if key=="aim":
			sensitivity=v
		else:
			game.sound.set(key,v)
			game.sound.update_volume()
	update.call(initial)
	bar.value_changed.connect(update)
	bar.drag_ended.connect(func(_changed):
		save()
		game.sound.play("step" if key=="steps" else "tap"))
	card.add_child(bar)

func toggle(title,y,initial,key):
	var b=CheckBox.new()
	b.text=title
	b.add_theme_font_size_override("font_size",18)
	b.position=Vector2(34,y)
	b.size=Vector2(362,40)
	b.button_pressed=initial
	b.toggled.connect(func(v):
		if key=="mute":
			game.sound.muted=v
			game.sound.update_volume()
		else:
			reduced_flash=v
		save()
		game.sound.play("tap"))
	card.add_child(b)

func open(page):
	if is_instance_valid(card):
		card.hide()
		card.queue_free()
	screen=page
	show()
	card=Panel.new()
	card.position=Vector2(86,69) if is_instance_valid(showcase) else Vector2(421,69)
	card.size=Vector2(438,582)
	card.add_theme_stylebox_override("panel",style(INK,29))
	add_child(card)
	if page=="home":
		word("W A T C H   Y O U R   S T E P",38,35,370,32,17,TEAL)
		word("小心脚下",32,63,385,113,79)
		word("本地最佳   %.2f 米"%(game.scores.front() if game.scores else 0.0),40,176,360,36,21,Color("ffcd64"))
		button("开始游戏",247,resume,true)
		button("排行榜",317,open.bind("scores"))
		button("设  置",387,settings)
		button("操作指南",457,open.bind("guide"))
		word("左手滑动瞄准   ·   右手按住蓄力，松手出发",38,529,385,28,16,Color("b8d5df"))
	elif page=="guide":
		word("操作指南",38,36,362,65,42)
		word("左侧滑杆控制方向，居中直行。\n\n按住右侧圆键蓄力，松手迈步。\n自动蓄力时，轻点圆键提前出发。\n\n点击右侧道具槽即可使用。\n\n注意路面污物和身后的扫地车！",38,113,370,305,19)
		button("返回",488,open.bind("home"),true)
	elif page=="pause":
		word("游戏暂停",38,36,362,65,42)
		word("已走 %.2f 米"%game.distance,38,110,362,48,23,TEAL)
		button("继续游戏",196,resume,true)
		button("设  置",267,settings)
		button("重新开始",338,restart)
		button("返回主菜单",409,home)
		word("点击继续游戏，返回赛道",38,506,380,36,17)
	elif page=="settings":
		word("游戏设置",38,22,360,65,36)
		slider("音效总音量",106,game.sound.master,0,1,"master")
		slider("脚步与弹跳音量",188,game.sound.steps,0,1,"steps")
		slider("瞄准灵敏度",270,sensitivity,.3,2,"aim")
		toggle("静音",348,game.sound.muted,"mute")
		toggle("减弱闪屏",398,reduced_flash,"reduce")
		word("自动保存到本机",38,451,362,30,16,TEAL)
		button("返回",494,back,true)
	else:
		var over=page=="over"
		word(game.end_reason if over else "本地排行榜",38,25,378,64,31)
		word("本次 %.2f 米"%game.distance if over else "最远距离   /   前五名",38,91,365,45,21,TEAL)
		for i in 5:
			word("%02d"%(i+1),39,157+49*i,70,39,21,Color("ffcb4d") if i==0 else TEAL)
			word("%.2f 米"%game.scores[i] if game.scores.size()>i else "—",145,157+49*i,240,39,22)
		if over:
			button("再走一次",420,restart,true)
		button("返回主菜单",491,home if over else open.bind("home"),not over)

func settings():
	back_to=screen
	open("settings")

func back():
	if screen=="settings":
		save()
		open(back_to)
	elif screen in ["scores","guide"]:
		open("home")
	elif screen=="pause":
		resume()
	elif screen=="over":
		home()

func resume():
	if moving:
		return
	if is_instance_valid(showcase):
		travel(false)
		return
	if game.charge>=0 and not Input.is_key_pressed(KEY_SPACE):
		game.auto_charge=true
	game.hud.show()
	screen=""
	hide()

func restart():
	get_tree().set_meta("play_now",true)
	get_tree().reload_current_scene()

func home():
	if not moving:
		travel(true)

func travel(returning):
	moving=true
	screen="transition"
	var cam=game.cam
	var actor=game.body
	var anchor=Vector3(actor.position.x,0,actor.position.z)
	var start_pos=cam.position
	var start_size=cam.size
	var start_pitch=cam.rotation_degrees.x
	var start_yaw=actor.rotation.y
	var start_roll=actor.rotation.z
	var start_height=actor.position.y
	var starts=[game.feet[0].position,game.feet[1].position]
	var end_pos=anchor+Vector3(-1.19,4.14,5.52) if returning else Vector3(0,10,5.65)
	var card_x=card.position.x
	game.aim.hide()
	game.hud.show()
	var props=[]
	var sizes={}
	if not returning:
		props=game.objects.duplicate()
		for patch in game.ground.patches:
			props.append(patch.node)
		for n in props:
			sizes[n]=n.scale
			n.show()
	var animate=func(t):
		var f=smoothstep(0,1,t)
		var play=1-f if returning else f
		cam.position=start_pos.lerp(end_pos,f)
		cam.rotation_degrees.x=lerpf(start_pitch,-28 if returning else -51,f)
		cam.size=lerpf(start_size,3.8 if returning else game.cfg.zoom,f)
		actor.rotation.y=lerpf(start_yaw,2.8 if returning else 0,smoothstep(.06,.91,t))
		actor.rotation.z=start_roll*(1-f)
		actor.position.y=lerpf(start_height,.89,f)+.045*absf(sin(TAU*f))
		for i in 2:
			var foot=game.feet[i]
			foot.position=starts[i].lerp(anchor+Vector3((i*2-1)*.19,0,0),f)
			foot.position.y+=.12*maxf(0,sin(TAU*f)*(1 if i else -1))
			foot.rotation.y=actor.rotation.y
		game.align_legs()
		var slide=smoothstep(0,.59,t)
		card.position.x=lerpf(card_x,-465,slide)
		card.modulate.a=1-slide
		var alpha=smoothstep(.38,.98,play)
		game.hud.position.y=120*(1-alpha)
		game.hud.modulate.a=alpha
		if not returning:
			showcase.position.y=-1.6*smoothstep(.08,.8,f)
			title_bird.position=Vector3(.9+5*f,2.42+4*f-showcase.position.y,-.42-3*f)
			for i in [2,3]:
				title_bird.get_child(i).rotation.x=sin(time*11+t*18)*(.72 if i==2 else -.72)
			for n in props:
				n.scale=sizes[n]*maxf(.001,smoothstep(.25,.92,f))
	animate.call(0.0)
	await create_tween().tween_method(animate,0.0,1.0,.86).finished
	if returning:
		await restore_title()
	else:
		showcase.queue_free()
		showcase=null
		game.pose(0)
		game.preview()
		game.aim.show()
		moving=false
		resume()

func restore_title():
	var tree=get_tree()
	# Keep the last camera frame over the level reset, including the scene swap.
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var cover=CanvasLayer.new()
		cover.layer=100
		var still=TextureRect.new()
		still.texture=ImageTexture.create_from_image(get_viewport().get_texture().get_image())
		still.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		still.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tree.root.add_child(cover)
		cover.add_child(still)
		still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tree.scene_changed.connect(func():
			var fade=cover.create_tween()
			fade.tween_property(still,"modulate:a",0.0,.26)
			fade.tween_callback(cover.queue_free),CONNECT_ONE_SHOT)
	tree.set_meta("slide_home",true)
	tree.reload_current_scene()
