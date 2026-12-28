extends Node3D
## Milk frog. Origin at the soles, forward -Z. Geometries and materials are
## shared across actors. The hands are continuous bend shapes, not rigid props.

const SUNNY := Color("#ffd459")
const CREAM := Color("#ffe2ab")
const PALM := Color("#70532d")
const TIPS := Color("#493621")
const PIVOT := Vector3(0,0.614,0)
const SHOULDER := Vector3(0.244,1.336,-0.067)
const ANKLE := Vector3(0,0.128,0.004)
const HIP := Vector3(0.194,0.595,0.011)
const LABELS := ["#2ddac2","#ff725e","#b699ff","#acd943","#55b7ff","#ff9ddd"]
const BAGS := ["#10545d","#803536","#4d3b7c","#436037","#194a79","#903d69"]
# Profile keys run from pelvis to crown: Y, lateral radius, depth, centre Z.
const OUTLINE := [
	Vector4(.486,.001,.002,.019), Vector4(.497,.113,.134,.019),
	Vector4(.531,.231,.247,.018), Vector4(.618,.359,.381,.008),
	Vector4(.739,.452,.472,-.004), Vector4(.879,.486,.513,-.005),
	Vector4(1.020,.464,.485,.002), Vector4(1.182,.419,.423,.015),
	Vector4(1.328,.355,.350,.013), Vector4(1.449,.288,.287,-.010),
	Vector4(1.555,.241,.245,-.063), Vector4(1.613,.230,.237,-.102),
	Vector4(1.674,.223,.234,-.126), Vector4(1.725,.211,.224,-.130),
	Vector4(1.782,.196,.205,-.125), Vector4(1.841,.157,.164,-.121),
	Vector4(1.882,.096,.105,-.119), Vector4(1.899,.038,.040,-.119),
	Vector4(1.902,.001,.002,-.119)
]

static var _geometries: Dictionary = {}
static var _materials: Dictionary = {}

class Surface:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func ring_indices(start:int, rows:int, cols:int) -> void:
		for y in range(rows - 1):
			for x in range(cols):
				var a := start + y * cols + x
				var b := start + y * cols + (x+1) % cols
				i.append(a)
				i.append(b)
				i.append(b+cols)
				i.append(a)
				i.append(b+cols)
				i.append(a+cols)

	func add(v:Vector3, normal:Vector3, col:Color) -> void:
		p.append(v)
		n.append(normal.normalized())
		c.append(col)

	func arrays(shape := false) -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = n
		if not shape:
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_INDEX] = i
		return a

	func finish() -> ArrayMesh:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
		return m

	# Soft ovoid with optional orientation and shading gradient.
	func egg(pos:Vector3, radius:Vector3, color:Color, cols:=16, rows:=10, axis:=Basis.IDENTITY, shade:=0.1) -> void:
		var start := p.size()
		for j in range(rows+1):
			var a := lerpf(-1.568,1.568,j/float(rows))
			var tint := color.darkened(shade * (1.0 - sin(a))*.5)
			for h in range(cols):
				var t := TAU * h / cols
				var radial := Vector3(cos(a)*sin(t),sin(a),-cos(a)*cos(t))
				add(pos+axis*(radial*radius),axis*(radial/radius),tint)
		ring_indices(start,rows+1,cols)

	# Ring sweep with parallel-transport framing. Vary the radius smoothly;
	# normal slope is estimated in arc-length space along the curve.
	func tube(knots:Array, colors:Array, cols:=10, steps:=2, scale2:=1.0, across:=Vector3.RIGHT) -> void:
		var start := p.size()
		var path: Array[Vector3] = []
		var widths: Array[float] = []
		var shades: Array[Color] = []
		var rows := (knots.size()-1)*steps+1
		for j in range(rows):
			var idx := mini(j/steps,knots.size()-2)
			var a := j/float(steps)-idx
			var lo:Vector4 = knots[maxi(idx-1,0)]
			var k:Vector4 = knots[idx]
			var h:Vector4 = knots[idx+1]
			var hi:Vector4 = knots[mini(idx+2,knots.size()-1)]
			var m := k + 0.5*a*((h-lo) + a*((lo*2-k*5+h*4-hi)+a*(k*3-lo-h*3+hi)))
			path.append(Vector3(m.x,m.y,m.z))
			widths.append(maxf(.00025,m.w))
			if colors.size()==1:
				shades.append(colors[0])
			else:
				shades.append(colors[idx].lerp(colors[idx+1],a))
		var u := across
		for j in range(rows):
			var l := maxi(0,j-1)
			var r := mini(rows-1,j+1)
			var dist := path[r]-path[l]
			var tangent := dist.normalized()
			var slope := (widths[r]-widths[l])/maxf(.0001,dist.length())
			if absf(u.dot(tangent))>.984:
				u = Vector3.UP if absf(tangent.y)<.8 else Vector3.FORWARD
			u = (u-tangent*u.dot(tangent)).normalized()
			var v := u.cross(tangent)
			for h in range(cols):
				var a := TAU*h/cols
				var dir := u*cos(a)+v*(sin(a)*scale2)
				var nv := u*cos(a)+v*(sin(a)/scale2)-tangent*slope
				add(path[j]+dir*widths[j],nv,shades[j].darkened(.075*maxf(-dir.y,0)))
		ring_indices(start,rows,cols)

	# Rounded, bevelled rectangle, depth along Z. A single strip includes
	# the front, four edges, and the hidden back face of each pocket.
	func pad(center:Vector3, size:Vector3, corner:float, color:Color, bevel:=.009, axis:=Basis.IDENTITY) -> void:
		var start := p.size()
		var b := minf(minf(bevel,corner*.90),size.z*.49)
		var corner_x := size.x*.5-corner
		var corner_y := size.y*.5-corner
		var count := 4
		for j in range(8):
			var a := [-PI/2,-PI/2,-PI/4,0.,0.,PI/4,PI/2,PI/2][j] as float
			var z := (size.z*.5-b)*(-1 if j<4 else 1) + sin(a)*b
			var radius := corner-b*(1.0-cos(a))
			var col := color.darkened(.1*(1.0-sin(a)))
			for q in range(4):
				var corner_pos := Vector3(corner_x*(1 if q==0 or q==3 else -1),corner_y*(-1 if q<2 else 1),0)
				for t in range(count):
					var theta := -PI/2*(q + t/float(count-1))
					var d := Vector3(cos(theta),sin(theta),0)
					var v := (corner_pos+d*radius)*(.001 if j==0 or j==7 else 1.)
					v.z = z
					add(center+axis*v,axis*(d*cos(a)+Vector3.BACK*sin(a)),col)
		ring_indices(start,8,count*4)

