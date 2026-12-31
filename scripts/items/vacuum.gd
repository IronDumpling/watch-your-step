extends RefCounted

var game
var wind = MeshInstance3D.new()
var material = ShaderMaterial.new()
var pulled = []
var elapsed = 0.0

# The plane starts at the intake. Clip each metre of the fan to its road tile.
const WIND = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float radius;
uniform float half_angle;
uniform float phase;
uniform float row_offset;
uniform vec4 decks[10];
uniform float opacity;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 p = world.xz - NODE_POSITION_WORLD.xz;
	float forward = radius*0.5-p.y;
	int row = clamp(int(floor(forward+row_offset)),0,9);
	float r = length(vec2(p.x,forward))/radius;
	float angle = atan(p.x,max(forward,0.0001))/half_angle;
	vec4 bounds = decks[row];
	bool on_path = (world.x>=bounds.x && world.x<=bounds.y) || (world.x>=bounds.z && world.x<=bounds.w);
	if (!on_path || abs(angle)>1.0 || r>1.0) discard;
	float edge = smoothstep(.84,1.,abs(angle));
	float rim = smoothstep(.95,.996,r);
	float lane = (angle+1.)*9. + sin(r*6.0+phase*2.)*.18;
	float id = floor(lane);
	float seed = fract(sin(id*43.17)*873.12);
	float progress = fract(phase*(.85+.45*seed)+seed*11.);
	float head = 1.-progress*progress;
	float trail = (r-head)/(.18+.24*seed);
	float width = abs(fract(lane)-.5);
	float beam = (1.-smoothstep(.0,.105+.095*progress,width))
		*smoothstep(-.035,0.,trail)*(1.-smoothstep(.0,1.,trail));
	float wave = fract(r*3.+phase*1.65+.14*cos(angle*4.));
	float mist = (1.-smoothstep(.0,.24,wave))*smoothstep(.0,.055,wave);
	float light = beam*1.3+mist*.21+rim*.46+edge*.19;
	ALBEDO = mix(vec3(.014,.62,.83),vec3(.92,1.,1.),min(1.,light*1.42));
	ALPHA = opacity*min(.96,.12+.15*(1.-r)+light);
}
"""

func setup(root):
	game = root
	material.shader = Shader.new()
	material.shader.code = WIND
	wind.mesh = PlaneMesh.new()
	wind.material_override = material
	wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wind.hide()
	root.add_child(wind)

func origin():
	var p = game.body.position
	return Vector3(p.x,.045,p.z-game.cfg.vac_offset)

func contains(p):
	var d = p-origin()
	d.y = 0
	var distance = d.length()
	return game.road.contains(game.cfg,p) and distance<=game.cfg.vac_range and -d.z>=distance*cos(deg_to_rad(game.cfg.vac_angle*.5))

# Work in mirrored coordinates (side, forward). The nearest point on the
# sector is on either the outer arc or the radial edge when outside its angle.
func overlaps(patch, intake, radius, edge):
	var p = patch.node.global_position
	var half = patch.size*.5
	var forward = intake.z-p.z
	if forward < -half.y or forward > radius+half.y:
		return false
	for span in game.road.spans(game.cfg,-p.z):
		if span_overlap(patch,intake,radius,edge,p,half,forward,span):
			return true
	return false

func span_overlap(patch,intake,radius,edge,p,half,forward,span):
	var side = absf(p.x-intake.x)
	if patch.round:
		var center = Vector2(side,forward)
		var nearest = center.limit_length(radius)
		if forward*edge.x < side*edge.y:
			nearest = edge*clampf(center.dot(edge),0.,radius)
		var x = intake.x+signf(p.x-intake.x)*nearest.x
		return x>=span.x and x<=span.y and center.distance_squared_to(nearest)<=half.x*half.x+0.000001
	# For a rectangular track, its innermost x gives the widest valid depth interval.
	var left = maxf(span.x,p.x-half.x)
	var right = minf(span.y,p.x+half.x)
	if left>right:
		return false
	var dx = absf(clampf(intake.x,left,right)-intake.x)
	var near = maxf(forward-half.y,dx*edge.y/edge.x)
	return near<=forward+half.y and dx*dx+near*near<=radius*radius+0.000001

func drain(seconds):
	var intake = origin()
	var angle = deg_to_rad(game.cfg.vac_angle*.5)
	var edge = Vector2(sin(angle),maxf(0.,cos(angle)))
	var units = seconds*game.cfg.pile_mass/game.cfg.vac_clear
	for patch in game.ground.patches.duplicate():
		if not overlaps(patch,intake,game.cfg.vac_range,edge):
			continue
		var total = patch.suction_fraction+units
		var whole = floori(total+0.000001)
		patch.suction_fraction = maxf(0.,total-whole)
		if whole>0:
			game.ground.reduce(patch,whole,collect)

# Only an exhausted patch becomes a harmless flying visual.
func collect(node):
	node.reparent(game,true)
	pulled.append({"node":node,"start":node.position,"size":node.scale,"age":0.0})

func tick(dt):
	var intake = origin()
	for i in range(pulled.size()-1,-1,-1):
		var item = pulled[i]
		item.age += dt
		var t = minf(1.,item.age/game.cfg.vac_pull)
		if t>=1.:
			item.node.queue_free()
			pulled.remove_at(i)
			continue
		item.node.position = item.start.lerp(intake,t*t)
		item.node.position.y += .32*sin(PI*t)
		item.node.scale = item.size*(1.-t)
		item.node.rotate_y(dt*5.)
	wind.visible = game.vacuum_left>0
	if not wind.visible:
		elapsed = 0.
		return
	elapsed += dt
	var radius = game.cfg.vac_range
	wind.position = intake+Vector3.FORWARD*radius*.5
	wind.scale = Vector3(radius,1,radius*.5)
	var first = floori(-intake.z+.5)
	var decks = PackedVector4Array()
	for i in 10:
		var spans = game.road.spans(game.cfg,first+i)
		decks.append(Vector4(spans.front().x,spans.front().y,spans.back().x,spans.back().y))
	material.set_shader_parameter("decks",decks)
	material.set_shader_parameter("row_offset",-intake.z+.5-first)
	material.set_shader_parameter("radius",radius)
	material.set_shader_parameter("half_angle",deg_to_rad(game.cfg.vac_angle*.5))
	material.set_shader_parameter("phase",elapsed*1.6)
	material.set_shader_parameter("opacity",minf(1.,minf(elapsed,game.vacuum_left)*8.))
