extends RefCounted

# Decisions depend only on the seed and scheduled opportunity, never frame rate,
# rendering or a shared RNG. A skipped slot is consumed by its normal controller.
const FIRST = {"dog":"dog","walker":"walker_start","bike":"crossing","bird":"bird",
	"car":"car_start","junction":"road_car_start","flock":"flock_start"}
var game
var tail = 0.
var announced = {}

func setup(root):
	game = root

func reduction(d):
	var c = game.cfg
	var start = c.get("thin_until",60.)
	var end = c.get("thin_end",120.)
	return c.get("intro_thin",0.)*.01*clampf((end-d)/maxf(.01,end-start),0.,1.)

func guarded():
	var c = game.cfg
	if c.get("protect_balance",0) and (game.recovery.active or (c.b_mode==2 and game.balance.unstable)):
		return true
	return c.get("protect_fall",0) and (game.fall.pending or game.fall.active())

func allow(kind,d):
	# A manually injected preview before the unlock point is not a scheduled event.
	if game.encounter or announced.get(kind,-INF)==d or (FIRST.has(kind) and d<game.cfg[FIRST[kind]]):
		return true
	if guarded() or tail>0.:
		return false
	# Keep the introductory dog and authored fork challenge intact.
	if kind=="fork" or (kind=="dog" and d==game.cfg.dog):
		return true
	var chance = reduction(d)
	if chance<=0.:
		return true
	var roll = hash([game.journal.run_seed,kind,roundi(d*10.)])
	return posmod(roll,10000)>=chance*10000.

func reserve(kind,d,lead=0.):
	if d-lead<=game.distance+game.cfg.scan_ahead and allow(kind,d):
		announced[kind] = d

func tick(dt):
	if game.encounter:
		return
	tail = game.cfg.get("protect_tail",0.) if guarded() else maxf(0.,tail-dt)

func forecast():
	# Lock predictions in simulation time. Drawing the HUD must never change a run.
	if game.encounter or game.scan_left<=0.:
		return
	var w = game.walker
	var b = game.traffic
	if not w.actor:
		reserve("walker",game.road.crossing(game.cfg,w.crossing),w.lead())
	if not b.bike:
		reserve("bike",game.road.crossing(game.cfg,b.next_crossing),b.lead())
	if not game.canine.dog:
		reserve("dog",game.canine.next_dog)
	var car = game.car
	if not car.node:
		var entry = car.upcoming(game.cfg.scan_ahead)
		if not entry.is_empty() and entry.d-game.cfg.road_lead<=maxf(game.distance,car.next_at):
			reserve("junction",entry.d,game.cfg.road_lead)
		else:
			reserve("car",car.next_at)
	var flock = game.flock
	var bird = game.single_bird
	if flock.active or bird.warning:
		return
	if flock.next_at<=bird.next_attack:
		if flock.fork_entry>=0:
			reserve("fork",flock.fork_entry,flock.fork_entry-flock.next_at)
		else:
			reserve("flock",flock.next_at)
	else:
		reserve("bird",bird.next_attack)
