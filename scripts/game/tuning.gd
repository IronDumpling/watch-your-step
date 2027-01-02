extends PanelContainer

const SPEC = {
	"bird_long":["单鸟纵向占比 · %",35,0,100,5],
	"flock_long":["普通鸟群纵向占比 · %",35,0,100,5],
	"air_start":["纵向飞行解锁 · 米",70,0,500,5],
	"air_pad":["空中入场屏外余量 · 米",1.,.65,4,.05],
	"bird_cruise":["纵向单鸟巡航 · 米/秒",4.,2,8,.1],
	"flock_cruise":["纵向鸟群巡航 · 米/秒",3.4,2,8,.1],
	"flock_pitch":["纵向队形排距 · 米",1.55,1.25,2.,.05],
	"flock_cross_pitch":["横飞队形排距 · 米",1.2,1.,1.25,.05],
	"flock_wing":["鸟群半展宽 · 米",1.,.75,1.5,.05],
	"flight":["鸟投放前秒数",1.25,.5,4,.05],
	"fall":["鸟粪下落秒数",.4,.2,2,.05],
	"bird_height":["单鸟飞行高度 · 米",2.8,.25,5,.05],
	"bird_radius":["单鸟碰撞半径 · 米",.44,.1,.9,.01],
	"bird_thickness":["单鸟身体厚度 · 米",.44,.15,.9,.01],
	"flock_warning":["鸟群预警 · 秒",1.6,.7,3,.1],
	"flock_height":["鸟群飞行高度 · 米",2.7,.25,5,.05],
	"flock_radius":["鸟群单只碰撞半径 · 米",.36,.1,.9,.01],
	"flock_thickness":["鸟群单只身体厚度 · 米",.35,.15,.9,.01],
	"bird":["鸟首次出现 · 米",42,0,100,1],
	"period":["鸟间隔 · 米",9,2,40,1],
	"flock_start":["首次迁徙鸟群 · 米",60,5,300,1],
	"flock_gap":["鸟群间隔 · 米",65,15,300,1],
	"walker_long":["行人纵向占比 · %",35,0,100,5],
	"bike_long":["自行车纵向占比 · %",35,0,100,5],
	"long_start":["纵向路线解锁 · 米",55,0,300,5],
	"long_lane":["纵向路线离中线 · 米",.85,0,2.5,.05],
	"long_blend":["窄路转向过渡 · 米",3.,2.,5.,.25],
	"long_pad":["纵向入场屏外余量 · 米",1.35,1.,4.,.05],
	"animal_split":["犬兔路线 1 独立 / 0 共用",1,0,1,1],
	"dog_cross_pct":["犬横穿占比 · %",50,0,100,5],
	"hare_cross_pct":["野兔横穿占比 · %",50,0,100,5],
	"dog_cross":["共用模式 · 每几只横穿",2,0,10,1],
	"hare_scatter":["野兔 0 大堆 / 1 散粒",1,0,1,1],
	"hare_spacing":["散粒簇间距 · 米",1.05,.7,2.5,.05],
	"hare_count":["每只兔最多簇数",8,2,16,1],
	"hare_diameter":["散粒簇直径 · 米",.42,.24,.6,.02],
	"hare_grains":["每簇颗粒数",5,3,9,1],
	"hare_start":["野兔解锁 · 米",65,0,500,5],
	"hare_rate":["野兔替换犬事件 · %",30,0,100,5],
	"hare_speed":["野兔冲刺 · 米/秒",3.45,1,6,.05],
	"hare_gap":["大堆排便间隔 · 米",4,1.25,10,.25],
	"hare_load":["兔粪总量 · 每程或每堆",1000,100,3000,50],
	"hare_mass":["野兔重量",.2,.1,1,.05],
	"hare_radius":["野兔碰撞半径",.27,.15,.45,.01],
	"strike_hare":["野兔 · 主动金币",1,0,15,1],
	"bump_hare":["野兔 · 被动金币",0,0,15,1],
	"pose_hare":["野兔 · 姿势幅度",.45,0,3,.05],
	"strike_dog":["狗 · 主动金币",1,0,15,1],
	"bump_dog":["狗 · 被动金币",0,0,15,1],
	"pose_dog":["狗 · 姿势幅度",0.65,0,3,.05],
	"strike_walker":["行人 · 主动金币",1,0,15,1],
	"bump_walker":["行人 · 被动金币",0,0,15,1],
	"pose_walker":["行人 · 姿势幅度",1.65,0,3,.05],
	"strike_bike":["自行车 · 主动金币",2,0,15,1],
	"bump_bike":["自行车 · 被动金币",0,0,15,1],
	"pose_bike":["自行车 · 姿势幅度",1.25,0,3,.05],
	"strike_bird":["鸟 · 主动金币",3,0,15,1],
	"bump_bird":["鸟 · 被动金币",0,0,15,1],
	"pose_bird":["鸟 · 姿势幅度",0.8,0,3,.05],
	"strike_car":["汽车 · 主动金币",3,0,15,1],
	"bump_car":["汽车 · 被动金币",0,0,15,1],
	"pose_car":["汽车 · 姿势幅度",1.1,0,3,.05],
	"aim_snap":["金圈收拢 · 秒",.14,.04,.4,.01],
	"aim_size":["金圈初始放大倍率",1.28,1,2,.02],
	"aim_fade":["金圈淡出 · 秒",.12,.03,.4,.01],
	"aim_volume":["金圈提示音量",.55,0,1,.05],
	"aim_repeat":["瞄准提示最短间隔 · 秒",.45,.1,2,.05],
	"hit_hint":["首次撞击教学 · 秒（0 关）",2.6,0,6,.1],
	"hit_reteach":["重复撞击教学 1 开 / 0 关",0,0,1,1],
	"strike_volume":["主动确认音量",.85,0,1,.05],
	"bump_volume":["被动冲击音量",.85,0,1,.05],
	"hit_material":["撞击材质音量",.85,0,1,.05],
	"strike_fx":["主动金星范围",1,0,2,.05],
	"bump_fx":["被动扬尘范围",1,0,2,.05],
	"hit_fx_time":["撞击特效时长 · 秒",.32,.12,.65,.01],
	"strike_shake":["主动震动时长倍率",.68,.2,2,.01],
	"bump_shake":["被动震动时长倍率",1.18,.2,2,.01],
	"strike_pop":["主动奖励弹出倍率",1.28,.6,2,.01],
	"strike_squash":["主动压扁幅度",.38,0,.7,.02],
	"bump_roll":["被动翻滚 · 圈",.52,0,1.5,.02],
	"hit_pose_time":["受撞动作时长 · 秒",.40,.15,.8,.01],
	"hit_lean":["被撞肩膀侧倾 · 度",36,0,65,1],
	"hit_twist":["被撞扭身 · 度",24,0,60,1],
	"hit_brace":["受撞支撑侧移 · 米",.12,0,.24,.01],
	"hit_arm":["受撞挥臂 · 度",38,0,85,1],
	"hit_rebound":["主动踩下回弹倍率",1,0,2,.05],
	"strike_item":["主动 · 道具概率 %",100,0,100,5],
	"bump_item":["被动 · 道具概率 %",100,0,100,5],
	"bump_replace":["被动碰撞允许替换 · 开关",0,0,1,1],
	"bump_basic":["被动基础池  1 开 / 0 关",1,0,1,1],
	"strike_push":["主动 · 击退强度 %",60,0,200,5],
	"bump_push":["被动 · 击退强度 %",100,0,200,5],
	"strike_risk":["主动 · 失衡冲击 %",60,0,200,5],
	"bump_risk":["被动 · 失衡冲击 %",100,0,200,5],
	"strike_pause":["主动 · 停顿时长 %",60,0,200,5],
	"bump_pause":["被动 · 停顿时长 %",100,0,200,5],
	"b_local":["站姿  0 道路 / 1 身体朝向",1,0,1,1],
	"b_yaw_speed":["身体转向上限 · 度/秒",90,10,240,5],
	"b_yaw_limit":["身体偏转上限 · 度",50,0,75,1],
	"b_yaw_memory":["方向惯性 · 保留比例",.35,0,.95,.05],
	"b_yaw_weight":["朝向对站姿的影响",.8,0,1,.05],
	"b_first_grace":["首拍输入宽限 · 秒（0 关）",.1,0,.3,.01],
	"b_mode":["失衡  0 关 / 1 记录 / 2 开",2,0,2,1],
	"b_enter":["进入失衡阈值",.70,.1,1,.01],
	"b_safe":["回稳需低于",.55,.01,1,.01],
	"b_warn":["落点预警阈值",.55,.01,1,.01],
	"b_chain":["连续回稳 · 开关",1,0,1,1],
	"b_momentum":["每米/秒步速惯性",.044,0,.2,.002],
	"b_memory":["保留上一步惯性",.20,0,.9,.05],
	"b_decay":["惯性半衰期 · 秒",.45,.05,2,.05],
	"b_follow":["落地后方向修正权重",.25,0,1,.05],
	"b_force":["每米/秒撞击失衡",.22,0,1,.01],
	"b_load":["失衡累积上限",1.8,1,4,.05],
	"b_finish":["站稳剩余值上限",.22,0,.6,.01],
	"b_good":["普通回稳消减",.44,.1,1.5,.01],
	"b_perfect":["完美回稳消减",.94,.1,2,.01],
	"b_support":["站姿风险惩罚",.28,0,.75,.01],
	"b_penalty":["落点偏差惩罚",.38,0,.8,.01],
	"b_steer":["鼠标修正 ± 度",47,0,85,1],
	"b_short":["回稳最短步 · 米",.22,.08,.6,.01],
	"b_far":["回稳最长步 · 米",.83,.3,1.4,.01],
	"b_foot_up":["回稳抬脚 · 米",.32,.08,.65,.01],
	"b_beat":["回稳每步 · 秒",.52,.32,1.2,.01],
	"b_hectic":["重度失衡加快 · 秒",.09,0,.2,.01],
	"b_window":["首步判定窗口 · 秒",.25,.08,.45,.01],
	"b_ease":["每步放宽 · 秒",.06,0,.2,.01],
	"b_widest":["最宽判定窗口 · 秒",.30,.1,.65,.01],
	"b_exact":["完美窗口 · 秒",.10,.02,.2,.005],
	"b_slow":["回稳世界初始倍率",.40,.1,1,.05],
	"b_faster":["每步恢复世界倍率",.15,0,.5,.05],
	"b_clock":["闹钟反应时间倍率",1.5,1,3,.1],
	"b_late":["重合后容错 · 秒",.05,0,.15,.005],
	"b_band":["判定环内偏移 · 米",.022,0,.05,.001],
	"b_line":["外环线宽 · 像素",4,2,9,.5],
	"b_ring":["提示环起始半径 · 米",.89,.55,1.4,.01],
	"b_flash":["回稳反馈强度",1,0,1.5,.05],
	"b_slide":["30C 倒地滑行 · 开关",1,0,1,1],
	"b_mass":["滑行 · 质量影响",1,0,2,.05],
	"b_velocity":["滑行 · 相对速度倍率",1,0,2,.05],
	"b_normal":["来向 → 接触法线权重",.24,0,1,.01],
	"b_resist":["倒地抗冲击系数",.92,.3,3,.01],
	"b_drag":["地面减速度 · 米/秒²",9,1,30,.25],
	"b_limit":["滑行上限 · 米",2.2,.1,5,.05],
	"b_min_hit":["轻晃上限 · 米/秒",1.08,0,3,.01],
	"b_pause_hit":["停顿门槛 · 米/秒",2.2,0,6,.1],
	"b_pause":["撞击停顿 · 秒",.07,0,.4,.01],
	"b_interrupt":["起身中断 · 米/秒",4.4,.1,12,.1],
	"b_lock":["连续受控上限 · 秒",.88,.1,2,.01],
	"b_grace":["滑行后保护 · 秒",.35,0,2,.01],
	"b_sample":["滑行采样间距 · 米",.025,.005,.08,.005],
	"b_smear":["擦痕间隔 · 米",.14,.05,.4,.01],
	"b_chest":["身体触地宽度 · 米",.44,.16,.65,.01],
	"b_feedback":["滑行反馈强度",1,0,2,.05],
	"b_fall":["补救失败摔倒 · 开关",1,0,1,1],
	"b_intro":["免摔距离 · 米",0,0,100,1],
	"b_drop":["前扑 · 秒",.50,.2,1.5,.01],
	"b_side_sec":["侧扑 · 秒",.55,.2,1.5,.01],
	"b_split_sec":["劈叉 · 秒",.65,.2,1.5,.01],
	"b_trip_sec":["绊倒 · 秒",.55,.2,1.5,.01],
	"b_back_sec":["后摔 · 秒",.65,.2,1.5,.01],
	"b_drop_world":["摔倒时世界速度倍率",.60,.1,1,.05],
	"b_landing":["落地时刻 · 动画比例",.78,.58,.92,.01],
	"b_bounce":["触地回弹 · 米",.045,0,.12,.005],
	"b_idle":["倒地小动作幅度",1.,0,2,.05],
	"b_idle_hz":["倒地小动作频率 · Hz",1.15,.3,3,.05],
	"b_side_up":["侧身撑地 · 秒",.28,.12,.9,.01],
	"b_split_up":["劈叉收腿 · 秒",.32,.12,.9,.01],
	"b_trip_up":["跪姿前倾 · 秒",.18,.08,.8,.01],
	"b_prone_legs":["趴地双腿后伸 · 米",.65,.30,.82,.01],
	"b_side_reach":["侧躺肩部侧距 · 米",.46,.3,.60,.01],
	"b_turn_arc":["翻身接触侧距 · 米",.32,.1,.55,.01],
	"b_roll_distance":["撞击翻身距离 · 米",.58,.15,1.2,.01],
	"b_roll_hit":["倒地翻滚冲量阈值",3.3,.5,10,.1],
	"b_roll_side":["翻滚最小横向分量",.42,0,1,.02],
	"b_side_skid":["侧躺滑行冲量倍率",1.05,.3,1.5,.05],
	"b_split_skid":["劈叉滑行冲量倍率",.74,.3,1.5,.01],
	"b_trip_skid":["跪地滑行冲量倍率",.84,.3,1.5,.01],
	"b_back_skid":["仰躺滑行冲量倍率",1.12,.3,1.5,.01],
	"b_front_skid":["前扑滑行冲量倍率",1.,.3,1.5,.05],
	"b_back_cone":["后摔方向半角 · 度",48,10,75,1],
	"b_side_angle":["侧扑起始夹角 · 度",54,25,85,1],
	"b_pose_min":["劈叉 / 绊脚最低姿势值",.58,.1,1,.01],
	"b_back_time":["仰躺翻身 · 秒",.46,.18,1,.01],
	"b_back_camera":["后摔镜头后移 · 米",.44,0,.85,.01],
	"b_back_pitch":["后仰最大角度 · 度",79,58,84,1],
	"b_back_reach":["后摔双腿前伸 · 米",.66,.32,.85,.01],
	"b_roll":["翻身侧倾 · 度",64,20,80,1],
	"b_side_roll":["侧扑肩部倾斜 · 度",52,15,75,1],
	"b_split_width":["劈叉单腿伸展 · 米",.82,.42,1.1,.01],
	"b_trip_cross":["绊脚交叠 · 米",.17,.05,.32,.01],
	"b_trip_lift":["绊脚后脚抬高 · 米",.28,.05,.5,.01],
	"b_body_patch":["臀背接触宽度 · 米",.38,.16,.54,.01],
	"b_grip":["雨靴降低站姿风险比例",.16,0,.7,.01],
	"b_traction":["雨靴降低冲击比例",.28,0,.8,.01],
	"b_jump_safe":["弹跳安全横速 · 米/秒",1.65,0,5,.05],
	"b_jump_peak":["弹跳满风险横速 · 米/秒",4.45,.5,10,.05],
	"b_jump_turn":["弹跳反向惯性保留",.42,0,1,.01],
	"b_jump_weight":["弹跳侧偏风险权重",.95,0,2,.01],
	"b_shift":["侧扑偏移 · 米",.16,0,.35,.01],
	"b_shake":["摔倒震动强度",.77,0,1,.01],
	"b_top":["撑地头顶高出骨盆 · 米",.68,.45,1,.01],
	"b_low":["撑地骨盆高度 · 米",.39,.31,.48,.01],
	"b_palm":["手掌前伸 · 米",.48,.34,.65,.01],
	"b_hand_x":["手掌侧距 · 米",.19,.12,.34,.01],
	"b_hand_size":["掌印宽 · 米",.14,.08,.25,.01],
	"b_knee":["膝盖前伸 · 米",.15,.04,.24,.01],
	"b_knee_x":["膝盖侧距 · 米",.13,.08,.24,.01],
	"b_knee_size":["膝印宽 · 米",.16,.08,.25,.01],
	"b_loss":["身体每次留污量",3,1,30,1],
	"b_min":["短爬最短 · 米",.20,.05,.6,.01],
	"b_max":["短爬最长 · 米",.65,.2,1.2,.01],
	"b_angle":["短爬转向 · 度",55,0,85,1],
	"b_twist":["爬行转肩 · 度",16,0,28,1],
	"b_sway":["爬行重心侧移 · 米",.085,0,.16,.005],
	"b_lift":["爬行手脚抬高 · 米",.16,.04,.25,.01],
	"b_crawl":["短爬 · 秒",.24,.1,1,.01],
	"b_stand":["起身 · 秒",.48,.1,1,.01],
	"b_tries":["旧版手动补救步数",1,1,5,1],
	"b_wide":["横跨起算 · 米",.65,0,2,.01],
	"b_wide_end":["横跨满值 · 米",1.15,.01,3,.01],
	"b_cross":["交叉起算 · 米",.08,0,1,.01],
	"b_cross_end":["交叉满值 · 米",.38,.01,2,.01],
	"b_stance":["横跨 / 交叉权重",.9,0,2,.01],
	"b_long":["纵向跨度起算比例",.85,0,.99,.01],
	"b_span":["纵向叠加权重",.12,0,1,.01],
	"b_turn":["转向起算 · 度",65,0,179,1],
	"b_turn_end":["转向满值 · 度",120,1,180,1],
	"b_turn_weight":["连续转向权重",.20,0,1,.01],
	"b_min_move":["忽略微调 · 米",.12,0,.8,.01],
	"b_height":["增高每米风险增幅",.30,0,1,.01],
	"b_height_cap":["高度倍率上限",1.4,1,2,.01],
	"b_hit":["来向冲击权重",.55,0,2,.01],
	"b_hit_cap":["冲击风险上限",.65,0,1,.01],
	"b_same":["受力侧支撑倍率",.8,0,2,.05],
	"b_opposite":["对侧支撑倍率",1.1,0,2,.05],
	"b_both":["双脚支撑倍率",.75,0,2,.05],
	"b_lean":["身体侧倾 · 度",16,0,32,1],
	"b_wobble":["摇晃幅度 · 度",4,0,12,.5],
	"b_freq":["摇晃频率 · 次/秒",1.65,.1,4,.05],
	"b_arm":["张臂角度 · 度",83,20,110,1],
	"b_rise":["进入摇晃 · 秒",.16,.04,.6,.01],
	"b_release":["收臂回稳 · 秒",.12,.04,.6,.01],
	"b_hint_angle":["预警脚印倾角 · 度",8,0,30,1],
	"b_hint":["琥珀弧宽度倍率",1,0,2,.05],
	"b_notice":["补救提示 · 秒",1.8,0,5,.1],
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
	"health_gap":["首次容器后补给间距 · 米",22,20,100,1],
	"road_heart":["路面生命权重",.30,0,1,.01],
	"road_shoe":["路面鞋子权重",.65,0,1,.01],
	"road_tool":["路面主动道具权重",.05,0,1,.01],
	"tool_gap":["碰撞获主动道具后路面减供 · 米",25,0,100,1],
	"heart_chance":["碰撞生命类概率",.05,0,.5,.01],
	"heart_spacing":["生命类最小间距 · 米",30,0,120,1],
	"scan_unlock":["探测器解锁 · 米",10,0,100,1],
	"scan_ahead":["事件触发预警距离 · 米",12,4,24,1],
	"walker_start":["行人首次出现 · 米",39,5,150,1],
	"walker_gap":["行人间隔 · 米",19,9,90,1],
	"walker_speed":["行人速度 · 米/秒",1.45,.7,4,.05],
	"scan_time":["探测持续 · 现实秒",12,1,40,.5],
	"boot_unlock":["雨靴解锁 · 米",35,0,250,1],
	"stilt_unlock":["高跷鞋解锁 · 米",45,0,300,1],
	"spring_unlock":["弹簧鞋解锁 · 米",70,0,300,1],
	"shoe_chance":["碰撞鞋子概率",.10,0,.5,.01],
	"shoe_spacing":["鞋子最小间距 · 米",25,10,200,1],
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
	"container_share":["缺血时容器比例",.2,0,1,.05],
	"container_unlock":["首次生命容器 · 米",30,0,400,1],
	"stop_unlock":["EMP 解锁 · 米",120,0,400,1],
	"stop_seconds":["EMP 持续 · 现实秒",3,1,10,.5],
	"car_start":["汽车首次迎面驶来 · 米",90,0,400,1],
	"car_gap":["汽车离场后间隔 · 米",36,5,150,1],
	"car_speed":["汽车速度 · 米/秒",3.6,.5,9,.1],
	"bike_lead":["自行车提前出现 · 米",1.65,.6,5,.05],
	"bike_radius":["踩车奖励半径 · 米",.46,.15,.8,.01],
	"intro_thin":["开局普通事件减量 · %",30,0,100,5],
	"thin_until":["开局减量保持至 · 米",60,0,400,5],
	"thin_end":["恢复完整密度 · 米",120,5,600,5],
	"protect_balance":["失衡与回稳保护 · 开关",1,0,1,1],
	"protect_fall":["倒地至起身保护 · 开关",1,0,1,1],
	"protect_tail":["恢复后保护 · 现实秒",.5,0,3,.05],
	"flock_retry":["错过鸟群后离岔间距 · 米",4,1,16,.5],
	"fork_lead":["无尽封路鸟群提前 · 米",10,8,14,.5],
	"piles0":["0–29 米   粪堆数 ±1",7,2,18,1],
	"loot0":["0–29 米   候选位 +0~1",2,1,9,1],
	"piles1":["30–59 米   粪堆数 ±1",10,2,18,1],
	"loot1":["30–59 米   候选位 +0~1",4,1,9,1],
	"piles2":["60–89 米   粪堆数 ±1",13,2,18,1],
	"loot2":["60–89 米   候选位 +0~1",5,1,9,1],
	"piles3":["90–119 米   粪堆数 ±1",15,2,18,1],
	"loot3":["90–119 米   候选位 +0~1",6,1,9,1],
	"piles4":["120+ 米   粪堆数 ±1",17,2,18,1],
	"loot4":["120+ 米   候选位 +0~1",7,1,9,1],
	"width":["道路宽度 · 格",4,3,6,1],
	"narrow_width":["窄路宽度 · 格",2,2,5,1],
	"road_on":["多地形 · 开关",1,0,1,1],
	"road_shape":["地形 0轮换 1中 2左 3右 4分 5桥 6偏分",0,0,6,1],
	"road_junction":["十字路口 · 开关",1,0,1,1],
	"road_every":["路口间隔 · 路段",2,1,6,1],
	"road_car":["路口横穿汽车 · 开关",1,0,1,1],
	"road_car_start":["横穿汽车解锁 · 米",60,0,400,1],
	"road_route":["路口车 0轮换 1直穿 2转入",0,0,2,1],
	"road_lead":["路口来车提前 · 米",5.5,2,10,.5],
	"narrow_start":["首次收窄 · 米",12,3,100,1],
	"narrow_len":["窄路长度 · 米",5,2,10,1],
	"narrow_gap":["收窄起点间隔 · 米",24,12,80,1],
	"crossing":["首次自行车出现 · 米",48,5,100,1],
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
	"swing":["迈步秒数",.28,.1,.6,.01],
	"short_on":["小碎步限速 · 1 开 0 关",1,0,1,1],
	"short_time":["最短步耗时 · 秒",.38,.1,.8,.01],
	"short_end":["恢复正常步速 · 米",.65,.3,1.4,.01],
	"short_bonus":["最短步享受加速比例",0,0,1,.05],
	"pace_start":["步速提升起点 · 米",100,0,800,10],
	"pace_span":["步速提升区间 · 米",600,50,2000,10],
	"pace_max":["最高步速倍率",1.9,1,2.5,.05],
	"time":["蓄满秒数",.85,.25,3,.01],
	"ease_in":["起步缓慢程度",2,1,5,.1],
	"ease_out":["末段缓慢程度",2,1,5,.1],
	"delay":["满蓄自动出脚延迟 · 秒",.12,0,.6,.01],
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
	"radius":["鸟袭半径",.92,.4,1.5,.02],
	"dog":["狗首次出现 · 米",25,0,120,1],
	"dog_ahead":["横穿狗前方距离 · 米",3,1,6,.5],
	"repeat":["狗间隔 · 米",12,2,40,1],
	"speed":["狗速度 · 米/秒",1.65,.6,4,.05],
	"precision":["踩狗奖励半径",.36,.12,.55,.02],
	"trail":["狗排便间隔 · 米",3,2,8,.5]
}
const PATH = "user://balance-tuning.cfg"
var values = {}
var inputs = {}
var enabled
var push_enabled
var graph
var note
var filter_box
var scroll
var balance_stats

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

