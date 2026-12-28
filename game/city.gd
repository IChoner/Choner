extends Node3D
## Golden Bay Studios. All distances in metres. The x/z footprint registry is
## shared between the physical scenery and the agents' path planner.
var obstacles:Array[Rect2] = []
var heights:Array[float]=[]
var loot_spots:Array[Vector3] = []
var interiors=[]
var entrances=[]
var rooms=[]
# Each entry has a footprint, facade ID, title, doors and the containers on this floor.
var districts=[]
var loft=preload("res://loft.gd").new()
const SIGNS={
	"02":["02","道具库","ffbb64"],"03":["03","器材间","58e6d5"],
	"04":["04","特效棚","ff9b61"],"05":["05","服装间","f2a8be"],
	"06":["06","录音棚","66cdeb"],"07":["07","摄影棚","ffe49b"],
	"post":["10","后期楼","56ecd9"],"media":["11","媒体中心","ff896e"],
	"cafe":["08","海湾咖啡","ffbb7c"],"screen":["09","夏日放映室","eca4ff"],
	"archive":["12","西区档案馆","ffc16b"]}

func room_at(p):
	if p.y< -4.:return -1
	for i in districts.size():
		if districts[i].area.has_point(Vector2(p.x,p.z)):return i
	return -1


const SEA = "137e7c"
const MINT = "52d8bd"
const MILK = "fff4d5"
const STONE = "d4d4c6"
const DARK = "19333f"
const PINE = "224d58"
const STEEL = "617985"
const GLASS = "337888"
const ORANGE = "f06435"
const SUN = "ffbc46"
const SKY = "3d95c9"
const INK = "102332"
const RED = "dd3b3d"
const TAU3 = TAU / 3.0

var _mic:Node3D
var _font:Font
var _geo := {}
var _root := Transform3D.IDENTITY
var _body:StaticBody3D
var _rng = RandomNumberGenerator.new()

func setup(font:Font) -> void:
	_font = font
	_rng.seed = 47209
	_body = StaticBody3D.new()
	_body.name = "CityCollision"
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	_pavement()
	_skyline()
	_backlot()
	_studios()
	_archive()
	_south()
	_stage()
	_furniture()
	_details()
	_gate(-46,45.9,180,"南门","南")
	_gate(46,-45.9,0,"北门","北")
	_place(0,0)
	_finish()
	# Four metres of free space around exits and the centre case.
	for p in [[-48,-7],[-38,-7],[-54,24],[-53,-27],[-24.8,-31],[9,-40],[40,-29],[55,-17],
		[28,5],[50,31],[26,40],[9,23],[-29,30],[-15,14],[-4,-14],[15,7]]:
		loot_spots.append(Vector3(p[0],0,p[1]))

func _place(x:float,z:float,yaw:float=0.0) -> void:
	_root = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)), Vector3(x,0,z))

func _geo_add(kind:String, at_:Vector3, size:Vector3, col:String, rot:Basis=Basis.IDENTITY) -> void:
	if kind=="block" and col==GLASS: kind="glass"
	if not _geo.has(kind):
		_geo[kind] = [[],[]]
	_geo[kind][0].append(_root * Transform3D(rot.scaled_local(size),at_))
	_geo[kind][1].append(Color(col))

func _b(x:float,y:float,z:float,w:float,h:float,d:float,col:String,rot:Basis=Basis.IDENTITY) -> void:
	_geo_add("block",Vector3(x,y,z),Vector3(w,h,d),col,rot)

func _lit(x:float,y:float,z:float,w:float,h:float,d:float,col:String,rot:Basis=Basis.IDENTITY) -> void:
	_geo_add("light",Vector3(x,y,z),Vector3(w,h,d),col,rot)

func _ball(x:float,y:float,z:float,w:float,h:float,d:float,col:String) -> void:
	_geo_add("orb",Vector3(x,y,z),Vector3(w,h,d),col)

func _treeball(x:float,y:float,z:float,w:float,h:float,d:float,col:String) -> void:
	_geo_add("leaf",Vector3(x,y,z),Vector3(w,h,d),col,Basis(Vector3.UP,_rng.randf()*TAU))

func _tube(a:Vector3,b:Vector3,r:float,col:String,kind:String="rod") -> void:
	var diff = b - a
	var rot = Basis(Quaternion(Vector3.UP, diff.normalized()))
	_geo_add(kind,(a+b)*.5,Vector3(r*2.0,diff.length(),r*2.0),col,rot)

func _post(x:float,z:float,bottom:float,top:float,r:float,c:String) -> void:
	_tube(Vector3(x,bottom,z),Vector3(x,top,z),r,c)

func _tag(words:String,x:float,y:float,z:float,sz:float,color:String,angle:float=0.0) -> void:
	var t = Label3D.new()
	t.text = words
	if _font:
		t.font = _font
	t.font_size = 72
	t.pixel_size = sz / 72.0
	t.modulate = Color(color)
	t.outline_size = 0
	t.double_sided = false
	t.shaded = false
	t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	t.alpha_scissor_threshold = .35
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	t.transform = _root * Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),Vector3(x,y,z))
	add_child(t)

func _rect(x:float,z:float,w:float,d:float,height:float,register:bool=true,base:float=0.0) -> void:
	var p = _root * Vector3(x,base+height*.5,z)
	var s = (_root.basis * Vector3(w,height,d)).abs()
	var c = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = s
	c.shape = sh
	c.position = p
	_body.add_child(c)
	if register:
		heights.append(height+base)
		obstacles.append(Rect2(p.x-s.x*.5,p.z-s.z*.5,s.x,s.z))

func _finish(dest:Node3D = null) -> void:
	for k in _geo:
		var batch = _geo[k]
		var m:PrimitiveMesh
		match k:
			"rod","disc":
				var c = CylinderMesh.new()
				c.radial_segments = 8 if k=="rod" else 40
				c.rings = 1
				c.top_radius = .5
				c.bottom_radius = .5
				c.height = 1
				m = c
			"orb","leaf":
				var s = SphereMesh.new()
				s.radial_segments = 20 if k=="orb" else 11
				s.rings = 12 if k=="orb" else 6
				s.radius = .5
				s.height = 1.0
				m = s
			"shade":
				var q = PlaneMesh.new()
				q.size = Vector2.ONE
				m = q
			_:
				var b = BoxMesh.new()
				b.size = Vector3.ONE
				m = b
		var mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .72
		if k == "light":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material = mat
		if k == "shade":
			var sm = ShaderMaterial.new()
			sm.shader = Shader.new()
			sm.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment() {
	vec2 p=UV*2.-1.;
	ALBEDO=vec3(.008,.018,.025);
	ALPHA=.38*(1.-smoothstep(.20,1.,dot(p,p)));
}
"""
			m.material = sm
		if k in ["glass","block","distant","leaf"]:
			m.material = _surface(k)
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = m
		mm.instance_count = batch[0].size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i,batch[0][i])
			mm.set_instance_color(i,batch[1][i])
		var n = MultiMeshInstance3D.new()
		n.name = "Batch_" + k
		n.multimesh = mm
		if k in ["light","shade","paint","distant"]:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if dest==null:
			add_child(n)
		else:
			dest.add_child(n)
	_geo.clear()

func _shade(x:float,z:float,w:float,d:float) -> void:
	_geo_add("shade",Vector3(x,.043,z),Vector3(w,1,d),"ffffff")

func _stripe(x:float,z:float,w:float,d:float,c:String,a:float=0,level:float=.023) -> void:
	_geo_add("paint",Vector3(x,level,z),Vector3(w,.006,d),c,Basis(Vector3.UP,deg_to_rad(a)))

func _pavement() -> void:
	_rect(0,0,124,100,1.0,false,-1)
	var ground = MeshInstance3D.new()
	ground.name = "StudioPaving"
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(246,220)
	var sm = ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = """
