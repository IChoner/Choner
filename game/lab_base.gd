extends "res://city.gd"
const ICE="c6e6ed"
const SIGNAL="65ffdb"
const NAVY="14263b"
const CORAL="ff5453"
const MED="ece7ce"
const FUEL="ff9840"
const BLUE="77e7ff"
const ALLOY="4c6576"
const WINE="963d41"
const DARKROCK="48545c"
const LIME="99fc63"
const CELL=Vector3(43,-10,0)
const BIOS=Vector3(-30,5,-13)
const LOCK=Vector3(-6,0,-13)
const BACK=Vector3(32,-10,0)
const DROP=Vector3(50,-10,0)
const HELI=Vector3(36,0,-44)
const SITES=[Vector3(-18,0,16),Vector3(38,0,-31),Vector3(-74,0,33),Vector3(51,0,49)]
var craft:Node3D
var rotor:Node3D
var list_page=0
var authorized=false
var nearby=-1
var prompts=["录入掌纹  ·  获得校史库权限","乘梯进入校史密库","返回主楼大厅"]

func in_cell(p):
	return p.y< -8. and p.x>=29. and p.x<=57. and absf(p.z)<=13.

func room_at(p):
	for i in districts.size():
		var d=districts[i]
		if absf(p.y-d.y)<2.35 and d.area.has_point(Vector2(p.x,p.z)):return i
	return -1

func region(name_,x,z,w,d,y,colour,entry):
	var code="%02d"%(districts.size()+1)
	var center=Vector3(x,y,z)
	var a=Rect2(x-w*.5,z-d*.5,w,d)
	entrances.append(entry)
	rooms.append([center,Vector2(w,d)])
	districts.append({"area":a,"spec":[code,name_,colour],"doors":[entry],"bins":[],"basis":Transform3D(Basis.IDENTITY,center),"y":y})
	return districts.size()-1

func box(x,y,z,w,h,d,col,solid=true):
	_b(x,y+h*.5,z,w,h,d,col)
	if solid:
		_rect(x,z,w,d,h,false,y)
		loft.obstacle(Rect2(x-w*.5,z-d*.5,w,d),y,h)

func deck(x1,z1,x2,z2,y,col,walkable=true):
	var w=x2-x1
	var d=z2-z1
	var x=(x1+x2)*.5
	var z=(z1+z2)*.5
	_b(x,y-.16,z,w,.32,d,col)
	_rect(x,z,w,d,.32,false,y-.32)
	if walkable:loft.slab(Rect2(x1,z1,w,d),float(y))

func slope(x,y,end,top,z,w,c):
	loft.slope(x,y,end,top,z,w)
	var length=Vector2(end-x,top-y).length()
	var rot=Basis(Vector3.BACK,atan(float(top-y)/(end-x)))
	var m=Vector3((x+end)*.5,(y+top)*.5,z)
	_b(m.x,m.y-.13,z,length,.24,w,NAVY,rot)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(length,.24,w)
	shape.transform=Transform3D(rot,m-Vector3.UP*.13)
	_body.add_child(shape)
	for j in 24:
		var p=Vector3(x,y,z).lerp(Vector3(end,top,z),(j+.5)/24.)
		_b(p.x,p.y-.04,z,.5,.17,w-.24,c)
		if j%4==0:
			for s in [-1,1]:_lit(p.x,p.y+.06,z+s*(w*.5-.32),.25,.055,.5,c,rot)
	for s in [-1,1]:
		var off=z+s*w*.5
		_b(m.x,m.y+.03,off,length,.25,.17,NAVY,rot)
		_lit(m.x,m.y+1.03,off,length,.081,.097,c,rot)
		for j in 9:
			var xx=lerpf(x,end,j/8.)
			var yy=lerpf(y,top,j/8.)
			_b(xx,yy+.55,off,.105,1.1,.105,STEEL)
		if minf(top,y)<0.:
			_b(m.x,m.y+2.45,off,length,4.95,.21,ALLOY,rot)
			_rect(m.x,off,absf(end-x),.19,5.,false,minf(y,top))
			loft.obstacle(Rect2(minf(x,end)+.06,off-.09,absf(end-x)-.12,.18),minf(y,top),6.)
		else:loft.obstacle(Rect2(minf(x,end)+.06,off-.09,absf(end-x)-.12,.18),minf(y,top),6.)

