extends RefCounted

const REDS={
	"film":[65,72,75],"makeup":[67,68,69,76],"cash":[64,67,74],
	"audio":[73,77],"cooler":[66,68,74],"case":[64,66,70,78],
	"locker":[67,69,72,76],"pc":[65,71,77],"server":[70,71,75,77],
	"strong":[64,67,69,70,73,74,75,76,78],"brief":[65,69,71,72,78]}
var offers=[]
var closed=0
var gained=0
func quote(g,id,bonus):
	offers.append({"id":id,"bonus":bonus,"price":roundi(g.ITEMS[id][1]*(100+bonus)/100.)})
func encode():
	var rows=[]
	for q in offers:rows.append([q.id,q.bonus])
	return rows
func restore(g,d):
	var data=d.get("board",[])
	if data is Array and data.size()==6:
		var seen=[]
		for row in data:
			if not row is Array or row.size()!=2:break
			var id=int(row[0])
			var bonus=int(row[1])
			if id<0 or id>=g.BASE_ITEMS.size() or id in seen or id==g.HEART or bonus<12 or bonus>70:break
			seen.append(id)
			quote(g,id,bonus)
	if offers.size()!=6:refresh(g)
	else:closed=clampi(int(d.get("sold",0)),0,63)
func refresh(g):
	var dice=RandomNumberGenerator.new()
	dice.seed=121109+g.stats[0]*761
	closed=0
	offers.clear()
	var owned=[]
	for o in g.stash:
		if o.id<g.BASE_ITEMS.size() and o.id!=g.HEART and o.id not in owned:owned.append(o.id)
	var seen=[]
	for i in 6:
		var pool=[]
		if i<2 and not owned.is_empty():pool=owned.duplicate()
		elif i==2:pool=range(g.GUN_ITEM+1,g.LAB_ID)+range(118,129)
		else:pool=g.tier_pool[[2,3,2,3,4,5][i]].duplicate()
		for id in seen:pool.erase(id)
		pool.erase(g.HEART)
		var id=pool[dice.randi_range(0,pool.size()-1)]
		seen.append(id)
		owned.erase(id)
		quote(g,id,dice.randi_range(12,30) if g.ITEMS[id][4]==5 else dice.randi_range(22,70))

var NAMES=["付费撤离","弃包通道","配电闸","东侧货梯"]
const POINTS=[Vector3.ZERO,Vector3(2,0,-40),Vector3(15,0,-3),Vector3(49,0,3)]
const DURATIONS=[4.,3.,1.4,5.]
var points=[]
var tags=[]
var fee=0
var near=-1
var held=-1
var progress=0.
var power=0.
var codes=[]
var clues=[]
var typed=""
var passed=false

func setup(g):
	near=-1
	held=-1
	progress=0.
	power=0.
	tags.clear()
	codes.clear()
	clues.clear()
	typed=""
	passed=false
	fee=[30000,60000,90000,120000][g.difficulty]
	points=POINTS.duplicate()
	NAMES=["付费撤离","弃包通道","配电闸","东侧货梯"]
	if g.map_id:
		points=[Vector3.ZERO,Vector3(-89,0,32),Vector3(61,0,25),Vector3(-40,0,-36)]
		NAMES=["付费撤离","西园弃包","东区配电闸","西北院货梯"]
	points[0]=g.GATES[1-g.exit_at]
	for j in 4:
		var node=Node3D.new()
		g.field.add_child(node)
		node.position=points[j]
		if j>0:
			var ring=TorusMesh.new()
			ring.inner_radius=2.1
			ring.outer_radius=2.28
			var obj=MeshInstance3D.new()
			node.add_child(obj)
			obj.mesh=ring
			obj.position.y=.067
			var mat=StandardMaterial3D.new()
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color=Color(["ffd488","ff8d84","7affd3","6edaff"][j])
			obj.material_override=mat
			for s in [-1,1]:
				var unit=g.props.make("radio" if j==2 else "dispatch")
				node.add_child(unit)
				unit.position=Vector3(1.84*s,0,0)
				unit.rotation.y=-s*PI*.5
		var title=Label3D.new()
		node.add_child(title)
		title.position.y=2.78
		title.font=g.bold
		title.font_size=48
		title.pixel_size=.006
		title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		title.outline_size=12
		title.modulate=Color(["ffd488","ffaaa1","7affd3","6edaff"][j])
		title.text=NAMES[j]
		tags.append(title)
	var options=range(g.city.districts.size())
	if g.map_id:options=options.filter(func(i):return g.city.districts[i].y>=0 and not g.city.districts[i].bins.is_empty())
	for j in 3:
		var room=g.city.districts[options.pop_at(g.rng.randi_range(0,options.size()-1))]
		var c=room.bins[g.rng.randi_range(0,room.bins.size()-1)]
		c.clue=j
		clues.append(c)
		codes.append(str(g.rng.randi_range(0,9)))