const PRACTICE = preload("res://scripts/world/encounter.gd").OPTIONS
var practice = {"id":-1}
var controls = {}
var exercise_list

func practice_fields(list,saved):
	exercise_list = VBoxContainer.new()
	list.add_child(exercise_list)
	for key in PRACTICE:
		var spec = PRACTICE[key]
		var row = HBoxContainer.new()
		exercise_list.add_child(row)
		var label = Label.new()
		label.custom_minimum_size.x = 231
		label.text = spec[0]
		row.add_child(label)
		var field
		if spec.size()==2:
			field = OptionButton.new()
			for code in spec[1]:
				field.add_item(spec[1][code])
			practice[key] = saved.get(key,spec[1].keys()[0])
		else:
			field = SpinBox.new()
			field.min_value = spec[2]
			field.max_value = spec[3]
			field.step = spec[4]
			practice[key] = saved.get(key,spec[1])
		field.custom_minimum_size = Vector2(181,39)
		row.add_child(field)
		controls[key] = field
	controls.id.item_selected.connect(show_fields)
	reset_fields(false)

func show_fields(index):
	var code = PRACTICE.id[1].keys()[index]
	const Drills = preload("res://scripts/world/encounter.gd")
	var relevant = Drills.RELEVANT
	var labels = {"trigger":"段内触发里程 · 米","start":"每段准备 · 米","exit":"终点恢复 · 米","bike_delay":"E11 自行车延迟 · 秒","source":"绕步与逆序污源偏移 · 米"}
	for key in controls:
		if key in labels:
			controls[key].get_parent().get_child(0).text = labels[key] if code==Drills.SERIES else PRACTICE[key][0]
		var matches = not relevant.has(key) or code in relevant[key]
		controls[key].get_parent().visible = key=="id" or (index>0 and matches)
	scroll.scroll_vertical = 0

