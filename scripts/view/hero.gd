extends "res://scripts/view/model_kit.gd"

# ART-05 / A. Local forward is -Z. Body and foot anchors belong to the simulation.
const HEIGHT = 2.335
const PELVIS_Y = .89
const HIP = .163
const LEG = .392
const SKIN = "ffb27e"
const PANTS = "172d48"
const CUFF = "294363"
const HAIR = "68352a"
const SUN = "ffbd16"
const RIB = "ee9511"
const CAP = "ff383b"
const TEAL = "107688"
const INK = "1b273a"

var pelvis
var chest
var neck
var pack
var mouth
var arms = []
var knees = []
var eyes = []
var time = 0.
var impact_left = 0.
var impulse = 0.
var lean = 0.
var attacking = false
var dirty_left = 0.
var dirty_side = 0
var soles = []
var settle_left = 0.
var heel = -1
var launching = false

func build(root):
	g = root
	g.body.name = "Player"
	g.crown_height = HEIGHT-PELVIS_Y
	pelvis = joint(g.body,"Pelvis",Vector3.ZERO)
	chest = joint(pelvis,"Chest",Vector3.ZERO)
	solid(pelvis,Vector3(0,.01,0),Vector3(.54,.21,.39),.09,PANTS)
	solid(chest,Vector3(0,.326,0),Vector3(.638,.67,.48),.113,SUN)
	solid(chest,Vector3(0,.04,0),Vector3(.604,.1,.46),.042,"f4a115")
	solid(chest,Vector3(0,.648,0),Vector3(.415,.09,.37),.04,RIB)
	pack = joint(chest,"Backpack",Vector3(0,.376,.238))
	solid(pack,Vector3.ZERO,Vector3(.515,.565,.286),.083,TEAL)
	solid(pack,Vector3(0,-.078,.143),Vector3(.432,.28,.142),.057,"27bfb5")
	solid(pack,Vector3(0,-.054,.213),Vector3(.36,.04,.014),.006,"fff0b1")
	for i in 2:
		var s = 2*i-1
		solid(chest,Vector3(.224*s,.616,0),Vector3(.069,.083,.44),.032,"105663")
		solid(chest,Vector3(.234*s,.386,-.219),Vector3(.069,.506,.076),.033,"116678").rotation.z = .105*s
		var shoulder = joint(chest,"Shoulder%d"%i,Vector3(.332*s,.531,0))
		solid(shoulder,Vector3(0,-.119,0),Vector3(.199,.372,.246),.09,SUN)
		var elbow = joint(shoulder,"Elbow",Vector3(0,-.243,0))
		solid(elbow,Vector3(0,-.088,0),Vector3(.193,.288,.219),.074,SUN)
		solid(elbow,Vector3(0,-.217,0),Vector3(.169,.072,.176),.025,RIB)
		var palm = joint(elbow,"Palm",Vector3(0,-.309,0))
		ball(palm,Vector3.ZERO,Vector3(.157,.199,.176),SKIN)
		ball(palm,Vector3(-s*.038,0,-.066),Vector3(.09,.103,.085),SKIN)
		arms.append([shoulder,elbow])
		var foot = joint(g,"Foot%d"%i,Vector3(s*.19,0,0))
		g.feet.append(foot)
		var leg = joint(g,"Leg%d"%i,Vector3.ZERO)
		g.legs.append(leg)
		var thigh = solid(leg,Vector3.ZERO,Vector3(.213,LEG,.219),.074,PANTS)
		var shin = solid(leg,Vector3.ZERO,Vector3(.195,LEG,.20),.061,PANTS)
		var knee = ball(leg,Vector3.ZERO,Vector3(.205,.204,.204),PANTS)
		var cuff = solid(leg,Vector3.ZERO,Vector3(.218,.077,.229),.032,CUFF)
		var ankle = solid(leg,Vector3.ZERO,Vector3(.148,.157,.153),.052,SKIN)
		knees.append([thigh,shin,knee,cuff,ankle])
	build_head()

# Loft rounded rectangular sections so the crown, seam and bill share a soft rim.
func shell(parent,profile,color):
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N = 24
	var rings = []
	for row in profile:
		var ring = []
		for i in N:
			var a = TAU*i/N
			var v = Vector2(cos(a),sin(a))
			var k = pow(pow(absf(v.x),row[3])+pow(absf(v.y),row[3]),-1./row[3])
			ring.append(Vector3(row[1]*k*v.x,row[0],row[2]*k*v.y))
		rings.append(ring)
	for j in range(1,rings.size()):
		for i in N:
			var a = rings[j-1]
			var b = rings[j]
			var k = (i+1)%N
			for v in [a[i],a[k],b[i],a[k],b[k],b[i]]:
				tool.add_vertex(v)
	tool.generate_normals()
	tool.index()
	var n = MeshInstance3D.new()
	n.mesh = tool.commit()
	n.material_override = fabric(color)
	parent.add_child(n)
	return n

