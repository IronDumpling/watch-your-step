extends RefCounted

# Radar and scheduler agree without consuming a random draw.
static func selected(g,kind,d):
	if g.encounter or d<g.cfg.get("air_start",INF):
		return false
	return posmod(hash([g.journal.run_seed,kind,roundi(d*10.)]),100)<g.cfg[kind+"_long"]

# The bird crosses the release point at exactly delay. The extra approach
# distance disappears smoothly before release, even under a wide camera.
static func approach(g,point,delay,speed):
	var top = Plane(Vector3.UP,point.y).intersects_ray(g.cam.project_ray_origin(Vector2.ZERO),g.cam.project_ray_normal(Vector2.ZERO))
	return maxf(0.,point.z-speed*delay-top.z+g.cfg.air_pad)

static func position_at(point,elapsed,delay,speed,extra):
	var remaining = maxf(0.,1.-elapsed/delay)
	return point+Vector3.BACK*(speed*(elapsed-delay)-extra*remaining*remaining)
