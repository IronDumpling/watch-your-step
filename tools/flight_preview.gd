extends "res://tools/hare_preview.gd"

# Inherit the preview-only restart, scanner and slot hotkeys.
func configure(g):
	scene_id = g.get_instance_id()
	g.cfg.sweeper_on = false
	g.cfg.intro_thin = 0
	g.cfg.air_start = 0.
	g.cfg.bird_long = 100 if mode==1 else 0
	g.cfg.flock_long = 100 if mode==2 else 0
	g.ground.clean(func(p):return -p.z<12)
	g.health.capacity = 3
	g.health.hp = 3
	g.canine.next_dog = 100000
	g.walker.crossing = 100000
	g.traffic.next_crossing = 100000
	g.single_bird.next_attack = 0 if mode in [1,3] else 100000
	g.flock.next_at = 0 if mode in [2,4] else 100000
	DisplayServer.window_set_title("小心脚下    1 迎面单鸟    2 迎面鸟群    3 横飞单鸟    4 横飞鸟群    R 重试    T 探测")