func build_head():
	neck = joint(chest,"Head",Vector3(0,.659,0))
	solid(neck,Vector3(0,.26,-.012),Vector3(.697,.526,.622),.125,SKIN)
	solid(neck,Vector3(0,.321,.165),Vector3(.716,.418,.397),.11,HAIR)
	for i in [-1,1]:
		ball(neck,Vector3(.344*i,.226,-.022),Vector3(.12,.148,.108),SKIN)
		solid(neck,Vector3(.322*i,.378,-.02),Vector3(.072,.18,.221),.035,HAIR)
		solid(neck,Vector3(.167*i,.159,.295),Vector3(.352,.157,.136),.06,"603023").rotation.z = -.14*i
		var eye = ball(neck,Vector3(i*.137,.278,-.327),Vector3(.051,.101,.036),INK)
		eyes.append(eye)
		ball(neck,Vector3(i*.221,.194,-.312),Vector3(.078,.035,.042),"f57b63")
		solid(neck,Vector3(i*.206,.444,-.282),Vector3(.149,.118,.105),.043,HAIR).rotation.z = i*.16
	mouth = solid(neck,Vector3(0,.158,-.325),Vector3(.094,.024,.018),.009,"672e25")
	mouth.name = "Mouth"
	var hat = joint(neck,"Cap",Vector3(0,.507,0))
	shell(hat,[[-.061,0,0,3.],[-.061,.366,.342,3.6],[-.038,.4,.383,3.6],
		[.029,.402,.39,3.6],[.113,.37,.35,3.],[.182,.28,.266,2.6],
		[.225,.149,.144,2.2],[.237,0,0,2.]],CAP)
	var brim = shell(hat,[[-.029,0,0,3.],[-.029,.364,.186,3.],[-.018,.379,.201,3.],
		[.016,.379,.201,3.],[.029,.36,.182,3.],[.029,0,0,3.]],"f32834")
	brim.position = Vector3(0,-.043,-.298)
	brim.rotation.x = -.045
	solid(hat,Vector3(0,-.014,.39),Vector3(.204,.042,.017),.008,"d91c2f")
	ball(hat,Vector3(0,.245,0),Vector3(.1,.068,.1),"dc202f")

func tick(dt):
	time += dt
	impact_left = maxf(0,impact_left-dt)
	dirty_left = maxf(0,dirty_left-dt)
	settle_left = maxf(0,settle_left-dt)

var pitch_hit = 0.
var brace_side = 0

func collision(a,strike=false,factor=1.):
	attacking = strike
	var weight = clampf(a.mass/g.cfg.player_mass,.1,3.)
	var delta = a.node.position-a.before
	var direction = Vector2(delta.x,delta.z).normalized()
	var style = g.cfg.get("pose_"+a.get("profile",""),1.)
	impulse = clampf((.19+.81*sqrt(weight/3.))*sqrt(factor)*style,0.,1.25)
	impact_left = g.cfg.hit_pose_time
	lean = 0. if attacking else direction.x*g.balance.support_scale(g,direction.x)
	pitch_hit = 0. if attacking else direction.y
	brace_side = 1-g.side if g.swing>=0 else int(lean>0)

func landed():
	heel = g.side if g.shoes.kind==0 else -1
	settle_left = .155

func soiled(side):
	dirty_left = .72
	dirty_side = side
	# Even a fatal contact gets the grimace before the results freeze the scene.
	face(-.25,0.,1.)

func startled():
	launching = true
	animate(0)

func face(look,shock,disgust):
	var blink = 1.-smoothstep(.008,.069,absf(fposmod(time+.7,3.36)-1.83))
	for i in 2:
		var eye = eyes[i]
		eye.scale.y = .101*maxf(.105,1.+.24*shock-.83*disgust-blink)
		eye.rotation.z = (i*2-1)*.35*disgust
	mouth.scale = Vector3(1.-.25*shock,1.+3.7*shock+1.2*disgust,1.)
	mouth.rotation.z = -.23*disgust
	neck.rotation = Vector3(look,.072*sin(time*1.8),.16*disgust)

