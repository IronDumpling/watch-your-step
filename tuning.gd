extends PanelContainer

const SPEC = {
	"sweeper_speed":["扫地车初速 · 米/秒",.7,.05,4,.05],
	"acceleration":["加速度 · 米/秒²",.004,0,.1,.001],
	"speed_cap":["扫地车限速 · 米/秒",2.5,.1,5,.05],
	"fold_seconds":["扫地杆伸缩时间 · 秒",1.25,.25,3,.05],
	"sweeper_start":["扫地车出现 · 米",10,0,200,1],
	"sweeper_gap":["扫地车初始距离 · 米",5,.5,20,.5],
	"player_mass":["玩家重量",1,.1,6,.1],
	"bird_mass":["鸟类重量",.1,.1,6,.1],
	"dog_mass":["狗重量",.4,.1,6,.1],
	"walker_mass":["行人重量",.7,.1,6,.1],
	"bike_mass":["自行车重量",1.2,.1,6,.1],
	"car_mass":["汽车重量",3,.1,10,.1],
	"shake_px":["碰撞震动上限 · 像素",7,0,15,.5],
	"hit_pause":["等重碰撞停顿 · 秒",.08,0,.25,.01],
	"push_distance":["标准击退距离 · 米",1,.1,2.5,.05],
	"car_push":["汽车正常击退倍率",1.4,.1,3,.05],
	"clock_impact":["子弹时间冲击系数",.28,0,1,.01],
	"emp_impact":["EMP 冲击系数",.14,0,1,.01],
	"push_time":["击退时间 · 秒",.35,.18,.8,.01],
	"push_gravity":["击退重力 · 米/秒²",25,6,36,1],
	"launch_time":["物件撞屏飞行时间 · 秒",.26,.12,.65,.01],
	"max_lives":["绝对生命上限",5,1,9,1],
	"heart_chance":["生命类道具概率",.1,0,.5,.01],
	"heart_spacing":["生命类最小间距 · 米",30,0,120,1],
	"scan_unlock":["探测器解锁 · 米",10,0,100,1],
	"scan_ahead":["事件触发预警距离 · 米",12,4,24,1],
	"walker_start":["行人首次横穿 · 米",39,5,150,1],
	"walker_gap":["行人间隔 · 米",19,9,90,1],
	"walker_speed":["行人速度 · 米/秒",1.45,.7,4,.05],
	"scan_time":["探测持续 · 现实秒",12,1,40,.5],
	"boot_unlock":["雨靴解锁 · 米",35,0,250,1],
	"stilt_unlock":["高跷鞋解锁 · 米",45,0,300,1],
	"spring_unlock":["弹簧鞋解锁 · 米",70,0,300,1],
	"shoe_chance":["鞋子出现概率",.12,0,.6,.01],
	"shoe_spacing":["鞋子最小间距 · 米",45,10,200,1],
	"first_pile":["首次静态粪堆 · 米",5,0,30,1],
	"intro_gap":["教学粪堆间距 · 米",5,2,15,1],
	"first_item":["首件吸尘器 · 米",15,1,200,1],
	"intro_span":["首件后教学距离 · 米",10,0,60,1],
	"zone_length":["每个区域长度 · 米",100,30,500,1],
	"zone_pairs":["双堆起点 · 区域进度 %",50,0,100,5],
	"zone_peak":["密集段起点 · 区域进度 %",75,0,100,5],
	"zone_rest":["区末静态留白 · 米",5,0,12,1],
	"zone_notice":["换区提示 · 秒",1.7,0,5,.1],
	"clock_unlock":["闹钟解锁 · 米",20,0,200,1],
	"container_share":["容器占生命类比例",.5,0,1,.05],
	"container_unlock":["生命容器解锁 · 米",10,0,400,1],
	"stop_unlock":["EMP 解锁 · 米",120,0,400,1],
	"stop_seconds":["EMP 持续 · 现实秒",3,1,10,.5],
	"car_start":["汽车首次迎面驶来 · 米",90,0,400,1],
	"car_gap":["汽车离场后间隔 · 米",36,5,150,1],
	"car_speed":["汽车速度 · 米/秒",3.6,.5,9,.1],
	"bike_lead":["自行车提前出现 · 米",1.65,.6,5,.05],
	"bike_radius":["踩车奖励半径 · 米",.46,.15,.8,.01],
	"flock_start":["首次迁徙鸟群 · 米",60,5,300,1],
	"flock_gap":["鸟群间隔 · 米",65,15,300,1],
	"flock_warning":["鸟群预警 · 秒",1.6,.7,3,.1],
	"piles0":["0–29 米   粪堆数 ±1",7,2,18,1],
	"loot0":["0–29 米   道具数 +0~1",2,1,9,1],
	"piles1":["30–59 米   粪堆数 ±1",10,2,18,1],
	"loot1":["30–59 米   道具数 +0~1",4,1,9,1],
	"piles2":["60–89 米   粪堆数 ±1",13,2,18,1],
	"loot2":["60–89 米   道具数 +0~1",5,1,9,1],
	"piles3":["90–119 米   粪堆数 ±1",15,2,18,1],
	"loot3":["90–119 米   道具数 +0~1",6,1,9,1],
	"piles4":["120+ 米   粪堆数 ±1",17,2,18,1],
	"loot4":["120+ 米   道具数 +0~1",7,1,9,1],
	"width":["道路宽度 · 格",4,3,6,1],
	"narrow_width":["窄路宽度 · 格",2,2,5,1],
	"narrow_start":["首次收窄 · 米",12,3,100,1],
	"narrow_len":["窄路长度 · 米",5,2,10,1],
	"narrow_gap":["收窄起点间隔 · 米",24,12,80,1],
	"crossing":["首次自行车横穿 · 米",48,5,100,1],
	"cross_gap":["自行车间隔 · 米",11,6,60,1],
	"bike_speed":["车速 · 米/秒",3.2,1.5,7,.1],
	"smear":["脏车辙宽度 · 米",.54,.3,.8,.02],
	"pile_mass":["每堆粪便初始量",1000,100,3000,50],
	"carry_mass":["单个接触点携带上限",300,50,1000,10],
	"pick_fraction":["接触带走比例",.5,.1,1,.05],
	"foot_loss":["鞋印每步转移量",100,10,300,10],
	"paw_loss":["爪印每步转移量",85,5,300,5],
	"tire_loss":["车辙每 10 厘米转移量",12,1,60,1],
	"zoom":["镜头视野高度",8,7,10,.1],
	"sense":["鼠标角度倍率",1,.4,3,.05],
	"angle":["转向上限 · 度",68,20,80,1],
	"min_step":["最小步幅",.45,.2,.7,.05],
	"max_step":["最大步幅",1.4,.8,2,.05],
	"pace_start":["步速提升起点 · 米",100,0,800,10],
	"pace_span":["步速提升区间 · 米",600,50,2000,10],
	"pace_max":["最高步速倍率",1.9,1,2.5,.05],
	"time":["蓄满秒数",.85,.25,3,.01],
	"ease_in":["起步缓慢程度",2,1,5,.1],
	"ease_out":["末段缓慢程度",2,1,5,.1],
	"delay":["满蓄自动出脚延迟 · 秒",.12,0,.6,.01],
	"swing":["迈步秒数",.28,.1,.6,.01],
	"lives":["初始生命与容量",1,1,9,1],
	"extra":["每次拾取增加红心",1,1,5,1],
	"flash":["闪屏强度",.65,0,1,.05],
	"fade":["闪屏淡出秒数",.42,.15,1,.01],
	"boots":["雨靴耐久 · 步",25,1,80,1],
	"boot_hits":["雨靴额外防污次数",2,0,6,1],
	"heels":["高跷鞋耐久 · 步",15,1,80,1],
	"stilt_lift":["高跷鞋增高 · 米",.85,.1,1.8,.05],
	"stilt_bonus":["高跷鞋步幅增量 · 米",.7,0,1.8,.05],
	"stilt_rise":["高跷鞋升起 · 秒",.28,.05,1,.01],
	"stilt_drop":["高跷鞋脱落回落 · 秒",.18,.05,.6,.01],
	"stilt_sway":["高跷鞋额外摆角 · 度",5,0,12,.5],
	"spring":["弹簧鞋耐久 · 跳",10,1,80,1],
	"jump_height":["弹跳高度 · 米",1.15,.2,2.5,.05],
	"body_radius":["玩家身体碰撞半径 · 米",.26,.1,.55,.01],
	"bird_height":["单鸟飞行高度 · 米",2.8,.25,5,.05],
	"bird_radius":["单鸟碰撞半径 · 米",.44,.1,.9,.01],
	"bird_thickness":["单鸟身体厚度 · 米",.44,.15,.9,.01],
	"flock_height":["鸟群飞行高度 · 米",2.7,.25,5,.05],
	"flock_radius":["鸟群单只碰撞半径 · 米",.36,.1,.9,.01],
	"flock_thickness":["鸟群单只身体厚度 · 米",.35,.15,.9,.01],
	"jump_time":["弹跳滞空时间 · 秒",.48,.3,.85,.01],
	"jump_bonus":["弹簧鞋跳距增量",.9,.1,1.5,.05],
	"vac_seconds":["吸尘器持续 · 现实秒",5,1,30,.5],
	"vac_range":["吸尘距离 · 米",4,1,8,.25],
	"vac_offset":["吸口前移 · 米",.55,0,1.5,.05],
	"vac_clear":["吸完一整堆 · 现实秒",.4,.1,2,.05],
	"vac_pull":["残渣飞入 · 秒",.16,.1,.8,.02],
	"vac_angle":["吸尘扇形角度",100,30,180,5],
	"slow":["闹钟环境倍率",.25,.1,.9,.05],
	"clock_charge":["闹钟蓄力倍率",.7,.3,1,.05],
	"duration":["子弹时间 · 现实秒",6,1,30,.5],
	"bird":["鸟首次出现 · 米",42,0,100,1],
	"period":["鸟间隔 · 米",9,2,40,1],
	"flight":["鸟投放前秒数",1.25,.5,4,.05],
	"fall":["鸟粪下落秒数",.4,.2,2,.05],
	"radius":["鸟袭半径",.92,.4,1.5,.02],
	"dog":["狗首次出现 · 米",25,0,120,1],
	"dog_cross":["每几只狗横穿一次 · 0 关闭",2,0,10,1],
	"dog_ahead":["横穿狗前方距离 · 米",3,1,6,.5],
	"repeat":["狗间隔 · 米",12,2,40,1],
	"speed":["狗速度 · 米/秒",1.65,.6,4,.05],
	"precision":["踩狗奖励半径",.36,.12,.55,.02],
	"trail":["狗排便间隔 · 米",3,2,8,.5]
}
const PATH = "user://tuning.cfg"
var values = {}
var inputs = {}
var enabled
var push_enabled
var graph
var note