func bin(i,kind,x,y,z,angle=0.,raised=false):
	var rot=Basis(Vector3.UP,deg_to_rad(angle))
	var v=Vector3(x,y,z)
	var stand=v+rot.z*1.39
	var h=.84 if raised else .04
	if raised:box(x,y,z,1.9,.82,1.33,NAVY)
	_rect(x,z,1.25,1.05,1.68,false,y)
	loft.obstacle(Rect2(x-.62,z-.52,1.24,1.04),y,2.1)
	interiors.append([kind,v+Vector3.UP*h,stand,rot.get_euler().y,i])
	_lit(x,y+.04,z,1.59,.036,1.19,districts[i].spec[2])

func lamp(x,y,z,color,radius=7.):
	var l=OmniLight3D.new()
	add_child(l)
	l.position=Vector3(x,y,z)
	l.light_color=Color(color)
	l.light_energy=1.45
	l.omni_range=radius

func panel_at(p,words,c,dir):
	var center=p+Vector3.RIGHT*dir*1.24
	box(center.x,p.y,center.z,.74,2.38,1.84,NAVY)
	_lit(center.x-dir*.38,p.y+1.47,p.z,.05,.89,1.28,c)
	for j in 3:_b(center.x-dir*.43,p.y+1.23+j*.21,p.z,.04,.09,.87-j*.15,INK)
	_tag(words,center.x-dir*.47,p.y+2.7,p.z,.39,c,-90*dir)
	_lit(center.x,p.y+2.4,p.z,.74,.12,1.85,c)

func refresh(g):
	nearby=-1
	if g.storm.floor_id>=0:return
	for j in 3:
		if g.player.p.distance_to([BIOS,LOCK,BACK][j])<1.95:
			nearby=j
			break

func prompt():
	if nearby==1 and not authorized:return "未授权  ·  按交互标记掌纹台"
	if nearby==0 and authorized:return "已授权  ·  标记主楼电梯"
	return prompts[nearby]

func operate(g):
	if nearby==0:
		authorized=true
		g.pin=LOCK
		g.tell("掌纹认证成功  ·  返回主楼一层东厅乘梯",3.6)
		g.log_raid("取得校史库权限",2)
		g.sfx.play("rare")
		return
	if nearby==1 and not authorized:
		g.pin=BIOS
		g.tell("需先到主楼二层西厅录入掌纹",3.)
		return
	var entering=nearby==1
	g.player.p=BACK+Vector3.RIGHT*1.3 if entering else LOCK+Vector3.LEFT*1.25
	g.yaw=-PI*.5 if entering else PI*.5
	g.pitch=-.07
	g.drift=Vector3.ZERO
	g.player.height=0.
	g.player.ex=0.
	g.rise=0.
	g.jump_queued=0.
	g.storm.fade=.28
	g.pin=null
	g.near_item=null
	nearby=-1
	g.follow(1.)
	g.sfx.play("open")
	g.log_raid("进入校史密库" if entering else "返回主楼大厅",1)
	g.tell("密库已开启  ·  原梯可返回" if entering else "已返回主楼",2.)

func aircraft():
	craft=Node3D.new()
	add_child(craft)
	craft.visible=false
	_ball(0,0,0,3.3,2.65,6.26,NAVY)
	_ball(0,.2,-1.46,3.16,2.23,3.65,GLASS)
	_b(0,0,4,.61,.6,5.3,STEEL)
	_b(0,.6,6,.19,2.28,1.15,SUN)
	_b(0,.28,5.2,3.8,.12,.63,ICE)
	_post(0,0,1.,2.,.14,STEEL)
	for s in [-1,1]:
		_b(s*1.06,-1.62,0,.16,.16,4.5,STEEL)
		_b(s*1.06,-1.22,0,.13,.87,.13,NAVY)
		_lit(s*1.61,0,0,.12,.33,1.65,SUN)
	_finish(craft)
	rotor=Node3D.new()
	craft.add_child(rotor)
	for i in 2:_b(0,2.,0,12.,.068,.32,NAVY,Basis(Vector3.UP,i*PI*.5))
	_finish(rotor)

func flight(left):
	craft.visible=left<253. and left>107.
	if not craft.visible:return
	var t=clampf(maxf(left-240.,120.-left)/13.,0.,1.)
	craft.position=HELI+Vector3(15*t,5.7+24.*t+.24*sin(left*2.),-42*t)
	rotor.rotation.y=fmod(-left*23.,TAU)