static func _material(id:String) -> Material:
	if _materials.has(id): return _materials[id]
	if id=="skin" or id=="gear" or id=="eye":
		# Soft-key wrap with a warm shadow floor. Keeping the dark pupil and
		# cream bib out of clipping is important in the sunlit studio foyer.
		var shader:Shader
		if not _materials.has("_lit"):
			shader=Shader.new()
			shader.code="""
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
uniform float gloss = 0.0;
uniform float skin = 1.0;
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 base = COLOR.rgb;
	float hemisphere = smoothstep(-0.8, 0.9, dot(n, vec3(-0.52,0.81,0.28)));
	float rim = pow(max(0.0, 1.0 - dot(n,VIEW)),3.8);
	vec3 bounce = mix(vec3(0.66,0.60,0.53), vec3(0.837,0.807,0.789), hemisphere);
	bounce = mix(vec3(0.59 + 0.22 * hemisphere),bounce,skin);
	ALBEDO = base * 0.11;
	EMISSION = base * mix(bounce,vec3(1.22,1.05,0.98),0.41) * 1.085 + rim * 0.032 * base;
}
void light() {
	float power=max(LIGHT_COLOR.r,max(LIGHT_COLOR.g,LIGHT_COLOR.b));
	vec3 key = LIGHT_COLOR/(power+1.5);
	float soft = pow(clamp((dot(NORMAL, LIGHT)+0.36)/1.36,0.0,1.0),1.45);
	DIFFUSE_LIGHT += key * soft * 0.337 * ATTENUATION;
	float spec = pow(max(dot(NORMAL, normalize(LIGHT+VIEW)),0.0), 22.0 + gloss*64.0);
	SPECULAR_LIGHT += key * (0.007 + gloss * 0.045) * spec * ATTENUATION;
}
"""
			_materials["_lit"]=shader
		var wrap := ShaderMaterial.new()
		wrap.shader=_materials["_lit"]
		wrap.set_shader_parameter("gloss",.70 if id=="eye" else (.17 if id=="gear" else .0))
		wrap.set_shader_parameter("skin",1. if id=="skin" else .0)
		_materials[id]=wrap
		return wrap
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[id]=mat
	return mat

func _part(where: Node3D, model:Mesh, id:="skin", at:=Vector3.ZERO, label:="Part") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=model
	instance.material_override=_material(id)
	instance.position=at
	if _lobby or id=="glint" or id=="eye":
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.add_child(instance)
	return instance

func _joint(where:Node3D, at:Vector3, label:String) -> Node3D:
	var n := Node3D.new()
	n.name=label
	n.position=at
	where.add_child(n)
	return n

static func _slice(index:int, t:float) -> Vector4:
	var a:Vector4=OUTLINE[maxi(index-1,0)]
	var b:Vector4=OUTLINE[index]
	var c:Vector4=OUTLINE[index+1]
	var d:Vector4=OUTLINE[mini(index+2,OUTLINE.size()-1)]
	return b+.5*t*((c-a)+t*((a*2-b*5+c*4-d)+t*(b*3-a-c*3+d)))

static func _profile(y:float) -> Vector4:
	var index := 0
	while index<OUTLINE.size()-2 and y>OUTLINE[index+1].x:
		index+=1
	var lo := 0.
	var hi := 1.
	for _it in 10:
		var t := .5*(lo+hi)
		if _slice(index,t).x<y: lo=t
		else: hi=t
	return _slice(index,.5*(lo+hi))

static func _at(p:Vector4, angle:float) -> Vector3:
	return Vector3(p.y*sin(angle),p.x,p.w-p.z*cos(angle))

static func _normal(p:Vector4, dp:Vector4, a:float) -> Vector3:
	var across := Vector3(p.y*cos(a),0,p.z*sin(a))
	var upward := Vector3(dp.y*sin(a),dp.x,dp.w-dp.z*cos(a))
	return upward.cross(across).normalized()

static func _skin() -> ArrayMesh:
	if _geometries.has("skin"):return _geometries.skin
	var geo := Surface.new()
	var count := 64
	var rows := 5*(OUTLINE.size()-1)+1
	for j in rows:
		var k := mini(j/5,OUTLINE.size()-2)
		var t := j*.2-k
		var p := _slice(k,t)
		var dp := _slice(k,t+.01)-_slice(k,t-.01)
		for x in count:
			var a := TAU*x/count
			var v := _at(p,a)
			var normal := _normal(p,dp,a)
			var co := SUNNY.lerp(Color("#ffda60"),smoothstep(1.08,1.94,v.y)*.55)
			co=co.lerp(Color("#e49431"),maxf(smoothstep(.90,.49,v.y),-normal.y*.42))
			# Contact tone under arms and neck, baked for any light rig.
			var occlusion := smoothstep(.12,.01,absf(v.y-1.05)) * smoothstep(.18,.03,absf(absf(v.x)-.37))
			co=co.darkened(occlusion*.075)
			geo.add(v,normal,co)
	geo.ring_indices(0,rows,count)
	# Cream belly inlay, draped over the pear-shaped surface with a smooth edge.
	var ring_size := 68
	var n_rings := 18
	var start := geo.p.size()
	for j in n_rings:
		var f := lerpf(.003,1.,j/float(n_rings-1))
		for k in ring_size:
			var a := -TAU*k/ring_size
			var h := .990 + .314*f*sin(a)
			var longitude := 1.115*f*cos(a)
			var prof := _profile(h)
			var n := _normal(prof,_profile(h+.002)-_profile(h-.002),longitude)
			var co := CREAM.lerp(Color("#f5c086"),smoothstep(.92,.63,h)*.60)
			geo.add(_at(prof,longitude)+n*.0028,n,co)
	geo.ring_indices(start,n_rings,ring_size)
	_geometries.skin=geo.finish()
	return _geometries.skin