shader_type spatial;
varying vec2 p;
float hash21(vec2 a) {
	vec3 t=fract(vec3(a.xyx)*.1031);
	t+=dot(t,t.yzx+33.33);
	return fract((t.x+t.y)*t.z);
}
void vertex() {p=VERTEX.xz;}
void fragment() {
	float street = min(abs(p.y)-4.8,abs(p.x)-5.7);
	street = min(street, min(abs(p.y-30.)-4.6,abs(p.y+29.)-4.5));
	street = min(street, min(abs(p.x-18.)-3.8,abs(p.x+29.)-3.5));
	vec2 panel = p / vec2(2.7,1.8)+.4;
	float grid=min(abs(fract(panel).x-.5)*2.7,abs(fract(panel).y-.5)*1.8);
	float join = smoothstep(.003,.003+length(fwidth(p)),grid);
	float grain=hash21(floor(p*48.))-.5;
	float fade=1.-smoothstep(.015,.09,length(fwidth(p)));
	vec3 concrete=vec3(.325,.356,.332)*(.92+.11*hash21(floor(panel+.5)))*mix(.7,1.,join);
	vec3 asphalt=vec3(.111,.143,.167);
	vec3 c=mix(asphalt,concrete,step(0.,street));
	c *= (1.+grain*fade*.17);
	if (street>-0.24 && street<.02) c=vec3(.69,.71,.63);
	if (street>.16 && street<.24) c=vec3(.24,.34,.33);
	ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.4545)):c;
	ROUGHNESS=.89;
}
"""
	ground.material_override = sm
	add_child(ground)
	# Road studs and crosswalks.
	for i in range(-14,15):
		if abs(i)>3 and abs(i)!=7 and abs(i)!=8:
			_stripe(i*4,0,1.95,.115,MILK)
		if abs(i)>1:
			for z in [-29.0,30.0]:
				_stripe(i*4,z,2.0,.11,MILK)
	for i in range(-11,12):
		if abs(i)>3 and abs(i)!=7:
			_stripe(0,i*4,.115,2.15,MILK)
	for a in [-1,1]:
		for i in range(-4,5):
			_stripe(22.9*a,.93*i,2.8,.48,"d3d5c5")
			_stripe(.93*i,17.75*a,.48,2.6,"d3d5c5")
			_stripe(42.0*a,.93*i,1.85,.46,"d3d5c5")
		for x in [-39,34]:
			_stripe(x,4.25*a,15,.09,SUN)
		for zz in [30,-29]:
			_stripe(34*a,zz-4.08,23,.12,SUN)
	# White parking stalls, east lot.
	for i in range(9):
		_stripe(29.75+3.1*i,39,.085,5.8,MILK)
	_stripe(42.15,41.9,24.9,.095,MILK)
	for x in [-34,34]:
		var sign_ = -sign(x)
		_stripe(x,2.2,2.7,.22,MILK)
		for s in [-1,1]:
			_stripe(x+1.08*sign_,2.2+s*.38,1.38,.22,MILK,36*s*sign_)


func _skyline() -> void:
	for s in [-1,1]:
		_place(0,0)
		_rect(s*60.5,0,1,98,9)
		_rect(0,s*48.5,120,1,9)
		for row in range(2):
			_place(0,48.45*s,180 if s>0 else 0)
			if row: _place(60.45*s,0,-90 if s>0 else 90)
			var length = 96 if row else 120
			_b(0,1.35,0,length,2.7,.82,STONE)
			_b(0,.35,.43,length,.7,.1,STEEL)
			_b(0,2.73,0,length,.2,1,SEA)
			for i in range(-length/2,length/2+1,4):
				_b(i,1.5,0,.34,3,1,MILK)
			for i in range(-8,9):
				var x = i*10.0+_rng.randf_range(-3,3)
				var h = _rng.randf_range(8.5,25)
				var w = _rng.randf_range(7,14)
				var z = -_rng.randf_range(19,42)
				var tint = ["85aab0","adbec0","a7c6c9","92b6bd","a4b4b8"][abs(i)%5]
				_geo_add("distant",Vector3(x,h*.5,z),Vector3(w,h,9),tint)
				_geo_add("distant",Vector3(x,h+.53,z),Vector3(w*.5,1.06,6),"a5bfc1")
				for k in range(3,int(h)-1,2):
					_geo_add("distant",Vector3(x,k,z+4.58),Vector3(w-.8,.8,.15),"6b969f")
				if i%4==1:
					_b(x,h+2.9,z,.18,6,.18,STONE)
				for j in range(2):
					_treeball(x+j*4,2.8,-4-_rng.randf()*6,7,6+_rng.randf()*5,6,"538877" if j else "6e9e79")
	# A landmark transmission tower beyond the east skyline.
	_place(77,37)
	for s in [-1,1]:
		for r in [-1,1]:
			_tube(Vector3(s*4,0,r*4),Vector3(s*.5,33,r*.5),.38,MILK)
	for j in range(10):
		_post(0,0,j*3.5,j*3.5+3.5,1.2-j*.09,RED if j%2 else MILK)
	_post(0,0,34.8,43,.15,MILK)
	_post(0,0,25,27,3.4,SEA)
	_post(0,0,27,27.5,3.5,MILK)
	_ball(0,43,0,.8,.8,.8,RED)

func _shell(w:float,d:float,h:float,tint:String=STONE) -> void:
	_rect(0,0,w,d,h+.35)
	_b(0,h*.5,0,w,h,d,tint)
	_b(0,.33,0,w+.12,.66,d+.14,STEEL)
	_b(0,h-.2,0,w+.24,.42,d+.24,PINE)
	_b(0,h+.12,0,w+.48,.21,d+.48,MILK)
	_shade(0,0,w*1.5,d*1.72)
	for s in [-1,1]:
		var x = s*(w*.31)
		_b(x,h+.81,-1,2.62,1.02,1.82,"aab5b0")
		for i in range(5):
			_b(x,h+.47+i*.135,-.06,2,.055,.07,STEEL)

func _solid(x,z,w,d,h,col):
	_b(x,h*.5,z,w,h,d,col)
	_rect(x,z,w,d,h)

func _room(w,d,h,tint,door,theme):
	var f=d*.5
	var side=w*.5
	var tech=theme in ["post","media","03","06"]
	var style=("cafe" if _root.origin.z<0 else "screen") if theme=="street" else theme
	var spec=SIGNS[style]
	var passage={"cafe":1,"screen":-1,"post":-1,"media":-1,"02":1}.get(style,0)
	var accent=spec[2]
	var door_w=3.8
	entrances.append(_root*Vector3(door,0,f))
	rooms.append([_root.origin,Vector2(w,d)])
	districts.append({"area":Rect2(_root.origin.x-side,_root.origin.z-f,w,d),"spec":spec,"doors":[entrances.back()],"bins":[],"basis":_root})
	_solid(0,-f+.14,w,.28,h,tint)
	for s in [-1,1]:
		if passage==s:_side_gate(s,side,f,h,tint,accent,spec)
		else:_solid(s*(side-.14),0,.28,d,h,tint)
		var span=side-s*door-door_w*.5
		var center=s*(side-span*.5)
		_solid(center,f-.14,span,.28,h,tint)
		_b(center,1.62,f+.01,span-.16,2.15,.08,GLASS)
		_b(center,1.97,f+.06,span-.16,.07,.07,MILK)
		_b(door+s*1.96,1.75,f+.12,.19,3.5,.4,INK)
		_lit(door+s*1.94,1.67,f+.34,.065,3.15,.04,MINT)
		if s==passage:continue
		_b(s*(side-.288),.54,0,.065,1.08,d-.6,PINE)
		for n in 3:_b(s*(side-.33),1.75,(n-1)*1.15,.1,1.11,.9,accent if n==1 else MILK)
	_b(door,(h+3.55)*.5,f-.14,door_w,h-3.55,.28,tint)
	_rect(door,f-.14,door_w,.28,h-3.55,false,3.55)
	_b(0,h-.18,0,w+.24,.47,d+.23,PINE)
	_b(0,h+.13,0,w+.45,.21,d+.42,MILK)
	_b(0,4.11,0,w,.19,d,STEEL)
	_rect(0,0,w,d,.19,false,4.015)
	_b(0,.022,0,w-.46,.038,d-.45,"557784" if tech else "987868")
	_b(0,.95,-f+.31,w-.55,1.9,.11,DARK)
	_b(0,2.98,-f+.31,w-.55,2.12,.1,PINE)
	_lit(0,2.33,-f+.38,w-.56,.072,.06,MINT if tech else SUN)
	_tag(spec[0]+"   ·   "+spec[1],0,3.12,-f+.41,.48 if w<16 else .62,MILK)
	for i in range(-int(side)+1,int(side),2):
		_b(i,.045,0,.015,.01,d-.53,"75919b")
		_b(i,3.95,0,.083,.14,d-.6,PINE)
	for j in range(-int(f)+1,int(f),2):_b(0,.046,j,w-.58,.012,.02,"75919b")
	for s in [-1,1]:
		var x=s*w*.25
		_b(x,3.83,0,3.54,.18,.63,INK)
		_lit(x,3.72,0,3.37,.04,.42,"d1fff9" if tech else "fff1be")
		_b(x,.052,0,3.95,.012,1.83,"305362" if tech else "714d43")
		_b(x,.065,.8,3.91,.012,.037,MINT if tech else SUN)
	_b(door,3.38,f+.25,4.14,.32,.55,INK)
	_lit(door,3.37,f+.54,3.48,.073,.04,MINT)
	_tag("出口",door,3.33,f-.34,.32,MILK,180)
	_b(door,.065,f,3.71,.09,1.,DARK)
	for k in 3:_b(door,.12,f+.27-k*.23,1.14,.022,.083,MINT)
	for k in range(2 if w>16 else 1):
		var x=(-1 if k==0 else 1)*(side-2.44)
		var z=f-1.45
		_solid(x,z,3.37,.98,.86,INK)
		_b(x,.89,z,3.49,.095,1.11,MILK)
		if k==0:
			var kit={"post":"audio","media":"audio","street":"cash","02":"film","03":"audio","04":"film","05":"makeup","06":"makeup","07":"film","archive":"film"}[theme]
			_rect(x,z,1.3,.85,1.18 if kit!="makeup" else .47,true,.93)
			interiors.append([kit,_root*Vector3(x,.94,z),_root*Vector3(x,0,z-1.26),_root.basis.get_euler().y+PI,rooms.size()-1])
			for j in [-1,1]:
				_b(x+1.22*j,1.17,z,.53,.47,.69,accent)
				_b(x+1.22*j,1.21,z-.36,.31,.14,.02,MILK)
			continue
		for j in [-1,1]:
			if tech:
				_b(x+.69*j,1.22,z,.09,.56,.12,INK)
				_b(x+.69*j,1.51,z,1.24,.74,.12,DARK)
				_lit(x+.69*j,1.51,z-.07,1.1,.61,.03,GLASS)
				for a in 4:_lit(x+.69*j,1.36+a*.095,z-.096,.79-a*.116,.032,.02,MINT)
				_b(x+.67*j,.96,z-.36,.82,.056,.29,STEEL)
			else:
				for a in 3:
					_b(x+j*.75,1.1+a*.35,z,.75,.335,.72,["b58b68","c99a66","e6bb85"][a])
					_b(x+j*.75,1.1+a*.35,z,.12,.34,.736,MILK)
	if w>=19:_island(style,accent)
	var lists={"archive":["locker","brief","pc","strong"],"02":["locker","brief","strong","locker"],"03":["pc","server","brief"],"04":["locker","strong","brief","pc"],"05":["locker","brief","locker"],"06":["server","pc","locker"],"07":["brief","pc","strong"],"post":["server","server","strong","pc","brief"],"media":["pc","strong","server","brief","locker"],"street":["brief","cooler","pc","locker"]}
	var types=lists[theme]
	for j in types.size():
		var x=lerpf(-side+1.58,side-1.58,float(j)/(types.size()-1))
		var z=-f+1.05
		var kind=types[j]
		var lift=.82 if kind in ["pc","brief"] else 0.
		# A return desk faces the room on the right, separate from the wall racks.
		if kind in ["brief","pc"] and j==types.size()-1 and d>=8. and passage!=1:
			z=-.22
			x=side-.94
			_solid(x,z,1.,1.93,.86,PINE)
			_b(x,.85,z,1.14,.07,1.99,MILK)
			_rect(x,z,.88,1.35,1.64 if kind=="pc" else 1.23)
			interiors.append([kind,_root*Vector3(x,.9,z),_root*Vector3(x-1.3,0,z),_root.basis.get_euler().y-PI*.5,rooms.size()-1])
			continue
		var foot=1.82 if lift>0 else 1.28
		_rect(x,z,foot,1.,1.55 if lift>0 else (1.22 if kind=="strong" else 2.21))
		if kind=="locker":
			for col in [-1,1]:
				var bar=x+col*.68
				_b(bar,1.07,z,.063,2.14,.63,PINE)
			_b(x,2.24,z,1.43,.105,.81,STEEL)
			for k in 3:_b(x+(k-1)*.38,2.39,z,.32,.22,.52,["c09152","bd6444","82b1aa"][k])
		if lift>0.:
			_b(x,.4,z,1.75,.8,.91,STEEL)
			_b(x,.8,z,1.91,.08,1.09,MILK)
			for n in 2:
				_b(x,.24+n*.34,z+.46,1.65,.29,.04,PINE)
				_b(x,.24+n*.34,z+.49,.42,.07,.05,STONE)
		interiors.append([kind,_root*Vector3(x,lift,z),_root*Vector3(x,0,z+1.18),_root.basis.get_euler().y,rooms.size()-1])
	# Dressing, studio and editing bays have different wall installations.
	var px=side-.37
	if theme=="05":
		_tube(Vector3(px,2.15,-1.49),Vector3(px,2.15,1.49),.05,MILK)
		for k in 6:
			var z=(k-2.5)*.44
			_b(px-.11,1.34,z,.35,1.34,.31,[RED,ORANGE,SEA,MILK,SKY,SUN][k])
			_b(px-.11,2.04,z,.21,.16,.045,MILK)
	elif tech and passage!=-1:
		for j in 3:
			var z=(j-1)*1.31
			_b(-px,2.,z,.15,1.33,1.24,INK)
			for i in 8:
				var n=.18+.47*absf(sin(i*2.8+j))
				_lit(-px+.089,1.53+n*.5,z+i*.127-.45,.033,n,.071,MINT if i<6 else SUN)
	elif passage!=-1 and style not in ["cafe","archive"]:
		for j in 3:
			var z=(j-1)*1.31
			_b(-px,2.1,z,.125,1.6,1.18,MILK)
			_b(-px+.08,2.16,z,.045,1.24,1.,[PINE,RED,SKY][j])
			_tag(["金","湾","台"][j],-px+.12,2.17,z,.39,MILK,90)
	_dressing(style,side,f,door,spec)
	var lamp=OmniLight3D.new()
	lamp.position=_root*Vector3(0,3.18,0)
	lamp.light_color=Color("bcecff" if tech else ("ecdfff" if style=="screen" else "ffecce"))
	lamp.light_energy=2.3
	lamp.omni_range=side+1.
	lamp.omni_attenuation=.52
	add_child(lamp)

func _backlot() -> void:
	for s in [-1,1]:
		_place(-43.6,s*15.5,0 if s<0 else 180)
		_room(24.,10.,7.1,STONE,0.,"street")
		for i in range(3):
			var x = (i-1)*8.0
			var paint = (["e28664","90c4b2","f9c86d"] if s<0 else ["83bbbc","e8ba7e","ea9369"])[i]
			var accent = ([RED,SEA,ORANGE] if s<0 else [SKY,ORANGE,SEA])[i]
			var hh = 7.2+(.92 if i==1 else 0.0)
			_b(x,(hh+3.56)*.5,5.07,7.93,hh-3.56,.35,paint)
			_b(x,hh,5.07,8.05,.34,.87,MILK)
			_b(x,hh-.4,5.27,7.7,.13,.23,MILK)
			for j in [-1,0,1]:
				_b(x+2.3*j,5.48,5.28,1.65,1.94,.24,MILK)
				_b(x+2.3*j,5.48,5.42,1.34,1.66,.08,GLASS)
				_b(x+2.3*j,5.71,5.48,1.34,.067,.065,MILK)
				_b(x+2.3*j,5.48,5.48,.061,1.68,.07,MILK)
				_b(x+2.3*j,4.48,5.46,1.95,.15,.37,MILK)
			if i!=1:
				_b(x,1.53,5.32,6.72,2.86,.2,GLASS)
				for j in range(-2,3):_b(x+j*1.64,1.58,5.45,.11,3.05,.16,PINE)
				_b(x,.21,5.47,6.79,.4,.25,MILK)
				_b(x,1.34,5.48,6.7,.09,.14,MILK)
			_b(x,3.64,5.42,7.15,.92,.26,accent)
			var label = (["手冲咖啡","08   海湾咖啡","麦香烘焙"] if s<0 else ["金湾影业","09   夏日放映室","每日新闻"])[i]
			_tag(label,x,3.67,5.6,.48,MILK)
			for k in range(13):
				var clr = MILK if k%2==0 else accent
				_b(x+(k-6)*.533,2.98,6,.53,.12,1.35,clr,Basis(Vector3.RIGHT,.27))
				_b(x+(k-6)*.533,2.7,6.63,.53,.31,.1,clr)
			for j in [-1,1]:
				_b(x+3.79*j,2,5.37,.26,4.15,.31,MILK)
	# Entry curtain and sunset marquee on the far west wall.
	_place(-58,0,90)
	_shell(15,3.7,6.4,"dc9a69")
	_b(0,2,2,10,4,.26,DARK)
	_b(0,4.3,2.38,14,.84,1.9,ORANGE)
	_b(0,4.33,3.35,13.7,.55,.08,MILK)
	_tag("金 湾 戏 院",0,5.4,2.25,.9,MILK)
	for j in range(30): _lit(j*.45-6.52,4.4,3.42,.19,.19,.06,SUN)
	for j in range(-4,5): _b(j*1.1,2,2.2,.1,4,.15,STEEL)


func _shed(x:float,z:float,w:float,d:float,h:float,yaw:float,col:String,title:String) -> void:
	_place(x,z,yaw)
	_room(w,d,h,col,0.,title.left(2))
	for k in range(int(w)):
		if absf(k+.5-w*.5)<2.:continue
		_b((k+.5)-w*.5,h*.5,d*.5+.05,.077,h-.5,.12,"93a9ab")
	for s in [-1,1]:
		for k in range(int(d)):
			if title.begins_with("02") and s==1 and absf(k+.5-d*.5)<2.:continue
			_b(s*(w*.5+.05),h*.5,(k+.5)-d*.5,.15,h-.5,.087,"93a9ab")
		var xx = s*(w*.5-.36)
		_b(xx,h*.5,d*.5+.13,.34,h,.31,MILK)
		_b(xx,1,d*.5+.34,.35,2,.14,SUN)
	var door = minf(9.1,w-3)
	for i in range(3):_b(0,3.58+i*.18,d*.5+.33,door,.16,.09,"647c82")
	_b(0,4.27,d*.5+.5,door+1,.23,1.45,ORANGE)
	_b(0,5.32,d*.5+.17,w-1.05,1.69,.31,DARK)
	_tag(title,0,5.35,d*.5+.38,.91,MILK)
	_lit(0,4.17,d*.5+1.25,door*.73,.07,.07,"ffd484")

func _studios() -> void:
	_shed(-22,-41,24,10,7.6,0,SEA,"02    /    道具库")
	_shed(.5,-41,13,10,6.63,0,"d0c7ad","03    /    器材间")
	_shed(23,-42,19,8,8.4,0,ORANGE,"04   /   特效棚")
	_shed(-22,22,12,10,6.5,180,"6398ac","05   /   服装间")
	_shed(-17,-20,14,7,6.94,0,"438a9c","06   /   录音棚")
	_shed(18,18,12,7,6.94,180,SEA,"07   /   摄影棚")
	for s in [-1,1]:
		_place(40,s*16.5,0 if s<0 else 180)
		_room(24.,11.,4.22,"85a9ac",4.,"post" if s<0 else "media")
		_b(4,3.51,6.35,7,.36,3.2,PINE)
		_lit(4,3.5,8.02,6.7,.13,.12,MINT if s<0 else SUN)
		for j in [-1,1]:_b(4+2.16*j,1.63,6.13,.1,3.24,.11,STEEL)
	_place(0,0)
	loft.build(self)

func _dish(x:float,y:float,z:float,scale_:float) -> void:
	var save = _root
	_root = _root * Transform3D(Basis(Vector3.UP,-.57),Vector3(x,y,z))
	_post(0,0,0,1.5,.19*scale_,PINE)
	var v = Vector3(0,1.45,0)
	var normal = Vector3(0,.76,.65).normalized()
	var perp = Vector3(0,.65,-.76)
	_tube(v,v+normal*.22,1.78*scale_,MILK,"disc")
	_tube(v+normal*.221,v+normal*.24,1.5*scale_,"d8e4d9","disc")
	var tip = v + normal*1.6*scale_
	for i in range(3):
		var edge = v + (Vector3.RIGHT*cos(i*TAU3)+perp*sin(i*TAU3))*1.4*scale_
		_tube(edge,tip,.044*scale_,STEEL)
	_tube(tip,tip+normal*.22,.22*scale_,ORANGE)
	_root = save

func _car(x:float,z:float,yaw:float,c:String) -> void:
	_place(x,z,yaw)
	_rect(0,0,2.1,4.31,1.8)
	_shade(0,0,3.55,6.05)
	_b(0,.8,0,2.02,.85,4.31,c)
	_b(0,1.39,-.37,1.87,.64,2.86,GLASS)
	_b(0,1.76,-.37,1.94,.16,2.93,c)
	_b(0,.63,2.15,1.96,.21,.15,STEEL)
	_b(0,.63,-2.15,1.96,.21,.15,STEEL)
	for s in [-1,1]:
		_b(.68*s,1,2.16,.53,.21,.1,MILK)
		_b(.68*s,1,-2.16,.52,.22,.1,RED)
		for r in [-1,1]:
			_b(.93*s,1.43,1.38*r-.37,.1,.72,.15,c)
			_tube(Vector3(.83*s,.42,r*1.45),Vector3(1.08*s,.42,r*1.45),.42,INK,"disc")
			_tube(Vector3(1.09*s,.42,r*1.45),Vector3(1.12*s,.42,r*1.45),.21,STONE)
		_b(.93*s,1.43,-.36,.1,.66,.15,c)

func _south() -> void:
	_place(0,30.3,180)
	_rect(0,0,10.3,3.66,4.2)
	_shade(0,0,13.4,5.35)
	_b(0,.91,0,10.1,.63,3.3,DARK)
	_b(1.3,2.52,0,7.3,3.39,3.46,MILK)
	_b(-3.88,2,0,2.53,2.84,3.35,SKY)
	_b(-3.88,2.66,0,2.61,1.05,3.41,GLASS)
	_b(-3.89,3.38,0,2.8,.36,3.54,SKY)
	_b(-3.86,3.79,0,2.58,.45,3.41,MILK)
	_b(-5.1,1.17,0,.33,.55,3.53,STONE)
	for s in [-1,1]:
		_b(1.34,1.6,1.74*s,7.18,.78,.07,SKY)
		_b(1.34,3.15,1.74*s,7.18,1.41,.06,PINE)
		_b(1.34,2.34,1.74*s,7.18,.13,.07,SUN)
		_b(1.34,4.21,1.72*s,7.51,.14,.11,SEA)
		_tag("现场直播",1.3,3.15,1.8*s,.8,MILK,0 if s>0 else 180)
		for xx in [-3.91,1.87,3.48]:
			_tube(Vector3(xx,.77,1.47*s),Vector3(xx,.77,1.85*s),.77,INK,"disc")
			_tube(Vector3(xx,.77,1.86*s),Vector3(xx,.77,1.9*s),.44,STEEL,"disc")
			_tube(Vector3(xx,.77,1.91*s),Vector3(xx,.77,1.94*s),.26,MILK)
		_b(-5.18,1.61,1.16*s,.12,.29,.67,MILK)
	_dish(1.91,4.2,0,1.06)
	_b(-1,4.54,0,1.73,.7,2.5,STEEL)
	_post(-1,0,4.86,8.62,.074,PINE)
	_ball(-1,8.62,0,.31,.31,.31,RED)
	# Raised arch frames the timed exit, with wide open approaches.
	for s in [-1,1]:
		_rect(6*s,6.3,.72,.72,6)
		_b(6*s,3,6.3,.6,6,.6,PINE)
		_lit(6*s,3,6.62,.24,5.94,.04,"92e8ff")
	_b(0,5.8,6.3,12.57,.51,.65,PINE)
	_b(0,6.18,6.3,7.28,1.59,.92,SKY)
	_tag("限时撤离",0,6.19,6.8,.94,MILK)
	_tag("转播车",0,6.19,5.8,.97,MILK,180)
	_car(31.35,38.89,180,ORANGE)
	_car(40.6,39.07,0,MILK)
	_car(43.76,38.67,0,SEA)
	_car(50.18,38.82,180,SUN)
	_car(-52.5,-34,90,SKY)
	_car(18.6,-20.9,90,MILK)

func _gate(x:float,z:float,yaw:float,label:String,en:String) -> void:
	_place(x,z,yaw)
	for s in [-1,1]:
		_b(6*s,3.2,0,1.28,6.4,1.92,PINE)
		_rect(6*s,0,1.28,1.92,6.4)
		_b(6*s,2.87,1,.62,5.7,.2,MILK)
		_lit(6*s,3,1.16,.24,5.94,.12,MINT)
		_b(6*s,.7,1.08,1.11,1.3,.42,SEA)
		for i in range(4):
			_b((s*6)+s*(1+i*.71),2.21-.33*i,0,.39,4.41-i*.66,1.18,SEA)
		_rect(8.15*s,0,2.97,1.35,3.5)
		for i in range(6):
			_stripe(4.3*s,2.55+i*1.28,.88,.32,MINT,26*s)
	_b(0,6.4,0,13.8,2.25,2.1,SEA)
	_b(0,7.55,0,14.35,.24,2.6,MILK)
	_b(0,3.2,-.81,11,5,.16,PINE)
	_rect(0,-.81,10.68,.16,5)
	_lit(0,5.33,1.13,11,.14,.18,MINT)
	_tag(label+"    /    撤离点",0,6.49,1.1,1.29,MILK)
	for i in range(7):
		_b(0,.46+i*.64,-.65,10.6,.55,.14,DARK)
	for i in range(3):
		for s in [-1,1]:
			_b(.74*s,3.73-i*.87,-.52,1.82,.29,.16,MINT,Basis(Vector3.BACK,.47*s))
	_post(5.68,0,7.6,10,.072,PINE)
	_b(7.02,9.24,0,2.65,1.51,.13,ORANGE)
	_tag(en,7.02,9.24,.11,1.28,MILK)

func _ring(y:float,r:float,thickness:float,height:float,c:String,steps:int=36,glow:bool=false) -> void:
	for i in range(steps):
		var a = i*TAU/steps
		_geo_add("light" if glow else "block",Vector3(r*sin(a),y,r*cos(a)),Vector3(2*r*tan(PI/steps)+.04,height,thickness),c,Basis(Vector3.UP,a))

func _stage() -> void:
	_place(0,0)
	# Flush performance floor. The inner circle stays clear for the hero loot.
	_stripe(0,0,24.42,21.57,"263b47",0,.006)
	for s in [-1,1]:
		_stripe(11.84*s,0,.47,21.5,ORANGE,0,.012)
		_stripe(0,10.39*s,23,.34,SUN,0,.012)
		for t in range(8):
			_stripe(s*8.9,t*1.13-3.96,1.37,.47,"5a7478",24*s,.015)
	_geo_add("disc",Vector3(0,.013,0),Vector3(15,.003,15),SEA)
	_geo_add("disc",Vector3(0,.017,0),Vector3(13.4,.003,13.4),PINE)
	_ring(.022,6.04,.13,.012,MINT,38,true)
	_ring(.022,4.1,.23,.012,SUN,34)
	for corner in range(4):
		_place(0,0,90.0*corner)
		var x = 11.2 if corner%2==0 else 9.6
		var z = 9.6 if corner%2==0 else 11.2
		_rect(x,z,1.42,1.42,8.9)
		_b(x,.62,z,1.42,1.24,1.42,DARK)
		_b(x,1.24,z,1.43,.26,1.43,ORANGE)
		_shade(x,z,3.5,3.5)
		for xx in [-1,1]:
			for zz in [-1,1]:
				_post(x+.48*xx,z+.48*zz,1.33,8.61,.096,STEEL)
			for j in range(6):
				var side = 1 if j%2 else -1
				_tube(Vector3(x+.46*xx,1.4+j*1.15,z+.48*side),Vector3(x+.46*xx,2.54+j*1.15,z-.48*side),.047,STONE)
				_tube(Vector3(x+.48*side,1.4+j*1.15,z+.46*xx),Vector3(x-.48*side,2.54+j*1.15,z+.46*xx),.047,STONE)
		for h in [7.75,8.7]:
			_b(0,h,z,2*x+.7,.21,.91,PINE)
		for i in range(16):
			var sx = 2.0*x/16.0
			var sign_ = 1 if i%2 else -1
			_tube(Vector3(i*sx-x,8.22+sign_*.47,z+.4),Vector3((i+1)*sx-x,8.22-sign_*.47,z+.4),.078,STEEL)
		for j in [-8,-6,6,8]:
			_b(j,7.38,z,.63,.55,.74,INK)
			_lit(j,7.07,z,.52,.12,.64,"ffdf8d")
		_b(0,7.67,z+.67,9.52,2.42,.42,DARK)
		_b(-3.27,7.67,z+.93,2.69,2.23,.15,ORANGE)
		_tag("01",-3.29,7.65,z+1.03,1.59,MILK)
		_tag("一号棚",1.38,7.69,z+.98,1.42,MILK)
		_lit(0,6.43,z+.86,9.4,.105,.22,SUN)
		# Broadcast banners flank the entrance without blocking sightlines.
		for s in [-1,1]:
			_b((x-1.56)*s,5.5,z+.11,1.51,4.31,.16,SEA if s==1 else ORANGE)
			for j in range(3):
				_b((x-1.56)*s,4.1+j*.4,z+.23,1.36,.15,.06,MILK,Basis(Vector3.BACK,-.25))
			_tag("湾",(x-1.56)*s,6.35,z+.27,.87,MILK)
		# Open steel gantries and accent strips, instead of an opaque roof.
		_tube(Vector3(x,8.7,z),Vector3(4.5,10.55,4.5),.12,PINE)
		_tube(Vector3(x,7.75,z),Vector3(4.5,9.41,4.5),.12,PINE)
	_place(0,0)
	_ring(9.97,6.4,.43,1.24,SEA)
	_ring(10.65,6.4,.54,.11,MINT,36,true)
	_ring(9.34,6.4,.53,.16,SUN,36,true)
	for i in range(40):
		var a = i*TAU/40
		_b(sin(a)*6.64,10,cos(a)*6.64,.21,.39+abs(sin(a*6))*.4,.13,MILK,Basis(Vector3.UP,a))
	# Suspended art-deco microphone over the stage.
	var static_batch = _geo
	_geo = {}
	_mic = Node3D.new()
	_mic.name = "GoldenMicrophone"
	add_child(_mic)
	_place(0,0,58)
	_post(0,0,8.98,11.11,.41,ORANGE)
	_post(0,0,8.93,9.2,1.99,SUN)
	_geo_add("disc",Vector3(0,12.71,0),Vector3(2.8,3.3,2.8),SUN)
	_ball(0,14.35,0,2.8,2.8,2.8,SUN)
	_ball(0,11.15,0,2.8,2.52,2.8,SUN)
	for j in range(6):
		_ring(11.95+j*.49,1.395,.108,.18,"8e591f",24)
	for s in [-1,1]:
		_b(2.03*s,11.81,0,.37,2.84,.47,SUN)
		_b(1.44*s,9.96,0,.39,1.79,.47,SUN,Basis(Vector3.BACK,-s*.88))
		_b(0,9.38,0,2.04,.41,.47,SUN)
		_ball(2.03*s,13.02,0,.56,.56,.56,ORANGE)
	_finish(_mic)
	_geo=static_batch

func _process(delta:float) -> void:
	if _mic and is_visible_in_tree():
		_mic.rotation.y=fmod(_mic.rotation.y+.45*delta,TAU)


func _planter(x:float,z:float,yaw:float=0.0,tree:bool=true) -> void:
	_place(x,z,yaw)
	_rect(0,0,4,1.58,1.14)
	_b(0,.29,0,3.95,.58,1.49,"bdab90")
	_b(0,.51,0,4.04,.27,1.58,MILK)
	_shade(0,0,7.2,3.44)
	for i in range(8):
		_treeball(i*.46-1.6,.79,_rng.randf_range(-.16,.16),1.03,_rng.randf_range(.8,1.15),1.08,"5f944d" if i%2 else "7aad52")
		if i%2==0:
			_ball(i*.46-1.78,1.17,.39,.28,.24,.24,SUN)
			_ball(i*.46-1.5,1.08,.44,.23,.21,.23,ORANGE)
	if tree:
		var h = _rng.randf_range(3.9,5.1)
		_post(0,0,.54,h,.23,"83583b")
		_rect(0,0,.49,.49,h-1.14,true,1.14)
		_rect(0,0,3.54,3.54,3.11,false,h-.87)
		_shade(0,0,7.73,7.61)
		for i in range(5):
			var a = TAU*i/5+.7
			var p = Vector3(cos(a),0,sin(a))
			_tube(Vector3(0,h-1.8,0),p+Vector3(0,h-.32,0),.107,"83583b")
			_treeball(p.x*1.12,h+_rng.randf()*.58,p.z*1.12,3.2,3.15,3.14,["49945e","77ad51","66a04e","559850","388358"][i])
		_treeball(0,h+1.41,0,3.84,3.28,3.86,"80b559")
	else:
		_post(1.53,0,.57,5.4,.098,DARK)
		_rect(1.53,0,.21,.21,5.4)
		_b(1.53,5.43,.58,.19,.23,1.45,DARK)
		_b(1.53,5.36,1.25,.42,.2,.98,STEEL)
		_lit(1.53,5.24,1.25,.32,.05,.74,"ffdf8d")
		_b(.74,3.51,0,1.3,2.66,.09,ORANGE)
		_tag("湾",.74,3.81,.073,.74,MILK)
		_tag("湾",.74,3.81,-.073,.74,MILK,180)
		_b(.74,2.62,0,1.31,.26,.11,SUN)

func _cargo(x:float,z:float,yaw:float,hue:String,tall:bool=false) -> void:
	_place(x,z,yaw)
	var count_ = 2 if tall else 1
	_rect(0,0,4.6,2.28,2.09*count_)
	_shade(0,0,7.25,4.65)
	for level in range(count_):
		var col = hue if level==0 else "d4a858"
		var h = 1.05+level*2.12
		_b(0,h,0,4.57,2.07,2.27,col)
		for s in [-1,1]:
			for i in range(14):
				_b((i-6.5)*.307,h,s*1.13,.137,1.89,.114,col)
			_b(s*2.3,h,0,.075,1.96,2.13,PINE)
			for j in [-1,1]:
				_b(s*2.36,h,j*.51,.07,1.84,.91,col)
				_b(s*2.41,h,j*.32,.05,1.79,.082,STONE)
				_b(0,h+j*.96,s*1.19,4.68,.11,.08,DARK)
			_b(-1.51,h+.57,s*1.22,.71,.41,.05,MILK)
			_b(-1.51,h+.56,s*1.25,.52,.16,.05,DARK)

func _camera(x:float,z:float,yaw:float) -> void:
	_place(x,z,yaw)
	_rect(0,0,1.55,1.66,2.06)
	_shade(0,0,2.85,2.81)
	for i in range(3):
		var a=i*TAU3
		_tube(Vector3(.8*cos(a),.07,.8*sin(a)),Vector3(0,1.43,0),.075,STEEL)
		_ball(.8*cos(a),.1,.8*sin(a),.22,.18,.22,DARK)
	_b(0,1.46,0,.6,.29,.55,INK)
	_b(0,1.88,0,.61,.67,1.21,PINE)
	_b(0,2.18,-.16,.47,.21,.49,INK)
	_lit(0,2.31,-.16,.26,.07,.14,RED)
	_tube(Vector3(0,1.86,.5),Vector3(0,1.86,1.14),.26,DARK)
	_tube(Vector3(0,1.86,1.15),Vector3(0,1.86,1.17),.19,GLASS)
	_b(0,1.98,-.69,.66,.49,.11,INK)
	_b(0,1.98,-.76,.57,.41,.06,SKY)
	_tube(Vector3(.29,1.45,0),Vector3(.51,1.12,-.98),.042,DARK)
	_b(-.33,1.82,0,.08,.19,.57,ORANGE)
	_b(.33,1.82,0,.08,.19,.57,ORANGE)

func _furniture() -> void:
	for i in [
		[-52,-6,0],[-32,-6,0],[-37,8,180],[-52,8,180],[-52,-23,0],[-35,-23,0],
		[-26,-9,90],[-26,10,90],[-18,-34,0],[-52,34,90],[-33,37,90],[-32,42,0],
		[-24,42,0],[-6,40,0],[7,40,0],[22,36,180],[56,39,90],[58,20,90],
		[23,9,90],[27,-26,0],[56,-6,90],[55,-33,90],[58,2,90],[33,28,0],[46,28,0],
		[31,-6,0],[49,-6,0],[12,-24,90],[-8,-23,90],[-8,25,90]]:
		_planter(i[0],i[1],i[2])
	for i in [[-48,-5,0],[-48,7.5,180],[-34,25,180],[5.4,-34,180],[10,-31,90],[35,-28,0],
		[39.3,-6,0],[31.4,7,180],[48,34,180],[13,35,180],[-13,34,180],[-17,10,90],[17,-11,-90]]:
		_planter(i[0],i[1],i[2],false)
	for i in [
		[-46,-25,0,ORANGE],[-32,-33,0,SEA],[-14,-27,90,ORANGE],[-6,-30,0,SKY],
		[4,-24,0,SEA],[16,-33,90,SEA],[32,-36,0,SKY],[57,-12,90,ORANGE],
		[22,-7,90,SEA],[-20,-7,90,SKY],[-15,4,0,ORANGE],[14,4,0,SKY],
		[-29,8.8,90,SEA],[-37,32,0,SEA],[-14,29,90,SKY],[-24,37,0,ORANGE],
		[20,26,0,ORANGE],[30,32,90,SEA],[54,29,90,ORANGE],[14,42,0,SKY],
		[-39.5,-33,0,ORANGE],[-53,42,90,ORANGE],[-53,28,0,SEA]]:
		_cargo(i[0],i[1],i[2],i[3],abs(i[0])>43 and abs(i[1])>13)
	for i in [[-8,-4,65],[-8,5,115],[8,-5,-55],[7,5,-125],[23,-20,-90],[-28,-18,90],[-12,22,90],[12,27,-90]]:
		_camera(i[0],i[1],i[2])


# Small material cues keep each district readable from foot level. Horizontal
# reflection bands on the glass line up across adjacent window panes.
func _surface(kind:String) -> ShaderMaterial:
	var material = ShaderMaterial.new()
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world_pos;
varying vec3 axis;
varying vec3 half_size;
varying vec3 local;
void vertex(){
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	axis=abs(NORMAL);
	half_size=vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local=VERTEX;
}
void fragment() {
	vec3 albedo=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	vec3 p = world_pos;
	ROUGHNESS=.78;
	SPECULAR=.22;
""" + ("""
	vec3 wv=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float t=clamp(.51+.91*wv.y,0.,1.);
	float x=wv.x+wv.z;
	float city=step(-.09+sin(floor(x*36.)*18.1)*.062,wv.y);
	vec3 sky=mix(vec3(.17,.33,.37),vec3(.42,.71,.80),smoothstep(.1,.65,t));
	vec3 ink=mix(vec3(.09,.23,.30),sky,.46+.24*city);
	float light=step(.84,fract((p.x+p.z)*.65+p.y*.48));
	ALBEDO=(ink+.018*light)*(1.0-.08*cos(p.y*5.3));
	ROUGHNESS=.28;
	SPECULAR=.37;
""" if kind=="glass" else ("""
	float d=sin(p.x*2.+p.y*3.+p.z*.49)*cos(p.z*1.5+p.x*.81);
	ALBEDO=albedo*(.78+.23*local.y+.045*d);
	ROUGHNESS=.94;
""" if kind=="leaf" else """
	vec3 edge=(.5-abs(local))*half_size+axis*1.0;
	float m=min(min(edge.x,edge.y),edge.z);
	float bevel=.052*exp(-max(0.,m)*28.);
	float occlusion=mix(.78,1.,smoothstep(-.5,.75,local.y));
	float base=mix(.77,1.,smoothstep(0.,.76,p.y));
	ALBEDO=albedo*occlusion*base+vec3(bevel*.62);
""")) + """
}
"""
	if kind=="leaf":
		shader.code=shader.code.replace("local=VERTEX;", "local=VERTEX; VERTEX.x+=sin(TIME*1.41+MODEL_MATRIX[3].z*.72+MODEL_MATRIX[3].x*.81)*.018*(.55+VERTEX.y);")
	material.shader=shader
	return material

