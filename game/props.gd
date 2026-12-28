extends Node3D
## Instanced TV station field equipment. Shapes are batched by finish and reused by
## every prop with the same paint scheme. No nodes or tweens are active per frame.
const INK := Color("#152735")
const RUBBER := Color("#18222a")
const RIM := Color("#405564")
const METAL := Color("#a8bec1")
const WHITE := Color("#edf7e9")
const GOLD := Color("#ffbf36")
const BRASS := Color("#b46c21")
const FROST := Color("#fff3bc")
const LAMP := Color("#85fff2")
const PAINT := [Color("#238a8a"), Color("#e66829"), Color("#357eba"), Color("#ecac2c")]
const OPAQUE := 0
const LIT := 1
const SHINY := 2
const PANE := 3
const PEARL := 4
var _library := {}
var _finishes := {}
var _layers := {}
var _next_case := 0

func make(kind: String) -> Node3D:
	var key := kind
	if kind == "case":
		key = "case" + str(_next_case)
		_next_case = (_next_case + 1) % PAINT.size()
	if not _library.has(key):
		_layers.clear()
		match kind:
			"case": _case(PAINT[int(key.substr(4))])
			"vault": _vault()
			"radio","dispatch": _terminal(kind,false)
			"bag": _pack()
			"bubble": _bubble()
			_: _furniture(kind,false)
		_library[key] = _build()
	var obj := MeshInstance3D.new()
	obj.name = kind
	obj.mesh = _library[key]
	if kind=="case":
		if not _library.has(key+"lid"):
			_layers.clear()
			_case_lid(PAINT[int(key.substr(4))])
			_library[key+"lid"]=_build()
		var joint=Node3D.new()
		joint.name="Lid"
		obj.add_child(joint)
		joint.position=Vector3(0,.585,-.388)
		var lid=MeshInstance3D.new()
		joint.add_child(lid)
		lid.mesh=_library[key+"lid"]
		lid.position=-joint.position
	if kind not in ["case","vault","bag","bubble","radio"]:
		if not _library.has(key+"lid"):
			_layers.clear()
			if kind=="dispatch":_terminal(kind,true)
			else:_furniture(kind,true)
			_library[key+"lid"]=_build()
		var door=Node3D.new()
		door.name="Lid"
		obj.add_child(door)
		door.position=Vector3(-.54,0,.43)
		if kind=="pc":door.position=Vector3(-.299,0,.37)
		if kind in ["brief","makeup"]:door.position=Vector3(0,.225,-.343)
		if kind in ["cash","film","dispatch"]:door.position=Vector3.ZERO
		var panel=MeshInstance3D.new()
		door.add_child(panel)
		panel.mesh=_library[key+"lid"]
		panel.position=-door.position
	if kind == "bubble":
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

func _finish(mode: int) -> Material:
	if _finishes.has(mode):
		return _finishes[mode]
	var finish:Material
	if mode == PANE or mode == PEARL:
		var sm := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode blend_mix, cull_back, unshaded, shadows_disabled;
