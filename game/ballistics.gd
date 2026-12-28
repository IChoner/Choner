extends RefCounted

# Local view motion is independent of the shared loot random stream.
const TIP=[.477,.64,.73,.78,.88,.59,.56,.75,1.54,0.39,0.5,0.56,0.86,0.99,0.58,0.92,1.54,1.07,0.78,0.85,0.38,0.48]
const REACH=[.42,.40,.54,.45,.58,.61,.48,.57,.76,0.32,0.39,0.39,0.56,0.65,0.45,0.6,0.76,0.7,0.55,0.56,0.32,0.19]
const RISE=[1.03,.91,1.,.85,1.12,1.,.90,.94,1.,1,1,1,1,1,1,1,1,1,1,1,1,1]
const DRIFT=[.23,.42,.31,.48,.34,.19,.26,.40,.17,0.32,0.32,0.32,0.32,0.32,0.32,0.32,0.32,0.32,0.32,0.32,0.32,0.32]
const ADS=[21.,23.,18.,22.,17.,15.,19.,18.,12.,23,19,25,17,13,20,16,13,12,16,19,25,18]
var side=0.
var peak=0.
var last=9.
var chain=0
var blocked=false
var fold=0.
var sprint_blend=0.
var gait=0.
var casings=[]
var flashes=[]
var mag_node
var palm
var sleeve
var cuff
var shell
var flame
var core
var dust=RandomNumberGenerator.new()
var longest=0
var heads=0

func view(g):
	mag_node=Node3D.new()
	g.handheld.add_child(mag_node)
	g.handheld.add_child(g.gear.make_gun(g.player.gun,mag_node))
	g.gear.model=g.handheld
	sleeve=g.gear.disk(0.,0.,0.,.078,1.,"ffcb43",Vector3.ZERO,.059,16)
	cuff=g.gear.disk(0.,0.,0.,.084,.072,"fff1cd",Vector3.ZERO,.075,16)
	palm=Node3D.new()
	g.handheld.add_child(palm)
	g.gear.model=palm
	g.gear.orb(0,0,0,.17,.146,.17,"ffcd52")
	for j in 3:g.gear.orb(.03,.042,j*.044-.052,.148,.091,.043,"985337")
	animated_mag(g,0.)
	shell=CylinderMesh.new()
	shell.top_radius=.009
	shell.bottom_radius=.011
	shell.height=.044
	shell.radial_segments=10
	shell.material=g.gear.finish("ffb325")
	flame=flare_mesh("ff962e",.046,.144)
	core=flare_mesh("fffbd6",.029,.19)

func flare_mesh(col,r,h):
	var m=CylinderMesh.new()
	m.height=h
	m.top_radius=0.
	m.bottom_radius=r
	m.radial_segments=7
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(col)
	mat.emission_enabled=true
	mat.emission=Color(col)
	mat.emission_energy_multiplier=1.6
	m.material=mat
	return m

func animated_mag(g,t):
	var lift=smoothstep(.15,.38,t)*(1.-smoothstep(.53,.76,t))
	var reach=smoothstep(.03,.17,t)*(1.-smoothstep(.76,.97,t))
	var seat=sin(PI*clampf((t-.76)/.12,0.,1.))
	mag_node.position=Vector3(-.07,-.56,.04)*lift+Vector3.UP*.028*seat
	mag_node.rotation.z=-.27*lift
	var under=Vector3(-.099,-.104,-minf(TIP[g.player.gun]*.65,.437))
	palm.position=under.lerp(Vector3(-.084,-.213,-.243)+mag_node.position,reach)
	palm.rotation.z=lerpf(-.48,-.2,reach)-.27*lift

