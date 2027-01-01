extends RefCounted

# One physical contact point owns one carrier. Quantities are integer units.
class Carrier:
	var amount = 0
	var tint = Color.WHITE
	var stamp: Callable
	var size: Vector2
	var loss: int
	var stain: MeshInstance3D
	var residue
	var residue_size: Vector3
	var yaw = 0.
	var clean_material
	var last_source = -1

var game
var patches = []
var carriers = []
var highlight_carriers = false
const COLORS = [Color("81442c"),Color("513128"),Color("fffefa")]
const WHEEL_STEP = .1

func setup(root):
	game = root

func carrier(stamp: Callable, size: Vector2, loss: int, stain = null):
	var c = Carrier.new()
	c.stamp = stamp
	c.size = size
	c.loss = loss
	c.stain = stain
	if stain:
		c.clean_material = stain.material_override
		carriers.append(weakref(c))
	return c

# A local clump follows the shoe or rotating tyre even off the road.
# The detector still highlights the full contact surface separately.
func moving_carrier(stamp,size,loss,stain,offset,clump_size):
	var c = carrier(stamp,size,loss,stain)
	c.residue = game.part(stain,offset,clump_size,"81442c",1)
	c.residue_size = clump_size
	c.residue.hide()
	return c

func register(node, amount, size, reason, tint, round_shape = false):
	var patch = {"node":node, "amount":amount, "initial":amount, "suction_fraction":0.0, "size":size, "reason":reason,
		"tint":tint, "round":round_shape, "height":node.scale.y}
	# Real deposits are always visible. Scanner overlays are drawn separately by the HUD.
	patches.append(patch)
	return patch

func pile(node, kind):
	var reasons = ["踩到了人粪","踩到了动物粪便","踩到了鸟粪"]
	return register(node,int(game.cfg.pile_mass),Vector2.ONE,reasons[kind],COLORS[kind],true)

func prune():
	carriers = carriers.filter(func(ref):return ref.get_ref()!=null)
	patches = patches.filter(func(p): return is_instance_valid(p.node) and not p.node.get_parent().is_queued_for_deletion())

func remove(patch):
	patches.erase(patch)
	patch.node.queue_free()

func clean(inside: Callable):
	for patch in patches.duplicate():
		if inside.call(patch.node.global_position):
			remove(patch)

func reduce(patch, units, collect = Callable()):
	patch.amount = maxi(0,patch.amount-units)
	patch.node.scale.y = patch.height*(.18+.82*patch.amount/float(patch.initial))
	if patch.amount==0:
		if collect.is_valid():
			patches.erase(patch)
			collect.call(patch.node)
		else:
			remove(patch)

func contains(patch,pos):
	var d = pos-patch.node.global_position
	if patch.round:
		return d.x*d.x+d.z*d.z<=.25*patch.size.x*patch.size.x
	if patch.has("angle"):
		d = d.rotated(Vector3.UP,-patch.angle)
	return absf(d.x)<=patch.size.x*.5 and absf(d.z)<=patch.size.y*.5

func at(pos,event=0):
	for patch in patches:
		if event and patch.get("event",0)==event:
			continue
		if contains(patch,pos):
			return patch
	return null

func set_carrier_highlight(active):
	highlight_carriers = active
	for ref in carriers:
		var c = ref.get_ref()
		if c:
			refresh(c)

func refresh(c):
	if is_instance_valid(c.residue):
		c.residue.visible = c.amount>0
		if c.amount>0:
			var load_ratio = clampf(float(c.amount)/game.cfg.carry_mass,0.,1.)
			c.residue.scale = c.residue_size*lerpf(.55,1.,sqrt(load_ratio))
			c.residue.material_override = game.paint(c.tint.to_html(false))
	if is_instance_valid(c.stain):
		c.stain.material_override = game.paint(c.tint.to_html(false)) if highlight_carriers and c.amount>0 else c.clean_material

const CONTACT_EPSILON = .05