func reset_fields(standard):
	for key in controls:
		var spec = PRACTICE[key]
		if spec.size()==2:
			controls[key].select(0 if standard else spec[1].keys().find(practice[key]))
		else:
			controls[key].value = spec[1] if standard else practice[key]
	show_fields(controls.id.selected)

func apply_fields():
	var next = {}
	for key in controls:
		var field = controls[key]
		if field is OptionButton:
			next[key] = PRACTICE[key][1].keys()[field.selected]
		else:
			field.apply()
			next[key] = field.value
	if next.id<0:
		get_tree().remove_meta("practice")
	else:
		get_tree().set_meta("practice",next)

func setup(font,saved={}):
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
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size.x = 470
	layout.add_child(scroll)
	var list = VBoxContainer.new()
	scroll.add_child(list)
	var cfg = ConfigFile.new()
	cfg.load(PATH)
	if not cfg.has_section_key("game","short_end"):
		var minimum = cfg.get_value("game","min_step",SPEC.min_step[1])
		if minimum>=SPEC.short_end[1]:
			cfg.set_value("game","short_end",minimum+.2)
	# Preserve an explicitly customized legacy cadence until independent mode is selected.
	if not cfg.has_section_key("game","animal_split") and cfg.get_value("game","dog_cross",2)!=2:
		cfg.set_value("game","animal_split",0)
	if not cfg.has_section_key("game","space_version"):
		for key in ["b_exact","b_window"]:
			if is_equal_approx(cfg.get_value("game",key,-1.),.075 if key=="b_exact" else .18):
				cfg.erase_section_key("game",key)
	if not cfg.has_section_key("game","rise_version") and is_equal_approx(cfg.get_value("game","b_stand",-1.),.32):
		cfg.erase_section_key("game","b_stand")
	if not cfg.has_section_key("game","hit_pause"):
		var old_defaults = {"bike_mass":.9,"dog":30,"walker_start":33,"bird":28,"crossing":25}
		for key in old_defaults:
			if is_equal_approx(cfg.get_value("game",key,-1.),old_defaults[key]):
				cfg.erase_section_key("game",key)
	if not cfg.has_section_key("game","b_drop_world") and is_equal_approx(cfg.get_value("game","b_drop",-1.),.28):
		cfg.erase_section_key("game","b_drop")
	if not cfg.has_section_key("game","b_grip"):
		for key in ["b_height","b_height_cap"]:
			if is_equal_approx(cfg.get_value("game",key,-1.),.12 if key=="b_height" else 1.2):
				cfg.erase_section_key("game",key)
	if not cfg.has_section_key("game","health_gap"):
		var prior = {"heart_chance":.1,"shoe_chance":.12,"container_share":.5,"shoe_spacing":45,"container_unlock":10}
		for key in prior:
			if is_equal_approx(cfg.get_value("game",key,-1.),prior[key]):
				cfg.erase_section_key("game",key)
	# Migrate only the previous default pair. Preserve custom tuning and future saves.
	if not cfg.has_section_key("game","speed_curve_version") and is_equal_approx(cfg.get_value("game","speed_cap",0.0),1.05) and is_equal_approx(cfg.get_value("game","acceleration",0.0),.005):
		cfg.erase_section_key("game","speed_cap")
		cfg.erase_section_key("game","acceleration")
	enabled.text = "开启扫地车追赶"
	enabled.custom_minimum_size.y = 43
	enabled.button_pressed = cfg.get_value("game","sweeper_on",true)
	values.sweeper_on = enabled.button_pressed
	practice_fields(list,saved)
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
	right.add_theme_constant_override("separation",7)
	layout.add_child(right)
	var header = Label.new()
	header.text = "开发者面板    /    已暂停\n蓄力曲线     时间 → 步幅占比"
	right.add_child(header)
	var plot = ColorRect.new()
	plot.color = Color("234259")
	plot.custom_minimum_size = Vector2(390,90)
	right.add_child(plot)
	plot.add_child(graph)
	graph.width = 4
	graph.default_color = Color("16e8bd")
	right.add_child(note)
	filter_box = CheckBox.new()
	filter_box.text = "只看失衡与摔倒"
	filter_box.toggled.connect(filter_balance)
	var shortcuts = HBoxContainer.new()
	right.add_child(shortcuts)
	shortcuts.add_child(filter_box)
	button(shortcuts,"碰撞参数",focus_collision)
	button(shortcuts,"事件节奏",focus_events)
	button(shortcuts,"摔倒与鞋",focus_fall)
	var quick = HBoxContainer.new()
	right.add_child(quick)
	button(quick,"站姿与回稳输入",focus_stance)
	button(quick,"飞行路线",focus_air)
	button(quick,"小碎步",focus_short)
	balance_stats = Label.new()
	balance_stats.add_theme_font_size_override("font_size",16)
	right.add_child(balance_stats)
	visibility_changed.connect(refresh_stats)
	button(right,"保存并重新开始",save)
	button(right,"恢复默认值（待保存）",defaults)
	button(right,"取消并继续   F1",cancel)
	redraw(0)
	hide()

