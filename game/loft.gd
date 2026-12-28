extends RefCounted

# Height is a continuous floor coordinate. Jump height is handled separately.
const DECK=4.5
const ROOF=9.
const INK="173441"
const SLATE="3d626f"
const IVORY="e4efe4"
const MINT="52ffcd"
const SUN="ffba53"
const START=31.
var c
var furniture=[]
var loot=[]
var windows=[]
var nav=AStar3D.new()
var routes=[]
var deck_bins=[]
var roof_bins=[]
var page=0
var fragments=0
var security=0

func unlocked():
	return fragments==2 and security>=2

func status():
	if unlocked():return "密令生效  ·  2 号梯免钥匙"
	return "天台机箱 %d / 2     连廊巡卫 %d / 2"%[fragments,security]

func mission(game,part):
	if part:
		fragments+=1
		game.advance(26,fragments,true)
	else:
		security+=1
		game.advance(27)
	if unlocked():
		game.advance(28)
		game.log_raid("双塔密令生效",2)
		game.sfx.play("rare",.81)
	game.tell(status(),3.2)


func block(x,y,z,w,h,d,col):
	c._b(x,y+h*.5,z,w,h,d,col)
	c._rect(x,z,w,d,h,false,y)

func furniture_box(x,y,z,w,h,d,col):
	block(x,y,z,w,h,d,col)
	furniture.append([y,Rect2(x-w*.5,z-d*.5,w,d).grow(.4),h])

func cabinet(kind,x,z,s,level):
	var front=Vector3(0,0,-s)
	var lift=.82 if kind in ["pc","brief"] else 0.
	if lift:
		furniture_box(x,level,z,1.85,.8,1.06,INK)
		c._b(x,level+.8,z,1.98,.085,1.14,IVORY)
		for j in 2:
			c._b(x,level+.2+j*.36,z-.54*s,1.7,.315,.05,SLATE)
			c._b(x,level+.2+j*.36,z-.59*s,.4,.04,.069,IVORY)
	var h={"strong":1.25,"server":2.25,"pc":.76,"locker":2.17,"brief":.4}[kind]
	c._rect(x,z,1.18,.87,h,false,level+lift)
	if not lift:furniture.append([level,Rect2(x-.57,z-.48,1.14,.96).grow(.4),h])
	var p=Vector3(x,level,z)
	loot.append([kind,p+front*1.48,p+Vector3.UP*lift,0. if s<0 else PI])

func pane(x,z,w,d):
	var body=StaticBody3D.new()
	body.name="Glass"
	c.add_child(body)
	body.position=Vector3(x,6.5,z)
	var mesh=MeshInstance3D.new()
	var box=BoxMesh.new()
	box.size=Vector3(w,2.05,d)
	mesh.mesh=box
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color("8ee6f136")
	mat.roughness=.22
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=box.size
	body.add_child(shape)
	body.set_meta("pane",true)
	windows.append(body)

func build(city):
	c=city
	for s in [-1,1]:
		stairs(s)
		tower(s)
	bridge()
	build_routes()
	c=null

func stairs(s):
	var z=s*24.
	# Ground navigation treats the solid stair base as a wall except at the foot.
	c.obstacles.append(Rect2(31.,z-2.,24.6,4.))
	c.heights.append(9.)
	for flight in 2:
		var start=31.+flight*13.
		var base=4.5*flight
		for j in 20:
			var x=start+.45*(j+.5)
			var y=base+.225*(j+1)
			block(x,0,z,.451,y,4.,SLATE if j%2 else INK)
			c._b(x,y+.005,z,.45,.018,3.97,"799a9e")
			c._lit(x-.186,y+.024,z,.05,.026,3.86,SUN if j%4==0 else IVORY)
			if j%4==0:
				for m in [-1,1]:
					c._post(x,z+1.92*m,y,y+1.02,.046,INK)
		for edge in [-1,1]:
			var side=z+edge*1.92
			for h in [.41,1.12]:
				c._tube(Vector3(start,base+h,side),Vector3(start+9.,base+4.5+h,side),.06,SUN if h>1 else IVORY)
	block(42,0,z,4.,DECK,4.,SLATE)
	block(54.3,0,z,2.6,ROOF,4.,INK)
	block(53.8,8.71,20.48*s,3.6,.29,3.08,SLATE)
	for dx in [42.,54.25]:
		var y=DECK if dx<50 else ROOF
		var w=4. if dx<50 else 2.56
		block(dx,y,z+1.91*s,w,1.11,.14,INK)
		c._lit(dx,y+1.12,z+1.91*s,w,.072,.17,SUN)
	block(55.51,9.,22.5*s,.18,1.1,6.75,SLATE)
	block(53.78,9.,19.02*s,3.56,1.1,.16,SLATE)
	for j in 10:
		var x=31.58+j*2.45
		var high=clampf((x-31.)*.5,0.,4.5)+clampf((x-44.)*.5,0.,4.5)
		if high>1.1:c._b(x,high*.43,z+2.02*s,.18,high*.83,.11,"7096a2")
	c._b(43.5,2.24,z+2.06*s,9.8,1.6,.13,INK)
	c._tag("二层连廊    /    天台",43.5,2.24,z+2.15*s,.64,IVORY,0 if s>0 else 180)
	c._b(30.81,1.49,z+1.77*s,.16,2.98,.16,INK)
	c._b(30.83,2.68,z+1.77*s,.24,.87,2.38,INK)
	c._tag("上楼",30.68,2.68,z+1.77*s,.53,SUN,-90)
	for i in 3:
		for n in [-1,1]:c._stripe(28.8+.61*i,z+n*.38,.17,1.0,SUN,32*n,.04)

