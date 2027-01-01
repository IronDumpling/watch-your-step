extends SceneTree

# Count generated items only, before HP conversion, collection or contact rewards.
const Course = preload("res://scripts/world/course.gd")
var road = preload("res://scripts/world/road.gd").new()
var cfg = {"sweeper_on":true}

func width_at(d):
	return Course.width_for(cfg,d)

func _initialize():
	if not "--simulation" in OS.get_cmdline_user_args():
		quit(1)
		return
	run.call_deferred()

func run():
	var spec = preload("res://scripts/game/tuning.gd").SPEC
	for k in spec:
		cfg[k] = spec[k][1]
	var seed_id = 407
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_id = int(arg.trim_prefix("--seed="))
	if seed_id==407:
		build_routes()
	set_meta("play_now",true)
	var events_file = FileAccess.open("user://economy-%d.jsonl"%seed_id,FileAccess.WRITE)
	for speed in [1.2,1.6,2.]:
		var events = await sample(seed_id,speed)
		events_file.store_line(JSON.stringify(events))
	events_file.close()
	print("Samples ",seed_id," in ",OS.get_user_data_dir())
	quit()

func build_routes():
	var out = FileAccess.open("user://economy-routes.jsonl",FileAccess.WRITE)
	out.store_line(JSON.stringify(cfg))
	for seed_id in range(1,1001):
		var course = Course.new()
		course.rng.seed = seed_id
		var route = []
		for start in range(0,1000,Course.BLOCK):
			course.plan_block(self,start)
			for d in course.plan:
				for e in course.plan[d]:
					if d<1000:
						route.append([d,e[1],d==course.scanner_row])
		out.store_line(JSON.stringify(route))
	out.close()

func sample(seed_id,speed):
	var g = load("res://Main.tscn").instantiate()
	g.journal.run_seed = seed_id
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	var events = []
	var seen = {}
	var dt = .05
	for i in range(1,roundi(1000./speed/dt)+1):
		g.distance = speed*dt*i
		g.furthest = g.distance
		g.body.position.z = -g.distance
		g.sweeper.camera_blend = 1.
		g.follow_player()
		g.grow()
		g.movers.begin_frame()
		g.movers.advance_clock(dt,dt)
		g.exits(dt)
		g.canine.tick(dt)
		if g.flock.scripted and g.flock.wave>0 and not seen.has(g.flock.fork_entry):
			seen[g.flock.fork_entry]=true
			events.append([g.flock.fork_entry+2,"fork"])
		g.single_bird.tick(dt)
		for a in g.movers.actors:
			var id = a.node.get_instance_id()
			if not seen.has(id):
				seen[id] = true
				events.append([snappedf(g.distance,.01),a.label])
		if i%40==0:
			await process_frame
	g.free()
	return events
