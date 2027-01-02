extends SceneTree

const Main = preload("res://Main.tscn")
const Stride = preload("res://scripts/player/stride.gd")
func _initialize():
	run.call_deferred()

func game(seed_id):
	var g = Main.instantiate()
	g.journal.run_seed = seed_id
	set_meta("play_now",true)
	root.add_child(g)
	g.set_process(false)
	return g

func key(g,pressed):
	var e = InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = pressed
	g._input(e)

func item(g,k):
	g.reward(k)
	var e = InputEventMouseButton.new()
	e.position = Vector2(600,400)
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	g._input(e)
	assert(g.held==0)

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		printerr("Run with --simulation using a clean user directory")
		quit(1)
		return
	var g = game(101)
	g.sound.muted = true
	assert(g.health.hp==1 and g.health.capacity==1)
	g.reward(11)
	assert(g.health.hp==1 and g.health.capacity==2)
	g.reward(3)
	g.reward(3)
	assert(g.health.hp==2)
	g.damage("test")
	assert(g.health.hp==1 and g.health.capacity==2)
	for i in 6:
		g.reward(11)
	assert(g.health.capacity==8 and g.health.hp==1)
	g.reward(8)
	var patch = g.group(g,Vector3.ZERO)
	g.ground.pile(patch,1)
	g.shoes.land(0,Vector3.ZERO)
	assert(g.health.hp==1 and g.shoes.saved_hits==1)
	g.damage("fatal")
	g.finish("duplicate")
	assert(g.end_reason=="fatal" and g.journal.stats.hurt==2)
	g.free()
	g = game(102)
	assert(g.health.capacity==1 and g.health.hp==1)
	g.sound.muted = true
	g.ground.clean(func(_p):return true)
	key(g,true)
	key(g,false)
	item(g,6)
	for i in 12:
		key(g,true)
		key(g,false)
	print("Burst pending after 12 extra taps: ",g.stride.queue.size())
	assert(g.stride.queue.size()==1)
	for i in 3:
		g._process(g.stride_duration()+.01)
	assert(g.journal.stats.land==2 and g.swing<0 and g.stride.queue.is_empty())
	g.reward(9)
	key(g,true)
	key(g,false)
	item(g,5)
	key(g,true)
	g._process(.5)
	assert(g.swing<0 and g.charge>0)
	g.menu.open("pause")
	g.menu.resume()
	assert(not g.stride.held and g.swing==0)
	g._process(.5)
	g._process(.6)
	assert(g.charge<0)
	g.slow_left=0
	for wait in [.499,.5,.501,3.0]:
		g._process(wait)
		assert(g.charge<0 and g.swing<0)
		key(g,true)
		assert(g.charge==0 and g.swing<0)
		key(g,false)
		g._process(.51)
	assert(g.charge<0 and g.swing<0)
	key(g,true)
	key(g,false)
	assert(g.swing==0)
	g.free()
	print("PASS hp, boots, fatal, restart, double tap, jump, pause, clock, manual")
	g = game(103)
	g.sound.muted = true
	# Synthetic fixtures do not enter the normal replay set.
	g.journal.close_run(g,"fixture")
	for k in [5,6,12,13]:
		for fps in [30,60,120,144]:
			g.stride = Stride.new()
			g.swing = -1
			g.charge = 1
			g.elapsed = g.cfg.time+g.cfg.delay-0.0001
			g.stride.held = true
			g.slow_left = 0
			item(g,k)
			assert(g.stride.tick(g,1.0/fps)==(k!=5))
			key(g,false)
			assert(g.swing==0 and g.stride.queue.is_empty())
			key(g,true)
			g.menu.open("pause")
			g.menu.resume()
			assert(g.stride.queue.size()==1 and g.stride.queue.front().released)
			g.swing = -1
			g.stride.landed(g)
			assert(g.swing==0 and g.stride.queue.is_empty())
	var cases = 0
	for fps in [30,60,120,144]:
		var dt = 1.0/fps
		for k in [5,6,12,13]:
			for i in 625:
				g.stride = Stride.new()
				g.swing = 0
				g.charge = -1
				g.slow_left = 0
				g.journal.pending.clear()
				g.journal.angles.clear()
				var taps = 1+i%3
				var expected = 0.
				for j in taps:
					if j==0 and i%2==0:
						item(g,k)
					key(g,true)
					if j==0 and i%2:
						item(g,k)
					var frames = ((i*7+j)%maxi(1,int(fps*.08)))
					expected = frames*dt*(g.cfg.clock_charge if k==5 else 1)
					for frame in frames:
						g.stride.advance(dt*(g.cfg.clock_charge if k==5 else 1))
					if j<taps-1 or i%5:
						key(g,false)
					assert(g.stride.queue.size()==1)
				g.swing = -1
				g.stride.landed(g)
				assert(g.stride.queue.is_empty())
				assert(is_equal_approx(g.elapsed,expected))
				if i%5==0:
					assert(g.charge>=0 and g.swing<0)
					key(g,false)
				assert(g.swing==0)
				assert(g.journal.angles.size()==1 and not g.stride.held)
				cases+=1
	g.free()
	print("PASS input cases=",cases)
	# A complete game without fixture mutations, suitable for external replay.
	g = game(407)
	g.sound.muted = true
	var rest = 0
	for i in 12000:
		if i<100 and i%48 in [1,36]:
			key(g,i%48==1)
		elif i>=100 and g.swing<0 and g.charge<0 and not g.held:
			# Repeated new presses after forced launches without an intervening release.
			rest += 1
			if rest==31:
				key(g,true)
				rest = 0
		if g.held:
			g.activate()
			key(g,true)
			key(g,false)
			assert(g.swing==0)
		g._process(1.0/60)
		if g.dead:
			break
		if i%120==0:
			await process_frame
	# The headless pointer hugs the left edge. The centre pickup is covered by chapters_test.
	assert(g.dead and g.journal.done and g.distance>=15)
	print("PASS session ",g.journal.id," distance=",g.distance," death=",g.end_reason)
	quit()
