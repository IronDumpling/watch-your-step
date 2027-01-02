extends RefCounted

# Each press owns one release, even if the step finished automatically.
var held = false
var queue = []

# Only the next stride can be prepared. A new press replaces the previous
# intention, including its charge and release state.
func buffer(seconds, released):
	queue.assign([{"time":seconds,"released":released}])

# Peak distance only changes at a landing, never in mid-swing.
func pace(g):
	if g.cfg.has("practice_pace"):
		return g.cfg.practice_pace
	var ratio = clampf((g.furthest-g.cfg.pace_start)/g.cfg.pace_span,0.,1.)
	return lerpf(1.,g.cfg.pace_max,ratio)

func charge_duration(g):
	return g.cfg.time/pace(g)

func walk_seconds(c,meters,rate):
	var normal = c.swing/rate
	# Old replay files predate short-step timing.
	if not c.get("short_on",0) or meters>=c.short_end:
		return normal
	var short_rate = lerpf(1.,rate,c.short_bonus)
	var slow = maxf(normal,c.short_time/short_rate)
	return lerpf(slow,normal,smoothstep(c.min_step,c.short_end,meters))

func input(g,down):
	# _input filters key echo. A fresh press after a forced launch belongs
	# to the next stride even if focus changes swallowed the previous release.
	if down and held and not g.recovery.active and queue.is_empty() and g.charge<0:
		held = false
	if down==held:
		return "duplicate"
	held = down
	if g.recovery.active:
		if down:
			g.recovery.press(g)
		elif not queue.is_empty():
			queue.back().released = true
		return "recovering"
	if g.swing>=0 or g.recoil.active or g.fall.busy():
		if down:
			buffer(0.0,false)
			return "queued"
		if not queue.is_empty() and not queue.back().released:
			queue.back().released = true
			return "queued_release"
		return "already_launched"
	if down:
		if g.charge<0:
			start(g,0.0)
			return "manual"
	elif g.charge>=0:
		g.step()
		return "release"
	return "already_launched"

func start(g,seconds):
	g.elapsed = seconds
	g.charge = g.panel.curve(minf(1,seconds/charge_duration(g)),g.cfg)

func advance(seconds):
	if not queue.is_empty() and not queue.back().released:
		queue.back().time += seconds

func landed(g):
	if g.dead:
		return
	if queue.is_empty():
		g.preview()
		return
	var next = queue.pop_front()
	start(g,next.time)
	g.record("consume",next.time)
	g.preview()
	if next.released:
		g.step()

func tick(g,charge_dt):
	if g.charge<0:
		return false
	g.elapsed += charge_dt
	g.charge = g.panel.curve(minf(1,g.elapsed/charge_duration(g)),g.cfg)
	return g.slow_left<=0 and g.charge>=1 and g.elapsed>=charge_duration(g)+g.cfg.delay
