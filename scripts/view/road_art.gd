extends RefCounted

func box(g,row,x,y,z,w,h,l,tint):
	var node = g.part(row,Vector3(x,y,z),Vector3(w,h,l),tint)
	node.set_meta("terrain",true)
	return node

func rope(row,length):
	var t = clampf(row/maxf(1,length-1),0.,1.)
	return .30+.47*pow(2.*t-1.,2)

# The path and its kerb continue through the crossing. Only the two
# approaches belong to the side road. Decorative geometry stays off the deck.
const STREETS = ["998f80","a08471","928979","7e93a4","545b7e"]
const PAVERS = ["cfaa7a","d59f6f","d5aa78","96b0c6","767e9d"]
const RIMS = ["edd5a7","e5c089","eaca99","d6e8f1","a29bb9"]
const WATER = ["589fb1","62abba","61cfcd","6894ac","536a93"]

func soft(g,row,x,y,z,w,h,l,color,r=.028):
	var n = g.art.solid(row,Vector3(x,y,z),Vector3(w,h,l),r,color)
	n.set_meta("terrain",true)
	return n

func bank(g,row,d,zone):
	if zone==0:
		for side in [-1,1]:
			g.park.tile(row,d,side,g.cfg.width)
	else:
		box(g,row,0,-.18,0,24,.32,1,g.course.BANKS[zone])

func path_tile(g,row,d,zone,x,w):
	if zone==0:
		var tile = g.park.tile(row,d,0,w)
		tile.position.x = x
	else:
		var color = Color(g.course.PATHS[zone])
		box(g,row,x,-.11,0,w,.22,1,color.to_html(false) if d%4 else color.darkened(.025).to_html(false))

func corner(g,row,zone,side,sign_z,edge):
	# Fillet the inside of the pavement with a shallow arc of kerbstones.
	var r = .74
	var center = Vector3(side*(edge+r),0,sign_z*(r-.5))
	var rim = "fff0cc" if zone==0 else "fff2ce"
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a = i*PI/12.
		var b = (i+1)*PI/12.
		var p = center-Vector3(side*cos(a),0,sign_z*sin(a))*(r-.10)
		var q = center-Vector3(side*cos(b),0,sign_z*sin(b))*(r-.10)
		var origin = Vector3(side*edge,0,-sign_z*.5)
		# Extend the fan to the pavement edges underneath the two end stones.
		var start = p-Vector3(side*.1,0,0) if i==0 else p
		var end = q-Vector3(0,0,sign_z*.1) if i==5 else q
		for v in [origin,start,end] if sign_z*side<0 else [origin,end,start]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(v)
		var pos = (p+q)*.5
		var n = box(g,row,pos.x,.039,pos.z,.21,.119,.192,rim)
		n.rotation.y = -side*sign_z*(a+b)*.5
	var mesh = MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = g.paint(STREETS[zone])
	mesh.set_meta("terrain",true)
	row.add_child(mesh)
	box(g,row,side*(edge+.105),.039,sign_z*.37,.21,.119,.26,rim)
	var end = edge+r
	box(g,row,side*(12.+end)*.5,.039,-sign_z*.42,12.-end,.119,.18,rim)
	# Small reflective posts sit behind the kerb, out of the car's path.
	var x = side*(edge+.76)
	var z = sign_z*.09
	if zone==2:
		for i in 3:
			box(g,row,side*(edge+.36+i*.288),-.03,sign_z*.055,.283,.072,.76,"ae7144" if i%2 else "c79258")
		box(g,row,side*(edge+.64),.02,sign_z*.44,.875,.062,.085,"7b5136")
	soft(g,row,x,.055,z,.28,.14,.28,"726452",.045)
	soft(g,row,x,.26,z,.165,.43,.165,"344852")
	soft(g,row,x,.382,z,.174,.076,.174,"ffb53a",.015)
	soft(g,row,x,.49,z,.19,.083,.19,"ffda84")
	if zone in [0,1]:
		g.park.prop(row,"flowers",posmod(int(row.position.z)+side,3) if zone==0 else 1,Vector3(side*(edge+1.36),-.015,sign_z*.12),.82)
		if side*sign_z>0:
			g.park.prop(row,"bush",1 if zone==0 else 2,Vector3(side*(edge+2.14),-.015,sign_z*.12),.7)
		else:
			g.park.prop(row,"grass",0,Vector3(side*(edge+1.88),-.015,sign_z*.08),.89)
	elif zone==2:
		box(g,row,side*(edge+2.4),-.008,sign_z*.19,1.23,.024,.07,"a6e9da")
	elif zone==3:
		g.park.prop(row,"stone",1,Vector3(side*(edge+1.3),-.014,sign_z*.14),1.4)
	else:
		box(g,row,side*(edge+2.5),.101,-sign_z*.42,2.45,.01,.05,"7de6e0")

