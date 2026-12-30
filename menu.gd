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
var shake = true
var reduced_flash = false
var time = 0.0
var showcase
var title_bird
var moving=false
const POPUPS = ["settings","guide","scores"]
var switching = false
var pending_back = false
var arrival = ""
var stage = preload("res://transition.gd").new()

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
	shake = file.get_value("options","shake",true)
	reduced_flash = file.get_value("options","reduce",false)
	stage.setup(game)
	if arrival=="restart":
		stage.enter(true)
	elif get_tree().get_meta("play_now",false):
		get_tree().remove_meta("play_now")
		resume()
	else:
		stage.title_floor()
		showcase = game.group(game,Vector3.ZERO)
		game.park.title_garden(showcase)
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
		title_pose()
		open("home")
		if arrival=="home":
			stage.reveal_home()

func save():
	var file = ConfigFile.new()
	for pair in [["master",game.sound.master],["steps",game.sound.steps],["muted",game.sound.muted],["aim",sensitivity],["reduce",reduced_flash],["shake",shake]]:
		file.set_value("options",pair[0],pair[1])
	file.save(FILE)

func title_pose():
	for i in 2:
		var foot = game.feet[i]
		foot.position = Vector3((i*2-1)*.19,0,0).rotated(Vector3.UP,2.8)
		foot.rotation.y = 2.8
	game.hero.animate(0,true)
	game.park.follow()

func _process(dt):
	if visible and not moving and is_instance_valid(showcase):
		time+=dt
		game.body.position.y=.89+.024*sin(time*3)
		game.body.rotation.y=2.8+.09*sin(time*1.3)
		game.hero.tick(dt)
		title_pose()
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

func coins(x,y,text):
	var icon = TextureRect.new()
	icon.texture = game.hud.coin
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(x,y)
	icon.size = Vector2(29,29)
	card.add_child(icon)
	word(text,x+34,y,300,29,18,Color("ffcd64"))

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
		if moving or switching:
			return
		game.sound.play("tap")
		action.call())
	card.add_child(b)
	return b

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
		elif key=="shake":
			shake=v
		else:
			reduced_flash=v
		save()
		game.sound.play("tap"))
	card.add_child(b)

func title():
	card.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	card.position = Vector2(86,69)
	var logo = Control.new()
	logo.position = Vector2(221,176)
	logo.rotation = -.055
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(logo)
	logo.draw.connect(func():
		for y in [8,0]:
			logo.draw_string_outline(game.font,Vector2(-260,y),"小心脚下",HORIZONTAL_ALIGNMENT_CENTER,520,108,19,INK)
		logo.draw_string(game.font,Vector2(-260,0),"小心脚下",HORIZONTAL_ALIGNMENT_CENTER,520,108,CREAM)
		logo.draw_style_box(style(INK,19),Rect2(-148,22,296,38))
		logo.draw_string(game.font,Vector2(-148,48),"W A T C H   Y O U R   S T E P",HORIZONTAL_ALIGNMENT_CENTER,296,16,TEAL))
	var best = game.scores.front() if game.scores else 0.0
	var record_text = "最佳   %.1f 米"%best
	var record_label = word(record_text,55,280,332,40,20,Color("ffc43d"))
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record_label.add_theme_stylebox_override("normal",style(INK,20))
	record_label.size.x = 202
	coins(270,285,str(game.movers.wallet_total()))
	var start = button("开始游戏",346,resume,true,55,332)
	start.size.y = 76
	start.pivot_offset = start.size*.5
	start.add_theme_font_size_override("font_size",32)
	for state in ["normal","hover","pressed"]:
		var bg = style(Color("ffdc65") if state=="hover" else Color("ffc43d"),29)
		bg.set_border_width_all(4)
		bg.border_width_bottom = 5 if state=="pressed" else 9
		bg.border_color = INK
		start.add_theme_stylebox_override(state,bg)
	start.draw.connect(func():
		start.draw_colored_polygon(PackedVector2Array([Vector2(58,23),Vector2(58,47),Vector2(77,35)]),INK))
	start.button_down.connect(func(): start.scale=Vector2.ONE*.96)
	start.button_up.connect(func(): start.scale=Vector2.ONE)
	var actions = [open.bind("scores"),guide,settings]
	for i in 3:
		var b = button(["排行","图鉴","设置"][i],459,actions[i],false,50+i*118,106)
		b.size.y = 46
		b.add_theme_stylebox_override("normal",style(INK,23))
		b.add_theme_font_size_override("font_size",19)

func guide():
	back_to=screen
	open("guide")

func reference():
	word("随身图鉴",38,22,362,58,34)
	word("鼠标瞄准，按住空格蓄力，松开迈步。",38,85,374,28,18)
	word("满蓄会自动出脚。左键使用主动道具。",38,114,374,28,18)
	var lines = [[11,"红心回血，金色容器只增加上限"],[8,"雨靴防污，步数耗尽后脱鞋"],[4,"高跷鞋增高、加大步幅，能顶到低飞的鸟"],[9,"弹簧鞋双脚跳跃，每跳消耗一次耐久"],[5,"闹钟减慢时间，满蓄后可等待"],[6,"吸尘器逐渐吸净污物，吸完再踩"],[13,"探测器显示污迹并预测移动路线"],[12,"EMP 让汽车和扫地车短路"]]
	for i in lines.size():
		var y = 152+i*41
		var icon = TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(38,y)
		icon.size = Vector2(34,34)
		icon.texture = game.hud.items[lines[i][0]]
		card.add_child(icon)
		word(lines[i][1],87,y,325,34,17)
	button("返回",494,back,true)

