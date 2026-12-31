extends SceneTree

# Count generated items only, before HP conversion, collection or contact rewards.
const Course = preload("res://scripts/world/course.gd")
var road = preload("res://scripts/world/road.gd").new()
var cfg = {"sweeper_on":true}

func width_at(d):
	return Course.width_for(cfg,d)

func _initialize():
	var spec = preload("res://scripts/game/tuning.gd").SPEC
	for k in spec:
		cfg[k] = spec[k][1]
	var counts = {"any_health_100":0,"two_health_100":0,"two_health_200":0,"health_100":0,"loot_100":0,"shoes_100":0}
	for seed_id in range(1,1001):
		var course = Course.new()
		course.rng.seed = seed_id
		var health = 0
		for start in range(0,201,Course.BLOCK):
			course.plan_block(self,start)
			for d in course.plan:
				for e in course.plan[d]:
					if d<=100 and e[1]>=3:
						counts.loot_100 += 1
						if e[1] in [3,11]:
							counts.health_100+=1
						if e[1] in [4,8,9]:
							counts.shoes_100 += 1
					if d<=200 and e[1] in [3,11]:
						health += 1
						if d<=100 and health==1:
							counts.any_health_100 += 1
						if health==2:
							counts.two_health_200 += 1
							if d<=100:
								counts.two_health_100 += 1
	print("Seeds 1–1000 ",counts)
	quit()
