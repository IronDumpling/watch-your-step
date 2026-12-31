extends RefCounted

# Bake each little prop as one surface with a shared vertex-colour material.
var rounded = false
var origin
var surface = SurfaceTool.new()
var rng = RandomNumberGenerator.new()
const IRON = "205353"
const WOOD = "e19647"

func _init(seed_value):
	rng.seed = seed_value
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a,b,c,outward,tint):
	var normal = (c-a).cross(b-a).normalized()
	if normal.is_zero_approx():
		return
	if normal.dot(outward)<0:
		var swap = c
		c = b
		b = swap
		normal = -normal
	surface.set_color(Color(tint))
	for p in [a,b,c]:
		if rounded:
			surface.set_normal(normal.lerp((p-origin).normalized(),.64).normalized())
		else:
			surface.set_normal(normal)
		surface.add_vertex(p)

func band(bottom,top,center,tint):
	for i in bottom.size():
		var j = (i+1)%bottom.size()
		var dir = (bottom[i]+top[j])*.5-center
		triangle(bottom[i],bottom[j],top[j],dir,tint)
		triangle(bottom[i],top[j],top[i],dir,tint)

func cap(loop,center,normal,tint):
	for i in loop.size():
		triangle(loop[i-1],loop[i],center,normal,tint)

func block(p,s,tint,bevel=.015):
	var r = s*.5
	var k = minf(bevel,minf(r.x,minf(r.y,r.z))*.65)
	var last = []
	for level in 4:
		var inset = k*.75 if level in [0,3] else 0.0
		var loop = []
		for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var y = [-r.y,-r.y+k,r.y-k,r.y][level]
			var a = p+Vector3(v.x*(r.x-inset),y,v.y*(r.z-inset))
			var b = a-Vector3(v.x*k,0,0)
			var c = a-Vector3(0,0,v.y*k)
			loop.append_array([c,b] if v.x==v.y else [b,c])
		if level==0 or level==3:
			cap(loop,p+Vector3.UP*(r.y if level else -r.y),Vector3.UP if level else Vector3.DOWN,tint)
		if last:
			band(last,loop,p,tint)
		last = loop

func rod(a,b,r,end,tint,count=7):
	var axis = (b-a).normalized()
	var u = axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
	var low = []
	var high = []
	for i in count:
		var offset = u.rotated(axis,i*TAU/count)
		low.append(a+offset*r)
		high.append(b+offset*end)
	band(low,high,(a+b)*.5,tint)
	cap(high,b,axis,tint)
	cap(low,a,-axis,tint)

func pebble(p,r,tint,count=7,rings=4):
	var last = []
	rounded = true
	origin = p
	var spin = rng.randf()*TAU
	for i in range(1,rings):
		var angle = PI*i/rings
		var loop = []
		for j in count:
			var a = spin+(j+i*.43)*TAU/count
			var v = Vector3(cos(a)*sin(angle),cos(angle),sin(a)*sin(angle))
			loop.append(p+v*r*rng.randf_range(.966,1.034))
		if last:
			band(last,loop,p,tint)
		else:
			cap(loop,p+Vector3.UP*r.y,Vector3.UP,tint)
		last = loop
	cap(last,p+Vector3.DOWN*r.y,Vector3.DOWN,tint)
	rounded = false

# Subdivide a regular icosahedron once. Uniform facets avoid long polar slivers.
func foliage(center,radii,tint):
	var upper = []
	var lower = []
	var spin = rng.randf()*TAU
	for i in 5:
		var a = spin+i*TAU/5
		upper.append(Vector3(cos(a)*2,1,sin(a)*2).normalized())
		lower.append(Vector3(cos(a+PI/5)*2,-1,sin(a+PI/5)*2).normalized())
	for i in 5:
		var j = (i+1)%5
		for face in [[Vector3.UP,upper[i],upper[j]],[upper[i],lower[i],upper[j]],[lower[i],upper[j],lower[j]],[Vector3.DOWN,lower[j],lower[i]]]:
			var a = face[0]
			var b = face[1]
			var c = face[2]
			var ab = (a+b).normalized()
			var bc = (b+c).normalized()
			var ca = (c+a).normalized()
			for patch in [[a,ab,ca],[b,bc,ab],[c,ca,bc],[ab,bc,ca]]:
				var flat = ((patch[2]-patch[0])*radii).cross((patch[1]-patch[0])*radii).normalized()
				if flat.dot(patch[0])<0:
					patch.reverse()
					flat = -flat
				for point in patch:
					var radial = (point/radii).normalized()
					surface.set_normal(flat.lerp(radial,.74).normalized())
					surface.set_color(Color(tint).darkened(.16*(1-point.y)*.5))
					surface.add_vertex(center+point*radii)

func tree(v):
	var tilt = [.1,-.12,.23,-.19][v]
	var fork = Vector3(tilt,1.14,0)
	rod(Vector3.ZERO,fork,.205,.135,"985124")
	for j in 4:
		var offset = Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5+.35)*.32
		rod(offset,Vector3.UP*.38,.049,.125,"8b4829",5)
	var colors = [["31803f","58aa42","84c851","a6db57"],["2c7744","409448","66bb51","98d94e"],["377e3c","60a535","79c445","b0d954"],["216944","39894b","55b756","92ce48"]][v]
	for j in 3:
		var a = j*TAU/3+v*.83
		var arm = Vector3(cos(a),0,sin(a))
		var elbow = fork+arm*.47+Vector3.UP*.36
		var tip = elbow+arm*.23+Vector3.UP*.48
		rod(fork-Vector3.UP*.1,elbow,.123,.092,"ac622e")
		rod(elbow,tip,.098,.059,"a75a26")
		var size = rng.randf_range(.79,.94)
		foliage(tip+Vector3.UP*(.18+j*.06),Vector3(size,.81,size),colors[j])
		var bud = tip+arm*.54+Vector3.UP*(.56+.095*j)
		foliage(bud,Vector3.ONE*(.45+.048*j),colors[2 if j==0 else 1])
	foliage(fork+Vector3(-.16,1.35,-.13),Vector3(.98,.86+v*.044,.91),colors[2])
	foliage(fork+Vector3(-.46,1.24,.56),Vector3(.74,.69,.72),colors[1])
	foliage(fork+Vector3(.42,1.69,.36),Vector3(.69,.62,.68),colors[3])
	foliage(fork+Vector3(-.31,2.055,-.12),Vector3(.51,.33,.48),colors[1])

