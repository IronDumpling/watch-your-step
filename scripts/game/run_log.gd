extends RefCounted

const VERSION = "economy.01"
const ROOT = "user://runs/"
var run_seed = randi()
var id = ""
var mode = "human"
var cfg
var time = 0.0
var frame = 0
var started = false
var done = false
var recent = []
var events
var tape
var pending = []
var checks = []
var replay = false
var angles = []
var stats = {"land":0,"pickup":0,"use":0,"hurt":0}
var total_stride = 0.0

func setup(settings,source=null):
	cfg = settings.duplicate()
	if source:
		replay = true
		run_seed = source.seed
		cfg = source.cfg
		mode = "replay"
		return
	var spec = preload("res://scripts/game/tuning.gd").SPEC
	for key in spec:
		if not is_equal_approx(cfg[key],spec[key][1]):
			mode = "custom"
	if not cfg.sweeper_on or not cfg.push_on:
		mode = "custom"
	if "--simulation" in OS.get_cmdline_user_args():
		mode = "simulation"
	id = "%d-%d-%d"%[int(Time.get_unix_time_from_system()),run_seed,Time.get_ticks_usec()]

func begin():
	if started:
		return
	started = true
	if replay or mode=="practice":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	events = FileAccess.open(ROOT+id+".csv",FileAccess.WRITE)
	tape = FileAccess.open(ROOT+id+".replay",FileAccess.WRITE)
	if events:
		events.store_csv_line(["run","frame","seconds","event","detail","meters","hp","capacity","charge","swing","queue"])
	if tape:
		tape.store_var({"version":VERSION,"seed":run_seed,"cfg":cfg,"engine":Engine.get_version_info().string})

	if not checks.is_empty():
		for row in checks:
			if tape:
				tape.store_var(["check",row])
			if events:
				events.store_csv_line([id,"0","0",row[1],row[2],"0",str(row[4]),str(row[5]),"-1","-1","0"])
		checks.clear()

func event(g,kind,value):
	if done:
		return
	if stats.has(kind):
		stats[kind]+=1
	var row = [frame,kind,str(value),snappedf(g.distance,.0001),g.health.hp,g.health.capacity]
	if kind in ["press","release","input","step","land","consume","use"]:
		recent.append("%6.3f  %s %s"%[time,kind,str(value)])
		if recent.size()>6:
			recent.pop_front()
	if replay or not started:
		checks.append(row)
	if events:
		events.store_csv_line([id,str(frame),str(time),kind,str(value),str(g.distance),str(g.health.hp),str(g.health.capacity),str(g.charge),str(g.swing),str(g.stride.queue.size())])
	if tape:
		tape.store_var(["check",row])

func command(action):
	if not replay and not done:
		pending.append(action)

func tick(delta):
	if done:
		return
	if tape:
		tape.store_var(["frame",delta,pending,angles])
		if frame%120==0:
			tape.flush()
			if events:
				events.flush()
	pending = []
	angles = []
	time += delta
	frame += 1

func close_run(g,reason):
	if done or not started:
		return
	event(g,"end",reason)
	done = true
	if replay or mode=="practice":
		return
	if events:
		events.close()
	if tape:
		tape.store_var(["end",reason,pending,angles])
		tape.close()
	var path = ROOT+"summary.csv"
	var out = FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if out:
		out.seek_end()
		if out.get_position()==0:
			out.store_csv_line(["run","version","seed","mode","meters","seconds","steps","mean_stride","pickups","uses","damage","reason"])
		out.store_csv_line([id,VERSION,str(run_seed),mode,str(g.furthest),str(time),str(stats.land),str(total_stride/maxi(stats.land,1)),str(stats.pickup),str(stats.use),str(stats.hurt),reason])
		out.close()