static func _eyes() -> void:
	if _geometries.has("iris"): return
	var geo := Surface.new()
	geo.egg(Vector3(0,0,.013),Vector3(.061,.058,.052),Color("#ffc44f"),22,14)
	geo.egg(Vector3.ZERO,Vector3(.060,.058,.052),Color("#d1ef96"),22,14)
	_geometries.orbit=geo.finish()
	geo = Surface.new()
	geo.egg(Vector3(0,0,-.024),Vector3(.055,.052,.039),Color("#489351"),22,14)
	geo.egg(Vector3(0,0,-.032),Vector3(.049,.048,.035),Color("#84c971"),22,14)
	geo.egg(Vector3(0,0,-.051),Vector3(.032,.033,.020),Color("#090e09"),22,14)
	_geometries.iris=geo.finish()
	geo=Surface.new()
	geo.egg(Vector3(.012,.015,-.069),Vector3(.004,.0045,.003),Color("#fffbe8"),12,8)
	geo.egg(Vector3(-.013,-.005,-.070),Vector3(.0025,.0025,.002),Color("#dfeeda"),8,6)
	_geometries.spark=geo.finish()

static func _mouth(step:int) -> ArrayMesh:
	var key := "mouth%d"%step
	if _geometries.has(key):return _geometries[key]
	var geo := Surface.new()
	var f := step/8.
	var extent := .085+.063*f
	var dh := .0046+.081*f
	var sides := 52
	var levels := 18
	for j in levels+1:
		var r := j/float(levels)
		for x in sides+1:
			var u := lerpf(-.999,.999,x/float(sides))
			var xx := extent*u
			var yy := 1.674-.047*f+(.046*f+.002)*u*u + (r*2-1)*dh*sqrt(1-u*u)
			var p := _profile(yy)
			var zz := p.w-p.z*sqrt(1-pow(xx/p.y,2))-.0022
			var col := Color("#321521")
			if f>.20:
				col=col.lerp(Color("#f18767"),smoothstep(.067,-.06,r-.365+u*u*.53))
				if f>.46:
					var tooth_band=smoothstep(.61,.70,r+.078*u*u)*(1.-smoothstep(.895,.97,r))
					var tooth_edges=1.-smoothstep(.78,.94,absf(u))
					var enamel=Color("#fffcde").lerp(Color("#cca88a"),pow(absf(cos(u*PI*4.)),18.)*.39)
					col=col.lerp(enamel,tooth_band*tooth_edges)
			geo.add(Vector3(xx,yy,zz),Vector3(xx*2.,0,-1),col)
	for j in levels:
		for x in sides:
			var a := j*(sides+1)+x
			geo.i.append_array(PackedInt32Array([a,a+1,a+sides+2,a,a+sides+2,a+sides+1]))
	_geometries[key]=geo.finish()
	return _geometries[key]

static func _leg() -> ArrayMesh:
	if _geometries.has("leg"):return _geometries.leg
	var g := Surface.new()
	g.tube([Vector4(.009,.721,.021,.008),Vector4(.008,.651,.011,.119),
		Vector4(.013,.551,-.008,.159),Vector4(.022,.460,-.028,.147),
		Vector4(.034,.344,-.027,.121),Vector4(.033,.254,-.007,.094),
		Vector4(.028,.165,.003,.051),Vector4(.024,.109,.001,.051),
		Vector4(.025,.065,0,.014)],
		[Color("#ed9b35"),Color("#f5ad40"),Color("#f1a335"),Color("#f9b840"),
		SUNNY,Color("#fbb94b"),Color("#c68439"),Color("#a66330"),Color("#99672a")],18,3,1.03)
	_geometries.leg=g.finish()
	return _geometries.leg

static func _foot() -> ArrayMesh:
	if _geometries.has("foot"):return _geometries.foot
	var g := Surface.new()
	var base := Color("#88632e")
	g.tube([Vector4(0,.074,.091,.002),Vector4(0,.069,.070,.057),Vector4(0,.074,.017,.083),
		Vector4(0,.069,-.051,.094),Vector4(0,.061,-.107,.111),Vector4(0,.055,-.162,.092),
		Vector4(0,.053,-.185,.046),Vector4(0,.053,-.19,.003)],
		[base,base,Color("#ac783b"),Color("#916530"),base,base,base,base],18,2,.535)
	for t in [-1.,0.,1.]:
		var span:float=t*.074
		var reach:float = -.260+.024*absf(t)+.010*t
		g.tube([Vector4(span*.68,.065,-.079,.015),Vector4(span*.79,.054,-.119,.043),
			Vector4(span*.92,.048,-.175,.046),Vector4(span,.040,reach+.027,.038),
			Vector4(span,.036,reach+.006,.021),Vector4(span,.034,reach,.002)],
			[base,base,Color("#825e36"),Color("#634722"),Color("#493422"),Color("#473327")],12,2,.935)
	_geometries.foot=g.finish()
	return _geometries.foot