func focus_short():
	filter_box.button_pressed = false
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(inputs.min_step.get_parent().position.y)

func focus_stance():
	filter_box.button_pressed = true
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(inputs.b_local.get_parent().position.y)

func focus_fall():
	filter_box.button_pressed = true
	# Filtering invalidates both the list layout and the scroll range.
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(inputs.b_drop.get_parent().position.y)

func focus_events():
	filter_box.button_pressed = false
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(inputs.intro_thin.get_parent().position.y)

func focus_air():
	filter_box.button_pressed = false
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(inputs.bird_long.get_parent().position.y)

func focus_collision():
	filter_box.button_pressed = false
	await get_tree().process_frame
	scroll.scroll_vertical = int(inputs.walker_long.get_parent().position.y)

func filter_balance(on):
	exercise_list.visible = not on
	for key in inputs:
		inputs[key].get_parent().visible = not on or key.begins_with("b_")
	enabled.visible = not on
	push_enabled.visible = not on
	scroll.scroll_vertical = 0

func refresh_stats():
	if not visible:
		return
	var b = get_parent().balance
	var movers = get_parent().movers
	var s = b.last
	balance_stats.text = "落点 %.2f   上一步 %.2f   失手 %d 次" % [b.preview.get("risk",0.),s.get("risk",0.),b.failures]
	if not s.is_empty():
		balance_stats.text += "\n横跨 %.2f  交叉 %.2f  急转 %.2f  冲击 %.2f"%[s.wide,s.cross,s.turn,s.force]

	var fall = get_parent().fall
	var hit = fall.slide.last_hit
	if inputs.b_local.value>0 and not b.preview.is_empty():
		balance_stats.text += "\n朝向 %.1f°   脚距 %.2f → %.2f 米"%[rad_to_deg(b.preview.yaw),b.preview.world_w,b.preview.w]
	if fall.active():
		hit = fall.motion.label()+"  "+hit
	elif not b.preview.is_empty():
		hit = "姿势倍率 %.2f   弹跳侧偏 %.2f"%[b.preview.height,b.preview.get("drift",0.)]
	if not movers.last_contact.is_empty():
		balance_stats.text += "\n"+movers.last_contact
	if get_parent().recovery.active:
		hit = get_parent().recovery.stats()
	if hit!="":
		balance_stats.text += "\n"+hit