uniform bool soap = false;
void fragment(){
	float v = clamp(dot(NORMAL,VIEW),0.,1.);
	float edge = pow(1.-v, 2.65);
	if (soap) {
		float a = (v*1.8 + NORMAL.y + sin(TIME*1.7)*0.42);
		vec3 rainbow = 0.57 + .4*cos(vec3(.46,2.15,4.82) + a*3.55);
		float gleam = smoothstep(.93,.98,dot(NORMAL,normalize(vec3(-.44,.64,.58))));
		float tiny = smoothstep(.964,.996,dot(NORMAL,normalize(vec3(.32,-.65,.55))));
		float band = smoothstep(.35,.82,abs(NORMAL.y));
		ALBEDO = mix(vec3(.38,.94,.99),rainbow,.67)+vec3(gleam+tiny+edge*.72);
		ALPHA = clamp(.45 + .52*edge + gleam + tiny + .23*band,0.,1.);
	} else {
		float stripe = smoothstep(.915,.994,cos(NORMAL.x*6.+VERTEX.y*.63));
		float shimmer = pow(clamp(.5+.5*sin(TIME*1.55+VERTEX.y*4.),0.,1.),5.);
		ALBEDO = mix(vec3(1.,.055,.035),vec3(1.,.55,.35),edge+stripe*.6);
		ALPHA = .063 + edge*.37 + stripe*.095 + shimmer*.04;
	}
}"""
		sm.shader = shader
		sm.set_shader_parameter("soap",mode == PEARL)
		finish = sm
	else:
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.58
		if mode == LIT:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.emission_enabled = true
			material.emission = Color.WHITE
			material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			material.emission_energy_multiplier = 0.65
		elif mode == SHINY:
			material.metallic = 0.46
			material.roughness = 0.23
		finish = material
	_finishes[mode] = finish
	return finish

func _build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for m in _layers:
		var data:SurfaceTool = _layers[m]
		data.set_material(_finish(m))
		data.index()
		data.commit(mesh)
	_layers.clear()
	return mesh

func _surface(mode:int) -> SurfaceTool:
	if not _layers.has(mode):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_layers[mode] = st
	return _layers[mode]

func _face(st:SurfaceTool, points:PackedVector3Array, normal:Vector3, color:Color) -> void:
	st.set_color(color)
	st.set_normal(normal)
	var reverse := (points[1]-points[0]).cross(points[2]-points[0]).dot(normal)>0
	for i in range(1,points.size()-1):
		st.add_vertex(points[0])
		st.add_vertex(points[i+1 if reverse else i])
		st.add_vertex(points[i if reverse else i+1])

func _slab(c:Vector3, dims:Vector3, tint:Color, mode:int=OPAQUE, corner:float=0., rot:Basis=Basis.IDENTITY) -> void:
	var ext := dims*.5
	var a := ext.x
	var b := ext.z
	var k := clampf(corner,0.,minf(a,b)*.98)
	var poly : Array[Vector2]
	if k>0:
		poly = [Vector2(a,b-k),Vector2(a-k,b),Vector2(-a+k,b),Vector2(-a,b-k),Vector2(-a,-b+k),Vector2(-a+k,-b),Vector2(a-k,-b),Vector2(a,-b+k)]
	else:
		poly = [Vector2(a,b),Vector2(-a,b),Vector2(-a,-b),Vector2(a,-b)]
	var h := PackedVector3Array()
	var l := PackedVector3Array()
	for p in poly:
		h.append(c+rot*Vector3(p.x,ext.y,p.y))
		l.append(c+rot*Vector3(p.x,-ext.y,p.y))
	var st := _surface(mode)
	_face(st,h,rot.y,tint)
	_face(st,l,-rot.y,tint)
	for i in poly.size():
		var j := (i+1)%poly.size()
		var d := h[j]-h[i]
		_face(st,[l[i],l[j],h[j],h[i]],rot.y.cross(d).normalized(),tint)

func _round(c:Vector3,r:float,h:float,tint:Color,mode:int=OPAQUE,n:int=20,rot:Basis=Basis.IDENTITY,top:float=-1.) -> void:
	var high := PackedVector3Array()
	var low := PackedVector3Array()
	var rim := top if top>0. else r
	for i in n:
		var angle := TAU*i/n
		var dir := Vector3(cos(angle),0,sin(angle))
		high.append(c+rot*(dir*rim+Vector3.UP*h*.5))
		low.append(c+rot*(dir*r+Vector3.DOWN*h*.5))
	var st := _surface(mode)
	if mode!=PANE:
		_face(st,high,rot.y,tint)
		_face(st,low,-rot.y,tint)
	for i in n:
		var j := (i+1)%n
		var norm := (high[i]-low[i]).cross(low[j]-low[i]).normalized()
		_face(st,[low[i],low[j],high[j],high[i]],norm,tint)

func _bubble() -> void:
	var st := _surface(PEARL)
	var orb := SphereMesh.new()
	orb.radial_segments=24
	orb.rings=12
	orb.radius=.19
	orb.height=.38
	st.append_from(orb,0,Transform3D.IDENTITY)

func _case(paint:Color) -> void:
	# Weather-sealed trunk, wraparound LED, reinforced stackable corners.
	_slab(Vector3(0,.085,0),Vector3(1.2,.094,.799),RUBBER,OPAQUE,.073)
	_slab(Vector3(0,.324,0),Vector3(1.159,.402,.756),paint,OPAQUE,.077)
	_slab(Vector3(0,.536,0),Vector3(1.205,.054,.8),RIM,OPAQUE,.072)
	_slab(Vector3(0,.578,0),Vector3(1.168,.031,.784),LAMP,LIT,.068)
	_slab(Vector3(0,.6,0),Vector3(1.10,.016,.68),INK,OPAQUE,.058)
	_slab(Vector3(0,.613,0),Vector3(.93,.014,.51),LAMP,LIT,.052)
	for s in [-1,1]:
		var sign_f:=float(s)
		for j in [-1,1]:
			var jf:=float(j)
			_slab(Vector3(.525*jf,.052,.315*sign_f),Vector3(.145,.104,.17),INK,OPAQUE,.04)
			_slab(Vector3(.522*jf,.326,.318*sign_f),Vector3(.156,.462,.16),RIM,OPAQUE,.058)
			# Two folding buckles.
			_slab(Vector3(.327*jf,.553,.407*sign_f),Vector3(.105,.258,.042),INK,OPAQUE,.012)
			_slab(Vector3(.327*jf,.568,.435*sign_f),Vector3(.081,.127,.024),METAL)
			_slab(Vector3(.327*jf,.524,.45*sign_f),Vector3(.064,.035,.012),FROST)
		_slab(Vector3(0,.321,.385*sign_f),Vector3(.440,.241,.032),INK,OPAQUE,.015)
		for i in 7:
			var sz:float=[.038,.085,.126,.070,.145,.090,.039][i]
			_slab(Vector3((i-3)*.046,.325,.404*sign_f),Vector3(.025,sz,.011),LAMP,LIT)
		# End caps carry inset hand grips and caution strips.
		_slab(Vector3(.588*sign_f,.354,0),Vector3(.036,.217,.392),INK,OPAQUE,.016)
		_slab(Vector3(.61*sign_f,.397,0),Vector3(.052,.06,.34),METAL,OPAQUE,.018)
		for i in 5:
			_slab(Vector3(.615*sign_f,.28,(i-2)*.047),Vector3(.014,.041,.026),GOLD,OPAQUE,0.,Basis(Vector3.RIGHT,.46))

func _case_lid(paint:Color) -> void:
	_slab(Vector3(0,.61,0),Vector3(1.2,.04,.8),INK,OPAQUE,.07)
	_slab(Vector3(0,.70,0),Vector3(1.175,.15,.78),paint,OPAQUE,.07)
	_slab(Vector3(0,.783,0),Vector3(1.19,.041,.79),METAL,OPAQUE,.072)
	_slab(Vector3(0,.811,0),Vector3(1.06,.027,.674),RIM,OPAQUE,.09)
	_slab(Vector3(0,.829,0),Vector3(.86,.017,.51),INK,OPAQUE,.062)
	for s in [-1,1]:
		var sign_f:=float(s)
		for j in [-1,1]:
			var jf:=float(j)
			_slab(Vector3(.523*jf,.716,.322*sign_f),Vector3(.162,.204,.17),INK,OPAQUE,.057)
			_slab(Vector3(.51*jf,.826,.30*sign_f),Vector3(.143,.038,.151),WHITE,OPAQUE,.044)
		for i in 3:
			_slab(Vector3(.30*sign_f,.843,(i-1)*.077),Vector3(.13,.016,.044),GOLD,OPAQUE,0.,Basis(Vector3.UP,.36))
	# Raised top handle bridges two feet.
	for s in [-1,1]:
		_slab(Vector3(.15*s,.855,0),Vector3(.065,.062,.126),paint,OPAQUE,.014)
	_slab(Vector3(0,.879,0),Vector3(.294,.043,.098),METAL,OPAQUE,.018)
	_slab(Vector3(0,.883,0),Vector3(.207,.058,.101),RUBBER,OPAQUE,.021)


func _pack() -> void:
	var cloth := Color("#4d695b")
	var pouch := Color("#b3622f")
	var khaki := Color("#a4a282")
	var dark := Color("#253936")
	var badge := Color("#ffe48e")
	# Soft overloaded expedition pack, carried by a folding handle.
	_slab(Vector3(0,.062,0),Vector3(.713,.124,.52),RUBBER,OPAQUE,.116)
	_slab(Vector3(0,.326,0),Vector3(.738,.46,.54),cloth,OPAQUE,.114)
	_slab(Vector3(0,.558,0),Vector3(.692,.111,.496),dark,OPAQUE,.097)
	_slab(Vector3(0,.657,0),Vector3(.664,.142,.492),cloth,OPAQUE,.104)
	_slab(Vector3(0,.724,0),Vector3(.55,.055,.403),khaki,OPAQUE,.068)
	for i in [-1,1]:
		var side:=float(i)
		_slab(Vector3(.133*side,.772,0),Vector3(.049,.116,.10),dark,OPAQUE,.011)
		_slab(Vector3(.193*side,.643,0),Vector3(.078,.214,.516),dark,OPAQUE,.02)
		_slab(Vector3(.19*side,.758,0),Vector3(.074,.025,.397),dark)
		_slab(Vector3(0,.291,.279*side),Vector3(.487,.31,.107),pouch,OPAQUE,.046)
		_slab(Vector3(0,.435,.292*side),Vector3(.51,.086,.113),khaki,OPAQUE,.032)
		_slab(Vector3(0,.564,.27*side),Vector3(.24,.042,.02),badge,LIT)
		for j in [-1,1]:
			var pos := float(j)*.193
			_slab(Vector3(pos,.30,.345*side),Vector3(.061,.344,.023),dark)
			_slab(Vector3(pos,.371,.367*side),Vector3(.085,.103,.023),METAL)
			_slab(Vector3(pos,.371,.384*side),Vector3(.054,.045,.017),dark)
		_slab(Vector3(.377*side,.225,0),Vector3(.17,.329,.316),khaki,OPAQUE,.048)
		_slab(Vector3(.377*side,.284,0),Vector3(.183,.063,.32),dark,OPAQUE,.046)
		_round(Vector3(.374*side,.44,0),.077,.124,METAL,OPAQUE,12)
		_round(Vector3(.374*side,.512,0),.067,.045,GOLD,OPAQUE,12)
		_slab(Vector3(.369*side,.435,.119),Vector3(.121,.15,.06),GOLD,OPAQUE,.019)
	_slab(Vector3(0,.837,0),Vector3(.298,.054,.111),RUBBER,OPAQUE,.027)

func _vault() -> void:
	var red := Color("#a1262d")
	var red_lit := Color("#ff4436")
	var amber := Color("#ffb125")
	var shadow := Color("#492819")
	# Broadcast plinth finished in black enamel, red glass and brass.
	_round(Vector3(0,.081,0),.85,.162,INK,OPAQUE,32,Basis.IDENTITY,.812)
	_round(Vector3(0,.168,0),.817,.034,red_lit,LIT,32)
	_round(Vector3(0,.238,0),.815,.105,RUBBER,OPAQUE,32,Basis.IDENTITY,.72)
	_round(Vector3(0,.433,0),.713,.29,red,OPAQUE,32)
	for i in 16:
		var a:=TAU*i/16.
		var rot := Basis(Vector3.UP,a)
		_slab(rot*Vector3(0,.429,.713),Vector3(.146,.09,.016),INK,OPAQUE,.005,rot)
		_slab(rot*Vector3(0,.43,.726),Vector3(.099,.029,.009),red_lit,LIT,0.,rot)
	_round(Vector3(0,.566,0),.714,.134,INK,OPAQUE,32,Basis.IDENTITY,.819)
	_round(Vector3(0,.637,0),.824,.043,GOLD,SHINY,32)
	_round(Vector3(0,.678,0),.792,.045,red_lit,LIT,32)
	_round(Vector3(0,.71,0),.769,.038,shadow,OPAQUE,32)
	_round(Vector3(0,1.455,0),.75,1.474,WHITE,PANE,48)
	for i in 4:
		var a:=TAU*(i+.5)/4.
		var rot := Basis(Vector3.UP,a)
		_slab(rot*Vector3(0,1.457,.739),Vector3(.061,1.49,.067),INK,OPAQUE,.018,rot)
		_slab(rot*Vector3(0,1.457,.771),Vector3(.018,1.441,.014),red_lit,LIT,0.,rot)
	_round(Vector3(0,2.192,0),.759,.023,GOLD,SHINY,32)
	_round(Vector3(0,2.219,0),.803,.043,red_lit,LIT,32)
	_round(Vector3(0,2.303,0),.821,.136,RUBBER,OPAQUE,32,Basis.IDENTITY,.65)
	_round(Vector3(0,2.382,0),.656,.024,amber,LIT,32)
	_round(Vector3(0,2.41,0),.51,.068,red,OPAQUE,32,Basis.IDENTITY,.37)
	# Velvet base below a freestanding, ribbed ribbon microphone.
	_round(Vector3(0,.739,0),.57,.018,GOLD,SHINY,32)
	_round(Vector3(0,.772,0),.555,.048,red,OPAQUE,32,Basis.IDENTITY,.526)
	_round(Vector3(0,.805,0),.30,.03,FROST,LIT,28)
	_round(Vector3(0,.86,0),.26,.092,GOLD,SHINY,28,Basis.IDENTITY,.145)
	_round(Vector3(0,1.045,0),.067,.295,BRASS,SHINY,16)
	_round(Vector3(0,1.015,0),.052,.143,FROST,SHINY,16)
	_round(Vector3(0,1.147,0),.092,.05,amber,LIT,16)
	_slab(Vector3(0,1.225,0),Vector3(.552,.064,.09),GOLD,SHINY,.028)
	_slab(Vector3(0,1.62,0),Vector3(.416,.542,.291),shadow,OPAQUE,.094)
	_slab(Vector3(0,1.885,0),Vector3(.45,.091,.325),GOLD,SHINY,.09)
	_slab(Vector3(0,1.941,0),Vector3(.365,.043,.271),FROST,SHINY,.083)
	_slab(Vector3(0,1.364,0),Vector3(.45,.077,.325),GOLD,SHINY,.09)
	for i in 6:
		_slab(Vector3(0,1.439+i*.068,0),Vector3(.444,.035,.331),GOLD,SHINY,.087)
	for i in [-1,1]:
		var f:=float(i)
		_slab(Vector3(0,1.612,f*.164),Vector3(.046,.455,.037),GOLD,SHINY,.014)
		_slab(Vector3(0,1.620,f*.189),Vector3(.063,.064,.017),FROST,LIT,0.,Basis(Vector3.FORWARD,PI*.25))
		_slab(Vector3(f*.286,1.43,0),Vector3(.058,.467,.091),GOLD,SHINY,.018)
		var axis := Basis(Vector3.FORWARD,PI*.5)
		_round(Vector3(f*.257,1.629,0),.077,.116,BRASS,SHINY,18,axis)
		_round(Vector3(f*.318,1.629,0),.087,.039,amber,LIT,18,axis)
		_round(Vector3(f*.347,1.629,0),.061,.042,GOLD,SHINY,18,axis)

func _furniture(kind,front):
	if kind=="cash":
		if front:
			_slab(Vector3(0,.147,.35),Vector3(1.01,.189,.18),RIM,OPAQUE,.034)
			_slab(Vector3(0,.147,.455),Vector3(.32,.057,.044),GOLD)
			for i in 5:_slab(Vector3(i*.18-.36,.191,.113),Vector3(.155,.062,.34),METAL)
		else:
			_slab(Vector3(0,.166,0),Vector3(1.1,.302,.795),INK,OPAQUE,.06)
			_slab(Vector3(0,.406,0),Vector3(1.06,.204,.728),WHITE,OPAQUE,.049)
			_slab(Vector3(0,.613,-.18),Vector3(.17,.36,.13),RIM)
			_slab(Vector3(0,.824,-.14),Vector3(.89,.485,.115),INK,OPAQUE,.043)
			_slab(Vector3(0,.824,-.06),Vector3(.785,.39,.05),Color("116053"))
			for i in 3:_slab(Vector3(.13,.91-.073*i,-.026),Vector3(.39-.078*i,.032,.03),LAMP,LIT)
			for i in 6:
				for j in 3:_slab(Vector3(.118*i-.291,.52,j*.09+.075),Vector3(.09,.042,.062),RIM if i<5 else GOLD)
		return
	if kind=="film":
		if not front:
			_slab(Vector3(0,.518,0),Vector3(1.19,1.03,.79),Color("884833"),OPAQUE,.053)
		for j in 3:
			if front!=(j==1):continue
			var y=.198+j*.317
			_slab(Vector3(0,y,.322),Vector3(1.11,.267,.24),BRASS,OPAQUE,.032)
			_slab(Vector3(0,y,.458),Vector3(.44,.16,.04),FROST)
			_slab(Vector3(0,y,.488),Vector3(.27,.043,.036),INK)
			for s in [-1,1]:_slab(Vector3(s*.424,y,.469),Vector3(.162,.054,.08),GOLD)
		return
	if kind=="audio":
		if not front:
			_slab(Vector3(0,.54,0),Vector3(1.13,1.08,.76),INK,OPAQUE,.036)
			for i in 4:_slab(Vector3(0,.166+i*.24,.39),Vector3(.94,.11,.05),RIM)
		else:
			_slab(Vector3(0,.533,.423),Vector3(1.1,1.02,.064),RIM,OPAQUE,.046)
			for k in 3:
				_slab(Vector3(0,.203+k*.332,.465),Vector3(1.,.267,.04),INK)
				for i in 4:
					_round(Vector3(-.379+.124*i,.206+k*.332,.50),.045,.067,METAL,OPAQUE,14,Basis(Vector3.RIGHT,PI/2))
				for i in 6:
					_slab(Vector3(.12+.052*i,.216+k*.332,.495),Vector3(.033,.076+(i+k)%3*.035,.029),GOLD if i>=4 else LAMP,LIT)
		return
	if kind=="cooler":
		if not front:
			_slab(Vector3(0,1.05,-.067),Vector3(1.109,2.09,.788),Color("a12938"),OPAQUE,.049)
			_slab(Vector3(0,1.04,.33),Vector3(.94,1.91,.061),INK)
			for j in 5:
				_slab(Vector3(0,.216+.346*j,.39),Vector3(.92,.027,.1),WHITE)
				for k in 5:_round(Vector3(-.347+.169*k,.36+.346*j,.388),.062,.223,[GOLD,LAMP,PAINT[1],WHITE,PAINT[2]][(k+j)%5])
		else:
			_slab(Vector3(0,1.024,.488),Vector3(1.,1.86,.031),Color("69aebb59"),PANE)
			for s in [-1,1]:_slab(Vector3(s*.487,1.05,.501),Vector3(.085,2.,.091),WHITE)
			_slab(Vector3(0,1.928,.51),Vector3(1.03,.269,.071),Color("e1504f"))
			_slab(Vector3(0,1.935,.56),Vector3(.658,.071,.047),FROST,LIT)
			_slab(Vector3(.33,1.14,.578),Vector3(.068,.524,.072),WHITE)
		return
	if kind=="makeup":
		if front:
			_slab(Vector3(0,.33,0),Vector3(1.12,.21,.68),Color("c85c85"),OPAQUE,.073)
			for j in [-1,1]:_slab(Vector3(.294*j,.31,.361),Vector3(.104,.13,.043),GOLD)
			_slab(Vector3(0,.208,0),Vector3(.85,.03,.57),METAL)
			_slab(Vector3(0,.48,0),Vector3(.49,.092,.12),GOLD,OPAQUE,.034)
		else:
			_slab(Vector3(0,.116,0),Vector3(1.12,.221,.68),Color("933b69"),OPAQUE,.059)
			for j in 5:_round(Vector3(.17*j-.36,.201,.035),.075,.089,PAINT[j%4])
		return
	if kind=="brief":
		if front:
			_slab(Vector3(0,.303,0),Vector3(1.21,.148,.7),Color("985932"),OPAQUE,.07)
			_slab(Vector3(0,.373,0),Vector3(1.13,.025,.61),Color("c77d44"),OPAQUE,.05)
			for s in [-1,1]:
				_slab(Vector3(.364*s,.31,0),Vector3(.09,.174,.722),BRASS)
				_slab(Vector3(.364*s,.244,.369),Vector3(.17,.14,.042),GOLD)
		else:
			_slab(Vector3(0,.122,0),Vector3(1.21,.22,.7),Color("6b3c30"),OPAQUE,.062)
			_slab(Vector3(0,.226,0),Vector3(1.05,.019,.59),INK)
			_slab(Vector3(0,.13,.437),Vector3(.41,.067,.079),INK)
			for s in [-1,1]:_slab(Vector3(s*.184,.13,.395),Vector3(.061,.075,.129),GOLD)
		return
	var h={"locker":2.17,"pc":.76,"strong":1.24,"server":2.24}[kind]
	var w=.6 if kind=="pc" else 1.09
	var z=.37 if kind=="pc" else .43
	var tint={"locker":Color("317e88"),"pc":Color("e6e5d8"),"strong":Color("42516a"),"server":RIM}[kind]
	if not front:
		_slab(Vector3(0,h*.5,-.07),Vector3(w,h,2*z-.16),tint,OPAQUE,.046)
		_slab(Vector3(0,h*.5,z-.127),Vector3(w-.1,h-.14,.05),RUBBER)
		for s in [-1,1]:
			_slab(Vector3(s*(w*.5-.034),h*.5,z-.05),Vector3(.063,h,.156),METAL)
		for j in (3 if kind=="locker" else 2):
			_slab(Vector3(0,.079+j*h*.37,z-.06),Vector3(w-.11,.04,.14),RIM)
		if kind in ["pc","server"]:
			for j in (10 if kind=="server" else 2):
				var y=.193+.196*j
				_slab(Vector3(0,y,z-.068),Vector3(w-.2,.137,.076),INK)
				for k in 4:_slab(Vector3(-w*.26+k*.074,y,z-.022),Vector3(.04,.033,.03),LAMP if k%2 else GOLD,LIT)
		return
	_slab(Vector3(0,h*.5,z+.01),Vector3(w-.041,h-.07,.065),tint,OPAQUE,.029)
	_slab(Vector3(0,h*.5,z-.036),Vector3(w-.127,h-.18,.023),INK)
	if kind=="server":
		for j in 10:
			var y=.206+j*.202
			_slab(Vector3(0,y,z+.06),Vector3(.94,.174,.043),INK)
			for k in 9:_slab(Vector3(-.374+k*.068,y,z+.091),Vector3(.04,.101,.03),RIM)
			for k in 2:_slab(Vector3(.302+.084*k,y,z+.098),Vector3(.04,.045,.023),LAMP if j%3 else GOLD,LIT)
		_slab(Vector3(0,2.15,z+.06),Vector3(.82,.038,.04),LAMP,LIT)
	if kind=="locker":
		for j in 5:_slab(Vector3(0,1.59+.07*j,z+.052),Vector3(.63,.034,.05),INK)
		_slab(Vector3(-.17,1.39,z+.066),Vector3(.47,.17,.024),WHITE)
		_slab(Vector3(-.18,1.39,z+.083),Vector3(.34,.044,.02),RIM)
		_slab(Vector3(.343,1.1,z+.107),Vector3(.075,.384,.13),GOLD)
		_slab(Vector3(0,.27,z+.054),Vector3(.72,.08,.035),LAMP,LIT)
	if kind=="strong":
		_slab(Vector3(0,.62,z+.063),Vector3(.92,1.04,.059),INK)
		_slab(Vector3(0,.62,z+.098),Vector3(.84,.953,.036),RIM)
		for j in 3:
			var rot=Basis(Vector3.BACK,j*PI/3)
			_slab(Vector3(-.098,.64,z+.177),Vector3(.49,.044,.056),GOLD,OPAQUE,.01,rot)
		_round(Vector3(-.098,.64,z+.194),.097,.097,BRASS,SHINY,20,Basis(Vector3.RIGHT,PI/2))
		_slab(Vector3(.259,.85,z+.134),Vector3(.21,.27,.057),INK)
		for j in 3:
			for i in 3:_slab(Vector3(.2+.061*i,.78+.067*j,z+.171),Vector3(.032,.04,.027),LAMP,LIT)
	if kind=="pc":
		for j in 2:
			var y=.216+j*.3
			for r in [.141,.124,.062]:
				_round(Vector3(0,y,z+.073-.19*r),r,.033,LAMP if r>.14 else (INK if r>.1 else RIM),LIT if r>.14 else OPAQUE,22,Basis(Vector3.RIGHT,PI/2))
		_slab(Vector3(0,.693,z+.062),Vector3(.401,.035,.027),INK)
		_slab(Vector3(.174,.694,z+.084),Vector3(.049,.028,.01),PAINT[1],LIT)

func _terminal(kind,front):
	var accent=LAMP if kind=="radio" else GOLD
	var paint=Color("248881") if kind=="radio" else Color("bd6b25")
	var turn=Basis(Vector3.RIGHT,PI*.5)
	if front:
		_slab(Vector3(0,.83,.194),Vector3(1.01,.54,.08),paint,OPAQUE,.035)
		_slab(Vector3(0,.82,.247),Vector3(.72,.26,.03),INK,OPAQUE,.04)
		for i in 5:
			_slab(Vector3((i-2)*.128,.82,.279),Vector3(.07,.095,.027),accent,LIT,.017)
		_slab(Vector3(0,.69,-.065),Vector3(.98,.043,.53),METAL)
		return
	_slab(Vector3(0,1.28,0),Vector3(1.18,1.9,.29),INK,OPAQUE,.08)
	_slab(Vector3(0,2.04,.16),Vector3(1.16,.36,.078),RUBBER,OPAQUE,.042)
	_slab(Vector3(0,1.49,.157),Vector3(1.01,.63,.078),paint,OPAQUE,.056)
	_slab(Vector3(0,1.49,.211),Vector3(.902,.52,.034),INK,OPAQUE,.055)
	for s in [-1,1]:
		_slab(Vector3(s*.557,1.12,.16),Vector3(.046,1.38,.055),accent,LIT)
		_slab(Vector3(s*.457,.438,.16),Vector3(.156,.05,.051),accent,LIT)
		for y in [.523,1.833]:
			_round(Vector3(s*.47,y,.192),.028,.028,METAL,OPAQUE,12,turn)
	for n in 13:
		var h=.065+.304*absf(sin(n*1.64+.27))*absf(cos((n-6)*.22))
		_slab(Vector3(-.38+n*.063,1.49,.238),Vector3(.042,h,.025),accent if n%4 else WHITE,LIT)
	if kind=="radio":
		for n in range(6):_slab(Vector3(-.211,.648+.074*n,.155),Vector3(.485,.025,.051),RIM)
		for r in [.202,.146,.103]:
			_round(Vector3(.26,.835,.315-r*.67),r,.076,WHITE if r>.18 else (INK if r>.13 else paint),OPAQUE,24,turn)
		_slab(Vector3(.261,.891,.311),Vector3(.028,.078,.016),accent,LIT)
	else:
		_slab(Vector3(0,.822,.151),Vector3(1.06,.604,.028),RUBBER)
	_slab(Vector3(0,1.138,.149),Vector3(1.055,.04,.063),METAL)