func junction(g,row,d,zone,edge):
	var offset = d-g.road.junction(g.cfg,g.road.section(g.cfg,d))
	if abs(offset)==2:
		bank(g,row,d,zone)
		path_tile(g,row,d,zone,0,2.*edge)
		for side in [-1,1]:
			corner(g,row,zone,side,-signf(offset),edge)
		return
	var road = STREETS[zone]
	var cream = "ead6b0" if zone<3 else "d5dfec"
	box(g,row,0,-.12,0,2.*edge,.24,1,PAVERS[zone])
	for side in [-1,1]:
		box(g,row,side*(6.+edge*.5),-.12,0,12.-edge,.24,1,road)
		# Stop bars and broken centre line end before the crossing.
		box(g,row,side*(edge+.43),.005,0,.095,.01,1.,cream)
		if offset==0:
			for i in 8:
				box(g,row,side*(edge+1.38+i*1.35),.005,0,.67,.01,.067,"f2ba5c")
		else:
			box(g,row,side*(edge+12.8)*.5,.005,-offset*.30,11.2-edge,.01,.061,cream)
			box(g,row,side*(edge-.12),.005,-offset*.415,.23,.01,.15,RIMS[zone])
	# Keep the centre clear enough to read footprints, rings and white stains.
	for i in range(-2,3):
		var z = i*.58+offset
		if absf(z)<.5:
			box(g,row,0,.005,z,2.*edge-.72,.01,.21,cream)

func paint(g,row,d,zone,k):
	var r = g.road
	var c = g.cfg
	var edge = c.width*.5
	var spans = r.spans(c,d)
	if k==r.JUNCTION:
		junction(g,row,d,zone,edge)
		return
	var split = r.divided(k)
	var bridge = k==r.BRIDGE or (split and zone in [2,3])
	var start = r.kind(c,d-1)!=k
	var end = r.kind(c,d+1)!=k
	var snow = zone==3
	var suspension = bridge and (k==r.BRIDGE or snow)
	if bridge:
		box(g,row,0,-.86,0,24,.32,1,WATER[zone])
		for side in [-1,1]:
			box(g,row,side*(edge+1.+posmod(d*side,4)),-.688,0,.83,.018,.045,"a6e4e3")
	else:
		bank(g,row,d,zone)
	for s in spans:
		var x = (s.x+s.y)*.5
		var w = s.y-s.x
		if bridge:
			for j in 4:
				box(g,row,x,-.065,j*.25-.375,w,.13,.239,("99705f" if snow else "d99856") if (d+j)%3 else ("c29476" if snow else "ebb879"))
			for side in [-1,1]:
				var rail = x+side*(w*.5+.042)
				box(g,row,rail,-.11,0,.11,.21,1,"824e37")
				var post = .78 if suspension and (start or end) else .33
				if d%2==0 or start or end:
					box(g,row,rail,post*.5,0,.09,post,.09,"975733")
					box(g,row,rail,post,0,.12,.065,.12,"f5fcff" if snow else "f4d594")
				if snow:
					box(g,row,rail,.02,0,.135,.058,.97,"edfaff")
				if suspension:
					var u = d-c.narrow_start-r.section(c,d)*c.narrow_gap
					var height = rope(u,c.narrow_len)
					box(g,row,rail,height*.5,0,.028,height,.028,"795843")
					for j in 2:
						var z = j*.5-.25
						var a = rope(u-z+.25,c.narrow_len)
						var b = rope(u-z-.25,c.narrow_len)
						var line = box(g,row,rail,(a+b)*.5,z,.048,.048,sqrt(.25+(a-b)*(a-b))+.012,"563d38")
						line.rotation.x = atan2(a-b,.5)
				else:
					box(g,row,rail,.28,0,.05,.05,1,"754329")
		else:
			path_tile(g,row,d,zone,x,w)
			for side in [-1,1]:
				var curb = x+side*(w*.5+.105)
				if zone==0:
					g.park.prop(row,"curb",2 if split else 1,Vector3(curb,0,0))
				else:
					soft(g,row,curb,.04,0,.21,.14,.987,RIMS[zone] if split else "ec9955")
	if split and not bridge:
		var a = spans[0].y
		var b = spans[1].x
		var mid = (a+b)*.5
		box(g,row,mid,.012,0,b-a-.4,.07,1,"70a858" if zone!=4 else "50557b")
		var size = minf(1.,(b-a-.35)*.68)
		var n = g.park.prop(row,"bush",posmod(d,3),Vector3(mid,.015,0),size*.79)
		n.rotation.y = .09*sin(d)
		if zone!=4:
			g.park.prop(row,"flowers",posmod(d,3),Vector3(mid,.28*size,.18),size*.91)
	if start or end:
		var z = .40 if start else -.40
		for gap in [Vector2(-edge,spans[0].x),Vector2(spans.back().y,edge)]:
			var length = gap.y-gap.x
			if length>.01:
				soft(g,row,(gap.x+gap.y)*.5,.045,z,length,.135,.19,RIMS[zone])
		if split:
			soft(g,row,(spans[0].y+spans[1].x)*.5,.048,z,spans[1].x-spans[0].y,.14,.20,RIMS[zone])
		if bridge:
			for s in spans:
				box(g,row,(s.x+s.y)*.5,.005,z,s.y-s.x,.012,.185,"b77a4c" if not snow else "946956")
			if zone!=2:
				for side in [-1,1]:
					for i in 3:
						var pos = Vector3(side*(edge+.55+i*.72),-.36,z*.76)
						g.park.prop(row,"stone",i,pos,1.55+i*.45)