func tower(s):
	var accent=MINT if s<0 else "ff9270"
	var name_=c.districts[9 if s<0 else 10].spec[1] if c.has_method("flight") else ("后期楼" if s<0 else "媒体中心")
	var y=DECK
	var z=16.5*s
	block(40,4.22,z,24.,.28,11.,SLATE)
	block(40,8.55,z,24.3,.45,11.2,INK)
	c._b(40,8.95,z,24.5,.115,11.36,IVORY)
	for x in [28.12,51.88]:
		block(x,y,z,.24,4.05,11.,SLATE)
		for j in 5:
			c._b(x,6.42,(12.5+j*2.)*s,.42,2.68,1.86,"27728b")
			c._lit(x,7.58,(12.5+j*2.)*s,.44,.058,1.55,accent)
	for edge in [-1,1]:
		var zz=(21.88 if edge==1 else 11.12)*s
		var center=42. if edge==1 else 44.
		var half=1.86 if edge==1 else 2.38
		for span in [[28.,center-half],[center+half,52.]]:
			var cx=.5*(span[0]+span[1])
			var w=span[1]-span[0]
			if edge==1:block(cx,y,zz,w,4.05,.24,SLATE)
			else:
				block(cx,y,zz,w,1.,.24,INK)
				block(cx,7.53,zz,w,1.02,.24,SLATE)
				var n=ceili(w/2.52)
				for i in n:
					var px=span[0]+w/n*(i+.5)
					pane(px,zz,w/n-.08,.053)
					block(span[0]+w/n*i,5.48,zz,.083,2.08,.22,IVORY)
				c._lit(cx,7.69,zz-.14*s,w,.06,.04,accent)
		block(center,7.68,zz,half*2, .87,.24,INK)
		for j in [-1,1]:c._lit(center+half*j,6.18,zz,.075,3.29,.34,accent)
		c._tag("二层    ·    "+name_ if edge==1 else "空中连廊",center,8.06,zz-.16*s,.39,IVORY,180 if s>0 else 0)
		if edge==1:c._tag("二层   /   "+name_,center,8.05,zz+.18*s,.42,accent,0 if s>0 else 180)
	for ix in 12:
		var xx=29.+ix*2
		c._b(xx,4.51,z,1.97,.022,10.65,"496577" if ix%2 else "476271")
		c._b(xx,8.47,z,.12,.19,10.78,INK)
		if ix%2:
			for n in [-1,1]:c._lit(xx,8.355,z+n*2.7,.16,.07,4.34,accent if ix in [5,9] else IVORY)
	for j in [-1,1]:
		c._stripe(43.+j*1.62,z,.068,10.8,accent,0,4.537)
		for ix in 4:c._stripe(43.+j*.37,z+s*(1.82-ix*.97),1.,.13,accent,j*s*27,4.54)
	for k in range(2):
		var x=32.4+k*5.4
		furniture_box(x,y,z,3.42,1.02,1.11,INK)
		c._b(x,5.56,z,3.62,.13,1.25,IVORY)
		for n in [-1,1]:
			var xx=x+n*.79
			c._b(xx,5.86,z,.085,.48,.13,INK)
			c._b(xx,6.26,z,1.48,.91,.105,INK)
			for side in [-1,1]:
				c._lit(xx,6.26,z+.061*side,1.35,.78,.025,"104357")
				for m in 7:
					var h=.12+.47*absf(sin(m*2+xx))
					c._lit(xx-.49+m*.16,5.98+h*.5,z+.084*side,.116,h,.02,accent)
		c._rect(x,z,3.15,.15,1.13,false,5.57)
	furniture_box(48.32,y,z,1.38,1.28,2.02,INK)
	for j in 4:c._lit(48.32,4.78+j*.265,z,1.42,.05,2.05,accent)
	c._tag("音画合成室" if s<0 else "直播导控室",28.43,7.36,z,.68,IVORY,90)
	for j in 13:
		c._b(28.3,5.74,z+(j-6)*.68,.12,2.35,.43,INK)
		c._lit(28.38,5.71,z+(j-6)*.68,.04,.36+1.29*absf(cos(j)),.11,accent)
	cabinet("server" if s<0 else "strong",31.,20.96*s,s,y)
	cabinet("pc",37.,20.96*s,s,y)
	cabinet("brief",50.,20.96*s,s,y)
	cabinet("locker",34.,12.03*s,-s,y)
	var lamp=OmniLight3D.new()
	lamp.position=Vector3(40,7.86,z)
	lamp.light_color=Color("b7f6ff" if s<0 else "ffdebd")
	lamp.light_energy=2.4
	lamp.omni_range=13.
	lamp.omni_attenuation=.51
	c.add_child(lamp)
	roof(s)