func _details() -> void:
	# Film-set lighting strings. Stay above the shoulder camera.
	_place(-39,0)
	for k in range(3):
		var last = Vector3(-6.7+k*5.63,7.16,-10.2)
		for i in range(1,17):
			var f = i/16.0
			var p = Vector3(-6.7+k*5.63,7.16-1.61*sin(PI*f),-10.2+20.4*f)
			_tube(last,p,.022,INK)
			_b(p.x,p.y-.075,p.z,.12,.18,.12,STEEL)
			_lit(p.x,p.y-.22,p.z,.16,.23,.16,"fff1a0")
			last=p
	# Film frames on the cinema walls.
	_place(-58,0,90)
	for s in [-1,1]:
		_b(6.1*s,1.98,2.09,1.83,2.8,.2,PINE)
		_b(6.1*s,1.98,2.21,1.66,2.59,.1,MILK)
		_b(6.1*s,2.21,2.29,1.41,1.8,.1,SEA if s<0 else ORANGE)
		_tag("24" if s<0 else "高清",6.1*s,2.31,2.36,.81,MILK)
		_b(6.1*s,1.09,2.28,1.32,.09,.06,PINE)
		_b(6.1*s,.94,2.28,1.01,.08,.06,PINE)
	# Overhead cables and a small tracking lamp on the stage.
	_place(0,0)
	for s in [-1,1]:
		var p = Vector3(-10.9,7.8,9.53*s)
		for i in range(1,14):
			var f = i/13.0
			var q = Vector3(-10.9+f*21.8,7.8-1.12*sin(f*PI),9.53*s)
			_tube(p,q,.035,INK)
			p=q
	# Gold wayfinding chevrons use the same visual language as gate markers.
	for az in [0,90,180,270]:
		_place(0,0,az)
		for i in range(3):
			for s in [-1,1]:
				_stripe(.46*s,13.32+i*.79,1.13,.22,SUN,-26*s,.028)
		for s in [-1,1]:
			_b(2.98*s,7.8,8.99 if az%180==0 else 10.59,.98,.98,.18,DARK)
			_lit(2.98*s,7.8,8.87 if az%180==0 else 10.47,.69,.11,.13,MINT)
	_place(0,0)
	# Ground-level service covers and road-edge paint.
	for side in [-1,1]:
		for i in range(-4,5):
			if abs(i)<2: continue
			_stripe(i*11.4,4.49*side,1.23,.38,STEEL,0,.012)
			for j in range(6):
				_stripe(i*11.4+j*.18-.45,4.49*side,.088,.286,DARK,0,.018)
	for p in [[-28,-28],[17,32],[24,-2],[40,27],[-52,2],[-28,25]]:
		_geo_add("disc",Vector3(p[0],.009,p[1]),Vector3(.93,.009,.93),STEEL)
		_geo_add("disc",Vector3(p[0],.019,p[1]),Vector3(.79,.01,.79),PINE)
		for k in range(-2,3):
			_stripe(p[0]+k*.12,p[1],.057,.49,STEEL,0,.031)