func settle(g,dt):
	last+=dt
	var moving=g.running and not g.aimed and g.reloading<=0. and g.player.arm<=0. and g.tactics.swap<=0.
	sprint_blend=lerpf(sprint_blend,1. if moving else 0.,1.-exp(-dt*(9. if moving else 21.)))
	gait=lerpf(gait,clampf(g.player.speed/5.,0.,1.) if g.grounded else 0.,1.-exp(-dt*13.))
	var release=4.8 if g.player.gun in [1,3,7] else 4.
	g.punch=move_toward(g.punch,0.,dt*(.021+g.punch*release))
	side=move_toward(side,0.,dt*(.009+absf(side)*release))
	peak=move_toward(peak,0.,dt*2.9)
	if last>.49:chain=0

func recoil(g):
	var id=g.player.gun
	var support=.55 if g.stance==2 else (.77 if g.stance==1 else 1.)
	var strength=g.KICK[id]*support*lerpf(1.,.62,g.focus_blend)
	if id in [13,17] and g.stance==2:strength*=.54
	if not g.grounded:strength*=1.4
	elif g.running:strength*=1.22
	chain+=1
	last=0.
	var ramp=1.+minf(.58,(chain-1)*.105)
	var wave=sin(chain*.97+id*1.23)*.7+sin(chain*.51)*.32
	side=clampf(side+strength*wave*DRIFT[id]*ramp,-.032,.032)
	g.punch=minf(.10,g.punch+strength*ramp*RISE[id])
	peak=minf(1.,peak+.38+strength*10.)

func origin(g):
	if g.first_person or g.spring<=1.05:return g.cam.position-g.cam.basis.y*.075+g.cam.basis.x*.088
	var at=g.feet(g.player)+Vector3.UP*(1.35*g.player.size-.46*g.low-.83*g.flat)
	var offset=Vector3.RIGHT.rotated(Vector3.UP,g.yaw)*(.19+.52*g.lean)
	var edge=g.ray(at,at+offset)
	if not edge.is_empty():offset=offset.limit_length(maxf(0.,at.distance_to(edge.position)-.07))
	return at+offset

func obstructed(g,at,dir):
	var from=g.cam.position if g.first_person or g.spring<=1.05 else g.feet(g.player)+Vector3.UP*(1.35*g.player.size-.46*g.low-.83*g.flat)
	var bridge=g.ray(from,at)
	if not bridge.is_empty():return true
	var edge=g.ray(at,at+dir*REACH[g.player.gun])
	return not edge.is_empty() and not edge.collider.has_meta("pane")

func posture(g,dt):
	blocked=obstructed(g,origin(g),g.look)
	fold=lerpf(fold,1. if blocked else 0.,1.-exp(-dt*19.))

func pose(g):
	var h=g.handheld
	var t=1.-g.reloading/g.LOAD_TIME[g.player.gun] if g.reloading>0. else 0.
	animated_mag(g,t)
	var swing=sin(PI*clampf(g.player.cd/.56,0.,1.)) if g.player.gun==g.BLADE else 0.
	if g.player.gun==g.BLADE:
		h.rotation+=Vector3(.64,.58,-.39)
		palm.position=Vector3(-.71,-.21,.22)
	h.rotation+=Vector3(.25,-.8,-1.15)*swing
	h.position+=Vector3(-.09,.034,-.088)*swing
	var change=smoothstep(0.,.23,g.tactics.swap)
	h.position.y-=.105*change
	h.rotation.z-=.29*change
	var run=sprint_blend*(1.-g.focus_blend)*(1.-fold)
	h.rotation+=Vector3(.12,-.32,-.22)*run
	h.position+=Vector3(-.016,-.012,.009)*run
	if t>0.:
		var lower=smoothstep(0.,.24,t)*(1.-smoothstep(.74,1.,t))
		var seat=sin(PI*clampf((t-.72)/.14,0.,1.))
		h.rotation+=Vector3(.234,-.27,-1.11)*lower+Vector3(.094,0.,.075)*seat
		h.position+=Vector3(-.012,.013,-.016)*lower+Vector3.UP*.008*seat
	var snap=sin(PI*clampf(last/.14,0.,1.))
	h.rotation+=Vector3(.055*snap,side*1.4,-side*2.)
	if g.player.gun in [8,16] and last<.88:
		var bolt=sin(PI*clampf((last-.13)/.75,0.,1.))
		h.rotation.z-=.34*bolt
		h.position.z+=.018*bolt
	h.rotation+=Vector3(.87,.28,-.30)*fold
	h.position+=Vector3(.017,-.028,.029)*fold
	var elbow=h.transform.affine_inverse()*Vector3(-.077,-.125,-.05)
	var hand=palm.position
	sleeve.position=elbow.lerp(hand,.5)
	sleeve.scale.y=elbow.distance_to(hand)
	sleeve.quaternion=Quaternion(Vector3.UP,elbow.direction_to(hand))
	cuff.position=hand+hand.direction_to(elbow)*.103
	cuff.quaternion=sleeve.quaternion

