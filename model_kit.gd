extends RefCounted

var g
var shapes = {}
var fabrics = {}

# Rounded cuboid with a broad planar centre and two bevel intervals per corner.
# Build once per dimension pair, then share the mesh between mirrored parts.
func bevel(size,r):
	var key = [size,r]
	if shapes.has(key):
		return shapes[key]
	var ext = size*.5
	r = minf(r,minf(ext.x,minf(ext.y,ext.z))*.999)
	var core = ext-Vector3.ONE*r
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u = (axis+1)%3
		var v = (axis+2)%3
		for signum in [-1,1]:
			var grid = []
			for i in 6:
				for j in 6:
					var p = Vector3.ZERO
					p[axis] = ext[axis]*signum
					p[u] = (-1 if i<3 else 1)*(core[u]+r*[1.,.45,0.,0.,.45,1.][i])
					p[v] = (-1 if j<3 else 1)*(core[v]+r*[1.,.45,0.,0.,.45,1.][j])
					var c = p.clamp(-core,core)
					var normal = (p-c).normalized()
					grid.append([c+normal*r,normal])
			for i in 5:
				for j in 5:
					var base = i*6+j
					for k in ([0,1,7,0,7,6] if signum>0 else [0,6,7,0,7,1]):
						var vertex = grid[base+k]
						tool.set_normal(vertex[1])
						tool.add_vertex(vertex[0])
	tool.index()
	var mesh = tool.commit()
	shapes[key] = mesh
	return mesh

func fabric(color):
	if not fabrics.has(color):
		var m = g.paint(color).duplicate()
		m.emission_enabled = true
		m.emission = Color(color)
		m.emission_energy_multiplier = .13
		fabrics[color] = m
	return fabrics[color]

func solid(parent,p,size,r,color):
	var n = MeshInstance3D.new()
	n.mesh = bevel(size,r)
	n.material_override = fabric(color)
	parent.add_child(n)
	n.position = p
	return n

func ball(parent,p,size,color):
	var n = g.part(parent,p,size,color,1)
	n.material_override = fabric(color)
	return n

func joint(parent,label,p):
	var n = g.group(parent,p)
	n.name = label
	return n


func rod(parent,a,b,width,color):
	var piece = solid(parent,(a+b)*.5,Vector3(width,a.distance_to(b)+width*.45,width),width*.46,color)
	piece.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return piece

func disc(parent,p,radius,depth,color):
	var n = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = depth
	n.mesh = mesh
	n.material_override = fabric(color)
	parent.add_child(n)
	n.position = p
	n.rotation.z = PI*.5
	return n