# The lifts lead to separate basement floors, outside ground-level navigation.
func annex(data,index,center):
	var color=data[6]
	var entry=data[4]
	_place(entry.x,entry.z,0 if data[5]==1 else 180)
	_b(0,1.62,.22,3.4,3.24,.46,INK)
	for s in [-1,1]:
		_b(s*.67,1.36,.48,1.29,2.68,.11,PINE)
		_lit(s*1.43,1.42,.49,.063,2.78,.06,color)
		_b(s*.72,1.39,.55,.83,.44,.085,DARK)
		_lit(s*.72,1.38,.6,.54,.064,.03,color)
	_tag("%d号梯    /    "%(index+1)+data[0],0,2.97,.49,.303,MILK)
	_lit(0,.06,1.15,2.75,.04,.09,color)
	_place(center.x,center.z)
	_root.origin.y=center.y
	_b(0,-.14,0,11,.27,10,"32495b")
	_b(0,4.55,0,11,.28,10,PINE)
	_rect(0,0,11,10,.28,false,4.41)
	_rect(0,0,11,10,.25,false,-.25)
	for s in [-1,1]:
		_b(s*5.14,2.2,0,.3,4.4,10,INK)
		_rect(s*5.14,0,.3,10,4.4,false)
		_b(0,2.2,4.68*s,10.3,4.4,.36,DARK)
		_rect(0,4.68*s,10.3,.36,4.4,false)
		_lit(0,3.85,s*4.45,10,.06,.04,color)
		_lit(s*2.15,4.37,0,.38,.075,7.5,MILK)
		_lit(s*3.9,.012,0,.05,.02,8.6,color)
		for j in 5:
			var z=(j-2)*1.65
			_b(4.77*s,1.94,z,.38,3.84,1.54,PINE)
			_b(4.54*s,1.91,z,.12,3.11,1.29,INK)
			if index==1:
				for k in 12:
					_b(4.4*s,.64+k*.229,z,.22,.17,1.16,STEEL)
					_lit(4.28*s,.63+k*.229,z-.35,.03,.04,.22,MINT if k%4 else SUN)
			elif index>=3:
				for k in 4:
					_b(4.41*s,.6+k*.73,z,.41,.1,1.29,STEEL)
					for n in 3:
						_b(4.41*s,.78+k*.73,z+(n-1)*.4,.37,.25,.34,SUN if index==3 else [SEA,RED,SKY][n])
			else:
				_b(4.44*s,2.09,z,.16,1.67,1.07,[SEA,ORANGE,GLASS,STEEL,RED][j])
				for k in 3:_lit(4.34*s,1.7+k*.22,z,.04,.058,.78-.12*k,MILK)
	for j in range(-4,5):
		_b(j,.005,0,.017,.01,9,STEEL)
		_b(0,.005,j,10,.01,.017,STEEL)
	_b(0,1.67,4.36,3.55,3.34,.21,INK)
	_tag("返回地面",0,2.61,4.23,.42,color,180)
	for s in [-1,1]:_lit(s*1.55,1.52,4.21,.08,3.03,.06,color)
	_tag("%d号梯   /   "%(index+1)+data[0],0,3.02,-4.45,.59,color)
	_b(0,1.61,-4.39,8.02,1.54,.16,INK)
	for n in 33:
		var h=.28+1.01*absf(sin(n*.53+index)*cos(n*.27))
		_lit((n-16)*.22,1.62,-4.26,.119,h,.12,color)
	var lamp=OmniLight3D.new()
	lamp.position=center+Vector3.UP*3.2
	lamp.light_color=Color(color).lerp(Color.WHITE,.65)
	lamp.light_energy=3.4
	lamp.omni_range=9.
	add_child(lamp)
	_place(0,0)
	_finish()