static func _arm_shape(pose:int) -> Surface:
	var g := Surface.new()
	var knots := [
		Vector4(.183,1.413,-.033,.024), Vector4(.236,1.363,-.037,.103),
		Vector4(.304,1.265,-.041,.127), Vector4(.366,1.135,-.077,.126),
		Vector4(.38,1.068,-.148,.122), Vector4(.353,1.023,-.257,.119),
		Vector4(.306,.991,-.361,.101),Vector4(.256,.974,-.426,.081),
		Vector4(.217,.969,-.466,.077),Vector4(.181,.968,-.490,.067),
		Vector4(.147,.971,-.507,.043),Vector4(.125,.976,-.518,.003)
	]
	var palm := Vector3(.168,.966,-.493)
	var axis := Basis(Vector3.UP,-.45)
	if pose==1:
		# Open arm hangs by the hip, then swings out from the shoulder.
		knots=[
			Vector4(.200,1.413,-.029,.019),Vector4(.281,1.364,-.049,.104),
			Vector4(.370,1.282,-.049,.126),Vector4(.456,1.181,-.052,.128),
			Vector4(.520,1.065,-.059,.122),Vector4(.562,.956,-.081,.111),
			Vector4(.588,.852,-.120,.096),Vector4(.598,.789,-.158,.081),
			Vector4(.601,.745,-.187,.078),Vector4(.601,.711,-.215,.067),
			Vector4(.595,.683,-.236,.044),Vector4(.59,.662,-.261,.003)]
		palm=Vector3(.589,.705,-.224)
		axis=Basis(Vector3.RIGHT,.78)*Basis(Vector3.BACK,PI/2)*Basis(Vector3.RIGHT,.85)
	elif pose==2:
		knots=[
			Vector4(.183,1.413,-.033,.024),Vector4(.258,1.359,-.068,.107),
			Vector4(.338,1.330,-.180,.129),Vector4(.387,1.307,-.311,.125),
			Vector4(.393,1.318,-.430,.121),Vector4(.391,1.342,-.548,.108),
			Vector4(.381,1.365,-.638,.091),Vector4(.378,1.387,-.708,.078),
			Vector4(.377,1.409,-.759,.073),Vector4(.374,1.419,-.799,.065),
			Vector4(.373,1.426,-.835,.039),Vector4(.372,1.430,-.844,.002)]
		palm=Vector3(.368,1.413,-.787)
		axis=Basis(Vector3.RIGHT,.25)*Basis(Vector3.UP,-1.5)
	g.tube(knots,[SUNNY,SUNNY,SUNNY,SUNNY,SUNNY,SUNNY,Color("#fac450"),Color("#c89547"),
		Color("#9f6832"),PALM,PALM,PALM],16,3)
	g.egg(palm,Vector3(.076,.091,.048),PALM,14,10,axis)
	for j in range(4):
		var height:float=[.031,-.013,-.056,.065][j]
		var length:float=[.115,.121,.102,.073][j]
		var finger := []
		for a in range(6):
			var t:float=[0.,.24,.61,.84,.962,1.][a]
			var radius:float=[.011,.026,.025,.023,.013,.001][a]
			var spread := (.004-.003*j)*t
			var depth := -.019+.022*t*t
			if j==3:
				height=.052+sin(t*1.96)*.049
				spread=0.
				depth=-.010-.021*sin(t*2.)
			var at := palm+axis*Vector3(.001-t*length,height+spread,depth)
			finger.append(Vector4(at.x,at.y,at.z,radius))
		g.tube(finger,[PALM,PALM,PALM,PALM,TIPS,TIPS],10,2,1.,axis.y)
	return g

static func _arm() -> ArrayMesh:
	if _geometries.has("arm"):return _geometries.arm
	var g := _arm_shape(0)
	var m := ArrayMesh.new()
	m.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	m.add_blend_shape("Swing")
	m.add_blend_shape("Throw")
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,g.arrays(),[_arm_shape(1).arrays(true),_arm_shape(2).arrays(true)])
	_geometries.arm=m
	return m



static func _pack(variant:int) -> ArrayMesh:
	var key := "pack%d"%variant
	if _geometries.has(key):return _geometries[key]
	var g := Surface.new()
	var c := Color(LABELS[variant])
	var canvas := Color(BAGS[variant])
	var rubber := Color("#21373d")
	var light := Color("#faf2cf")
	var brass := Color("#ffc567")
	# Padded main compartment, edge binding, zipper track and back flap.
	g.pad(Vector3(0,0,-.053),Vector3(.533,.578,.148),.101,rubber,.055)
	g.pad(Vector3(0,.004,.019),Vector3(.525,.571,.187),.091,canvas,.059)
	g.pad(Vector3(0,.021,.091),Vector3(.465,.506,.07),.071,c.lerp(canvas,.50),.025)
	g.pad(Vector3(0,.016,.107),Vector3(.451,.482,.068),.066,rubber,.017)
	g.pad(Vector3(0,.013,.122),Vector3(.433,.459,.061),.059,canvas,.021)
	g.pad(Vector3(0,.139,.149),Vector3(.456,.179,.045),.052,c,.018)
	g.pad(Vector3(0,-.089,.154),Vector3(.363,.187,.063),.038,rubber,.024)
	g.pad(Vector3(0,-.093,.168),Vector3(.366,.172,.059),.035,canvas.lightened(.08),.021)
	# Stitched label with an audio waveform in enamel.
	g.pad(Vector3(0,-.091,.201),Vector3(.155,.106,.015),.029,c,.006)
	for j in 5:
		var ht:float=[.020,.044,.072,.033,.054][j]
		g.pad(Vector3((j-2)*.023,-.091,.211),Vector3(.013,ht,.007),.006,rubber,.002)
	for q in [-1.,1.]:
		var sign_x:float = q
		var x := sign_x*.138
		g.pad(Vector3(x,.126,.178),Vector3(.052,.204,.018),.013,rubber,.008)
		g.pad(Vector3(x,.084,.19),Vector3(.078,.075,.021),.016,light,.007)
		g.pad(Vector3(x,.084,.205),Vector3(.052,.048,.017),.010,rubber,.007)
		g.pad(Vector3(x,.083,.216),Vector3(.033,.018,.008),.007,brass,.002)
		g.pad(Vector3(.246*sign_x,-.100,.014),Vector3(.079,.244,.152),.031,rubber,.033)
		g.pad(Vector3(.248*sign_x,-.107,.019),Vector3(.092,.205,.157),.032,c.lerp(canvas,.75),.029)
		g.pad(Vector3(.250*sign_x,-.075,.019),Vector3(.103,.039,.170),.012,c,.01)
	g.pad(Vector3(-.193,-.035,.188),Vector3(.023,.064,.012),.009,brass,.005,Basis(Vector3.BACK,.23))
	g.pad(Vector3(.2,-.157,.161),Vector3(.052,.032,.018),.006,brass,.007)
	# Handle.
	g.tube([Vector4(-.087,.268,.005,.020),Vector4(-.084,.319,.005,.020),
		Vector4(-.062,.334,.005,.019),Vector4(0,.335,.005,.019),Vector4(.062,.334,.005,.019),
		Vector4(.084,.319,.005,.020),Vector4(.087,.268,.005,.020)],[rubber],10,2,1.)
	_geometries[key]=g.finish()
	return _geometries[key]

