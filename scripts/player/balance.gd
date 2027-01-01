extends RefCounted

# Only committed landings and contacts mutate the stance. Predictions never spend a try.
var unstable = false
var tries = 0
var direction = 0.
var previous = Vector2.ZERO
var facing = 0.
var course_yaw = 0.
var last_jump_x = 0.
var preview = {}
var locked = {}
var last = {}
var impulse = 0.
var incoming = 0.
var amount = 0.
var tilt = 0.
var notice = ""
var notice_left = 0.
var taught = false
var failures = 0
var arc = MeshInstance3D.new()

func setup(g):
	arc.mesh = ImmediateMesh.new()
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.marker_material("ffa618").cull_mode = BaseMaterial3D.CULL_DISABLED
	arc.hide()
	g.aim.add_child(arc)

func ramp(value,lo,hi):
	return clampf((value-lo)/maxf(.001,hi-lo),0.,1.)

func height_scale(g,seconds):
	var c = g.cfg
	return minf(c.b_height_cap,1.+g.shoes.height_after(seconds)*c.b_height)

func impact_scale(g):
	return height_scale(g,0.)*(1.-g.cfg.b_traction if g.shoes.kind==8 else 1.)

# Positive angles point to the right in (road X, forward) space.
# Only completed steps steer the next stride. Moving the cursor never turns the hips.
func facing_at(g,landing):
	if not g.cfg.get("b_local",0) or g.cfg.b_mode==0:
		return 0.
	if not landing:
		return facing
	return move_toward(facing,course_yaw,deg_to_rad(g.cfg.b_yaw_speed)*g.stride_duration())

func local_step(g,v,yaw):
	if not g.cfg.get("b_local",0):
		return v
	return v.rotated(yaw*g.cfg.b_yaw_weight)

func commit_heading(g,s):
	facing = s.yaw
	if not g.cfg.get("b_local",0) or s.clipped:
		return
	# Displacement of the same foot spans the left/right pair and cancels gait sway.
	var motion = s.travel
	# At rest the feet start side by side. There is no preceding stride to average.
	if previous==Vector2.ZERO and not s.jump:
		motion = s.heading * motion.length()
	if motion.length()<g.cfg.b_min_move or motion.y<=0.:
		return
	var limit = deg_to_rad(g.cfg.b_yaw_limit)
	var goal = clampf(atan2(motion.x,motion.y),-limit,limit)
	course_yaw = lerpf(course_yaw,goal,1.-g.cfg.b_yaw_memory)

func reset_heading():
	facing = 0.
	course_yaw = 0.

func stance(g,base,p,jump,clipped,landing=false):
	var c = g.cfg
	var v = Vector2(p.x-base.x,base.z-p.z)
	var yaw = facing_at(g,landing)
	var local = local_step(g,v,yaw)
	var sign_side = 1 if g.side else -1
	var w = .34 if jump else local.x*sign_side
	var wide = ramp(w,c.b_wide,c.b_wide_end)
	var cross = ramp(-w,c.b_cross,c.b_cross_end)
	var span = 0. if jump else ramp(absf(local.y)/g.reach(),c.b_long,1.)
	var heading = Vector2.ZERO if jump or clipped or v.length()<c.b_min_move else v.normalized()
	var turn = 0.
	if heading!=Vector2.ZERO and previous!=Vector2.ZERO:
		turn = ramp(absf(rad_to_deg(previous.angle_to(heading))),c.b_turn,c.b_turn_end)
	var pose = maxf(wide,cross)*(c.b_stance+c.b_span*span)
	# Only a real two-foot launch has landing velocity. A recoil or a
	# stationary contact can also use a two-foot stance.
	var vx = v.x/g.stride_duration() if jump and landing else 0.
	var drift = 0.
	if jump and landing:
		var opposite = absf(last_jump_x) if vx*last_jump_x<0 else 0.
		drift = ramp(absf(vx)+opposite*c.b_jump_turn,c.b_jump_safe,c.b_jump_peak)
		pose += c.b_jump_weight*drift
	var height = height_scale(g,g.stride_duration() if landing else 0.)
	if g.shoes.kind==8:
		height *= 1.-c.b_grip
	return {"world_w":.34 if jump else v.x*sign_side,"yaw":yaw,"w":w,"wide":wide,"cross":cross,"span":span,"turn":turn,"pose":pose,
		"heading":heading,"height":height,"vx":vx,"drift":drift,"x":signf(v.x),"clipped":clipped,
		"side":g.side,"target":p,"base":base,"jump":jump,"raw":p}

func evaluate(g,s,force,sign_x):
	var c = g.cfg
	s.force = force
	s.risk = clampf(s.height*(s.pose+c.b_turn_weight*s.turn)+force,0.,1.)
	s.dir = sign_x if force>s.pose+c.b_turn_weight*s.turn else s.x
	if s.dir==0:
		s.dir = direction if direction!=0 else (1. if s.side else -1.)
	return s

func predict(g,base,raw,launch):
	if g.cfg.b_mode==0:
		preview = {}
		return
	var clipped = not raw.is_equal_approx(g.target)
	var jump = g.shoes.kind==9
	var s = stance(g,base,g.target,jump,clipped,true)
	if clipped:
		# A forced correction at a narrowing cannot add stance risk.
		s.pose = minf(s.pose,stance(g,base,raw,jump,true,true).pose)
		s.raw = raw
	preview = evaluate(g,s,0.,0.)
	if launch:
		locked = preview.duplicate()
		var start = base if jump else g.feet[g.side].position
		locked.travel = Vector2(g.target.x-start.x,start.z-g.target.z)
		impulse = 0.
		incoming = 0.

