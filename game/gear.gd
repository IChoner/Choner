extends Node3D

# Original 3D equipment and illustrated props. Forward faces the viewer at +Z.
const INK="202c42"
const DARK="11192c"
const METAL="8497b4"
const EDGE="526784"
const ICE="b5c8de"
const PAPER="fff1cd"
const W="f6f9ff"
const GOLD="ffb325"
const GEM="ffdf79"
const BRONZE="9f5018"
const ROSE="dc3756"
const CORAL="ff6e56"
const JAM="752657"
const AQUA="11c6bb"
const TEAL="037272"
const SKY="66daff"
const BLUE="2274c8"
const PURPLE="7b52d4"
const LIME="a8e349"
const WOOD="ae663c"
const AA=Vector3(90,0,0)
const AX=Vector3(0,0,90)
static var finishes={}
static var shapes={}
var model:Node3D

static func finish(col):
	if finishes.has(col):return finishes[col]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.roughness=0.38
	m.metallic=0.1
	if col in [GOLD,GEM,BRONZE,ICE,METAL,EDGE]:
		m.metallic=0.38
		m.roughness=0.28
	if col in ["75ffed","ffe68d","ff91eb","a7f7ff","ffffff","ff785f"]:
		m.emission_enabled=true
		m.emission=Color(col)
		m.emission_energy_multiplier=0.75
	if col.length()>6:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	finishes[col]=m
	return m

