extends RefCounted

# Room identifiers correspond to the floor materials in the two authored maps.
static func surface(g,p):
	if g.map_id:
		if p.y<0:return "metal"
		if g.city.room_at(p)>=0 or p.y>0:return "stone"
		var uv=(Vector2(p.x,p.z)/224.+Vector2(.5,.5))*1024.
		var tile=g.city.paving.get_pixelv(Vector2i(uv))
		if tile.r>.22:return "stone"
		return "earth"
	if absf(p.y)>.1:return "metal"
	var room=g.city.room_at(p)
	if room<0:return "stone"
	return "metal" if g.city.districts[room].spec[0] in ["03","06","10","11"] else "wood"

static func attenuation(g,point,radius):
	var dist=point.distance_to(g.player.p)
	if dist>=radius or absf(point.y-g.player.p.y)>5.2:return 0.
	var gain=1.-dist/radius
	var ear=g.feet(g.player)+Vector3.UP*(1.35-.47*g.low-.96*g.flat)
	if not g.ray(point+Vector3.UP*.48,ear).is_empty():gain*=.34
	return gain

static func contact(g,u,amount,extra="",radius=16.):
	var point=g.feet(u)
	var pan=0.
	if u.n!=0:
		amount*=attenuation(g,point,radius)
		if amount<.015:return
		pan=g.cam.global_basis.x.dot(g.player.p.direction_to(point))
	var key=extra
	if key=="":
		key="sole_"+surface(g,point)+str(u.foot)
		u.foot=1-u.foot
	g.sfx.play(key,amount,pan)

static func stride(g,u,distance):
	var local=u.n==0
	var air=not g.grounded if local else u.body.air
	var skid=g.slide>0. if local else u.body.skid>.25
	if skid and not u.sliding:contact(g,u,.58,"knee_slide",18.)
	u.sliding=skid
	if air or skid or distance>1.2:
		u.stride=0.
		return
	var flat=g.stance==2 if local else u.body.prone>.5
	var low=g.stance==1 if local else u.body.crouch>.5
	var fast=g.running if local else u.speed>4.55
	var step=.93 if flat else (1.06 if low else (1.56 if fast else 1.33))
	u.stride+=distance
	if u.stride<step:return
	u.stride=fmod(u.stride,step)
	var gain=.18 if flat else (.24 if low else (.61 if fast else .40))
	var radius=4.5 if flat else (7. if low else (19. if fast else 14.))
	contact(g,u,gain if local else gain*1.5,"crawl" if flat else "",radius)
	if local and fast:g.tactics.heard(g,u.p,7.+g.difficulty,0)

# Only play a fly-by when the actual unobstructed segment crosses the ear plane.
static func flyby(g,s,a,b):
	if s.get("passed",false):return false
	var head=g.feet(g.player)+Vector3.UP*(1.46-.48*g.low-1.05*g.flat)
	head+=Vector3.RIGHT.rotated(Vector3.UP,g.yaw)*(.55*g.lean)
	var ab=b-a
	if ab.dot(head-a)<0. or ab.dot(head-b)>0. or ab.length_squared()<.000001:return false
	s.passed=true
	var q=Geometry3D.get_closest_point_to_segment(head,a,b)
	var d=head.distance_to(q)
	if d<.38 or d>2.25 or not g.ray(q,head).is_empty():return false
	var pan=g.cam.global_basis.x.dot(head.direction_to(q))
	g.sfx.play("zip_past",.69*(1.-d/2.3),pan)
	return true
