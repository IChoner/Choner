extends RefCounted
const EVENTS=["神秘空投","全城停电","金库解锁","奶蛙暴走","紧急撤离","悬赏目标"]
const TIPS=["降落后按 {use} 搜索，附近对手也会赶来","照明中断，室内应急灯已亮起","4号梯地下金库限时免钥匙进入","追上戴红头带的奶蛙，搜它的背包","在绿色信标内停留 5 秒即可撤离","亲自击退标记目标，额外奖励 150,000"]
const NAMES=["鼠鼠","猛攻","埋伏","富豪","胆小"]
const SITES=[Vector3(-28,0,1),Vector3(29,0,2),Vector3(-7,0,16),Vector3(6,0,-21)]
var g
var opened=[false,false,false,false,false]
var floor_id=-1
var near=-1
var doors=[]
var plan=[]
var event=-1
var left=0.
var elapsed=0.
var site=Vector3.ZERO
var target=null
var boss=null
var parcel=null
var beacon=null
var canopy=null
var parcel_marker=null
var quiet=0.
var pills=1
var lamps=[]
var sun_power
var ambient
var return_pos
var fade=0.
var found=""
var found_time=0.
var team=[]
func setup(game):
	g=game
	sun_power=g.sun.light_energy
	ambient=g.bg.ambient_light_energy
	for n in g.city.get_children():
		if n is OmniLight3D:lamps.append([n,n.light_color,n.light_energy])
	for i in g.ROOMS.size():
		var row=g.ROOMS[i]
		var center=row[4]+Vector3.DOWN*10.
		g.city.annex(row,i,center)
		doors.append(row[4]+Vector3.BACK*1.55*row[5])
		for k in 3:
			var kind=[["film","strong","brief"],["pc","server","server"],["strong","brief","strong"],["strong","strong","strong"],["strong","strong","strong"]][i][k]
			var p=center+Vector3((k-1)*2.76,0,-2.65)
			var goods=g.container_contents(p,kind)
			if i==4 and k==1:
				for j in goods.size():
					if g.ITEMS[goods[j]][4]<4:
						goods[j]=g.choose_tier([21,22,23,46,47,58,59])
						break
			var c=g.add_case(p,kind,goods)
			c.room=g.city.districts.size()+i
			c.floor_id=i
			c.model.rotation.y=0.
	var remaining=[0,1,2,3,4,5]
	for j in g.rng.randi_range(1,3):
		plan.append([g.rng.randf_range(22.,43.)+j*155.,remaining.pop_at(g.rng.randi_range(0,remaining.size()-1))])
	if not g.duel.playing and (g.map_id or (g.difficulty>0 and g.rng.randf()<[0.,.48,.72,1.][g.difficulty])):spawn_boss()

func spawn_boss():
	if boss!=null:return
	var pt=g.city.CELL if g.map_id else Vector3(0,0,-8)
	boss=g.spawn(g.units.size(),pt,"台长")
	team.append(boss)
	for side in [-1,1]:team.append(g.spawn(g.units.size(),pt+Vector3(side*2,0,1.4),"保镖"))
	g.tell("校史密库封锁  ·  前往主楼二层录入掌纹" if g.map_id else "情报  ·  黄金台长与两名保镖现身一号棚",4.)

func same_floor(c):
	return c.get("floor_id",-1)==floor_id

func gift(c):
	if c.kind=="bag" or c.credited:return
	var chance=.115 if c.kind in g.PREMIUM_GOLD else .048
	if g.rng.randf()>=chance:return
	var p=g.rng.randf()
	var i=0 if p<.4 else (1 if p<.68 else (2 if p<.87 else (3 if p<.97 else 4)))
	g.keyring[i]+=g.ROOMS[i][2]
	found=g.ROOMS[i][1]+"  +%d 次  ·  已挂入钥匙扣"%g.ROOMS[i][2]
	found_time=4.
	g.tell(found,4.)
	g.save_profile(true)

func free_pass(i):
	return (i==4 and g.market.passed) or (i==3 and event==2) or (i==1 and g.city.loft.unlocked())

func nearby():
	near=-1
	if floor_id>=0:
		if g.player.p.distance_to(g.ROOMS[floor_id][4]+Vector3(0,-10,3.74))<2.15:near=floor_id
	else:
		for i in doors.size():
			if g.player.p.distance_to(doors[i])<1.92 and (g.player.p.z-g.ROOMS[i][4].z)*g.ROOMS[i][5]>.1:
				near=i
				break

func prompt():
	if floor_id>=0:return "乘梯返回地面"
	if near<0:return ""
	var room=g.ROOMS[near]
	if opened[near] or free_pass(near):return "进入"+room[0]+"  ·  免钥匙"
	if near==4 and g.market.known():return "输入密码  ·  免黑卡"
	if not g.keyring[near]:return "需要"+room[1]
	return "进入"+room[0]+"  ·  消耗 1 次"

func lift():
	var i=near
	var data=g.ROOMS[i]
	if floor_id>=0:
		floor_id=-1
		g.player.p=return_pos
		g.yaw=PI if data[5]==1 else 0.
	else:
		if not opened[i] and not free_pass(i):
			if g.keyring[i]<1:
				g.tell("缺少"+data[1]+"，搜完容器有机会获得")
				return
			g.keyring[i]-=1
			opened[i]=true
			g.save_profile(true)
		floor_id=i
		return_pos=g.player.p
		g.player.p=data[4]+Vector3(0,-10,2.55)
		g.yaw=0.
	g.player.height=0.
	g.pitch=-.15
	g.drift=Vector3.ZERO
	g.jump_queued=0.
	g.rise=0.
	g.player.ex=0.
	g.near_item=null
	near=-1
	fade=.28
	g.follow(1.)
	g.sfx.play("open")
	g.tell("已返回地面" if floor_id<0 else data[0]+"  ·  在身后电梯按 "+g.bind_name("use")+" 返回",2.)

