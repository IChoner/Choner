extends Node3D

var hero
var ring
var ang=0.0
var stage_clock=0.0
var mats={}
var shapes={}
var camera
func mat(col,metal=false):
	if mats.has(col):return mats[col]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	if m.albedo_color.a<1:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.metallic=0.22 if metal else 0.04
	m.roughness=0.44
	mats[col]=m
	return m

func piece(parent,mesh,point,col):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat(col)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position=point
	return n

func block(p,size,col,parent=self):
	if not shapes.has(size):
		var m=BoxMesh.new()
		m.size=size
		shapes[size]=m
	return piece(parent,shapes[size],p,col)

func disc(y,r,h,col):
	var m=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.radial_segments=112
	m.height=h
	piece(self,m,Vector3(0,y,0),col)

func rim(p,r,s,col):
	var tor=TorusMesh.new()
	tor.inner_radius=r-s
	tor.outer_radius=r+s
	tor.rings=112
	tor.ring_segments=10
	return piece(self,tor,p,col)

func build(body):
	camera=Camera3D.new()
	add_child(camera)
	camera.fov=34.5
	camera.position=Vector3(0,1.46,4.65)
	camera.look_at(Vector3(0,0.97,0))
	camera.current=true
	disc(-0.245,11,0.1,"c0e0e4")
	for r in [1.92,2.0,3.1,4.7]:rim(Vector3(0,-0.192,0),r,0.006,"ffffff")
	disc(-0.16,1.48,0.074,"64959e")
	disc(-0.097,1.44,0.049,"59e2ce")
	disc(-0.053,1.50,0.10,"f5fafd")
	rim(Vector3(0,-0.003,0),1.355,0.012,"89adba")
	rim(Vector3(0,0,0),1.23,0.008,"faffff")
	var rng=RandomNumberGenerator.new()
	rng.seed=357
	block(Vector3(0,-1.17,-12),Vector3(90,0.2,53),"8fced4")
	for i in 36:
		var b=rng.randf_range(1.1,5)
		var x=rng.randf_range(-17,17)
		var z=rng.randf_range(-18,-11)
		var w=rng.randf_range(0.7,2.3)
		block(Vector3(x,b/2-0.9,z),Vector3(w,b,1.4),["b1d5df","b3dddd","dcedec","dae8ed"][i%4])
		for j in range(int(b/0.4)):
			block(Vector3(x,b-1.16-0.4*j,z+0.71),Vector3(w*0.91,0.15,0.015),"a6cdd9")
	block(Vector3(0,2,-7.5),Vector3(26,9,0.02),"daffff57")
	block(Vector3(0,0.26,-3.55),Vector3(17,0.84,0.035),"6494ad40")
	for y in [0.02,0.69,2.96,3.13]:
		block(Vector3(0,y,-3.54),Vector3(15,0.06,0.1),"f0fbff")
	for x in [-6,-4.15,-2.3,2.3,4.15,6]:
		block(Vector3(x,1.48,-3.7),Vector3(0.135,4.4,0.30),"edf5f7").rotation.z=0.21*sign(x)
		block(Vector3(x,1.48,-3.54),Vector3(0.035,4.4,0.01),"99c5cb").rotation.z=0.21*sign(x)
	for i in 2:
		var side=i*2-1
		block(Vector3(side*2.85,1.1,-2.8),Vector3(2.5,3,0.08),"e7fbfb8e").rotation.y=-side*0.35
	var target=Vector3(0,1.2,-1.48)
	for r in [1.39,1.55,1.62]:
		rim(target,r,0.011 if r!=1.55 else 0.052,"f6ffff" if r!=1.39 else "42bda6").rotation.x=PI/2
	ring=Node3D.new()
	add_child(ring)
	ring.position=target
	for i in 72:
		var a=TAU*i/72
		var sz=0.105 if i%6==0 else 0.037
		block(Vector3(cos(a),sin(a),0)*1.47,Vector3(sz,0.012,0.009),"79afbb",ring).rotation.z=a
	for j in range(32):
		var a=TAU*j/32
		block(Vector3(cos(a),0,sin(a))*1.3,Vector3(0.045,0.003,0.016),"2da695").rotation.y=-a
	hero=body
	add_child(hero)
	hero.setup(6)
	hero.rotation.y=PI-0.55
	var fill=DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees=Vector3(-24,151,0)
	fill.light_energy=0.11
	fill.light_color=Color("cffaff")

func act(dt,preview,win_time):
	stage_clock+=dt
	var laughing=preview>=.42 or win_time>=0.
	var flop=(preview>=10.4 and preview<13.31) or (win_time>1.78 and win_time<2.64)
	var beat=preview if preview>=0. else win_time+.48
	var ease=1.-exp(-dt*7.)
	var yaw=PI-.86+ang+.045*sin(stage_clock*.68)
	if laughing:yaw=PI-(1.56 if flop else .49)+ang+sin(beat*3.1)*.095
	hero.rotation.y=lerp_angle(hero.rotation.y,yaw,ease if laughing or hero._fall>0. else 1.)
	hero.scale=hero.scale.lerp(Vector3.ONE*(.87 if flop else .97),ease)
	hero.position.x=lerpf(hero.position.x,-.34 if flop else 0.,ease)
	camera.look_at(Vector3(0,lerpf(.97,.77,hero._fall),0))
	hero.animate(dt,0.0,"celebrate" if flop else ("laugh" if laughing else "idle"),beat)
	ring.rotation.z=stage_clock*0.032