func animate(t,title=false):
	var home = title or (g.menu.visible and g.menu.moving)
	var airborne = (g.swing>=0 or g.recovery.active) and not home
	var bounce = g.shoes.kind==9
	var wave = sin(PI*t) if airborne else 0.
	if home:
		launching = false
	var windup = 0. if home else maxf(g.charge,0)
	if airborne and not g.recovery.active:
		windup = g.last_charge*(1.-smoothstep(0,.52,t))
	var full = smoothstep(.92,1.,windup)*sin(time*52.)
	var hit = impulse*pow(impact_left/g.cfg.hit_pose_time,1.6) if not home else 0.
	var dirty = smoothstep(0.,.5,dirty_left) if not home else 0.
	var spring = sin(PI*settle_left/.155)
	var side = 1 if g.side else -1
	var unsteady = 0. if home or launching else g.balance.amount
	var wobble = sin(time*g.cfg.b_freq*TAU)*unsteady
	var tilt = 0. if home or launching else g.balance.tilt+deg_to_rad(g.cfg.b_wobble)*wobble
	var shift = 0. if home or bounce else -side*(.062*windup+.072*wave)
	var stance = g.feet[0].position.distance_to(g.feet[1].position)
	var lower = .11*smoothstep(.55,1.4,stance)*windup
	pelvis.position = Vector3(shift,.011*sin(time*3.)-.059*spring+.006*full-lower,.05*windup)
	chest.rotation = Vector3(-.35*windup+.14*wave+(.22+.38*pitch_hit)*hit+.13*dirty-.093*spring,.14*side*wave,-shift*.75)
	var lateral = clampf(lean*hit,-1.,1.)
	var recoil_pose = hit if not attacking else 0.
	pelvis.position.x += lateral*g.cfg.hit_brace
	pelvis.position.y -= absf(lateral)*.09
	chest.rotation.z -= lateral*deg_to_rad(g.cfg.hit_lean)
	chest.rotation.y += lateral*deg_to_rad(g.cfg.hit_twist)
	if attacking and hit>0:
		# Local pose only: the rebound cannot change effective reach or the next contact.
		var rebound = 1.-impact_left/g.cfg.hit_pose_time
		pelvis.position.y += g.cfg.hit_rebound*.16*impulse*sin(TAU*(rebound-.26))*sin(PI*rebound)
		chest.rotation.x -= .62*hit*g.cfg.hit_rebound
	chest.rotation.z -= tilt
	if g.recovery.active:
		chest.rotation.x += g.recovery.axis.z*deg_to_rad(g.cfg.b_lean)*unsteady
	pack.rotation.z = .16*tilt+.059*wobble
	pack.rotation.x = -.04-.14*spring-.1*wave+.03*sin(time*3.)
	var glance = smoothstep(.57,1.,sin(time*1.48))
	var look = (.285-.18*glance if title else -.065*glance)+.13*windup-.25*dirty+.08*hit
	face(look,1. if launching else maxf(hit,1. if g.recoil.active and g.recoil.duration>0 else 0.),dirty)
	for i in 2:
		var signum = i*2-1
		var counter = 1. if bounce or i!=g.side else -1.
		var spread = .116+.012*sin(time*3.)+.39*windup+wave*(1.12 if bounce else .73)+hit*.46+dirty*.46
		var arm = arms[i]
		spread = lerpf(spread,deg_to_rad(g.cfg.b_arm)+signum*(.6*tilt+.2*wobble),unsteady)
		spread += deg_to_rad(g.cfg.hit_arm)*(recoil_pose-.48*signum*lateral)
		arm[0].basis = Basis.IDENTITY
		arm[1].basis = Basis.IDENTITY
		arm[0].rotation = Vector3(-.57*windup+.64*counter*wave-.12+hit*.38,0,signum*spread)
		arm[1].rotation.x = .17+.21*windup+.31*wave+.32*dirty
		if launching:
			arm[0].rotation = Vector3(.05,0,signum*2.18)
	var airborne_side = g.side if airborne and not bounce else -1
	for i in 2:
		var skin = soles[i]
		var peel = 0.
		if dirty_left>0 and i==dirty_side and not airborne and not home and not g.shoes.kind:
			peel = smoothstep(.14,.46,dirty_left)*(1.-smoothstep(.48,.72,dirty_left))
		# Roll around the heel on landing. The foot anchor remains planted.
		var roll = .41*peel
		if i==airborne_side:
			roll += -.36*sin(TAU*t)+.18*smoothstep(.84,1.,t)
		elif i==heel and not home:
			roll += .18*smoothstep(.08,.155,settle_left)
		if i!=brace_side and not airborne:
			roll += absf(lateral)*.4
		skin.rotation.x = roll
		skin.position.y = .19*maxf(0,sin(roll))
	solve_legs()

# Analytic two-link IK. Keep both soles locked to the exact gameplay anchors;
# lengthen only when a maximum stride exceeds the normal two-link reach.
func solve_legs():
	for i in 2:
		var signum = i*2-1
		var hip = g.body.transform*(pelvis.position+Vector3(signum*HIP,.035,0))
		var ankle = g.feet[i].position+Vector3.UP*(.148+g.shoes.lift+soles[i].position.y)
		var axis = (ankle-hip).normalized()
		var half = ankle.distance_to(hip)*.5
		var pole = g.body.basis*Vector3(.19*signum,0,-1)
		var bend = pole.slide(axis).normalized()
		var knee = (hip+ankle)*.5+bend*sqrt(maxf(.0004,LEG*LEG-half*half))
		var nodes = knees[i]
		segment(nodes[0],hip,knee)
		segment(nodes[1],knee,ankle)
		nodes[2].position = knee
		nodes[3].position = ankle+(knee-ankle).normalized()*.072
		nodes[3].quaternion = nodes[1].quaternion
		nodes[4].position = ankle
		nodes[4].rotation.y = g.body.rotation.y

func segment(n,a,b):
	n.position = (a+b)*.5
	var up = (a-b).normalized()
	n.basis = Basis(Quaternion(Vector3.UP,up)).scaled_local(Vector3(1,(a.distance_to(b)+.077)/LEG,1))
