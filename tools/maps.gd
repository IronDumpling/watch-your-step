extends SceneTree

var road = preload("res://scripts/world/road.gd").new()
const Course = preload("res://scripts/world/course.gd")
var cfg = {"sweeper_on":true}

func width_at(d):
	return Course.width_for(cfg,d)

func _initialize():
	var args = OS.get_cmdline_user_args()
	var spec = preload("res://scripts/game/tuning.gd").SPEC
	for key in spec:
		cfg[key] = spec[key][1]
	var params = FileAccess.open(args[0]+"/rules.json",FileAccess.WRITE)
	params.store_string(JSON.stringify(cfg))
	var file = FileAccess.open(args[0]+"/roads.bin",FileAccess.WRITE)
	for run in int(args[1]):
		var course = Course.new()
		course.rng.seed = run+1
		var data = PackedByteArray()
		for start in range(0,1050,30):
			course.plan_block(self,start)
			for d in course.plan:
				for point in course.plan[d]:
					data.append(d & 255)
					data.append(d >> 8)
					data.append(roundi((course.placement_x(cfg,d,run+1,point[0])+2)*60))
					data.append(point[1])
		file.store_32(data.size())
		file.store_buffer(data)
		if run%1000==0:
			print(run)
	quit()
