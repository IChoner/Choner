extends "res://loft.gd"

# Planar decks, ramps and their obstacles share a metre grid for route planning.
var decks=[]
var ramps=[]
var bars=[]
var graph=AStar3D.new()
var cells={}
var sectors={}
const NAMES=["地面","二层","三层","情报","地下","校史密库"]
var perimeter=PackedVector2Array()

func status():
	if unlocked():return "双塔密令生效  ·  2 号梯免钥匙"
	return "三层机箱 %d / 2     主楼巡卫 %d / 2"%[fragments,security]

# The tactical map selects points on one level, even near open stairs.
func marker_at(p):
	var key=code(roundi(p.x),roundi(p.z),p.y)
	if cells.has(key):return graph.get_point_position(cells[key])
	var best=INF
	var dest=null
	for cell in cells:
		if cell.y!=key.y:continue
		var dist=(cell.x-key.x)**2+(cell.z-key.z)**2
		if dist<best:
			best=dist
			dest=graph.get_point_position(cells[cell])
	return dest

func level(y):
	return [5,4,0,1,2][clampi(roundi(y/5.)+2,0,4)]

func slab(r,y):
	decks.append([r,y])
func slope(x1,y1,x2,y2,z,w):
	var a=Rect2(minf(x1,x2),z-w*.5,absf(x2-x1),w)
	ramps.append([a,x1,y1,float(y2-y1)/(x2-x1),y2])
func obstacle(r,y,h):
	var a=r.grow(.39)
	bars.append([r,y,h])
	for x in range(floori(a.position.x/6.),floori(a.end.x/6.)+1):
		for z in range(floori(a.position.y/6.),floori(a.end.y/6.)+1):
			var k=Vector2i(x,z)
			if not sectors.has(k):sectors[k]=[]
			sectors[k].append([a,y,y+h])

func blocked(p,y,jump):
	var k=Vector2i(floori(p.x/6.),floori(p.y/6.))
	for a in sectors.get(k,[]):
		if y+jump+.01<a[2] and y+1.7>a[1] and a[0].has_point(p):return true
	return false

func rise_floor(p,jump):
	var h=0.
	for a in sectors.get(Vector2i(floori(p.x/6.),floori(p.z/6.)),[]):
		if a[2]-p.y<=jump+.01 and a[0].has_point(Vector2(p.x,p.z)):h=maxf(h,a[2]-p.y)
	return h

func surface(x,z,height):
	var pt=Vector2(x,z)
	if height==0 and not Geometry2D.is_point_in_polygon(pt,perimeter):return -99.
	for a in ramps:
		if not a[0].has_point(pt):continue
		var h=a[2]+(x-a[1])*a[3]
		if absf(h-height)<.81:return h
		if height>=minf(a[2],a[4])-.3 and height<=maxf(a[2],a[4])+.3:return -99.
	for a in decks:
		if absf(a[1]-height)<.65 and a[0].has_point(pt):return a[1]
	return -99.

func walk(here,dest,jump):
	var p=here
	for n in [0,2]:
		var q=p
		q[n]=dest[n]
		q.y=surface(q.x,q.z,p.y)
		if q.y< -11. or absf(q.y-p.y)>.22:continue
		if not blocked(Vector2(q.x,q.z),q.y,jump):p=q
	return p

func code(x,z,y):
	return Vector3i(x,roundi(y*5.),z)

func add_cell(x,z,h):
	var y=surface(x,z,h)
	if y< -11 or blocked(Vector2(x,z),y,0.):return
	var key=code(x,z,y)
	if cells.has(key):return
	var id=cells.size()
	cells[key]=id
	graph.add_point(id,Vector3(x,y,z))

func compile_paths():
	graph.reserve_space(38000)
	for a in decks:
		var r=a[0]
		for x in range(ceili(r.position.x),ceili(r.end.x)):
			for z in range(ceili(r.position.y),ceili(r.end.y)):add_cell(x,z,a[1])
	for a in ramps:
		for x in range(ceili(a[0].position.x),ceili(a[0].end.x)):
			for z in range(ceili(a[0].position.y),ceili(a[0].end.y)):add_cell(x,z,a[2]+(x-a[1])*a[3])
	for k in cells:
		var id=cells[k]
		var p=graph.get_point_position(id)
		for d in [Vector3i.RIGHT,Vector3i.BACK,Vector3i(1,0,1),Vector3i(1,0,-1)]:
			var j=k+d
			if d.z and d.x and (not cells.has(k+Vector3i.RIGHT) or not cells.has(k+Vector3i(0,0,d.z))):continue
			if not cells.has(j):
				if d.z:continue
				var found=false
				for delta in [1,-1,2,-2,3,-3]:
					j.y=k.y+delta
					if cells.has(j):
						found=true
						break
				if not found:continue
			var q=graph.get_point_position(cells[j])
			var mid=p.lerp(q,.5)
			if absf(surface(mid.x,mid.z,mid.y)-mid.y)>.14 or blocked(Vector2(mid.x,mid.z),mid.y,0.):continue
			graph.connect_points(id,cells[j])

func closest(p):
	var k=code(roundi(p.x),roundi(p.z),p.y)
	if cells.has(k):return cells[k]
	return graph.get_closest_point(p)
func inside_path(a,b):
	return graph.get_point_path(closest(a),closest(b))
func path(_game,a,b):
	var out=PackedVector2Array()
	for q in inside_path(a,b):out.append(Vector2(q.x,q.z))
	return out
func snap_height(p):
	return graph.get_point_position(closest(p)).y