func roof(s):
	var z=16.5*s
	var accent=MINT if s<0 else SUN
	for i in 12:c._b(29+i*2,9.01,z,1.97,.025,10.86,"657e86")
	for edge in [-1,1]:
		block(40,9.,z+5.41*edge,24.,.91,.18,INK)
		c._lit(40,9.92,z+5.41*edge,24.,.055,.19,accent)
	block(28.08,9.,z,.16,1.,10.9,INK)
	block(51.93,9.,s*15.,.16,1.,8.,INK)
	for x in [36.,46.]:
		furniture_box(x,9.,z,3.36,1.45,2.26,SLATE)
		for j in 9:
			c._b(x,9.2+.128*j,z,3.39,.062,2.32,INK)
		for j in [-1,1]:
			var xx=x+j*.82
			c._post(xx,z,10.45,10.62,.68,INK)
			for k in 7:c._b(xx,10.64,z+(k-3)*.148,.95,.042,.065,IVORY)
	furniture_box(30.66,9.,z,2.5,1.37,2.7,INK)
	c._dish(30.66,10.37,z,1.06)
	c._post(29.26,z,9.,15.,.065,INK)
	c._lit(29.26,15.1,z,.23,.27,.23,"ff6647")
	c._b(36.,10.04,11.*s,10.23,1.93,.32,INK)
	c._tag("金 湾 电 视 台" if s<0 else "金 湾 媒 体",36.,10.07,10.8*s,.96,IVORY,0 if s<0 else 180)
	cabinet("strong" if s<0 else "brief",40.,12.12*s,-s,ROOF)
	cabinet("pc",34.,20.8*s,s,ROOF)
	for j in [-1,1]:c._stripe(42.,z+2.7*j,17.,.09,accent,0,9.04)

func bridge():
	block(44.,4.24,0,5.6,.26,22.,INK)
	block(44.,8.05,0,5.81,.32,22.,SLATE)
	for i in 11:
		var z=-10.+i*2
		c._b(44.,4.517,z,5.32,.033,1.965,"516d7a")
		c._b(44.,7.97,z,5.52,.185,.14,INK)
		c._lit(44.,7.86,z,3.52,.067,.13,IVORY)
		for s in [-1,1]:
			var x=44.+2.66*s
			block(x,5.47,z-1,.126,2.09,.14,IVORY)
			pane(x,z,.05,1.85)
			c._lit(44.+s*2.27,4.549,z,.073,.022,1.92,MINT if i<5 else SUN)
	for s in [-1,1]:
		var x=44.+s*2.66
		block(x,4.5,0,.18,1.,22.,INK)
		block(x,7.53,0,.18,.52,22.,SLATE)
		c._lit(x,5.41,0,.21,.054,22.,MINT)
		c._lit(x,7.71,0,.2,.051,22.,SUN)
		c._tag(("10   计算中心" if s>0 else "11   隔离病区") if c.has_method("flight") else ("10   后期楼" if s>0 else "11   媒体中心"),44.,7.53,-s*8.7,.46,IVORY,0 if s>0 else 180)
		c._b(44.,7.53,-s*8.76,4.2,.78,.085,INK)
		furniture_box(44.+s*1.35,4.5,3.42*s,1.25,1.18,1.81,SLATE)
		c._lit(44.+s*1.35,5.6,3.42*s,1.27,.076,1.84,SUN)

