extends "res://tools/encounter_test.gd"

# A control run interrupts the first propagator before the exchange.
# Do not use a prize or artificial pile to manufacture the expected chains.
func run():
	if "--simulation" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(1)
		return
	for variant in [6,11,-11,12,13,14]:
		var id = absi(variant)
		for sign_x in [-1,1]:
			for fps in [30,60,120]:
				for cut in [false,true]:
					var g = fixture({"id":id,"order":int(variant<0),"mirror":sign_x,"x":-1.4*sign_x,"trigger":0.})
					var interrupted = false
					for i in range(6*fps):
						g.encounter.tick(g,1./fps)
						g.movers.begin_frame()
						g.movers.advance_clock(1./fps,1./fps)
						g.canine.tick(1./fps)
						if cut and not interrupted and g.encounter.time>.96:
							var actor = {6:g.traffic.bike,11:g.traffic.bike if variant<0 else g.canine.dog,12:g.car.node,13:g.traffic.bike,14:g.traffic.bike}[id]
							for a in g.movers.actors:
								if actor and a.node==actor:
									g.movers.launch(a)
									interrupted = true
									break
					var k = {6:"pile>tread",11:"pile>paw>tread",12:"pile>stamp",13:"pile>paw>tread>paw",14:"pile>tread>stamp"}[id]
					if variant<0:k = "pile>tread>paw"
					var ok = interrupted==cut and g.encounter.deposits.has(k)!=cut
					if id in [12,14] and not cut:
						var lanes = {}
						for patch in g.ground.patches:
							if patch.get("via","")==k:
								var x = patch.node.global_position.x
								lanes[signf(x)] = patch.tint
						ok = ok and lanes.size()==2 and (id!=12 or lanes[-1.]!=lanes[1.])
					if not ok:
						errors+=1
						print("FAIL ",id," ",sign_x," ",fps," ",cut," ",g.encounter.deposits)
					total+=1
					g.free()
					await process_frame
	print("CHAINS ",total," errors ",errors)
	quit(1 if errors else 0)