# Openings use the same extents for render geometry, projectiles and navigation.
func _side_gate(s,side,f,h,tint,accent,spec):
	var x=s*(side-.14)
	var gap=1.76
	var entry=_root*Vector3(s*side,0,0)
	entrances.append(entry)
	districts.back().doors.append(entry)
	for j in [-1,1]:
		var z=j*(gap+f)*.5
		_solid(x,z,.28,f-gap,h,tint)
		_b(x,.49,z,.36,.98,f-gap,PINE)
		_b(x,1.61,j*gap,.58,3.22,.18,DARK)
		_lit(x+s*.302,1.64,j*gap,.04,3.15,.072,accent)
		_lit(x-s*.302,1.64,j*gap,.04,3.15,.072,MINT)
		_stripe(x,1.5*j,3.5,.09,accent,0,.078)
	_b(x,1.63+h*.5,0,.28,h-3.26,2.*gap,tint)
	_rect(x,0,.28,2.*gap,h-3.26,false,3.26)
	_b(x+.53*s,3.39,0,1.23,.26,4.14,INK)
	_lit(x+1.154*s,3.41,0,.045,.085,4.,accent)
	_b(x+.59*s,4.02,0,.23,.91,4.01,DARK)
	_tag(spec[0]+"   /   侧门",x+.735*s,4.02,0,.53,MILK,90*s)
	_b(x-.36*s,3.65,0,.19,.52,3.45,INK)
	_tag("侧门出口",x-.48*s,3.65,0,.31,MINT,-90*s)
	for j in 4:
		for a in [-1,1]:
			_stripe(x-s*(1.4-.51*j),a*.31,.17,.75,MINT,a*s*33,.085)