func grass(v):
	for i in range(5+v):
		var a = i*2.4+v*.55
		var dir = Vector3(sin(a),0,cos(a))
		var base = dir*.042
		var h = rng.randf_range(.16,.38)
		var tip = base+dir*(.09+.12*absf(sin(a)))+Vector3.UP*h
		var color = ["649e37","92bc37","bfdb4a"][i%3]
		var mid = base.lerp(tip,.52)+Vector3.UP*.05
		rod(base,mid,.048,.037,color,5)
		rod(mid,tip,.037,.002,color,5)

func flowers(v):
	for i in 3:
		var p = Vector3(cos(i*2.1)*.16,0,sin(i*2.1)*.16)
		var top = p+Vector3.UP*rng.randf_range(.13,.24)
		rod(p,top,.026,.018,"548924",4)
		for j in 5:
			var offset = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5)*.074
			pebble(top+offset,Vector3(.058,.041,.061),["fff9df","ffbd22","ccbaff"][v],5,2)
		pebble(top+Vector3.UP*.036,Vector3(.048,.038,.048),"ff9411",6,2)
		rod(p,p*1.65+Vector3.UP*.12,.055,.007,"5c9c33",4)

func bench(v):
	var slat = [WOOD,"cb6e37"][v]
	for i in [-1,1]:
		for j in [-1,1]:
			rod(Vector3(.3*j,.0,.72*i),Vector3(.23*j,.52,.72*i),.057,.048,IRON)
		rod(Vector3(-.29,.46,.72*i),Vector3(.29,.46,.72*i),.06,.06,IRON)
		rod(Vector3(.27,.42,.72*i),Vector3(.37,1.17,.72*i),.047,.045,IRON)
	for i in 4:
		block(Vector3(i*.187-.28,.55,0),Vector3(.167,.086,1.94),slat)
	for j in 2:
		block(Vector3(.25+j*.03,.82+j*.235,0),Vector3(.09,.197,1.94),slat,.024)
		for i in [-1,1]:
			rod(Vector3(.19+j*.03,.82+j*.235,.72*i),Vector3(.31+j*.03,.82+j*.235,.72*i),.028,.028,IRON)

func fixture(kind,v):
	match kind:
		"lamp":
			rod(Vector3.ZERO,Vector3.UP*.43,.19,.108,IRON)
			rod(Vector3.UP*.36,Vector3.UP*2.2,.066,.05,IRON)
			rod(Vector3.UP*2.17,Vector3.UP*2.31,.12,.235,IRON)
			rod(Vector3.UP*2.31,Vector3.UP*2.73,.18,.24,"ffe097")
			rod(Vector3.UP*2.73,Vector3.UP*2.94,.34,.04,IRON)
			pebble(Vector3.UP*2.95,Vector3.ONE*.076,"eaaa49")
		"bin":
			rod(Vector3.ZERO,Vector3.UP*.74,.285,.32,["237960","386784"][v],10)
			rod(Vector3.UP*.72,Vector3.UP*.83,.36,.34,IRON,10)
			rod(Vector3.UP*.83,Vector3.UP*.842,.23,.23,"11293b",10)
			for j in 10:
				var off = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/10)*.295
				rod(off*.95+Vector3.UP*.07,off*1.06+Vector3.UP*.68,.014,.015,IRON,4)
		"fence":
			for j in [-1,1]:
				block(Vector3(0,.46,.86*j),Vector3(.16,.92,.16),"bd8249")
				block(Vector3(0,.92,.86*j),Vector3(.21,.09,.21),"ffe5ab")
			for y in [.32,.68]:
				block(Vector3(0,y,0),Vector3(.115,.15,1.74),["efb86c","f4d298"][v])
		"sign":
			block(Vector3(0,.63,0),Vector3(.11,1.26,.11),"965832")
			block(Vector3(0,1.04,0),Vector3(.89,.61,.14),WOOD,.045)
			block(Vector3(0,1.04,.08),Vector3(.79,.51,.05),["22815c","196376"][v])
			block(Vector3(0,1.0,.134),Vector3(.064,.23,.028),"fff0ba")
			for i in 4:
				block(Vector3(0,1.055+i*.065,.141),Vector3(.4-i*.103,.069,.03),"fff0ba",.002)

func bake(kind,v):
	match kind:
		"tree": tree(v)
		"bush":
			for i in 3:
				foliage(Vector3(.34*(i-1),.27,cos(i*3)*.15),Vector3(.48,.52 if i==1 else .38,.44),["39894b","65ac46","8ac84d"][(i+v)%3])
		"grass": grass(v)
		"flowers": flowers(v)
		"stone": pebble(Vector3(0,.043,0),Vector3(.22,.16,.17),["aea784","c6ba98","d2c09e"][v],6,3)
		"bench": bench(v)
		"curb": block(Vector3(0,.05,0),Vector3(.22,.14,.979),["fff0cc","f08b28","ffeed0"][v],.027)
		_: fixture(kind,v)
	return surface.commit()
