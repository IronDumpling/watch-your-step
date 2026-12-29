extends RefCounted

# Each press owns one release, even if the step finished automatically.
var held = false
var queue = []

func input(g,down):
	# _input filters key echo. A fresh press after a forced launch belongs
	# to the next stride even if focus changes swallowed the previous release.
	if down and held and queue.is_empty() and (g.charge<0 or g.auto_charge):
		held = false
	if down==held:
		return "duplicate"
	held = down
	if g.swing>=0:
		if down:
			queue.append({"time":0.0,"released":false})
			return "queued"
		if not queue.is_empty() and not queue.back().released:
			queue.back().released = true
			return "queued_release"
		return "already_launched"
	if down:
		if g.charge<0:
			start(g,0.0)
			return "manual"
		if g.auto_charge:
			g.step()
			return "accept_auto"
	elif g.charge>=0 and not g.auto_charge:
		g.step()
		return "release"
	return "already_launched"

func start(g,seconds):
	g.auto_charge = false
	g.elapsed = seconds
	g.charge = g.panel.curve(minf(1,seconds/g.cfg.time),g.cfg)

func advance(seconds):
	if not queue.is_empty() and not queue.back().released:
		queue.back().time += seconds

func landed(g):
	if queue.is_empty() or g.dead:
		return
	var next = queue.pop_front()
	start(g,next.time)
	g.record("consume",next.time)
	g.preview()
	if next.released:
		g.step()

func tick(g,charge_dt,free_dt):
	var tick_time = charge_dt
	if g.charge<0 and g.wait_limit()>=0 and g.slow_left<=0:
		g.idle += free_dt
		if g.idle>=g.wait_limit():
			g.auto_charge = true
			g.record("auto")
			tick_time = g.idle-g.wait_limit()
			g.charge = 0
			g.elapsed = 0
	if g.charge>=0:
		g.elapsed += tick_time
		g.charge = g.panel.curve(minf(1,g.elapsed/g.cfg.time),g.cfg)
	return g.slow_left<=0 and g.charge>=1 and g.elapsed>=g.cfg.time+g.cfg.delay
