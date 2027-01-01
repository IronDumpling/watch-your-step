extends "res://tools/balance_test.gd"

func run():
	if "--simulation" not in OS.get_cmdline_user_args():
		quit(1)
		return
	for k in [0,8,4,9]:
		var g = fixture()
		if k:
			g.reward(k)
		g.advance(.35)
		var risks = []
		for dx in [.32,.38,1.5,1.8]:
			var s = g.balance.stance(g,Vector3.ZERO,Vector3(dx,0,-.9),k==9,false,true)
			risks.append(g.balance.evaluate(g,s,0.,0.).risk)
		print("shoe ",k," risks ",risks)
		if k==9:
			assert(risks[2]<g.cfg.b_enter and risks[3]>g.cfg.b_enter)
			stride(g,60,65.)
			print("center jump ",g.balance.last.risk," ",g.target)
			stride(g,60,-60.)
			print("reverse jump ",g.balance.last.risk," ",g.target)
			assert(g.balance.unstable)
		g.free()
	print("PASS shoes")
	quit()