func developer_build():
	return OS.has_feature("editor") and not OS.has_feature("template")

func curve(t,v):
	var a = pow(t,v.ease_in)
	return a/(a+pow(1-t,v.ease_out))

func button(parent,title,callback):
	var b = Button.new()
	b.text = title
	b.pressed.connect(callback)
	parent.add_child(b)

func setup(font):
	hide()
	if not developer_build():
		# Never load the editor's local overrides into a distributed game.
		values = {"sweeper_on":true,"push_on":true}
		for key in SPEC:
			values[key] = float(SPEC[key][1])
		return
	enabled = CheckBox.new()
	push_enabled = CheckBox.new()
	graph = Line2D.new()
	note = Label.new()
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	position = Vector2(310,20)
	size = Vector2(950,636)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color("112a40fa")
	bg.set_corner_radius_all(20)
	bg.set_content_margin_all(24)
	add_theme_stylebox_override("panel",bg)
	var layout = HBoxContainer.new()
	layout.add_theme_constant_override("separation",32)
	add_child(layout)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.x = 470
	layout.add_child(scroll)
	var list = VBoxContainer.new()
	scroll.add_child(list)
	var cfg = ConfigFile.new()
	cfg.load(PATH)
	if not cfg.has_section_key("game","hit_pause"):
		var old_defaults = {"bike_mass":.9,"dog":30,"walker_start":33,"bird":28,"crossing":25}
		for key in old_defaults:
			if is_equal_approx(cfg.get_value("game",key,-1.),old_defaults[key]):
				cfg.erase_section_key("game",key)
	if not cfg.has_section_key("game","container_share") and cfg.get_value("game","max_lives",0)==3:
		cfg.erase_section_key("game","max_lives")
	# Migrate only the previous default pair. Preserve custom tuning and future saves.
	if not cfg.has_section_key("game","speed_curve_version") and is_equal_approx(cfg.get_value("game","speed_cap",0.0),1.05) and is_equal_approx(cfg.get_value("game","acceleration",0.0),.005):
		cfg.erase_section_key("game","speed_cap")
		cfg.erase_section_key("game","acceleration")
	enabled.text = "开启扫地车追赶"
	enabled.custom_minimum_size.y = 43
	enabled.button_pressed = cfg.get_value("game","sweeper_on",true)
	values.sweeper_on = enabled.button_pressed
	list.add_child(enabled)
	push_enabled.text = "开启重物碰撞击退"
	push_enabled.button_pressed = cfg.get_value("game","push_on",true)
	values.push_on = push_enabled.button_pressed
	list.add_child(push_enabled)
	for key in SPEC:
		var spec = SPEC[key]
		var row = HBoxContainer.new()
		list.add_child(row)
		var title = Label.new()
		title.text = spec[0]
		title.custom_minimum_size.x = 278
		row.add_child(title)
		var input = SpinBox.new()
		input.custom_minimum_size = Vector2(156,41)
		input.min_value = spec[2]
		input.max_value = spec[3]
		input.step = spec[4]
		input.value = cfg.get_value("game",key,spec[1])
		row.add_child(input)
		values[key] = input.value
		inputs[key] = input
		input.value_changed.connect(redraw)
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation",12)
	layout.add_child(right)
	var header = Label.new()
	header.text = "开发者面板    /    已暂停\n\n蓄力曲线     时间 → 步幅占比"
	right.add_child(header)
	var plot = ColorRect.new()
	plot.color = Color("234259")
	plot.custom_minimum_size = Vector2(390,155)
	right.add_child(plot)
	plot.add_child(graph)
	graph.width = 4
	graph.default_color = Color("16e8bd")
	right.add_child(note)
	button(right,"保存并重新开始",save)
	button(right,"恢复默认值（待保存）",defaults)
	button(right,"取消并继续   F1",cancel)
	redraw(0)
	hide()