func spawn_piece(parent,mesh,at):
	var part=MeshInstance3D.new()
	part.mesh=mesh
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position=at
	return part

func discharge(g,u,at,dir):
	if u.n!=0 and g.cam.position.distance_squared_to(at)>1600.:return
	var local_view=u.n==0 and g.handheld.visible
	var tip=at+dir*REACH[u.gun]
	var port=at+dir*.22
	var right=dir.cross(Vector3.UP).normalized()
	if local_view:
		tip=g.handheld.to_global(Vector3(0,.018,-TIP[u.gun]))
		port=g.handheld.to_global(Vector3(.125,.051,-.215))
	var scale0=.49 if local_view else .94
	if u.gun in [6,8,14,16,18]:scale0*=1.22
	var base=Node3D.new()
	g.field.add_child(base)
	base.position=tip
	base.quaternion=Quaternion(Vector3.UP,dir.normalized())
	var center=spawn_piece(base,core,Vector3.UP*.096)
	center.scale.x=1.2
	var phase=dust.randf_range(0.,TAU)
	for i in 4:
		var axis=Vector3(.6,.87,0).normalized().rotated(Vector3.UP,phase+i*PI*.5)
		var part=spawn_piece(base,flame,axis*.066)
		part.quaternion=Quaternion(Vector3.UP,axis)
		part.scale=Vector3(.62,dust.randf_range(.65,1.21),.62)
	scale0*=.75 if u.gun in [9,10,20] else (1.27 if u.gun in [13,17] else 1.)
	base.scale=Vector3.ONE*scale0
	flashes.append([base,.061,scale0])
	if casings.size()>=22:casings.pop_front().node.queue_free()
	var part=spawn_piece(g.field,shell,port)
	part.scale=Vector3.ONE*(.47 if local_view else 1.)
	if u.gun in [6,14,18]:
		part.material_override=g.gear.finish("e35139")
		part.scale*=1.42
	part.rotation.z=1.32
	var speed=right*dust.randf_range(.74,1.38)+Vector3.UP*dust.randf_range(.66,1.28)+dir*.48
	if not local_view:speed*=1.8
	casings.append({"node":part,"v":speed,"spin":dust.randf_range(13.,26.),"time":2.3,"hits":0})

func update(g,dt):
	for i in range(flashes.size()-1,-1,-1):
		var f=flashes[i]
		f[1]-=dt
		if f[1]<=0:
			f[0].queue_free()
			flashes.remove_at(i)
		else:f[0].scale=Vector3.ONE*f[2]*sqrt(f[1]/.061)
	for i in range(casings.size()-1,-1,-1):
		var c=casings[i]
		c.time-=dt
		if c.time<=0.:
			c.node.queue_free()
			casings.remove_at(i)
			continue
		if c.hits>=3:continue
		c.v.y-=9.81*dt
		var prev=c.node.position
		var stop=prev+c.v*dt
		var wall=g.ray(prev,stop)
		c.node.rotation+=Vector3(c.spin,4.,7.)*dt
		if not wall.is_empty():
			c.hits+=1
			c.v=c.v.bounce(wall.normal)*.39
			c.spin*=.59
			stop=wall.position+wall.normal*.012
			if c.hits==3:c.node.rotation.z=PI*.5
		c.node.position=stop