static func _straps(variant:int) -> ArrayMesh:
	var key := "straps%d"%variant
	if _geometries.has(key):return _geometries[key]
	var g := Surface.new()
	var c := Color(LABELS[variant])
	var canvas := Color(BAGS[variant])
	var bell := Color("#ffcb65")
	for q in [-1.,1.]:
		var s:float=q
		var path := [
			Vector4(.160*s,1.318,.315,.036),Vector4(.187*s,1.374,.257,.046),
			Vector4(.252*s,1.448,.142,.044),Vector4(.276*s,1.497,.005,.044),
			Vector4(.251*s,1.455,-.155,.045),Vector4(.213*s,1.416,-.235,.044),Vector4(.194*s,1.342,-.280,.047),
			Vector4(.198*s,1.247,-.349,.045),Vector4(.223*s,1.141,-.367,.041),
			Vector4(.312*s,1.001,-.349,.040),Vector4(.442*s,.941,-.227,.038),
			Vector4(.492*s,.898,-.02,.037),Vector4(.453*s,.880,.192,.038),
			Vector4(.342*s,.880,.340,.037),Vector4(.230*s,.891,.441,.037)]
		g.tube(path,[canvas,canvas,canvas,c,c,canvas,canvas,canvas,canvas,canvas,canvas,canvas,canvas,canvas,canvas],12,3,.54)
		var axis := Basis(Vector3.UP,-.42*s)*Basis(Vector3.RIGHT,.495)
		var pos := Vector3(.201*s,1.277,-.344)
		g.pad(pos,Vector3(.096,.063,.048),.017,bell,.01,axis)
		g.pad(pos+axis*Vector3(0,0,-.022),Vector3(.069,.029,.016),.009,canvas,.007,axis)
		g.pad(pos+axis*Vector3(0,.073,-.014),Vector3(.071,.041,.018),.009,c,.007,axis)
	_geometries[key]=g.finish()
	return _geometries[key]

static func _shadow() -> ArrayMesh:
	if _geometries.has("shadow"):return _geometries.shadow
	var g := Surface.new()
	for j in range(12):
		var t := lerpf(.002,1.,j/11.)
		for x in range(32):
			var a := TAU*x/32
			g.add(Vector3(cos(a)*t,0,-sin(a)*t),Vector3.UP,Color(.022,.041,.040,(1.-smoothstep(.07,1.,t))*.45))
	g.ring_indices(0,12,32)
	var m := StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	_materials["contact"]=m
	_geometries.shadow=g.finish()
	return _geometries.shadow

var royal=false
var visor:MeshInstance3D
func enrage():
	if visor!=null:visor.visible=true

func dress(role,abyss=false):
	var root=_torso.get_node("Skin")
	var suit=Surface.new()
	var ink=Color("142137")
	var gold=Color("ffb421")
	var dark=Color("101525")
	royal=role=="台长"
	if abyss:
		ink=Color("0a0c1a")
		gold=Color("ff2456") if royal else Color("825dff")
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.albedo_color=Color("252438" if royal else "667194")
		root.get_node("MilkFrog").material_override=mat
		var flare=Surface.new()
		for s in [-1.,1.]:
			flare.pad(Vector3(s*.125,1.78,-.399),Vector3(.19,.05,.04),.018,Color("ff2209"),.005,Basis(Vector3.BACK,s*.26))
		visor=_part(root,flare.finish(),"gear",Vector3.ZERO,"Rage")
		var fire=StandardMaterial3D.new()
		fire.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		fire.albedo_color=Color("ff2913")
		visor.material_override=fire
		visor.visible=false
	if role=="暴走":
		suit.pad(Vector3(0,1.83,-.31),Vector3(.46,.073,.09),.03,Color("ff3147"))
		suit.egg(Vector3(.23,1.82,-.21),Vector3(.1,.09,.06),Color("ff3448"))
	else:
		# Tailored shell follows the same pear profile as the animated torso.
		for j in 33:
			var h=lerpf(.64,1.48,j/32.)
			var p=_profile(h)
			for k in 48:
				var a=k*TAU/48.
				var v=_at(p,a)
				v.x*=1.052
				v.z*=1.054
				var co=ink
				if cos(a)>.0 and absf(sin(a))<(h-1.03)*1.11:
					co=Color("fff3d6") if absf(sin(a))>.105 else (gold if royal else Color("bc4350"))
				elif cos(a)>.0 and absf(sin(a))<(h-.9)*1.2:co=Color("334362")
				suit.add(v,Vector3(v.x,0,v.z),co)
		suit.ring_indices(0,33,48)
		for s in [-1.,1.]:
			if abyss:
				for k in 3:
					suit.pad(Vector3(s*(.27+.066*k),1.28+.048*k,0),Vector3(.14,.29,.68),.055,gold if k==1 else ink)
			var b=Basis(Vector3.UP,-s*.36)
			suit.pad(Vector3(.123*s,1.767,-.34),Vector3(.242,.155,.045),.049,gold if royal else dark,.009,b)
			suit.pad(Vector3(.123*s,1.767,-.354),Vector3(.225,.136,.049),.041,dark,.009,b)
			suit.pad(Vector3(.123*s,1.798,-.382),Vector3(.129,.013,.009),.005,gold if abyss else Color("77c5d3"),.003,b)
		suit.pad(Vector3(0,1.787,-.383),Vector3(.085,.029,.024),.009,gold)
		if royal:
			for k in 19:
				var a=(k-9)*.126
				var h=1.13+.2*absf(a)
				var v=_at(_profile(h),a)*Vector3(1.1,1.,1.1)
				suit.egg(v,Vector3(.046,.046,.046),gold,10,6)
			suit.egg(Vector3(0,1.066,-.554),Vector3(.091,.101,.035),gold)
			suit.egg(Vector3(0,1.07,-.58),Vector3(.046,.057,.022),Color("ff2145") if abyss else Color("23dfa2"))
	_part(root,suit.finish(),"gear",Vector3.ZERO,"Uniform")

