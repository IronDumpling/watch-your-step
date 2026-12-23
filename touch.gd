extends RefCounted

const AIM = Rect2(34,480,280,190)
const ACTION = Vector2(1147,582)
const ITEM = Rect2(910,527,125,142)
const PAUSE = Rect2(1000,14,84,64)
const TUNING = Rect2(1094,14,162,64)
var steering = -1
var pressing = -1
var axis = 0.0

func steer(x):
	axis=clampf((x-AIM.get_center().x)/113.0,-1,1)
	if absf(axis)<.055:
		axis=0

func reset(g):
	g.buffered=false
	if pressing>=0 and g.charge>=0:
		g.auto_charge=true
	pressing=-1
	steering=-1

func handle(g,e):
	# Native touches own their button until release, even when the thumb slides off.
	var finger=100
	var down=false
	var moved=false
	if e is InputEventScreenTouch:
		finger=e.index
		down=e.pressed
		if e.canceled:
			if finger==pressing:
				g.buffered=false
				pressing=-1
				if g.charge>=0:
					g.auto_charge=true
			if finger==steering:
				steering=-1
			return true
	elif e is InputEventScreenDrag:
		finger=e.index
		moved=true
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.device==-1:
			return true
		down=e.pressed
	elif e is InputEventMouseMotion:
		if e.device==-1 or steering!=finger:
			return false
		moved=true
	else:
		return false
	if moved:
		if steering==finger:
			steer(e.position.x)
		return true
	if not down:
		if finger==steering:
			steering=-1
		if finger==pressing:
			pressing=-1
			g.stride_input(false)
		return true
	if PAUSE.has_point(e.position):
		reset(g)
		g.menu.open("pause")
	elif TUNING.has_point(e.position):
		reset(g)
		g.panel.show()
	elif AIM.has_point(e.position) and steering<0:
		steering=finger
		steer(e.position.x)
	elif e.position.distance_to(ACTION)<=96 and pressing<0:
		pressing=finger
		g.stride_input(true)
	elif ITEM.has_point(e.position) and g.held:
		g.activate()
	return true

func draw(h,g):
	var y = AIM.get_center().y
	h.box(AIM.position.x,AIM.position.y,AIM.size.x,AIM.size.y,h.INK,34)
	h.words("滑动瞄准",34,526,22,h.WHITE,280)
	h.draw_line(Vector2(61,y),Vector2(287,y),Color("547884"),11,true)
	h.draw_line(Vector2(174,y-18),Vector2(174,y+18),Color("97c4c7"),3)
	var thumb = Vector2(174+113*axis,y)
	h.draw_circle(thumb,27,Color("127966"))
	h.draw_circle(thumb,21,h.MINT)
	h.words("左          直行          右",34,645,19,h.MUTED,280)
	h.draw_circle(ACTION,96,h.INK)
	h.draw_arc(ACTION,83,-PI*.5,PI*1.5,60,Color("50717c"),9,true)
	if g.charge>0:
		h.draw_arc(ACTION,83,-PI*.5,-PI*.5+TAU*g.charge,60,h.GOLD,9,true)
	h.draw_circle(ACTION,72,h.MINT if pressing<0 else h.GOLD)
	var text = "起跳" if g.shoes.kind==9 else "迈步"
	var tip = "按住蓄力" if g.charge<0 else ("轻点出脚" if g.auto_charge else "松手出发")
	h.words(text,ACTION.x-80,ACTION.y+1,31,h.INK,160)
	h.words(tip,ACTION.x-80,ACTION.y+32,18,h.INK,160)
	h.box(910,527,125,142,h.INK,24)
	if g.held:
		h.draw_texture_rect(h.items[g.held],Rect2(940,536,65,65),false)
		h.words(h.ACTIVES[g.held],910,624,17,h.WHITE,125)
		h.words("点击使用",910,652,18,h.MINT,125)
	else:
		h.words("道具",910,592,23,h.MUTED,125)
		h.words("空槽",910,622,18,h.WHITE,125)
