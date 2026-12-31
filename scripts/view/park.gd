extends RefCounted

const Builder = preload("res://scripts/view/park_mesh.gd")
const VARIANTS = {"tree":4,"bush":3,"flowers":3,"grass":4,"stone":3,"lamp":1,"bench":2,"sign":2,"fence":2,"bin":2}
var shapes = {}
var paint = StandardMaterial3D.new()
var shadow = PlaneMesh.new()
var feet = []
var sun
var game
var rng = RandomNumberGenerator.new()
var seed_value
var last_blend = -1.0

func setup(g,light):
	game = g
	sun = light
	seed_value = g.journal.run_seed+109
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	var texture = GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(.99,.5)
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0,.42,1])
	grad.colors = PackedColorArray([Color("281e32a0"),Color("34273965"),Color("39243500")])
	texture.gradient = grad
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = texture
	shadow.size = Vector2.ONE
	shadow.material = mat
	for i in 2:
		var mark = shade(g,.55,.76,0)
		mark.material_override = mat.duplicate()
		feet.append(mark)
	lighting(1.0)

func lighting(weight):
	if is_equal_approx(weight,last_blend):
		return
	last_blend = weight
	var env = game.cam.environment
	env.ambient_light_color = Color("fff6ee").lerp(Color("e3edff"),weight)
	env.ambient_light_energy = lerpf(.36,.59,weight)
	# Keep a single shadow map while moving from the garden light to the next zone.
	sun.light_color = Color.WHITE.lerp(Color("fff0ce"),weight)
	sun.light_energy = lerpf(.55,.31,weight)
	sun.rotation_degrees = Vector3(-54,-37,0).lerp(Vector3(-58,-124,0),weight)
	sun.shadow_blur = lerpf(1,1.23,weight)
	sun.directional_shadow_max_distance = lerpf(100,22,weight)

func follow():
	var d = maxf(0,-game.body.position.z)
	var period = game.course.zone_length*game.course.NAMES.size()
	var local = fposmod(d,period)
	var blend = maxf(1.0-smoothstep(game.course.zone_length-6,game.course.zone_length+1,local),smoothstep(period-6,period,local))
	lighting(blend)
	for i in 2:
		var p = game.feet[i].position
		var n = feet[i]
		n.position = Vector3(p.x,.009,p.z)
		n.material_override.albedo_color.a = blend*.84*(1-smoothstep(0,.75,p.y))
		n.visible = blend>0

func shade(parent,w,h,y=.008):
	var n = MeshInstance3D.new()
	n.mesh = shadow
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3(w,1,h)
	n.position.y = y
	parent.add_child(n)
	return n

func prop(parent,kind,v,pos,size=1.0,yaw=0.0):
	var key = kind+str(v)
	if not shapes.has(key):
		shapes[key] = Builder.new(521+v).bake(kind,v)
	var n = MeshInstance3D.new()
	n.mesh = shapes[key]
	n.material_override = paint
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE*size
	parent.add_child(n)
	if kind=="tree":
		shade(n,1.54,1.32)
	elif kind=="bush":
		shade(n,1.9,1.26)
	elif kind=="bench":
		shade(n,1.32,2.5)
	elif kind in ["lamp","bin","sign"]:
		shade(n,.9,.9)
	return n

# Adjacent rows sample the same smooth colour field at each shared vertex.
func tile(row,d,side,width):
	var path = side==0
	var span = width if path else 12.0
	var key = "tile:%d:%d:%d"%[posmod(d,8),side,width if path else 0]
	if not shapes.has(key):
		var mesh = SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var columns = 6 if path else 18
		for k in 3:
			for j in columns+1:
				var x = (float(j)/columns-.5)*span
				var z = k*.5-.5
				var phase = (d-z)*TAU/8
				var u = x+side*span*.5
				var f = .5+.28*sin(u*1.52+phase)+.22*cos(u*.9-phase*2)
				mesh.set_color(Color.WHITE.darkened(f*(.02 if path else .078)))
				mesh.set_normal(Vector3.UP)
				mesh.add_vertex(Vector3(x,0,z))
				if j<columns and k<2:
					var a = k*(columns+1)+j
					var b = a+columns+1
					for idx in [a,a+1,b,b,a+1,b+1]:
						mesh.add_index(idx)
		shapes[key] = mesh.commit()
	var n = MeshInstance3D.new()
	n.mesh = shapes[key]
	var mat = game.paint("e5bd88" if path else "97c865")
	mat.vertex_color_use_as_albedo = true
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Grass continues under the raised path so its tint stays aligned at bottlenecks.
	n.position = Vector3(side*span*.5,0 if path else -.02,0)
	n.set_meta("terrain",true)
	row.add_child(n)
	return n