var fever:=0.
var gun:Node3D
var tilt=0.0
var crouch=0.
var prone=0.
var lean=0.
var skid=0.
var air=false
var gap=0.0
var squash=0.0
var _tuck=0.0
var _bend=0.0
var _carry=0.0
var _rig: Node3D
var _torso: Node3D
var _pack_node: Node3D
var _shadow_node: MeshInstance3D
var _arms: Array[Node3D] = []
var _sleeves: Array[MeshInstance3D] = []
var _orbits: Array[Node3D] = []
var _irises: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _lip: MeshInstance3D
var _clock := .0
var _stride := .0
var _activity := .0
var _giggle := .0
var _hold := .0
var reload_phase=0.
var _reach=0.
var _lower=0.
var _fall := .0
var _throw_time := 1.
var _prev := ""
var _lip_step := 0
var _gaze := Vector2.ZERO
var _set := false
var _lobby := false
var _laugh_clock := 0.

func setup(variant_id:int) -> void:
	if _set:return
	_set=true
	_lobby=variant_id==6
	var idx := posmod(variant_id,6)
	_clock=idx*.663
	_stride=idx*.717
	_shadow_node=_part(self,_shadow(),"contact",Vector3(0,.012 if variant_id==6 else .029,0),"SoftContact")
	_shadow_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig=_joint(self,PIVOT,"Weight")
	_torso=_joint(_rig,Vector3.ZERO,"Torso")
	var origin := _joint(_torso,-PIVOT,"Skin")
	_part(origin,_skin(),"skin",Vector3.ZERO,"MilkFrog")
	_lip=_part(origin,_mouth(0),"skin",Vector3.ZERO,"Mouth")
	_pack_node=_part(origin,_pack(idx),"gear",Vector3(0,1.133,.478),"BroadcastPack")
	_pack_node.visible=not _lobby
	if not _lobby:_part(origin,_straps(idx),"gear",Vector3.ZERO,"Straps")
	_eyes()
	for k in 2:
		var side := _joint(origin,Vector3.ZERO,"Side%d"%k)
		var limb := _joint(_rig,-PIVOT,"Lower%d"%k)
		if k==1:
			side.scale.x=-1
			limb.scale.x=-1
		var base := _joint(side,Vector3(.123,1.772,-.249),"Eye")
		base.rotation.y=-.52
		_part(base,_geometries.orbit,"skin")
		var pupil := _joint(base,Vector3.ZERO,"Pupil")
		_part(pupil,_geometries.iris,"eye")
		_part(pupil,_geometries.spark,"glint")
		_orbits.append(base)
		_irises.append(pupil)
		var arm := _joint(side,SHOULDER,"Shoulder")
		_arms.append(arm)
		_sleeves.append(_part(arm,_arm(),"skin",-SHOULDER,"Forearm"))
		var leg := _joint(limb,HIP,"Hip")
		_legs.append(leg)
		_part(leg,_leg(),"skin",Vector3(0,-HIP.y,0),"Calf")
		var foot := _joint(leg,Vector3(.024,ANKLE.y-HIP.y,0),"Ankle")
		_feet.append(foot)
		_part(foot,_foot(),"skin",-ANKLE,"PaddedToes")
	animate(.0,.0,"idle")


func equip(view:Node3D):
	gun=view
	_arms[0].add_child(gun)
	gun.position=Vector3(.368,1.413,-.787)-SHOULDER+Vector3(.006,.124,-.003)
	_carry=1.

