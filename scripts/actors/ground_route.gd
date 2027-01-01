extends RefCounted

# One scheduled slot chooses one path. Forecasting costs no random draws.
const Road = preload("res://scripts/world/road.gd")
var longitudinal = false
var lane = 0.
var start_z = 0.
var cfg

static func selected(g,kind,d):
	if g.encounter or d<g.cfg.get("long_start",INF) or g.cfg.narrow_gap-g.cfg.narrow_len<5:
		return false
	return posmod(hash([g.journal.run_seed,kind,roundi(d*10.)]),100)<g.cfg.get(kind+"_long",0)

static func offset(g,kind,d):
	var side = -1 if hash([kind,g.journal.run_seed,roundi(d*10.)])%2 else 1
	return side*minf(g.cfg.long_lane,g.cfg.width*.5-.5)

func begin(g,kind,d):
	longitudinal = selected(g,kind,d)
	if not longitudinal:
		return
	cfg = g.cfg
	lane = offset(g,kind,d)
	var top = Plane(Vector3.UP,0).intersects_ray(g.cam.project_ray_origin(Vector2.ZERO),g.cam.project_ray_normal(Vector2.ZERO))
	start_z = top.z-cfg.long_pad

# Choose the same connected span for the whole fork, completing turns on solid ground.
static func point(c,x,z):
	var row = floori(.5-z)
	var blend_length = minf(c.long_blend,(c.narrow_gap-c.narrow_len-2.)*.5)
	var span = ceili(blend_length+1.5)
	for i in range(span+1):
		for r in [row-i,row+i]:
			if Road.kind(c,r) in [Road.FULL,Road.JUNCTION]:
				continue
			var nearest = INF
			var goal = x
			for s in Road.spans(c,r):
				var cx = clampf(x,s.x+.45,s.y-.45)
				if absf(cx-x)<nearest:
					nearest = absf(cx-x)
					goal = cx
			var blend = smoothstep(1.5,1.5+blend_length,absf(z+r))
			return Vector3(lerpf(goal,x,blend),0,z)
	return Vector3(x,0,z)

func at(distance):
	return point(cfg,lane,start_z+distance)

func heading(distance):
	var v = at(distance+.1)-at(distance-.1)
	return atan2(v.x,v.z)
