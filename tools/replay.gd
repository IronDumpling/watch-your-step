extends SceneTree

# godot --headless --script tools/replay.gd -- path/to/run.replay
func _initialize():
	verify.call_deferred()

func fail(message):
	printerr(message)
	quit(1)

func verify():
	var args = OS.get_cmdline_user_args()
	if args.is_empty():
		return fail("Expected local replay file")
	var file = FileAccess.open(args[0],FileAccess.READ)
	if not file:
		return fail("Cannot open replay")
	var header = file.get_var()
	if not header is Dictionary or header.get("version")!=preload("res://scripts/game/run_log.gd").VERSION or header.get("engine")!=Engine.get_version_info().string:
		return fail("Incompatible replay")
	var g = load("res://Main.tscn").instantiate()
	g.replay_source = header
	set_meta("play_now",true)
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	var expected = []
	while file.get_position()<file.get_length():
		var row = file.get_var()
		if not row is Array or row.is_empty():
			return fail("Damaged replay")
		if row[0]=="check":
			expected.append(row[1])
			continue
		g.journal.angles = row[3]
		for action in row[2]:
			if action=="use":
				g.activate()
			else:
				g.stride_input(action=="down")
		if row[0]=="frame":
			g._process(row[1])
			if g.journal.frame%120==0:
				await process_frame
			continue
		if row[0]!="end":
			return fail("Unexpected record")
		if not g.dead:
			if row[1] not in ["restart","home","abandoned","settings"]:
				return fail("Expected death but replay still alive")
			g.journal.close_run(g,row[1])
		var actual = g.journal.checks
		for i in maxi(actual.size(),expected.size()):
			var a = actual[i] if i<actual.size() else null
			var b = expected[i] if i<expected.size() else null
			if a!=b:
				return fail("First mismatch %d expected %s actual %s"%[i,b,a])
		print("PASS replay seed=",header.seed," checks=",actual.size()," meters=",g.distance," reason=",row[1])
		quit()
		return
	fail("Incomplete replay")
