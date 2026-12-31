extends RefCounted

func box(g,row,x,y,z,w,h,l,tint):
	var node = g.part(row,Vector3(x,y,z),Vector3(w,h,l),tint)
	node.set_meta("terrain",true)
	return node

func paint(g,row,d,zone,k):
	var r = g.road
	var c = g.cfg
	var edge = c.width*.5
	var spans = r.spans(c,d)
	var park = zone==0
	var lawn = "97c865" if park else g.course.BANKS[zone]
	var sand = "e5bd88" if park else g.course.PATHS[zone]
	if k==r.JUNCTION:
		var mid = r.junction(c,r.section(c,d))
		var local = d-mid
		var asphalt = abs(local)<=1
		box(g,row,0,-.12,0,25,.24,1,"627784" if asphalt else "d9ccac")
		for side in [-1,1]:
			if not asphalt:
				box(g,row,side*(edge+5),.023,0,10,.05,.92,lawn)
				box(g,row,side*(edge+5),.05,signf(local)*.46,10,.11,.08,"fff1bf")
				box(g,row,side*(edge+.25),.25,0,.11,.5,.11,"315269")
				box(g,row,side*(edge+.25),.49,0,.16,.11,.16,"ffb635")
			else:
				box(g,row,side*edge,.009,0,.09,.018,.60,"fff2bb")
				if local==0:
					for i in 9:
						box(g,row,side*(edge+.68+i*1.24),.008,0,.71,.016,.05,"ffc647")
				else:
					box(g,row,side*(edge+5),.007,-signf(local)*.40,10,.014,.056,"cddad6")
					for i in int(c.width*1.5):
						box(g,row,side*(.17+i/3.),.01,-signf(local)*.1,.19,.019,.69,"eff4eb")
		return
	var split = r.divided(k)
	var bridge = k==r.BRIDGE or (split and zone in [2,3])
	var start = r.kind(c,d-1)!=k
	var end = r.kind(c,d+1)!=k
	if bridge:
		box(g,row,0,-.86,0,24,.32,1,"4ab8c7" if zone!=3 else "638ba6")
		for side in [-1,1]:
			box(g,row,side*(edge+1.+posmod(d*side,4)),-.688,0,.83,.018,.045,"a6e4e3")
	else:
		box(g,row,0,-.16,0,24,.25,1,lawn)
	for s in spans:
		var x = (s.x+s.y)*.5
		var w = s.y-s.x
		if bridge:
			for j in 4:
				box(g,row,x,-.065,j*.25-.375,w,.13,.239,"d99856" if (d+j)%3 else "ebb879")
			for side in [-1,1]:
				var rail = x+side*(w*.5+.042)
				box(g,row,rail,-.11,0,.11,.21,1,"824e37")
				if d%2==0 or start or end:
					box(g,row,rail,.18,0,.086,.42,.086,"975733")
					box(g,row,rail,.39,0,.10,.065,.10,"f4d594")
				for j in 2:
					var z = j*.5-.25
					var line = box(g,row,rail,.293+.044*cos((d-z)*PI),z,.041,.043,.511,"754329")
					line.rotation.x = -.138*sin((d-z)*PI)
		else:
			box(g,row,x,-.095,0,w,.19,1,sand)
			for side in [-1,1]:
				box(g,row,x+side*(w*.5+.055),.036,0,.11,.09,.982,"ffb151" if d%2 else "fff3cd")
	if split and not bridge:
		var a = spans[0].y
		var b = spans[1].x
		box(g,row,(a+b)*.5,.029,0,b-a-.18,.094,1,"60b769")
		for i in 3:
			var x = lerpf(a,b,.29+.21*i)
			var z = .19*sin(i+d)
			g.part(row,Vector3(x,.12,z),Vector3(.29,.17,.31),"338966",1)
			g.part(row,Vector3(x,.215,z),Vector3(.14,.09,.14),["ff7160","ffda63","fff7de"][posmod(d+i,3)],1)
	if start or end:
		var z = .42 if start else -.42
		for i in int(c.width*4):
			var x = -edge+.125+i*.25
			if not r.contains(c,Vector3(x,0,-d)):
				box(g,row,x,.046,z,.248,.07,.135,"ff973a" if i%2 else "fff5c6")