func _archive():
	_place(-44,-41)
	_room(15.,8.,6.8,"b07c5b",-1.15,"archive")
	for j in [-1,1]:
		for i in 4:
			_b(j*(7.3-i*.27),2.25,4.19,.14,4.48,.43,"d5ab78")
		_b(5.65*j,4.95,4.52,3.6,2.13,.64,"9c5b3a")
		_b(5.65*j,4.95,4.89,3.4,1.9,.17,GLASS)
		for i in 5:_b(j*5.65+(i-2)*.65,4.93,5.02,.081,2.04,.22,MILK)
	_b(0,6.36,4.16,15.43,.39,1.3,"edd1a3")
	_b(0,5.1,4.38,8.5,2.6,1.17,"283f4a")
	_tag("西区档案馆",.72,5.39,5.02,.87,MILK)
	_tag("12   ·   金湾影像资料库",.72,4.62,5.02,.29,SUN)
	_tube(Vector3(-2.73,5.1,5.),Vector3(-2.73,5.1,5.19),.88,MILK,"disc")
	for j in 5:
		var a=j*TAU/5.
		var p=Vector3(-2.73+.51*sin(a),5.1+.51*cos(a),5.19)
		_tube(p,p+Vector3.BACK*.04,.19,INK,"disc")
	_b(0,3.63,4.68,14.89,.43,2.34,INK)
	_lit(0,3.65,5.86,14.77,.08,.05,SUN)
	for i in 24:_lit((i-11.5)*.59,3.42,5.71,.13,.09,.11,MILK)
	for i in range(3):
		_b(-1.15,6.97+i*.14,3.,6.-i*.72,.15,1.55,MILK)
	for s in [-1,1]:
		_rect(7.04*s,0,.4,6.68,3.48)
		_b(7.14*s,1.76,0,.24,3.41,6.68,"764831")
		for i in 5:
			var y=.46+i*.58
			_b(6.98*s,y-.26,0,.27,.08,6.36,"c2966f")
			for j in range(14):
				var z=(j-6.5)*.44
				_b(7.*s,y,z,.24,.41,.4,["ca9557","717865","9e6446","b8a083"][(j+2*i)%4])
				_b(6.87*s,y+.03,z,.023,.094,.25,MILK)
	for j in [-1,1]:
		var x=3.38*j
		_tube(Vector3(x,3.95,-.22),Vector3(x,3.37,-.22),.036,INK)
		_post(x,-.22,3.13,3.45,.38,DARK)
		_lit(x,3.11,-.22,.56,.06,.56,"ffca76")