func animate(delta:float,speed:float,state:String,beat:float=-1.) -> void:
	if not _set:return
	var dt := minf(delta,.10)
	_clock+=dt
	var t := _clock
	var quick := clampf(speed/6.85,0,1)
	if state=="pulse" and _prev!="pulse":
		_throw_time=.0
	_throw_time+=dt
	var toss := smoothstep(0.,.10,_throw_time)*(1.-smoothstep(.12,.315,_throw_time))
	if state in ["laugh","celebrate"]:
		if _prev not in ["laugh","celebrate"]:_laugh_clock=.48
		_laugh_clock=beat if beat>=0. else _laugh_clock+dt
	if not _lobby and beat>=0.:_laugh_clock=beat
	_prev=state
	# Keep the weapon in the right hand as the support hand reaches in and seats the magazine.
	var cycle=reload_phase if state=="reload" else 0.
	var grip=smoothstep(.04,.21,cycle)*(1.-smoothstep(.72,.96,cycle))
	var dip=smoothstep(0.,.23,cycle)*(1.-smoothstep(.74,1.,cycle))
	_reach=lerpf(_reach,grip,1.-exp(-dt*28.))
	_lower=lerpf(_lower,dip,1.-exp(-dt*23.))
	_hold=move_toward(_hold,1. if state=="hold" else 0.,dt*5.2)
	_giggle=move_toward(_giggle,1. if state in ["laugh","celebrate"] else 0.,dt*6.)
	_fall=move_toward(_fall,1. if state in ["out","celebrate"] else 0.,dt*2.)
	_tuck=move_toward(_tuck,1. if air else 0.,dt*7.)
	_bend=move_toward(_bend,1. if state=="search" else 0.,dt*5.)
	_carry=move_toward(_carry,1. if gun and state not in ["laugh","hold","out","search"] else 0.,dt*7.5)
	if gun:
		gun.visible=_carry>.17
		gun.scale=Vector3.ONE*smoothstep(.13,.94,_carry)
	var flop := smoothstep(0.,.82,_fall)
	_activity=lerpf(_activity,pow(clampf((speed-.08)/6.17,0.,1.),.75)*(1-flop),1-exp(-dt*13))
	_activity*=1.-.42*skid
	_stride=fmod(_stride+dt*(1.75+quick*1.37)*TAU*(1.-.6*prone-.2*crouch),TAU)
	var swing := sin(_stride)
	var bob := (.5-.5*cos(2.*_stride))*_activity
	var breath := sin(t*2.44)
	# Three bursts, with space for the audible intakes of breath.
	var t0 := _laugh_clock
	var phrase := t0-.5
	if t0>=4.46:phrase=t0-4.46
	if t0>=8.1:phrase=t0-8.1
	if t0>=10.66:phrase=t0-10.66
	var inhale := 1.-smoothstep(.0,.34,phrase)
	var accent := sin(phrase*TAU*4.9+.53*sin(phrase*4.7))
	var chuckle := (.5+.5*accent)*(1.-inhale)
	var heave := _giggle*(.5+.5*sin(phrase*4.9-.9))
	var arch := _giggle*(.15+.14*inhale+.095*sin(phrase*4.9))*(1.-flop)
	var hop := sin(_fall*PI)
	var jiggle := _giggle*chuckle*(1.+.72*fever)
	var body_roll := swing*_activity*.085+sin(t0*6.9)*.066*_giggle+sin(t*3.1)*.009
	_rig.position=PIVOT+Vector3(-swing*_activity*.037,.042*bob+.009*breath+.027*jiggle+.105*hop-.039*flop,.12*flop-.065*heave)
	_rig.position.y-=.17*_bend+.11*squash
	_rig.position.y+=fever*.14*absf(sin(t*9.))
	_rig.rotation=Vector3((1.89 if _lobby else 1.565)*flop+.13*hop,0,.047*hop)
	_shadow_node.scale=Vector3(.686-.07*hop,1.,.575+.67*flop)
	_shadow_node.position.z=.55*flop
	_shadow_node.position.y=.028-gap if gun else .012
	_shadow_node.scale*=clampf(1.-gap*.18,.56,1.)
	_torso.rotation=Vector3(-.05*_hold-.137*_activity-.098*jiggle+arch+.043*toss-flop*.10-.27*_bend-.09*_tuck,
		.076*swing*_activity+.095*toss+sin(t*1.59)*.028,body_roll)
	_torso.scale=Vector3(1.+.010*breath+.037*jiggle,1.+.0055*breath-.036*jiggle,1.+.011*breath+.054*jiggle)
	if _lobby:
		_torso.rotation.y+=.63*flop
		_torso.rotation.x+=.11*flop
	_torso.scale.y-=.075*squash+.06*_bend
	_torso.rotation.z+=fever*.18*sin(t*12.)
	if gun and state!="out":
		_rig.position.y-=.31*crouch+.176*prone
		_rig.position.z+=.36*prone
		_rig.rotation.x+=-1.29*prone+.47*skid
		_torso.rotation.x+=-.21*crouch+.08*prone
		_torso.rotation.z-=lean*(.40+.08*crouch)
		_torso.position.x=lean*(.113+.08*prone)
		_torso.rotation.y-=.13*lean
		_rig.position.y-=.038*lean*lean
		_torso.scale.y-=.114*crouch
		_shadow_node.scale.z+=.37*prone
	_pack_node.rotation.x=-.335+.028*_activity*sin(2.*_stride+.19)
	_pack_node.position.y=1.133+.023*_activity*sin(2.*_stride-.13)
	var eye_blink := 1.-.964*pow(maxf(0.,cos(t*1.89+1.)),244.)
	var look := Vector2(.22*tanh(sin(t*1.46)*5.)+.053*cos(t*2.12),.037+.072*sin(t*1.28))
	_gaze=_gaze.lerp(look,1.-exp(-dt*4.6))
	var grin := maxf(_giggle,1.-smoothstep(3.12,3.48,beat)) if not _lobby and beat>=0. else _giggle
	var expression := roundi(8.*grin*(.60+.40*chuckle+.22*inhale)+2.*toss+3.*hop)
	expression=clampi(expression,0,8)
	if expression!=_lip_step:
		_lip_step=expression
		_lip.mesh=_mouth(expression)
	for k in 2:
		var side := 1. if k==0 else -1.
		var stride := swing*side
		var lift := maxf(0.,-cos(_stride)*side)
		var arm_swing := _activity*(1.-_hold)*(1.-_giggle)
		var elbow := arm_swing*(.99-.085*stride)
		var extend:float = _carry if k==0 else 0.
		if k==1:extend=lerpf(extend,.83,_reach)
		if _bend>0.:extend=lerpf(extend,.66+.18*sin(t*10.+k*PI),_bend)
		var fidget := _hold*.018*sin(t*26.+k)
		var relax:float=clampf(1.-_hold-_giggle-_bend,0.,1.)*(1.-extend)
		if _lobby:relax=0.
		_sleeves[k].set_blend_shape_value(0,relax)
		_sleeves[k].set_blend_shape_value(1,extend)
		_arms[k].rotation.x=(.05+.61*stride)*arm_swing*(1.-extend)+.088*jiggle+fidget+.06*_hold+.014*breath+.12*hop-.085*flop+.027*side*heave
		_arms[k].rotation.z=.022+.105*elbow-.017*_hold+.088*hop
		_arms[k].rotation.y=-(.021+.014*breath+.024*jiggle)+.08*flop+.04*heave
		if k==0:_arms[k].rotation.x+=_carry*(tilt-.125+.16*_activity+.10*toss)
		if k==0:
			_arms[k].rotation.x-=_lower*.28
			_arms[k].rotation.z-=_lower*.34
			_arms[k].rotation.y+=_lower*.27
		else:
			_arms[k].rotation.x-=_reach*(.27+.32*sin(cycle*PI))
			_arms[k].rotation.y+=_reach*.61
		_arms[k].rotation.x-=_bend*.68
		_arms[k].rotation.z+=_tuck*.22*(1.-extend)
		var stride_angle:float= -.70*stride*_activity*(1.-_tuck)+_tuck*(.27+side*.42)+.33*_bend
		var kick := flop*(.32+.23*side*sin(t*8.))+.26*hop*side
		if _lobby:kick=flop*(-.55+side*(.27+.18*sin(t0*9.)))+.24*hop*side
		_legs[k].rotation.x=stride_angle+kick
		_legs[k].rotation.z=.035*flop
		_legs[k].position.y=HIP.y-.009*breath-.080*bob+.075*lift*_activity+.14*_tuck+.105*_bend+.09*squash
		_feet[k].rotation=Vector3(-stride_angle*.91-.24*lift*_activity+.17*flop,-.163,.0)
		if gun and state!="out":
			_legs[k].rotation.x-=crouch*(.83+side*.07)+skid*.49
			_legs[k].rotation.z+=.52*crouch+.19*prone+.085*lean*side
			_legs[k].scale.y=1.-.22*crouch
			_feet[k].rotation.x+=.77*crouch
			_arms[k].rotation.x+=prone*1.22
			_arms[k].rotation.z+=side*.15*lean*_carry
		var wide := clampf(.77+.22*chuckle+.25*inhale+.27*flop,0.,1.1)
		_orbits[k].scale.y=eye_blink*lerpf(1.,wide,grin)*(1.-.37*_hold)
		_irises[k].rotation=Vector3(_gaze.y-.22*_hold+.25*hop, .06+side*_gaze.x+.19*_hold,0.)