func redraw(_v):
	var v = {}
	for key in inputs:
		v[key] = inputs[key].value
	graph.clear_points()
	for i in 101:
		graph.add_point(Vector2(5+i*3.8,85-80*curve(i*.01,v)))
	var timing = "小碎步限速关闭"
	if v.short_on:
		var speed = v.min_step/maxf(v.swing,v.short_time)
		timing = "起步点按 %.2f 米/秒 · %.2f 米恢复正常" % [speed,v.short_end]
	note.text = "满蓄后 %.2f 秒自动迈步\n普通步幅 %.2f – %.2f 米\n%s\n左栏滚动查看更多参数\n1 格 = 1 米，方向倍率 1 为原角度" % [v.delay,v.min_step,v.max_step,timing]

func defaults():
	reset_fields(true)
	enabled.button_pressed = true
	push_enabled.button_pressed = true
	for key in inputs:
		inputs[key].value = SPEC[key][1]

func cancel():
	reset_fields(false)
	get_parent().reconcile_input()
	enabled.button_pressed = values.sweeper_on
	push_enabled.button_pressed = values.push_on
	for key in inputs:
		inputs[key].value = values[key]
	hide()

func save():
	if inputs.short_on.value>0 and inputs.short_end.value<=inputs.min_step.value:
		note.text = "恢复正常步速的距离必须大于最小步幅"
		return
	if inputs.b_exact.value>inputs.b_window.value or inputs.b_window.value>inputs.b_widest.value or inputs.b_good.value>inputs.b_perfect.value:
		note.text = "请检查回稳窗口和普通、完美消减的大小顺序"
		return
	for pair in [["thin_until","thin_end"],["b_jump_safe","b_jump_peak"],["b_short","b_far"],["b_min","b_max"],["b_wide","b_wide_end"],["b_cross","b_cross_end"],["b_turn","b_turn_end"]]:
		if inputs[pair[0]].value>=inputs[pair[1]].value:
			note.text = SPEC[pair[0]][0]+" 必须小于满值"
			return
	if maxf(inputs.b_safe.value,inputs.b_warn.value)>inputs.b_enter.value:
		note.text = "回稳、预警阈值不能超过失衡阈值"
		return
	var cfg = ConfigFile.new()
	cfg.set_value("game","speed_curve_version",1)
	cfg.set_value("game","space_version",1)
	cfg.set_value("game","rise_version",1)
	cfg.set_value("game","sweeper_on",enabled.button_pressed)
	cfg.set_value("game","push_on",push_enabled.button_pressed)
	for key in inputs:
		cfg.set_value("game",key,inputs[key].value)
	if cfg.save(PATH)==OK:
		apply_fields()
		get_parent().journal.close_run(get_parent(),"settings")
		get_tree().set_meta("play_now",true)
		get_tree().reload_current_scene()
	else:
		note.text = "保存失败，请检查存档目录权限"