static func bevel_mesh(size,r=0.026):
	var ex=size*.5
	var cut=minf(r,minf(ex.x,minf(ex.y,ex.z))*0.73)
	var k=[size,cut]
	if shapes.has(k):return shapes[k]
	var pts=PackedVector3Array()
	var normals=PackedVector3Array()
	var faces=PackedInt32Array()
	var inset=ex-Vector3.ONE*cut
	for a in 3:
		var b=(a+1)%3
		var d=(a+2)%3
		for sign1 in [-1,1]:
			var offset=pts.size()
			var xx=[-ex[b],-inset[b],inset[b],ex[b]]
			var yy=[-ex[d],-inset[d],inset[d],ex[d]]
			for y in 4:
				for x in 4:
					var p=Vector3.ZERO
					p[a]=sign1*ex[a]
					p[b]=xx[x]
					p[d]=yy[y]
					var u=p.clamp(-inset,inset)
					var norm=u.direction_to(p)
					pts.append(u+norm*cut)
					normals.append(norm)
			for i in 3:
				for j in 3:
					var s=offset+i*4+j
					if sign1>0:faces.append_array(PackedInt32Array([s,s+4,s+1,s+1,s+4,s+5]))
					else:faces.append_array(PackedInt32Array([s,s+1,s+4,s+1,s+5,s+4]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=faces
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shapes[k]=mesh
	return mesh

func put(mesh,point,col,rot=Vector3.ZERO):
	var p=MeshInstance3D.new()
	p.mesh=mesh
	p.material_override=finish(col)
	p.position=point
	p.rotation_degrees=rot
	model.add_child(p)
	return p

func b(x,y,z,w,h,d,col,r=0.025,rot=Vector3.ZERO):
	return put(bevel_mesh(Vector3(w,h,d),r),Vector3(x,y,z),col,rot)

func disk(x,y,z,r,d,col,rot=AA,top=-1.0,sides=32):
	var key=["disk",r,d,top,sides]
	if not shapes.has(key):
		var m=CylinderMesh.new()
		m.height=d
		m.top_radius=r if top<0 else top
		m.bottom_radius=r
		m.radial_segments=sides
		m.rings=1
		shapes[key]=m
	return put(shapes[key],Vector3(x,y,z),col,rot)

func orb(x,y,z,w,h,d,col):
	if not shapes.has("ball"):
		var m=SphereMesh.new()
		m.radius=1.0
		m.height=2
		m.radial_segments=32
		m.rings=14
		shapes["ball"]=m
	var n=put(shapes["ball"],Vector3(x,y,z),col)
	n.scale=Vector3(w,h,d)*.5
	return n

func hoop(x,y,z,r,s,col,rot=AA):
	var key=["ring",r,s]
	if not shapes.has(key):
		var m=TorusMesh.new()
		m.inner_radius=r-s
		m.outer_radius=r+s
		m.rings=44
		m.ring_segments=12
		shapes[key]=m
	return put(shapes[key],Vector3(x,y,z),col,rot)

func rod(p,q,r,c):
	var o=p.lerp(q,.5)
	var n=disk(o.x,o.y,o.z,r,p.distance_to(q),c,Vector3.ZERO,-1,16)
	n.quaternion=Quaternion(Vector3.UP,p.direction_to(q))
	return n

func line(x1,y1,x2,y2,z,r,c):
	return rod(Vector3(x1,y1,z),Vector3(x2,y2,z),r,c)

func spark(x,y,z,len,col,arms=5):
	for j in arms:
		var a=j*TAU/arms
		var o=Vector2(sin(a),cos(a))*len
		line(x+o.x*0.48,y+o.y*0.48,x+o.x,y+o.y,z,0.018,col)
	disk(x,y,z,len*.55,.033,col,AA,-1,arms)

func make_gun(index:int,magazine=null) -> Node3D:
	# The hand-held props are stylized light casters. Forward is local -Z.
	var shell=["0ca899","348ae1","e87b26","964dca","17213d","13865e","ba3665","1862a8","e1f5ff","5dd8e8","ffaf60","72eac2","ff7963","adc863","d79aff","78adff","bdf6ff","ffdf70","ff98ba","6ce9fc","76ffcc","95ffdf"][index]
	var trim=["ffe06b","b2ebff","fff1bf","ffa1c0","ffbe45","d1ffad","ffd28b","b6f6ff","155674","2b4464","273957","273957","2b4464","2b4464","2b4464","273957","273957","2b4464","2b4464","2b4464","2b4464","2b4464"][index]
	var light=["75ffed","a7f7ff","ff785f","ff91eb","ffe68d","74ffbf","ff91e4","43dfff","75ffff","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed","75ffed"][index]
	var span=[0.40,0.56,0.61,0.7,0.76,.47,.45,.63,.91,0.28,0.39,0.45000000000000007,0.75,0.88,0.47,0.81,0.91,0.9600000000000001,0.67,0.74,0.27,0.37][index]
	var node=Node3D.new()
	node.name="Fable"+str(index)
	model=node
	if index==21:
		return make_blade(node)
	# Rounded silhouette, color panels, enamel insignia and glowing pulse gauge.
	b(0,-.135,.013,.115,.248,.146,INK,.029,Vector3(-16,0,0))
	b(0,-.243,.042,.145,.059,.175,trim,.013,Vector3(-8,0,0))
	b(0,0,-.05,.195,.194,.34,shell,.037)
	b(0,.072,-.103,.209,.09,.365,W if index<4 else trim,.02)
	b(0,-.068,-.12,.21,.058,.33,DARK,.018)
	b(0,.015,-span*.56,.176,.145,span*.82,INK)
	b(0,.042,-span*.63,.192,.135,span*.52,shell,.028)
	b(0,.013,.124,.176,.162,.055,INK,.022)
	disk(0,.022,.16,.063,.022,EDGE)
	disk(0,.022,.175,.051,.014,DARK)
	hoop(0,.022,.184,.044,.006,light)
	for j in 3:
		b((j-1)*.017,.021,.19,.009,.022 if j!=1 else .05,.005,light)
	for s in [-1,1]:
		b(s*.103,.007,-.07,.021,.093,.26,trim,.015)
		b(s*.118,.014,-.064,.012,.05,.198,DARK,.004)
		for k in 4:b(s*.125,.014,.001-k*.039,.009,.028,.021,light,.003,Vector3(-22,0,0))
		if index>0:
			b(s*.09,.02,-span*.645,.025,.095,span*.44,trim,.01)
			b(s*.105,.016,-span*.64,.011,.026,span*.37,INK,.005)
		if index>=2:
			b(s*.081,.118,-.15,.043,.076,.15,shell,.01)
			b(s*.083,.147,-.129,.034,.014,.093,light,.004)
		if index==4:
			b(s*.133,.056,-.461,.066,.192,.256,trim,.02,Vector3(20,0,0))
			b(s*.17,.039,-.42,.017,.065,.222,shell,.005,Vector3(32,0,0))
	if index in [9,10,20]:
		b(0,.052,-span*.55,.15,.118,span,shell)
		disk(0,.035,-span-.052,.063,.109,INK)
		hoop(0,.035,-span-.105,.051,.009,trim)
		if index==10:
			disk(0,-.036,-.218,.157,.214,trim,AA,-1.,12)
			for j in 6:disk(.1*cos(j*PI/3),-.036+.1*sin(j*PI/3),-.214,.045,.218,GOLD)
		if magazine!=null:model=magazine
		b(0,-.255,.047,.134,.075,.17,shell)
		model=node
	elif index in [8,16]:
		disk(0,.024,-1.1,.044,.67,INK)
		disk(0,.024,-1.42,.071,.22,trim)
		for j in 3:hoop(0,.024,-1.36-j*.055,.071,.007,light)
		b(0,.155,-.21,.099,.16,.27,trim,.014)
		disk(0,.235,-.22,.072,.51,INK)
		for side in [-1,1]:
			disk(0,.235,-.22+side*.25,.096,.129,trim)
			disk(0,.235,-.22+side*.32,.083,.016,INK)
			disk(0,.235,-.22+side*.33,.064,.012,light)
			hoop(0,.235,-.22+side*.188,.08,.012,shell)
		if magazine!=null:model=magazine
		b(0,-.151,-.28,.134,.15,.134,trim,.014)
		model=node
		b(0,.01,.28,.147,.147,.245,INK,.028)
		b(0,-.021,.443,.181,.22,.135,shell,.032)
		b(.136,.068,-.097,.165,.032,.035,trim,.009)
		orb(.21,.068,-.097,.074,.074,.074,light)
	elif index in [0,1,3]:
		disk(0,.01,-span,.098,.102,trim)
		disk(0,.01,-span-.052,.075,.024,INK)
		disk(0,.01,-span-.067,.05,.009,light)
		hoop(0,.01,-span+.075,.092,.009,light)
	else:
		for s in [-1,1]:
			disk(.065*s,.018,-span,.067,.168,trim)
			disk(.065*s,.018,-span-.09,.055,.02,INK)
			disk(.065*s,.018,-span-.105,.04,.015,light)
			hoop(.065*s,.018,-span+.052,.069,.009,light)
	if magazine!=null:model=magazine
	if index in [13,17]:
		b(0,-.186,-.285,.312,.24,.262,trim,.044)
		for j in 5:
			disk(-.166,-.178,-.198-j*.046,.018,.181,GOLD,Vector3.ZERO)
		model=node
		for side in [-1,1]:
			rod(Vector3(.08*side,0.,-.64),Vector3(.205*side,-.34,-.72),.021,INK)
		b(0,.139,-.32,.09,.107,.26,trim)
		b(0,.186,-.32,.105,.03,.28,shell)
	if index in [11,12,14,15,18,19]:
		b(0,-.154,-.236,.119,.22,.151,INK,.018,Vector3(13,0,0))
		b(0,-.26,-.262,.135,.051,.172,shell)
		model=node
		if index in [14,18]:
			for j in 4:disk(-.141,-.045,-.175-j*.053,.024,.143,GOLD,Vector3.ZERO)
		elif index==15:
			b(0,.14,-.27,.08,.15,.17,INK)
			disk(0,.211,-.27,.075,.355,trim)
			disk(0,.211,-.082,.064,.023,light)
		else:
			for j in 4:b(0,.12,-.28-j*.058,.13,.047,.032,trim)
	if index in [0,5,6,7] and magazine!=null:
		b(0,-.143,-.222,.12,.135,.119,INK,.018)
		b(0,-.204,-.222,.129,.032,.132,trim,.012)
	if index in [1,3,4]:
		b(0,-.142,-.245,.14,.16,.133,shell,.022,Vector3(18,0,0))
		b(0,-.22,-.271,.152,.044,.147,trim,.01,Vector3(18,0,0))
	if index==2:
		disk(0,-.139,-.265,.108,.279,INK,AX)
		for s in [-1,1]:
			disk(.139*s,-.139,-.265,.101,.024,trim,AX)
			disk(.157*s,-.139,-.265,.079,.02,shell,AX)
	model=node
	if index==3:
		orb(0,.152,-.315,.157,.153,.16,light)
		hoop(0,.152,-.315,.098,.014,trim,AX)
	if index==4:
		for s in [-1,0,1]:
			b(s*.067,.151,-.337,.026,.165 if s==0 else .115,.074,trim,.009,Vector3(22,0,-s*18))
			orb(s*.076,.213 if s!=0 else .23,-.316,.045,.046,.045,light)
	if index==0:
		for s in [-1,1]:
			orb(.052*s,.117,-.06,.075,.065,.09,shell)
			orb(.052*s,.123,-.02,.046,.045,.029,W)
			orb(.052*s,.124,-.008,.031,.031,.016,INK)
	if index==5:
		for k in 2:hoop(0,.04,-.36-k*.11,.16,.024,trim)
		orb(0,.15,-.27,.13,.13,.13,light)
	if index==6:
		for j in 6:
			var a=j*TAU/6
			orb(.156*cos(a),.04+.156*sin(a),-.39,.105,.127,.21,trim if j%2 else shell)
		hoop(0,.04,-.485,.155,.018,light)
	if index==7:
		for j in 3:
			hoop(0,.017,-.32-j*.109,.157,.021,trim)
			orb(0,.178,-.32-j*.109,.053,.053,.053,light)
	return merge_parts(node)

func make_blade(node):
	disk(0,0,.014,.062,.32,INK)
	for j in 5:hoop(0,0,.12-j*.05,.062,.009,TEAL)
	b(0,0,-.135,.14,.29,.055,GOLD)
	b(0,.013,-.326,.045,.152,.39,ICE,.02)
	b(0,-.057,-.326,.046,.025,.39,"75ffed")
	b(0,.025,-.546,.041,.08,.123,ICE,.019,Vector3(-28,0,0))
	return merge_parts(node)

func merge_parts(node):
	# Merge once by material to keep the full party cheap.
	var combined=ArrayMesh.new()
	var by={}
	for child in node.get_children():
		var mat=child.material_override
		if not by.has(mat):
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(mat)
			by[mat]=st
		by[mat].append_from(child.mesh,0,child.transform)
	for mat in by:by[mat].commit(combined)
	node.free()
	var view=MeshInstance3D.new()
	view.mesh=combined
	view.name="Spectrum"
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view