# The crown and vest share the animated torso pivot. Cache each colourway once.
const Protection=preload("res://outfit.gd")
var layers=[null,null]
var grade_cache=[-1,-1]
var pack_grade=-1

func wear(pair,pack=-1):
	var root=_torso.get_node("Skin")
	for slot in 2:
		var lv=int(pair[slot][0])
		if not pair[slot][1]:lv=0
		if grade_cache[slot]==lv:continue
		grade_cache[slot]=lv
		if layers[slot]!=null:
			layers[slot].visible=false
			layers[slot].queue_free()
			layers[slot]=null
		if lv>0:layers[slot]=_part(root,protection_mesh(slot,lv),"gear",Vector3.ZERO,"Headguard" if slot==0 else "Jacket")
	if pack>=0 and pack!=pack_grade:
		pack_grade=pack
		_pack_node.mesh=_pack([0,4,2,3,1,5][pack])
		_pack_node.scale=Vector3.ONE*(.91+.046*pack)

static func protection_mesh(slot:int,lv:int):
	var code="guard_%d_%d"%[slot,lv]
	if _geometries.has(code):return _geometries[code]
	var g=Surface.new()
	var tint=Color(Protection.COL[lv])
	var navy=Color("183348")
	var deep=Color("102233")
	var snow=Color("e1faf5")
	if slot==0:
		# A close-fitting ribbed dome, raised over the eyes, with side earpieces.
		for j in 19:
			var f=j/18.
			for k in 64:
				var a=k*TAU/64.
				var t=f*PI*.5
				var n=Vector3(sin(a)*cos(t),sin(t),-cos(a)*cos(t))
				var v=Vector3(0,1.805,-.118)+n*Vector3(.257,.172,.265)
				v.y+=pow(maxf(0.,cos(a)),3.)*.049*(1.-f)
				var col=navy if j<3 or absf(sin(a))>.78 else tint
				if j==3:col=deep
				if absf(sin(a))<.14 and j>3:col=snow
				g.add(v,n,col)
		g.ring_indices(0,19,64)
		g.egg(Vector3(0,1.855,-.32),Vector3(.238,.024,.122),navy,32,8)
		g.pad(Vector3(0,1.899,-.376),Vector3(.117,.066,.036),.022,deep)
		g.pad(Vector3(0,1.9,-.397),Vector3(.077,.022,.012),.009,tint)
		for sign_x in [-1,1]:
			var q=Basis(Vector3.UP,sign_x*PI*.5)
			g.pad(Vector3(sign_x*.228,1.724,-.09),Vector3(.179,.245,.074),.066,deep,.015,q)
			g.pad(Vector3(sign_x*.264,1.726,-.09),Vector3(.142,.194,.048),.054,tint,.012,q)
			g.pad(Vector3(sign_x*.288,1.727,-.09),Vector3(.079,.135,.025),.03,navy,.008,q)
			for j in 3:g.pad(Vector3(sign_x*.302,1.696+.032*j,-.09),Vector3(.049,.011,.01),.004,snow,.003,q)
		for i in lv:g.pad(Vector3((i-(lv-1)*.5)*.036,1.86,.132),Vector3(.021,.042,.025),.006,tint)
	else:
		for j in 33:
			var y=lerpf(.775,1.42,j/32.)
			var p=_profile(y)
			for k in 64:
				var a=k*TAU/64.
				var v=_at(p,a)*Vector3(1.051,1.,1.047)
				var col=navy
				if j in [0,1,29,30,31,32]:col=deep
				elif j in [3,4,26,27] or (abs(sin(a))>.82 and j>12):col=tint
				elif j%6==0:col=deep
				g.add(v,Vector3(v.x,0.,v.z),col)
		g.ring_indices(0,33,64)
		for s in [-1,1]:
			g.pad(Vector3(s*.235,1.287,-.302),Vector3(.127,.331,.072),.032,deep,.014,Basis(Vector3.RIGHT,.41)*Basis(Vector3.UP,-s*.44))
			g.pad(Vector3(s*.239,1.298,-.34),Vector3(.105,.102,.052),.021,tint)
			g.pad(Vector3(s*.413,.923,.3),Vector3(.143,.212,.12),.032,navy,.016,Basis(Vector3.UP,s*.8))
			g.pad(Vector3(s*.42,.969,.328),Vector3(.131,.047,.118),.012,tint,.008,Basis(Vector3.UP,s*.8))
		g.pad(Vector3(0,1.195,-.45),Vector3(.235,.119,.065),.035,deep)
		for i in lv:g.pad(Vector3((i-(lv-1)*.5)*.03,1.196,-.487),Vector3(.018,.059,.014),.005,tint)
		g.pad(Vector3(0,1.016,-.515),Vector3(.161,.146,.047),.047,tint)
		g.pad(Vector3(0,1.018,-.541),Vector3(.104,.026,.014),.009,snow)
		g.pad(Vector3(0,1.018,-.542),Vector3(.026,.104,.014),.009,snow)
	_geometries[code]=g.finish()
	return _geometries[code]