func _island(style,accent):
	# Furniture stays away from door lines and the rear row of search points.
	if style=="cafe":
		_solid(0,-4.,4.04,1.12,1.03,"a06845")
		_b(0,1.04,-4.,4.19,.13,1.22,"ffdcaa")
		for n in 21:_b((n-10)*.19,.55,-3.42,.11,.82,.06,"764632")
		_lit(0,.94,-3.39,3.99,.058,.044,"ffbc69")
		# Espresso machine, two group heads and two cups.
		_rect(-.84,-4.10,1.78,.86,.89,true,1.03)
		_b(-.84,1.49,-4.21,1.77,.78,.52,INK)
		_b(-.84,1.77,-3.95,1.78,.38,.64,"d17046")
		_b(-.84,1.16,-3.91,1.76,.1,.73,STEEL)
		for x in [-1.27,-.41]:
			_post(x,-3.79,1.5,1.62,.15,STEEL)
			_post(x,-3.78,1.21,1.41,.13,MILK)
			_tube(Vector3(x,1.54,-3.68),Vector3(x+.19,1.54,-3.49),.044,INK)
			for j in [-1,0,1]:_lit(x+.13*j,1.8,-3.619,.067,.067,.019,MILK if j else MINT)
		_b(1.03,1.78,-4.54,1.75,.08,.33,"e2ab70")
		for n in 6:
			var x=.39+n*.26
			_post(x,-4.44,1.82,2.09,.102,MILK if n%2 else "cb8054")
			_post(x,-4.44,2.09,2.13,.11,INK)
		for n in 3:
			var x=.51+n*.52
			_post(x,-3.96,1.1,1.48,.184,"713e2b")
			_post(x,-3.96,1.21,1.39,.187,"ffdda5")
			_post(x,-3.96,1.48,1.53,.194,STEEL)
		for x in [-4.55,4.55]:
			_solid(x,.12,2.46,1.02,.84,"905336")
			_b(x,.89,.12,2.58,.14,1.13,"efbb80")
			for j in [-1,1]:
				_post(x+j*.68,.12,.96,1.24,.12,MILK)
				_post(x+j*.68,.12,1.24,1.27,.123,"4d2d26")
				_b(x+j*.68,1.11,.12,.26,.09,.26,"a85831")
			_post(x,-.08,3.29,4.,.023,DARK)
			_post(x,-.08,3.03,3.32,.37,"bc7047")
			_lit(x,3.01,-.08,.5,.04,.5,"ffe098")
		return
	if style=="screen":
		for x in [-4.5,4.5]:
			_rect(x,.2,3.1,1.04,1.26)
			for i in 3:
				var u=x+(i-1)*1.03
				_b(u,.36,.15,.91,.55,.87,INK)
				_b(u,.66,.11,.87,.18,.78,"bb495b")
				_b(u,.91,.56,.9,.76,.21,"932738",Basis(Vector3.RIGHT,.13))
				for j in [-1,1]:_b(u+j*.459,.72,.14,.084,.28,.82,"623041")
				_lit(u,.29,.595,.4,.05,.03,"ffb154")
		return
	if style=="02":
		for j in [-1,1]:
			var x=j*4.6
			_rect(x,.42,3.,1.06,2.22)
			for s in [-1,1]:_b(x+s*1.45,1.12,.42,.098,2.25,1.05,DARK)
			for i in 3:
				_b(x,.14+i*.84,.42,3.02,.11,1.08,STEEL)
				for k in [-1,0,1]:
					var y=.5+i*.84
					_b(x+k*.9,y,.42,.81,.59,.88,["b17850","ce9856","dca767"][i])
					_b(x+k*.9,y,.42,.15,.6,.9,MILK)
					_b(x+k*.9-.21,y,.873,.19,.11,.018,INK)
		return
	if style=="media":
		_solid(-2.8,.18,5.7,1.14,1.02,INK)
		_b(-2.8,1.06,.18,5.93,.14,1.24,STONE)
		for i in range(19):_b(-5.5+.3*i,.51,.78,.18,.84,.12,"90442e")
		_b(-2.8,.56,.89,3.38,.76,.11,DARK)
		_tag("金湾新闻    ·    直播",-2.8,.56,.96,.29,MILK)
		for x in [-4.4,-1.2]:
			_b(x,1.16,.19,.84,.08,.51,STEEL)
			_b(x,1.45,.33,.85,.56,.064,PINE,Basis(Vector3.RIGHT,-.22))
		return
	_solid(-1.63,.41,.23,2.65,2.52,STEEL)
	_b(-1.63,2.55,.41,.29,.09,2.69,accent)
	for s in [-1,1]:
		_b(-1.63+s*.127,1.56,.37,.062,1.37,1.87,INK)
		_b(-1.63+s*.167,1.57,.37,.04,1.15,1.7,GLASS)
		for n in 5:_lit(-1.63+s*.19,1.27+n*.14,.25+.09*n,.02,.039,1.25-.18*n,accent)
	var desk=3.65 if style=="04" else 6.5
	_solid(desk,.15,3.28,.73,1.08,PINE)
	for i in 3:
		var x=desk+i-1
		_rect(x,.15,.93,.16,.69,true,1.08)
		_b(x,1.47,.15,.91,.64,.12,INK)
		_lit(x,1.47,.23,.79,.52,.04,GLASS)
		for j in 5:
			var bar=.08+.23*absf(sin(i+1.3*j))
			_lit(x-.28+.14*j,1.27+bar*.5,.26,.10,bar,.02,accent)

