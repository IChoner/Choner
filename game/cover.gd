extends RefCounted

# Only visit nearby walkable cells. Never infer cover from smoke, or choose a point
# on another deck just because it shares the same horizontal coordinates.
static func near_cell(g,p):
	var c=Vector2i(roundi(p.x),roundi(p.z))
	if g.map_id:
		var nav=g.city.loft
		var key=nav.code(c.x,c.y,p.y)
		if not nav.cells.has(key):return null
		var v=nav.graph.get_point_position(nav.cells[key])
		if absf(v.y-p.y)>.06:return null
		return v
	if absf(p.y)>.01 or not g.grid.is_in_boundsv(c) or g.grid.is_point_solid(c):return null
	return Vector3(c.x,0,c.y)

static func blocked(g,from,to):
	var eye=from+Vector3.UP*1.35
	return not g.ray(eye,to+Vector3.UP*1.05).is_empty() and not g.ray(eye,to+Vector3.UP*1.71).is_empty()

static func occupied(g,u,point):
	for other in g.units:
		if other.alive and other.n!=u.n and other.p.distance_squared_to(point)<1.1:return true
		if other.n!=u.n and other.alive and not other.shift_path.is_empty() and other.shift_path[-1].distance_squared_to(point)<1.1:return true
	return false

static func route(g,u,to):
	if g.map_id:
		var nav=g.city.loft
		var start=near_cell(g,u.p)
		if start==null:return PackedVector3Array()
		return nav.inside_path(start,to)
	var path=PackedVector3Array()
	for cell in g.grid.get_id_path(g.cell(u.p),Vector2i(to.x,to.z)):
		path.append(Vector3(cell.x,0,cell.y))
	return path

static func choose(g,u,from,retreat=false):
	var away=from.direction_to(u.p)
	away.y=0.
	if away.length_squared()<.01:return {}
	away=away.normalized()
	var right=away.cross(Vector3.UP)*u.side_step
	var options=[]
	var checked={}
	for pair in [Vector2(2,0),Vector2(3,1),Vector2(2,2),Vector2(4,0),Vector2(3,-2),Vector2(1,4),Vector2(4,3),Vector2(2,5)]:
		for sign_ in [1.,-1.]:
			var point=near_cell(g,u.p+right*pair.x*sign_+away*pair.y)
			if point==null or checked.has(point) or point.distance_squared_to(from)<10.:continue
			checked[point]=true
			var hidden=blocked(g,from,point)
			if not hidden and not retreat and (pair.x<2 or pair.y>2 or not g.visible_line(from,point)):continue
			if occupied(g,u,point):continue
			var score=(20. if hidden else 0.)+.4*sign_
			if retreat:score+=pair.y+.35*pair.x
			else:score+=.35*pair.x-.7*absf(pair.y)-.37*u.p.distance_to(point)
			options.append([score,point,hidden])
	options.sort_custom(func(a,b):return a[0]>b[0])
	for i in mini(options.size(),5):
		var row=options[i]
		var path=route(g,u,row[1])
		if path.size()<2 or path.size()>(9 if retreat else 6):continue
		var valid=true
		for p in path:
			if absf(p.y-u.p.y)>.08 or p.distance_squared_to(from)<6.25:
				valid=false
				break
		if valid:return {"path":path,"hidden":row[2]}
	return {}

static func cancel(u):
	u.shifting=false
	u.shift_path.clear()
	u.shift_wait=0.
	u.planned=0.

static func begin(g,u,from):
	if u.shift_cd>0. or u.flee or u.rest>0. or u.role not in ["猛攻","埋伏","富豪"]:return
	if u.p.distance_squared_to(from)<20. or absf(from.y-u.p.y)>2.:return
	u.shift_cd=5.3-.67*g.difficulty
	var plan=choose(g,u,from)
	if plan.is_empty():return
	u.shifting=true
	u.shift_path=plan.path
	u.shift_wait=.48 if plan.hidden else 0.
	u.shift_time=2.55
	u.shift_from=from
	u.shift_edge=Vector3.INF
	u.side_step=-u.side_step
	u.search=0.
	u.stand=0.

# Advance to shelter, pause, then peek from the last exposed waypoint. The
# enemy position is frozen at shot time. Reacquisition requires a fresh sight test.
static func advance(g,u,dt):
	if not u.shifting:return false
	u.shift_time-=dt
	if u.flee or u.rest>0. or u.healing>0. or u.shift_time<=0.:
		cancel(u)
		return false
	while not u.shift_path.is_empty() and u.p.distance_to(u.shift_path[0])<.16:
		var reached=u.shift_path[0]
		u.shift_path.remove_at(0)
		if u.shift_wait>0. and g.visible_line(reached,u.shift_from):u.shift_edge=reached
	var v=Vector3.ZERO
	if not u.shift_path.is_empty():
		v=(u.shift_path[0]-u.p).limit_length(4.2*dt)/dt
	elif u.shift_wait>0.:
		u.shift_wait=maxf(0.,u.shift_wait-dt)
		if u.shift_wait<=0. and u.shift_edge.is_finite() and u.p.distance_squared_to(u.shift_edge)>.3:
			u.shift_path=route(g,u,u.shift_edge)
	if u.shift_path.is_empty() and u.shift_wait<=0.:
		cancel(u)
		u.ai=0.
		return false
	u.dir=u.p.direction_to(u.shift_from)
	g.move(u,v,dt)
	return true