func surface(x,z,height):
	var a=absf(z)
	if x<27. or x>55.2:return -1.
	if a>=22.44 and a<=25.55 and x>=30.53:
		var rise=clampf((x-31.)*.5,0.,4.5)+clampf((x-44.)*.5,0.,4.5)
		if absf(height-rise)<.63:return rise
	if height<=0:return -1.
	if absf(height-ROOF)<.4:
		if x>=51.4 and a>=19.51 and a<=21.99:return ROOF
		if x>=51.4 and a>=21.99 and a<22.45 and x>=53.41:return ROOF
		if x>=28.57 and x<=51.44 and a>=11.6 and a<=21.42:return ROOF
	elif absf(height-DECK)<.45:
		if x>=40.58 and x<=43.42 and a>=21.1 and a<=22.45:return DECK
		if x>=28.7 and x<=51.3 and a>=11.71 and a<=21.28:return DECK
		if x>=42.08 and x<=45.92 and a<=11.8:return DECK
	return -1.

func step_at(x,z,h,jump=0.):
	var y=surface(x,z,h)
	if y<0.:return -1.
	var xy=Vector2(x,z)
	for box in furniture:
		if absf(box[0]-y)<.1 and box[2]>jump and box[1].has_point(xy):return -1.
	return y

func walk(here,dest,jump):
	var at=here
	var n=maxi(1,ceili(here.distance_to(dest)/.19))
	var diff=(dest-here)/n
	for i in n:
		var x=at.x+diff.x
		var z=at.z+diff.z
		var h=step_at(x,at.z,at.y,jump)
		if h>=0.:
			at.x=x
			at.y=h
		elif x<30.53 and at.y<.5:
			at.x=x
			at.y=0.
		h=step_at(at.x,z,at.y,jump)
		if h>=0. or at.x<30.53:at.z=z
	return at

func rise_floor(p,jump):
	var floor_=0.
	for box in furniture:
		if box[0]==p.y and box[2]<=jump+.006 and box[1].has_point(Vector2(p.x,p.z)):floor_=maxf(floor_,box[2])
	return floor_

func build_routes():
	var ids={}
	for x in range(28,56):
		for z in range(-25,26):
			var layers=[DECK,ROOF]
			if absi(z)>=23:layers=[clampf((x-31.)*.5,0.,4.5)+clampf((x-44.)*.5,0.,4.5)]
			for y in layers:
				if step_at(x,z,y)<0. or x<31 and absi(z)>22:continue
				var pos=Vector3(x,y,z)
				var id=nav.get_available_point_id()
				nav.add_point(id,pos)
				var key=Vector2i(x,z)
				if not ids.has(key):ids[key]=[]
				ids[key].append(id)
				for edge in [Vector2i.LEFT,Vector2i.UP]:
					for other in ids.get(key+edge,[]):
						var q=nav.get_point_position(other)
						if absf(q.y-y)>.56:continue
						var m=(q+pos)*.5
						if step_at(m.x,m.z,m.y)>=0.:nav.connect_points(id,other)
	for s in [-1,1]:routes.append(Vector3(31.,0.,24.*s))

func inside_path(a,b):
	return nav.get_point_path(nav.get_closest_point(a),nav.get_closest_point(b))

func path(game,a,b):
	var best=PackedVector2Array()
	if a.y<=0 and b.y<=0:
		for q in game.grid.get_id_path(game.cell(a),game.cell(b)):best.append(Vector2(q))
		return best
	if a.y>0 and b.y>0:
		for q in inside_path(a,b):best.append(Vector2(q.x,q.z))
		return best
	var start=a if a.y<=0 else b
	var end=b if a.y<=0 else a
	for entry in routes:
		var deck=inside_path(entry,end)
		if deck.is_empty():continue
		var low=game.grid.get_id_path(game.cell(start),game.cell(entry+Vector3.LEFT))
		if low.is_empty() or (not best.is_empty() and low.size()+deck.size()>=best.size()):continue
		best.clear()
		for q in low:best.append(Vector2(q))
		for q in deck:best.append(Vector2(q.x,q.z))
	if a.y>0:best.reverse()
	return best

func level(y):
	return 2 if y>=8. else (1 if y>0. else 0)

func snap_height(p):
	if p.y<4.2:return 0.
	var id=nav.get_closest_point(p)
	var point=nav.get_point_position(id)
	if point.distance_to(p)>3.3:return 0.
	return point.y