func _dressing(style,side,f,door,spec):
	var stripe=spec[2]
	# Entry lighting, paired ceiling rails and room-specific finishes.
	for sign_x in [-1,1]:
		var x=door+sign_x*1.63
		_stripe(x,f-1.05,.075,2.18,stripe,0,.086)
		_b(x,3.85,0,.13,.13,2*f-.68,INK)
		_lit(x,3.762,0,.075,.035,2*f-.94,stripe)
		for k in 4:
			_stripe(door+sign_x*(1.21-.1*k),f-.8-k*.24,.42,.082,stripe,24*sign_x,.087)
		var ex=sign_x*(side-.53)
		for k in [-1,1]:
			_b(ex,1.97,(f-.49)*k,.26,3.9,.23,DARK)
			_lit(ex-sign_x*.141,2.56,(f-.49)*k,.04,1.87,.08,stripe)
	if style in ["post","media"]:
		var left=style=="post"
		for k in range(17):
			var x=(k-8)*.44
			var high=.14+.62*absf(sin(k*1.32))
			_b(x-4.,1.67,f-.31,.39,2.43,.05,"2d5567")
			_lit(x-4.,1.5+high*.5,f-.358,.22,high,.044,stripe)
		# The rear monitor wall sits above the containers, clear of eye level.
		for j in [-1,1]:
			for k in 3:
				var x=j*(6.45+k*1.88)
				_b(x,3.13,-f+.421,1.84,1.17,.13,INK)
				_lit(x,3.13,-f+.497,1.72,1.05,.043,"254664" if left else "6c3d5a")
				for l in 5:
					var v=.29+.32*cos(x+l)
					_lit(x+(l-2)*.264,3.+v*.5,-f+.533,.166,v+.08,.02,stripe if l<4 else MILK)
		# Facade fins run along the second floor. Entry code faces the road.
		for j in [-1,1]:
			for k in 8:
				_b(j*(7.96+.47*k),2.12,f+.2,.124,4.15,.35,PINE)
			for k in range(3):
				_lit(j*(8.72+k*.47),2.12,f+.39,.061,3.43,.044,stripe)
		_b(4.,4.10,f+2.29,5.51,.82,.36,INK)
		_tag("10   /   剪辑大厅" if left else "11   /   直播大厅",4.,4.10,f+2.5,.47,stripe)
	elif style=="screen":
		for s in [-1,1]:
			var x=s*6.7
			_b(x,2.15,f-.32,6.75,2.97,.09,INK)
			_lit(x,2.17,f-.38,6.44,2.61,.035,"463454")
			_tag("夏日胶片展映" if s==1 else "金湾放映室",x,2.27,f-.422,.47,MILK,180)
			for i in range(14):
				for y in [1.17,3.19]:_lit(x-2.93+i*.45,y,f-.405,.21,.13,.02,stripe)
			for k in range(7):
				_b(x+s*(3.51+.16*k),1.93,f-.48,.18,3.56,.22+.09*(k%2),"842f50" if k%2 else "ae4763")
	elif style=="cafe":
		for i in range(12):
			var x=-side+.46
			_b(x,1.9,(i-5.5)*.53,.2,3.74,.47,"976041")
		for j in [-1,1]:
			var z=j*1.34
			_b(-side+.632,2.13,z,.12,1.95,2.4,MILK)
			_b(-side+.71,2.13,z,.055,1.81,2.24,DARK)
			_tag("意式浓缩" if j==1 else "鲜奶拿铁",-side+.76,2.73,z,.26,stripe,90)
			for n in range(4):
				_b(-side+.764,2.35-n*.256,z-.19,.04,.043,1.13-.1*n,MILK)
				_b(-side+.764,2.35-n*.256,z+.64,.04,.079,.23,stripe)
	elif style in ["03","06"]:
		for i in range(11):
			var x=side-.412
			_b(x,2.,(i-5)*.46,.21,3.78,.43,"234450" if i%2 else "356076")
			var size=.4+1.72*absf(cos(i*1.81))
			_lit(x-.118,1.9,(i-5)*.46,.04,size,.15,stripe)
	if style in ["02","03","04","05","06","07"]:
		for j in [-1,1]:
			var x=j*(side-.9)
			_b(x,3.1,f+.32,.63,5.92,.45,INK)
			_lit(x,3.04,f+.57,.115,5.64,.05,stripe)
			_b(x*.79,3.81,f+.61,.61,.46,.42,DARK)
			_lit(x*.79,3.77,f+.847,.41,.23,.04,MILK)
		for j in range(-2,3):
			_b(j*1.31,3.78,-f+.76,1.08,.17,.45,INK)
			_lit(j*1.31,3.67,-f+.76,.9,.043,.34,stripe)
		if style=="04":
			for i in range(15):
				var z=(i-7)*.38
				_lit(side-.48,2.23,z,.04,2.84,.37,"347e70" if i%3 else "479987")
	if style=="archive":
		_stripe(door,.98,2.82,3.81,"803828",0,.079)
		for j in [-1,1]:_stripe(door+j*1.28,.98,.045,3.78,SUN,0,.09)