# Road, raised curb and solid verge are distinct from the playable width.
# Each span stores inclusive absolute x bounds and the surface elevation.
func set_surfaces(row,width,zone):
	var edge = width*.5
	var spans = [Vector3(0,edge,0)]
	if zone==0:
		spans.append(Vector3(edge,edge+.22,.12))
		spans.append(Vector3(edge,12,-.02))
	else:
		spans.append(Vector3(edge,edge+.24,.10))
		if zone!=2: # Water beside the seaside boardwalk does not support prints.
			spans.append(Vector3(edge,edge+9,-.02))
	row.set_meta("surfaces",spans)
	var d = -row.position.z
	var k = game.road.kind(game.cfg,d)
	if k not in [game.road.FULL,game.road.CENTER]:
		row.set_meta("deck",k)

func support(p) -> Array:
	if absf(p.y)>CONTACT_EPSILON:
		return []
	var z = -floori(.5-p.z)
	for row in game.rows:
		if row.position.z!=z or row.is_queued_for_deletion():
			continue
		if row.has_meta("deck"):
			var k = row.get_meta("deck")
			if k==game.road.JUNCTION or game.road.contains(game.cfg,p):
				return [row,0.]
			var zone = game.course.environment(-row.position.z)
			if k==game.road.BRIDGE or (game.road.divided(k) and (absf(p.x)<=game.cfg.width*.5 or zone in [2,3])):
				return []
			return [row,-.02] if absf(p.x)<12 else []
		for span in row.get_meta("surfaces",[]):
			if absf(p.x)>=span.x and absf(p.x)<=span.y:
				return [row,span.z]
		break
	return []

func touch(c, pos,event=0):
	var surface = support(pos)
	if not surface:
		return ""
	# Only a pre-existing patch is hazardous. A new print cannot hit its maker on this step.
	var p = Vector3(pos.x,surface[1],pos.z)
	var patch = at(p,event)
	if patch:
		var id = patch.node.get_instance_id()
		var reason = patch.reason
		if c.last_source!=id:
			c.last_source = id
			var room = maxi(0,int(game.cfg.carry_mass)-c.amount)
			var take = mini(room,ceili(patch.amount*game.cfg.pick_fraction))
			if take>0:
				if game.encounter:
					game.encounter.pickup(c,patch,p)
				c.tint = c.tint.lerp(patch.tint,float(take)/(c.amount+take))
			c.amount += take
			reduce(patch,take)
			refresh(c)
		return reason
	c.last_source = -1
	if c.amount<=0:
		return ""
	var row = surface[0]
	var amount = mini(c.amount,c.loss)
	var node = game.group(row,p-row.position)
	c.stamp.call(node,c.tint.to_html(false))
	node.rotation.y += c.yaw
	node.scale.y = .35+.65*amount/float(c.loss)
	var size = Vector2(c.size.y,c.size.x) if absf(sin(c.yaw))>.5 else c.size
	var patch_mark = register(node,amount,size,"踩到了沾粪的印迹",c.tint)
	patch_mark.event = event
	if game.encounter:
		game.encounter.deposit(c,patch_mark,p)
	if not is_zero_approx(sin(c.yaw*2.)):
		patch_mark.angle = c.yaw-(PI*.5 if absf(sin(c.yaw))>.5 else 0.)
	c.amount -= amount
	refresh(c)
	return ""

func sole(n,tint):
	for i in [-1,1]:
		game.part(n,Vector3(0,.024,i*.125),Vector3(.27,.055,.21),tint,1)
	game.part(n,Vector3(0,.02,0),Vector3(.17,.04,.18),tint)

func paw(n,tint):
	game.part(n,Vector3(0,.026,-.043),Vector3(.21,.06,.17),tint,1)
	for i in [-1,0,1]:
		game.part(n,Vector3(i*.094,.028,.095-.03*abs(i)),Vector3(.079,.055,.09),tint,1)

func tread(n,tint):
	game.part(n,Vector3(0,.028,0),Vector3(WHEEL_STEP,.056,game.cfg.smear),tint)
	for i in [-1,1]:
		game.part(n,Vector3(0,.062,i*game.cfg.smear*.29),Vector3(WHEEL_STEP,.015,.038),Color(tint).darkened(.21).to_html(false))