func swap_cards(previous,closing):
	switching = true
	previous.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	previous.pivot_offset = previous.size*.5
	card.pivot_offset = card.size*.5
	var rest = card.position
	var duration = .12 if closing else .09
	var tween = create_tween().set_parallel()
	tween.tween_property(previous,"modulate:a",0.0,duration)
	tween.tween_property(previous,"scale",Vector2.ONE*(.9 if closing else .96),duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(previous,"position:y",previous.position.y+(16 if closing else -8),duration)
	tween.tween_callback(previous.queue_free).set_delay(duration)
	card.modulate.a = 0
	card.scale = Vector2.ONE*(.97 if closing else .88)
	card.position.y += -8 if closing else 20
	var delay = duration-.025
	var settle = .14 if closing else .22
	tween.tween_property(card,"modulate:a",1.0,.115).set_delay(delay)
	tween.tween_property(card,"position",rest,settle).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(card,"scale",Vector2.ONE,settle).set_delay(delay).set_trans(Tween.TRANS_CUBIC if closing else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	switching = false
	if pending_back:
		pending_back = false
		back()

func open(page):
	if moving or switching:
		return
	var previous = card
	var closing = screen in POPUPS
	var animate = is_instance_valid(previous) and (closing or page in POPUPS)
	if is_instance_valid(previous) and not animate:
		previous.hide()
		previous.queue_free()
	screen=page
	show()
	card=Panel.new()
	card.position=Vector2(86,69) if is_instance_valid(showcase) else Vector2(421,69)
	card.size=Vector2(438,582)
	card.add_theme_stylebox_override("panel",style(INK,29))
	add_child(card)
	if page=="home":
		title()
	elif page=="guide":
		reference()
	elif page=="pause":
		word("游戏暂停",38,36,362,65,42)
		word("已走 %.2f 米"%game.distance,38,110,362,48,23,TEAL)
		button("继续游戏",196,resume,true)
		button("图鉴",267,guide,false,38,174)
		button("设置",267,settings,false,226,174)
		button("重新开始",338,restart)
		button("返回主菜单",409,home)
		word("Esc 继续游戏     ·     F1 开发者调参" if game.panel.developer_build() else "Esc 继续游戏",38,506,380,36,17)
	elif page=="settings":
		word("游戏设置",38,22,360,65,36)
		slider("音效总音量",106,game.sound.master,0,1,"master")
		slider("脚步与弹跳音量",188,game.sound.steps,0,1,"steps")
		slider("瞄准灵敏度",270,sensitivity,.3,2,"aim")
		toggle("静音",348,game.sound.muted,"mute")
		toggle("减弱闪屏",398,reduced_flash,"reduce")
		toggle("碰撞镜头震动",444,shake,"shake")
		button("返回",494,back,true,38,174)
		button("退出游戏",494,get_tree().quit,false,226,174)
	elif page=="over":
		card.size.y = 412
		card.position.y = 154
		var best = game.scores.front() if game.scores else game.furthest
		word(game.end_reason,22,24,394,42,23).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		word("%.2f 米"%game.furthest,12,72,414,80,52,Color("ffcd64")).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		word("最佳   %.2f 米"%best,20,152,398,42,20,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var tokens = str(game.movers.wallet_total())
		if game.journal.mode!="human":
			tokens += "（测试局不保存）"
		coins(202-game.font.get_string_size(tokens,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x*.5,192,tokens)
		button("再走一次    R",233,restart,true)
		button("返回主菜单",309,home)
		card.pivot_offset=card.size*.5
		card.scale=Vector2.ONE*.92
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(card,"scale",Vector2.ONE,.22)
	else:
		word("本地排行榜",38,25,378,64,31)
		word("最远距离   /   前五名",38,91,365,45,21,TEAL)
		for i in 5:
			word("%02d"%(i+1),39,157+49*i,70,39,21,Color("ffcb4d") if i==0 else TEAL)
			word("%.2f 米"%game.scores[i] if game.scores.size()>i else "—",145,157+49*i,240,39,22)
		button("返回主菜单",491,open.bind("home"),true)

	if animate:
		swap_cards(previous,closing)

func settings():
	back_to=screen
	open("settings")

func back():
	if switching:
		pending_back = screen in POPUPS
		return
	if screen=="settings":
		save()
		open(back_to)
	elif screen=="guide":
		open(back_to)
	elif screen=="scores":
		open("home")
	elif screen=="pause":
		resume()
	elif screen=="over":
		home()

func resume():
	if moving or switching:
		return
	if is_instance_valid(showcase):
		stage.enter(false)
		return
	game.journal.begin()
	game.reconcile_input()
	game.hud.show()
	screen=""
	hide()

func restart():
	if not moving:
		game.journal.close_run(game,"restart")
		stage.leave(true)

func home():
	if not moving:
		game.journal.close_run(game,"home")
		stage.leave(false)