func crossing(d):
	for pair in [[game.cfg.crossing,game.cfg.cross_gap],[game.cfg.walker_start,game.cfg.walker_gap]]:
		if d>=pair[0] and (d-int(pair[0]))%int(pair[1])==0:
			return true
	return false

func add(row,side,x,kind,size=1.0,z=0.0):
	var yaw = rng.randf_range(-.32,.32)
	if kind=="tree":
		yaw *= 9.0
	if kind in ["bench","fence"]:
		yaw = (0 if side>0 else PI)+side*.83
	prop(row,kind,rng.randi_range(0,VARIANTS[kind]-1),Vector3(x*side,-.019,z),size,yaw)

func verge(row,d,side,width,narrow):
	var edge = width*.5
	tile(row,d,side,width)
	prop(row,"curb",1 if narrow else (2 if d%2 else 0),Vector3(side*(edge+.11),0,0))
	if crossing(d) or game.road.kind(game.cfg,d-1)==game.road.JUNCTION or game.road.kind(game.cfg,d+1)==game.road.JUNCTION:
		return
	# Five-metre groves. Mirror a whole park at once so trees cannot clump at block seams.
	var cycle = game.course.zone_length*game.course.NAMES.size()
	var park_start = maxi(0,floori(float(d)/cycle)*cycle)
	var local = d-park_start
	rng.seed = seed_value+park_start*4327
	var mirror = 1 if park_start==0 or rng.randf()<.5 else -1
	var theme = rng.randi_range(0,2)
	rng.seed = seed_value+d*193+side*77
	var wide = not crossing(d-1) and not crossing(d+1)
	var main = side==mirror
	var x = maxf(game.cfg.width*.5,edge)
	var tree_lane = main==(posmod(local,10)==5)
	if wide and local>=0 and local%5==0 and tree_lane:
		add(row,side,x+rng.randf_range(2.45,3.06),"tree",rng.randf_range(.9,1.08))
	elif wide and main and local in [2,21]:
		add(row,side,x+2.52,"bench" if local==2 else ["bench","fence","lamp"][theme],1.09)
	elif wide and main and local in [10,16,27]:
		add(row,side,x+2.48,"lamp" if local==10 else ["fence","bench","sign"][posmod(local+theme,3)])
	elif wide and not main and local in [-1,3,12,22,27]:
		add(row,side,x+3.7 if local!=12 else x+1.14,"bush" if local!=12 else "sign")
	elif wide and local in [16,23] and not main:
		add(row,side,x+2.83,["fence","sign"][posmod(local+theme,2)])
	elif local in [4,8,24] and not main:
		add(row,side,x+2.14,"bin" if local==8 else "bush",.92)
	elif local in [-2,4,13,19,28] and main:
		add(row,side,x+1.84,"bush",.83)
	elif wide and local in [2,25] and not main:
		add(row,side,x+4.23,"tree",.76)
	if rng.randf()<.64 and local not in [8,12]:
		var kind = ["grass","flowers","grass","stone","flowers"][rng.randi_range(0,4)]
		add(row,side,edge+rng.randf_range(.69,1.43),kind,rng.randf_range(.73,1.12),rng.randf_range(-.26,.26))
	if rng.randf()<.32:
		add(row,side,x+rng.randf_range(3.5,5.1),"grass",rng.randf_range(.66,1.24),rng.randf_range(-.38,.38))
	if rng.randf()<.13 and not narrow:
		prop(row,"stone",2,Vector3(side*(edge-.11),.004,rng.randf_range(-.38,.38)),.25)

func title_garden(parent):
	for side in [-1,1]:
		for j in 5:
			var p = Vector3(side*(2.46+.26*sin(j*2)),0,-j*1.25)
			prop(parent,"bush",j%3,p,1.26,j*.71)
			if j%2==0:
				prop(parent,"flowers",j%3,p-Vector3.RIGHT*side*.86,.86)
		prop(parent,"tree",1 if side<0 else 2,Vector3(side*3.5,0,-3.1),1.21)
	for j in 3:
		prop(parent,"bush",j,Vector3(-3.75,0,-j*1.72),1.92,j*.4)
	prop(parent,"grass",2,Vector3(-1.42,0,-1.36))
	prop(parent,"flowers",0,Vector3(-1.34,0,-.91),.75)
