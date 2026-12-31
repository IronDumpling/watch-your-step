extends "res://scripts/view/model_kit.gd"

# Metres in local axes: width, height, length. Bird width is the spread span.
const DOG = Vector3(.60,.90,1.15)
const WALKER = Vector3(.80,1.85,.65)
const GULL = Vector3(1.60,.44,1.02)
const BIKE = Vector3(.70,1.85,1.80)
const CAR = Vector3(1.60,1.45,3.)
const TRUCK = Vector3(2.,1.95,2.65)
const INK = "182b45"
const MILK = "fff5dc"
const COAT = "ed8932"
const TEAL = "069eaa"

func puppy(root):
	var body = joint(root,"Bounce",Vector3(0,.35,-.06))
	solid(body,Vector3.ZERO,Vector3(.445,.37,.69),.17,COAT)
	solid(body,Vector3(0,-.075,.12),Vector3(.35,.255,.49),.12,MILK)
	var tail = joint(body,"Tail",Vector3(0,.033,-.297))
	rod(tail,Vector3.ZERO,Vector3(0,.14,-.145),.137,COAT)
	rod(tail,Vector3(0,.13,-.14),Vector3(0,.248,-.157),.128,MILK)
	var head = joint(body,"Head",Vector3(0,.185,.29))
	solid(head,Vector3.ZERO,Vector3(.598,.417,.46),.166,"ff9d37")
	solid(head,Vector3(0,.042,.202),Vector3(.073,.29,.064),.031,MILK)
	solid(head,Vector3(0,-.078,.216),Vector3(.359,.17,.193),.084,MILK)
	ball(head,Vector3(0,-.023,.312),Vector3(.104,.071,.068),INK)
	solid(head,Vector3(0,-.153,.27),Vector3(.088,.086,.049),.024,"ff6865")
	solid(head,Vector3(0,-.188,0),Vector3(.484,.087,.397),.043,"008887")
	ball(head,Vector3(0,-.24,.198),Vector3(.096,.104,.048),"ffc129")
	for side in [-1,1]:
		var ear = joint(head,"Ear"+str(side),Vector3(side*.17,.13,0))
		solid(ear,Vector3(0,.028,0),Vector3(.191,.203,.146),.072,COAT)
		ball(ear,Vector3(0,.119,0),Vector3(.142,.191,.109),COAT)
		ball(ear,Vector3(0,.059,.047),Vector3(.116,.17,.062),"ffad8b")
		ear.rotation.z = -side*.22
		ball(head,Vector3(side*.123,.036,.219),Vector3(.049,.084,.038),INK)
		for end in [-1,1]:
			var paw = solid(root,Vector3(side*.156,.073,end*.256),Vector3(.145,.146,.19),.068,MILK)
			solid(paw,Vector3(0,.132,-.019),Vector3(.145,.202,.155),.07,COAT)
			g.canine.paws.append(g.ground.moving_carrier(g.ground.paw,Vector2(.27,.28),int(g.cfg.paw_loss),paw,Vector3(0,-.029,.047),Vector3(.158,.07,.118)))

func trot(root,phase):
	var body = root.get_node("Bounce")
	body.position.y = .35+.044*pow(sin(phase),2)
	body.rotation.x = .062*sin(phase*2.)
	body.get_node("Tail").rotation.y = sin(phase)*.59
	var head = body.get_node("Head")
	head.rotation.x = -.08*sin(phase*2.-.6)
	for side in [-1,1]:
		head.get_node("Ear"+str(side)).rotation.x = .17*sin(phase*2.-1.)
	for i in 4:
		var angle = phase+(PI if i in [1,2] else 0.)
		var paw = g.canine.paws[i].stain
		paw.rotation.x = sin(angle)*.51
		paw.position.y = .073+.058*(1.-cos(angle))

func gull(root,thickness,direction,flocking=false,leader=false):
	var ivory = "fffdf5"
	var plumage = "ffad39" if leader else ivory
	var rig = joint(root,"Glide",Vector3.ZERO)
	rig.rotation.y = PI if direction<0 else 0.
	var k = .84 if flocking else 1.
	rig.scale = Vector3(k,thickness/GULL.y,k)
	ball(rig,Vector3(-.065,-.006,0),Vector3(.68,.399,.414),plumage)
	ball(rig,Vector3(.195,.038,0),Vector3(.36,.36,.36),plumage)
	solid(rig,Vector3(.405,.036,0),Vector3(.20,.103,.134),.047,"ffae15")
	solid(rig,Vector3(-.389,.013,0),Vector3(.25,.076,.23),.038,ivory).rotation.z = -.24
	for side in [-1,1]:
		ball(rig,Vector3(.292,.085,side*.14),Vector3(.045,.062,.039),INK)
		ball(rig,Vector3(-.114,-.178,side*.076),Vector3(.122,.071,.07),"ff9622")
		var wing = joint(rig,"Wing"+str(side),Vector3(-.026,.027,side*.128))
		solid(wing,Vector3(0,0,side*.221),Vector3(.303,.098,.471),.049,ivory)
		for j in 3:
			var tip = solid(wing,Vector3(.093-j*.098,0,side*(.53-j*.043)),Vector3(.113,.086,.283-j*.023),.042,INK)
			tip.rotation.y = -.13*side
			ball(wing,Vector3(.091-j*.097,.013,side*.36),Vector3(.133,.103,.209),ivory)

func flap(root,phase):
	var rig = root.get_node_or_null("Glide")
	if not rig:
		return
	var wave = sin(phase)*(.18+.47*smoothstep(-.7,.4,sin(phase*.25)))
	for side in [-1,1]:
		rig.get_node("Wing"+str(side)).rotation.x = -side*(.21+wave)
	rig.rotation.z = .047*sin(phase-.6)

func startled(root):
	if root.has_node("Glide"):
		for side in [-1,1]:
			root.get_node("Glide/Wing"+str(side)).rotation.x = -side*1.17
	if root.has_node("Bounce"):
		root.get_node("Bounce/Head").rotation.x = -.41
		for foot in root.get_children():
			if foot is MeshInstance3D:
				foot.rotation.x = signf(foot.position.z)*1.02
	if root.has_node("Vest"):
		for side in [-1,1]:
			root.get_node("Vest/Arm"+str(side)).rotation.z = side*2.23
		root.get_node("Vest/Mouth").scale.y = 3.
	if root.has_node("Cab"):
		root.get_node("Cab").rotation.x = .145