func hush():
	if pills<=0:g.tell("憋笑药已用完");return
	pills-=1
	quiet=90.
	g.sfx.play("heal")
	g.tell("憋笑药生效  ·  90 秒内搜红不出声")

func location():
	if target!=null and target.alive:return target.p
	if event==2:return doors[3]
	return site

func marker():
	return event>=0 and event!=1 and not (event==0 and parcel!=null and parcel.used)

func signal_at(p):
	var obj=MeshInstance3D.new()
	var mesh=TorusMesh.new()
	mesh.inner_radius=2.77
	mesh.outer_radius=3.
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=Color("48ffbf" if event==4 else "ffd050")
	obj.mesh=mesh
	obj.material_override=material
	g.field.add_child(obj)
	obj.position=p+Vector3.UP*.08
	return obj

func begin(id):
	if event!=-1:close_event()
	target=null
	event=id
	elapsed=0.
	left=[110.,48.,100.,110.,80.,115.][id]
	site=g.choose_tier(g.city.SITES if g.map_id else SITES)
	if id==0:
		parcel=null
		beacon=signal_at(site)
		canopy=Node3D.new()
		g.field.add_child(canopy)
		canopy.position=site+Vector3.UP*22.
		canopy.add_child(g.props.make("case"))
		var dome=MeshInstance3D.new()
		var m=SphereMesh.new()
		m.radius=1.96
		m.height=2.35
		m.is_hemisphere=true
		dome.mesh=m
		dome.position.y=3.25
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("ff7548")
		dome.material_override=mat
		canopy.add_child(dome)
		for k in 8:
			var cord=MeshInstance3D.new()
			var line=CylinderMesh.new()
			line.top_radius=.021
			line.bottom_radius=.021
			var pt=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/8.)*1.87
			var vector=pt*.74+Vector3.UP*2.96
			line.height=vector.length()
			cord.mesh=line
			cord.position=pt*.63+Vector3.UP*1.91
			cord.quaternion=Quaternion(Vector3.UP,vector.normalized())
			canopy.add_child(cord)
	elif id==1:
		for l in lamps:
			l[0].light_color=Color("ff5233")
			l[0].light_energy=1.7
	elif id==3:
		target=g.spawn(g.units.size(),site,"暴走")
	elif id==4:beacon=signal_at(site)
	elif id==5:
		var candidates=g.units.filter(func(u):return u.n>0 and u.alive and not u.flee and u.role!="保镖" and not u.guard)
		if candidates.is_empty():target=g.spawn(g.units.size(),site,"富豪")
		else:target=g.choose_tier(candidates)
	g.sfx.play("alert")
	g.tell(EVENTS[id]+"  ·  "+TIPS[id].replace("{use}",g.bind_name("use")),4.2)

func close_event():
	if event==1:
		for l in lamps:
			l[0].light_color=l[1]
			l[0].light_energy=l[2]
		g.sun.light_energy=sun_power
		g.bg.ambient_light_energy=ambient
	if event==4 and g.near_gate==3:
		g.player.ex=0.
		g.near_gate=-1
	for obj in [beacon,canopy]:
		if is_instance_valid(obj):obj.queue_free()
	beacon=null
	canopy=null
	target=null
	event=-1
	left=0.

func tick(dt):
	if g.map_id and boss!=null and boss.alive and not boss.raging and boss.damage*2>=boss.max_hp:
		boss.raging=true
		boss.cool=0.
		boss.fuel=maxi(60,boss.fuel)
		boss.body.enrage()
		boss.label="狂暴奶蛙"
		g.laugh(boss)
		g.tell("黑化奶蛙进入狂暴  ·  移速和射速提升",3.5)
		g.log_raid("黑化奶蛙进入狂暴",3)
	quiet=maxf(quiet-dt,0.)
	fade=maxf(fade-dt,0.)
	found_time=maxf(found_time-dt,0.)
	if event==-1:
		if plan.size() and g.initial>=plan[0][0]:begin(plan.pop_front()[1])
		return
	elapsed+=dt
	left-=dt
	if left<=0. or (target!=null and not target.alive) or (event==0 and parcel!=null and parcel.used):
		close_event()
		return
	if event==1:
		var factor=smoothstep(0.,1.35,minf(elapsed,left))
		g.sun.light_energy=lerpf(sun_power,.025,factor)
		g.bg.ambient_light_energy=lerpf(ambient,.16,factor)
	elif event==0 and canopy!=null:
		canopy.position=site+Vector3(sin(elapsed*1.2)*.6,22.*maxf(0.,1.-elapsed/8.),0.)
		if elapsed>=8.:
			canopy.queue_free()
			canopy=null
			parcel=g.add_case(site,"case",g.container_contents(site,"strong"))
			parcel.airdrop=true
			parcel.model.scale=Vector3.ONE*1.38
			g.sfx.play("alert")
			for u in g.units:
				if u.n>0 and u.alive and not u.flee and u.p.distance_to(site)<36 and u.role in ["猛攻","富豪","鼠鼠"]:
					u.target=parcel
					u.patrol=false
					u.search=0.
					u.planned=0.
					u.stand=0.
					u.ai=0.

func bonus(v):
	if event==5 and is_same(v,target):return 150000
	return 0