func reset():
	clues.clear()
	tags.clear()
	stop()
func stop():
	held=-1
	progress=0.
func known():
	for c in clues:
		if not c.credited:return false
	return clues.size()==3
func code_text():
	var s=""
	for j in clues.size():s+=codes[j] if clues[j].credited else "？"
	return s
func refresh_near(g):
	near=-1
	if g.storm.floor_id>=0 or (not g.map_id and g.player.p.y!=0.):return
	for j in 4:
		if points[j].distance_to(g.player.p)<(3.1 if j==0 else 2.18):
			near=j
			break
func detail(g,j):
	match j:
		0:return "扣款 "+g.money(fee)+" 蛙币" if g.coins>=fee else "需 "+g.money(fee)+" 蛙币"
		1:return "丢弃背包和包内物资"
		2:return "供电 90 秒" if power<=0. else "已通电  "+g.mmss(power)
		3:return "先去配电闸拉闸" if power<=0. else "供电剩余  "+g.mmss(power)
	return ""
func start(g):
	if near<0 or not g.grounded or g.slide>0 or g.casting>=0:return
	if near==0 and g.coins<fee or near==3 and power<5. or near==2 and power>0.:
		g.tell(detail(g,near))
		return
	held=near
	progress=0.
	g.reloading=0.
	g.sfx.play("open",.68)
func tick(g,dt):
	power=maxf(0.,power-dt)
	tags[3].text=NAMES[3]+"  ·  "+(g.mmss(power) if power>0. else "未通电")
	if held<0:return
	if held!=near or not g.controls.down.has("use") or g.overlay!="" or not g.grounded or g.running or g.casting>=0 or g.wheel_held or g.controls.down.has("fire"):
		stop()
		return
	progress+=dt
	if held==3 and power<=0. and progress+.000001<DURATIONS[held]:
		stop()
		return
	if progress+.000001<DURATIONS[held]:return
	var j=held
	stop()
	if j==2:
		power=90.
		if g.duel.playing:g.duel.send(["power"])
		g.sfx.play("alert")
		g.pin=points[3]
		g.tell("货梯已供电  ·  90 秒内赶往西北院货梯" if g.map_id else "货梯已供电  ·  90 秒内赶往东侧",3.)
		g.log_raid("拉下配电闸",2)
		return
	if j==0:
		if g.coins<fee:return
		g.coins-=fee
	if j==1:
		g.kit=0
		g.bag.clear()
	g.finish(true,"付费撤离成功" if j==0 else NAMES[j]+"撤离成功")
func keypad(g,key):
	if g.overlay!="keypad" or g.storm.near!=4 or not known():return
	if key=="del":typed=typed.left(maxi(0,typed.length()-1))
	elif key=="enter":
		if typed!=code_text():
			g.tell("密码不符，重新输入")
			typed=""
			return
		passed=true
		g.panel("")
		g.storm.lift()
	elif typed.length()<3 and key.length()==1 and key.is_valid_int():typed+=key
