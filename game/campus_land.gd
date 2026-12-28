extends "res://lab_base.gd"

const PLAN=preload("res://campus_plan.gd")
const PAVEMENT=preload("res://campus_paving.png")
const MAP=preload("res://campus_map.png")
const CLAY="a95139"
const IVORY="f6ebcd"
const OAK="c0874e"
const TEAL="14635e"
const WATCHPOINTS=[Vector3(-34,5,-13),Vector3(-27,5,-13),Vector3(-9,5,-13),Vector3(-4,10,-13),Vector3(-18,10,-13),Vector3(-31,10,-13)]
const ROUNDS=[
	[Vector3(-17,0,26),Vector3(-46,0,9),Vector3(-18,0,-2)],
	[Vector3(14,0,25),Vector3(33,0,28),Vector3(14,0,-10)],
	[Vector3(-50,0,46),Vector3(-59,0,69),Vector3(-17,0,73)],
	[Vector3(-39,0,-27),Vector3(-35,0,-50),Vector3(-14,0,-41)]]
var paving=MAP.get_image()
var reserved=[Rect2(-31,-42,4,4),Rect2(-19,-80,6,5),Rect2(58,22,6,6)]
var serial={}

func arena(_x,_z,_sport):pass
func vault_hall():pass
func building(_n,_x,_z,_w,_d,_names,_styles):pass

func setup(font:Font)->void:
	_font=font
	_rng.seed=30126
	_body=StaticBody3D.new()
	_body.collision_layer=1
	_body.collision_mask=0
	add_child(_body)
	loft=preload("res://abyss_nav.gd").new()
	loft.c=self
	grounds()
	for lot in PLAN.LOTS:
		var n=lot[0]
		var x=lot[1]
		var z=lot[2]
		var w=lot[3]
		var d=lot[4]
		serial[n]=serial.get(n,0)+1
		match n:
			2:
				box(x,0,z,4,11,4,CLAY)
				for j in [-1,1]:
					_b(x+j*1.82,5.45,z,.43,10.9,4.3,IVORY)
					_b(x,6,z+j*2.03,2.7,7.4,.26,NAVY)
				_b(x,11,z,4.55,.55,4.55,IVORY)
				_tag("安\n科" if x< -10 else "南\n区",x,6,z-2.24,1.2,IVORY,180)
				_tag("安\n科" if x< -10 else "南\n区",x,6,z+2.24,1.2,IVORY)
			8:
				box(x,0,z,w,1.85,1,"58453e")
				_tag("安 徽 科 技 工 程 大 学",x,1,z+.53,1.03,"ffdf92")
			15:
				for s in [-1,1]:
					for i in 5:_post(-16.5+s*12.2,74-i*2,0,3.8,.21,IVORY)
					_b(-16.5+s*12.2,3.8,71,3.2,.34,11,IVORY)
			12,16,38:pass
			13:monument(x,z)
			17:bleachers(x,z)
			10,11:arena(x,z,n==11)
			29:wing(x,z-2 if w>10 else z,w-2 if w>10 else w,4 if w>10 else d,12)
			32,33,35:
				_b(x,5.2,z,w,.62,d,IVORY)
				_b(x,5.63,z,w-.5,.33,d-.5,GLASS)
			3:building(n,x,z,22,21,["未来大厦","创新工坊","云端机房"],["展","机","机"])
			9:building(n,x,z,40,18,["中轴主楼","掌纹西厅","校务中心"],["展","阅","办"])
			20:building(n,x,z,w,d,["北庭书院","古籍室"],["课","阅"])
			23:building(n,x,z,w,d,["图书馆","自习室"],["阅","课"])
			28:building(n,x,z,w,d,["校医院","留观室"],["医","医"])
			24:building(n,x,z,w,d,["器材库"],["仓"])
			26:building(n,x,z,w,d,["西北教学楼" if z< -60 else "工程中心"],["课" if z< -60 else "机"])
			27:building(n,x,z,w,9,["设计学院"],["展"])
			4:building(n,x,z,w,d,["招生办" if x<0 else "教务处"],["办"])
			21:building(n,x,z,w,d,["西讲堂" if x<0 else "东讲堂"],["课"])
			6:building(n,x,z,w,d,["东苑%d舍"%serial[n]],["宿"])
			34:building(n,x,z,w,d,["一食堂" if x<60 else "二食堂"],["食"])
			25:building(n,x,z,w,8,["研究生楼"],["宿"])
			22:building(n,x,z,w,7,["文印店" if x<0 else "档案室"],["办"])
			36:building(n,x,z,w,d,["裁判室"],["办"])
			31:building(n,x,z,w,8,["北站"],["仓"])
			_:wing(x,z,w,d,4 if n==37 else 12)
		_finish()
	sports()
	vault_hall()
	greenery()
	_place(0,0)
	_finish()
	aircraft()
	loft.compile_paths()

