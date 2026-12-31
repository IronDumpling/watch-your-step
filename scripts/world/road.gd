extends RefCounted

# X intervals are physical deck edges, before subtracting contact margins.
enum { FULL, CENTER, LEFT, RIGHT, FORK, BRIDGE, UNEVEN, JUNCTION }
const ORDER = [CENTER,LEFT,FORK,RIGHT,BRIDGE,UNEVEN]

static func section(c,d):
	return floori((floori(d+.5)-c.narrow_start)/c.narrow_gap)

static func junction(c,index):
	return int(c.narrow_start+index*c.narrow_gap+floorf((c.narrow_gap+c.narrow_len)*.5))

static func kind(c,d):
	if c.has("practice_tiles"):
		return c.practice_tiles.get(floori(d+.5),FULL)
	var j = floori(d+.5)
	if j<c.narrow_start:
		return FULL
	var i = section(c,d)
	var start = int(c.narrow_start+i*c.narrow_gap)
	if j>=start+c.narrow_len:
		if c.get("road_on",1) and c.get("road_junction",1) and c.narrow_gap-c.narrow_len>=10 and i%int(c.get("road_every",2))==0 and abs(j-junction(c,i))<=2:
			return JUNCTION
		return FULL
	if not c.get("road_on",1) or (c.get("first_item",15.)>=start and c.get("first_item",15.)<start+c.narrow_len):
		return CENTER
	var mode = int(c.get("road_shape",0))
	var k = mode if mode else ORDER[i%ORDER.size()]
	return FORK if k==UNEVEN and c.width<4 else k

static func divided(k):
	return k==FORK or k==UNEVEN

static func spans(c,d):
	var edge = c.width*.5
	var w = minf(c.width,c.narrow_width)
	match kind(c,d):
		CENTER,BRIDGE: return [Vector2(-w*.5,w*.5)]
		LEFT: return [Vector2(-edge,-edge+w)]
		RIGHT: return [Vector2(edge-w,edge)]
		FORK: return [Vector2(-edge,1.-edge),Vector2(edge-1.,edge)]
		UNEVEN: return [Vector2(-edge,2.-edge),Vector2(edge-1.,edge)]
	return [Vector2(-edge,edge)]

static func contains(c,p):
	for s in spans(c,-p.z):
		if p.x>=s.x and p.x<=s.y:
			return true
	return false

static func limits(c,d,margin):
	var result = []
	for a in spans(c,d-margin+.0001):
		for b in spans(c,d+margin-.0001):
			var lo = maxf(a.x,b.x)
			var hi = minf(a.y,b.y)
			if hi<=lo:
				continue
			var pad = minf(margin,(hi-lo)*.31)
			result.append(Vector2(lo+pad,hi-pad))
	return result

static func project(c,p,margin=.5,reference=null):
	var x = p.x if reference==null else float(reference)
	var best = INF
	var result = p
	for s in limits(c,-p.z,margin):
		var gap = absf(x-clampf(x,s.x,s.y))
		if gap<best:
			best = gap
			result.x = clampf(p.x,s.x,s.y)
	return result

# Follow the chosen connected component. If aimed at a lip, spend the
# remaining reach aligning alongside it instead of snapping across the gap.
static func move(c,a,b,jump=false,reach=INF):
	var goal = project(c,b)
	if jump and goal.distance_to(a)<=reach+.0001 and absf(goal.x-b.x)<.32:
		return goal
	if kind(c,-a.z) in [FULL,CENTER,BRIDGE] and kind(c,-b.z+.499) in [CENTER,BRIDGE] and b.z<a.z:
		if goal.distance_to(a)<=reach+.0001:
			return goal
		var dx = clampf(goal.x-a.x,-reach,reach)
		var aligned = a+Vector3(dx,0,-sqrt(maxf(0.,reach*reach-dx*dx)))
		if not project(c,aligned).is_equal_approx(aligned):
			aligned.z = a.z
		return aligned
	var p = a
	var count = maxi(1,ceili(a.distance_to(b)/.055))
	for i in range(1,count+1):
		var q = a.lerp(b,float(i)/count)
		var next = project(c,q,.5,p.x)
		if absf(next.x-p.x)>.065 or next.distance_to(a)>reach+.0001:
			q.z = p.z
			next = project(c,q,.5,p.x)
		if next.distance_to(a)<=reach+.0001:
			p = next
	return p

static func crossing(c,d):
	# Ground traffic can cross the main road only where the sides connect.
	for i in range(0,int(c.narrow_len)+3):
		if kind(c,d+i)==FULL:
			return d+i
	return d

static func lane(c,d):
	# Ease longitudinal vehicles toward offset decks before the entrance.
	for i in [0,-1,1,-2,2,-3,3]:
		var row = floori(d+.5)+i
		if kind(c,row) in [LEFT,RIGHT]:
			var s = spans(c,row)[0]
			var off = absf(d-row)-.5
			return (s.x+s.y)*.5*(1.-smoothstep(0.,2.5,off))
	return 0.