func report(g,s,result):
	last = s.duplicate()
	last.result = result
	g.record("stance_frame","yaw=%.2f world=%.3f local=%.3f"%[rad_to_deg(s.yaw),s.world_w,s.w])
	g.record("balance","%s foot=%d raw=%.3f,%.3f actual=%.3f,%.3f w=%.3f W=%.3f C=%.3f L=%.3f T=%.3f I=%.3f H=%.3f R=%.3f dir=%d left=%d"%[
		result,s.side,s.raw.x,s.raw.z,s.target.x,s.target.z,s.w,s.wide,s.cross,s.span,s.turn,s.force,s.height,s.risk,s.dir,tries])

func message(g,text):
	notice = text
	notice_left = g.cfg.b_notice

func recover(g):
	course_yaw = facing
	unstable = false
	tries = 0
	message(g,"站稳了")

func settle(g,s,active):
	var c = g.cfg
	var result = "stable"
	var enter = c.b_enter
	var safe = minf(c.b_safe,enter)
	if not unstable:
		if s.risk>=enter:
			unstable = true
			direction = s.dir
			tries = int(c.b_tries)
			result = "lean"
			if not taught and not g.recovery.enabled(g):
				message(g,"下一步，分开双脚" if s.w<0 else "下一步，双脚收近一点")
				taught = true
	elif s.risk<safe and (active or s.jump):
		recover(g)
		result = "recovered"
	elif active:
		direction = s.dir
		tries -= 1
		result = "retry"
		if tries<=0:
			failures += 1
			if c.b_mode==2 and c.b_fall and g.distance>=c.b_intro:
				g.fall.request(direction,Vector3(direction,0,-.45),s)
				unstable = false
				notice_left = 0.
				report(g,s,"fall")
				return
			result = "would_fall"
			tries = int(c.b_tries)
			message(g,"还没站稳，再调整一步")
	elif s.force>0:
		direction = s.dir
		result = "hit"
	report(g,s,result)

func land(g):
	if g.cfg.b_mode==0 or locked.is_empty():
		return
	var s = evaluate(g,locked,impulse,incoming)
	locked = {}
	impulse = 0.
	commit_heading(g,s)
	previous = s.heading
	last_jump_x = s.get("vx",0.)
	if g.recoil.pending>0 and g.distance>0:
		report(g,s,"pushed")
		return
	# A fresh impact cannot turn an otherwise safe correction into a failed try.
	var protected_step = unstable and s.force>0 and s.height*(s.pose+g.cfg.b_turn_weight*s.turn)<minf(g.cfg.b_enter,g.cfg.b_safe)
	settle(g,s,not protected_step)

func after_push(g):
	if g.cfg.b_mode==0:
		return
	previous = Vector2.ZERO
	reset_heading()
	last_jump_x = 0.
	var s = stance(g,g.feet[0].position,g.feet[1].position,true,false)
	settle(g,evaluate(g,s,impulse,incoming),false)
	impulse = 0.

func support_scale(g,x):
	var c = g.cfg
	if g.swing<0 or g.shoes.kind==9:
		return c.b_both
	return c.b_same if (x>0)==(g.side==0) else c.b_opposite

func contact(g,a,factor,risk_scale=1.):
	var c = g.cfg
	if c.b_mode==0:
		return
	var delta = a.node.position-a.before
	var path = Vector2(delta.x,delta.z)
	if path.length_squared()<.000000001 or is_zero_approx(delta.x):
		return
	var x = path.normalized().x
	var support = support_scale(g,x)
	var value = minf(c.b_hit_cap,c.b_hit*a.mass/c.player_mass*factor*absf(x)*support)*risk_scale*impact_scale(g)
	if value<=0:
		return
	g.record("balance_hit","%s %.3f %.3f"%[a.label,value,x])
	if g.swing>=0 or (g.recoil.pending>0 and g.distance>0) or (g.recoil.active and g.recoil.duration>0):
		if value>impulse:
			impulse = value
			incoming = signf(x)
		return
	var s = stance(g,g.feet[1-g.side].position,g.feet[g.side].position,g.shoes.kind==9,true)
	if not last.is_empty() and last.clipped:
		s.pose = minf(s.pose,last.pose)
	settle(g,evaluate(g,s,value,signf(x)),false)

func tick(g,dt):
	notice_left = maxf(0.,notice_left-dt)
	var c = g.cfg
	if g.swing<0 and not g.recovery.active:
		last_jump_x *= pow(.5,dt/c.b_decay)
	var moving = unstable and c.b_mode==2
	var fade = c.b_rise if moving else c.b_release
	amount = move_toward(amount,1. if moving else 0.,dt/fade)
	var goal = direction*deg_to_rad(c.b_lean) if moving else 0.
	tilt = move_toward(tilt,goal,deg_to_rad(c.b_lean)*dt/fade)

func draw_hint(g):
	var c = g.cfg
	var threshold = minf(c.b_safe,c.b_enter) if unstable else minf(c.b_warn,c.b_enter)
	var show = c.b_mode==2 and not preview.is_empty() and preview.risk>=threshold
	for n in g.sole_marks:
		n.rotation.y = -preview.dir*deg_to_rad(c.b_hint_angle) if show else 0.
	arc.visible = show and c.b_hint>0
	if not arc.visible:
		return
	var mesh = arc.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,g.marker_material("ffa618"))
	for i in 24:
		var a = (i-12)*.063
		var b = a+.063
		var u = Vector3(cos(a)*preview.dir,0,sin(a))
		var v = Vector3(cos(b)*preview.dir,0,sin(b))
		var outer = .525+.055*c.b_hint
		for p in [u*.525,v*.525,u*outer,v*.525,v*outer,u*outer]:
			mesh.surface_add_vertex(p)
	mesh.surface_end()