func grounds():
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(224,224)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=PAVEMENT
	mat.albedo_color=Color("d0d3ce")
	mat.roughness=1.
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material=mat
	var ground=MeshInstance3D.new()
	ground.mesh=mesh
	add_child(ground)
	_rect(0,0,224,224,.2,false,-.2)
	loft.slab(Rect2(-112,-112,224,224),0.)
	_b(0,-.6,0,500,.6,500,"708f5d")
	for q in PLAN.EDGE:loft.perimeter.append(Vector2(q[0],q[1]))
	for i in range(1,loft.perimeter.size()):
		var a=loft.perimeter[i-1]
		var b=loft.perimeter[i]
		var mid=(a+b)*.5
		var rot=Basis(Vector3.UP,-(b-a).angle())
		var dist=a.distance_to(b)
		_b(mid.x,.48,mid.y,dist,.96,.44,CLAY,rot)
		_b(mid.x,1.,mid.y,dist,.14,.57,IVORY,rot)
		_b(mid.x,2.,mid.y,dist,.11,.13,INK,rot)
		for j in ceili(dist/.63):
			var p=a.lerp(b,j/float(ceili(dist/.63)))
			if j%8==0:
				_b(p.x,1.12,p.y,.53,2.24,.53,IVORY)
				var t=p+(p-Vector2.ZERO).normalized()*9.
				var canopy=7.+2.5*sin(i*17.+j*4.7)
				_treeball(t.x,canopy*.39,t.y,9.2,canopy,9.2,"39624c" if j%3 else "55794c")
				_treeball(t.x+2,canopy*.7,t.y-1,4,canopy*.8,4,"4e7647")
			else:_b(p.x,1.5,p.y,.07,1,.07,INK)
	_finish()

func greenery():
	for data in PLAN.GROVE:
		var x=data[1]
		var z=data[2]
		var p=Vector2(x,z)
		var skip=false
		for a in reserved:
			if a.grow(.65).has_point(p):
				skip=true
				break
		if skip or loft.blocked(p,0,0):continue
		if data[0]==42:
			_post(x,z,0,4,.085,INK)
			_b(x,4,z,.22,.18,1.5,INK)
			_lit(x,3.9,z+.44,.32,.12,.78,"fff2b8")
		else:
			var h=_rng.randf_range(3.9,6.1)
			_post(x,z,0,h*.69,.16,"705238")
			_rect(x,z,.32,.32,h*.69,false)
			loft.obstacle(Rect2(x-.16,z-.16,.32,.32),0,h*.69)
			_treeball(x,h*.82,z,2.75,h*.78,2.75,["487649","75994b","28634b"][data[0]-39])
			_treeball(x+.57,h*.97,z-.31,1.88,2.2,1.97,"8bab56")
			_shade(x,z,3.6,3.6)

func monument(x,z):
	_post(x,z,0,.36,4.1,IVORY)
	_post(x,z,.34,1.08,2.99,"824633")
	_tag("安 科 印 记",x,.76,z+3.01,.39,IVORY)
	loft.obstacle(Rect2(x-2.63,z-2.63,5.26,5.26),0,1.1)
	_rect(x,z,5.26,5.26,1.1,false)
	for i in 64:
		var a=i*TAU/64.
		var rot=Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,a*.5)
		_b(x+sin(a)*2.38,2.38+.69*sin(2*a),z+cos(a)*2.38,.32,.3,1.04,"d34b2b",rot)
		_b(x+sin(a)*2.38,2.55+.69*sin(2*a),z+cos(a)*2.38,.32,.065,1.03,"ff9961",rot)
	for s in [-1,1]:
		for i in 6:
			var angle=(i-2.5)*.205
			var px=-18+s*20*cos(angle)
			var pz=16+20*sin(angle)
			box(px,0,pz,1.4,.76,2.57,IVORY)
			_treeball(px,1.,pz,1.73,1.02,2.7,"638d43")

func wing(x,z,w,d,h):
	box(x,0,z,w,h,d,CLAY)
	for i in range(1,h,3):
		_b(x,i+1,z,w+.06,1.78,d+.06,GLASS)
		_b(x,i,z,w+.32,.26,d+.32,IVORY)
	for s in [-1,1]:
		for j in range(0,w+1,3):_b(x-w*.5+j,h*.5,z+s*d*.5,.3,h,.37,CLAY)
	_b(x,h,z,w+.57,.45,d+.57,IVORY)

func bleachers(x,z):
	for j in 7:
		box(x+3-j,0,z,1,.55+j*.56,30,IVORY)
		for side in [-1,1]:_b(x+3-j,.7+j*.56,z+side*7.5,.83,.27,13,SKY)
	for j in 7:_post(x-4,z-15+j*5,0,8,.18,STEEL)
	_b(x,8,z,11,.4,31,STEEL,Basis(Vector3.BACK,.086))
	_tag("南 区 田 径 场",x+5.6,8.3,z,.63,IVORY,90)

func hoop(x,z,angle):
	_place(x,z,angle)
	_post(0,0,0,3.7,.083,TEAL)
	_b(0,3.46,.44,1.96,1.23,.12,IVORY)
	_b(0,3.36,.52,.8,.55,.06,CLAY)
	_b(0,3.36,.57,.68,.45,.06,IVORY)
	for i in 12:
		var a=i*TAU/12.
		_b(sin(a)*.32,3.05,.93+cos(a)*.32,.18,.05,.06,ORANGE,Basis(Vector3.UP,a))
		if i%2==0:_post(sin(a)*.27,.93+cos(a)*.27,2.7,3.05,.018,IVORY)
	_place(0,0)

func sports():
	for c in PLAN.COURTS:
		var p=Vector3(c[1],0,c[2])
		if c[0]==18:
			for s in [-1,1]:
				var r=p+Vector3.BACK.rotated(Vector3.UP,c[3])*3.8*s
				hoop(r.x,r.z,rad_to_deg(c[3])+(180 if s==1 else 0))
		else:_b(p.x,.76,p.z,3.84,.096,.1,IVORY,Basis(Vector3.UP,c[3]))
	for s in [-1,1]:
		var pos=Vector3(36,0,-44)+Vector3.BACK.rotated(Vector3.UP,-.14)*16*s
		_b(pos.x,2.4,pos.z,6,.15,.15,IVORY,Basis(Vector3.UP,-.14))
		for t in [-1,1]:
			var v=pos+Vector3.RIGHT.rotated(Vector3.UP,-.14)*3*t
			_post(v.x,v.z,0,2.4,.08,IVORY)