func redraw(_v):
	var v = {}
	for key in inputs:
		v[key] = inputs[key].value
	graph.clear_points()
	for i in 101:
		graph.add_point(Vector2(5+i*3.8,150-145*curve(i*.01,v)))
	note.text = "满蓄后 %.2f 秒自动迈步\n普通步幅 %.2f – %.2f 米\n\n左栏滚动查看更多参数\n1 格 = 1 米，方向倍率 1 为原角度" % [v.delay,v.min_step,v.max_step]

func defaults():
	enabled.button_pressed = true
	push_enabled.button_pressed = true
	for key in inputs:
		inputs[key].value = SPEC[key][1]

func cancel():
	get_parent().reconcile_input()
	enabled.button_pressed = values.sweeper_on
	push_enabled.button_pressed = values.push_on
	for key in inputs:
		inputs[key].value = values[key]
	hide()

func save():
	var cfg = ConfigFile.new()
	cfg.set_value("game","speed_curve_version",1)
	cfg.set_value("game","sweeper_on",enabled.button_pressed)
	cfg.set_value("game","push_on",push_enabled.button_pressed)
	for key in inputs:
		cfg.set_value("game",key,inputs[key].value)
	if cfg.save(PATH)==OK:
		get_parent().journal.close_run(get_parent(),"settings")
		get_tree().set_meta("play_now",true)
		get_tree().reload_current_scene()
	else:
		note.text = "保存失败，请检查存档目录权限"
