extends RefCounted

# A self-contained, optional two-stop objective. It uses no inventory slots
# and has its own random stream, so a new match keeps the usual loot rolls.
const HOLD=1.65
var g
var sites=[]
var step=0
var elapsed=0.
var tuning=false
var nearby=false
var cache=null
var ticks=0
var end_name=""
var reward=0
var unsealed=false

func marker_for(i):
	var info=g.city.districts[i]
	if g.map_id:
		if info.y!=0 or info.area.size.x<14:return null
		var pt=info.doors[0]+Vector3.LEFT*2.65
		if g.city.loft.blocked(Vector2(pt.x,pt.z),0,0):return null
		return {"index":i,"name":info.spec[1],"code":info.spec[0],"body":pt+Vector3.FORWARD*.92,"p":pt,"angle":0.}
	var out=info.basis.basis.z
	var side=info.basis.basis.x
	var door=info.doors[0]
	var x=(door-info.basis.origin).dot(side)
	var anchor=door+side*(-2.80 if x>0 else 2.80)-out*.45
	return {"index":i,"name":info.spec[1],"code":info.spec[0],"body":anchor,"p":anchor-out*1.28,"angle":info.basis.basis.get_euler().y+PI}

func setup(game):
	g=game
	if g.duel.playing:
		step=2
		return
	var dice=RandomNumberGenerator.new()
	if g.testing:dice.seed=387+int(g.stats[0])
	else:dice.randomize()
	var first=[]
	for i in g.city.districts.size():
		var a=marker_for(i)
		if a!=null and a.p.distance_to(g.player.p)<(83. if g.map_id else 56.):first.append(a)
	sites.append(first[dice.randi_range(0,first.size()-1)])
	var second=[]
	for i in g.city.districts.size():
		var b=marker_for(i)
		if b!=null and b.p.distance_to(sites[0].p)>=40.:second.append(b)
	sites.append(second[dice.randi_range(0,second.size()-1)])
	for j in 2:
		var dest=sites[j]
		var machine=g.props.make("radio" if j==0 else "dispatch")
		g.field.add_child(machine)
		machine.position=dest.body
		machine.rotation.y=dest.angle
		dest.model=machine
		var sign=Label3D.new()
		machine.add_child(sign)
		sign.position=Vector3(0,2.04,.226)
		sign.font=g.bold
		sign.font_size=52
		sign.pixel_size=.0042
		sign.outline_size=3
		sign.text="寻迹电台" if j==0 else "密箱锁定"
		sign.modulate=Color("8cfff1" if j==0 else "ffcf66")
		dest.sign=sign
	end_name=sites[1].name

func tracking():
	return step<2 and g.pin!=null and g.pin==sites[step].p

func toggle():
	if tracking():
		g.pin=null
		g.tell("已取消追踪",1.1)
	elif step<2:
		g.pin=sites[step].p
		g.tell("已追踪  ·  "+sites[step].name+"正门内侧",1.6)

func refresh():
	nearby=false
	if step!=0 or g.player.p.y>0. or g.storm.floor_id>=0 or g.storm.near>=0:return
	var d=g.player.p.distance_to(sites[0].p)
	if d>1.64 or g.city.room_at(g.player.p)!=sites[0].index:return
	if g.near_item!=null and g.player.p.distance_to(g.near_item.p)<d:return
	nearby=g.visible_line(g.feet(g.player),sites[0].p)

func begin():
	if not g.grounded or g.slide>0 or g.casting>=0 or g.wheel_held:
		g.tell("站稳并结束其他操作后再接收",1.2)
		return
	tuning=true
	elapsed=0.
	ticks=0
	g.tapped=false
	g.volley=0
	g.sfx.play("open",.45)

func cancel():
	tuning=false
	elapsed=0.

func tick(dt):
	if not tuning:return
	if not nearby or not g.controls.down.has("use") or g.overlay!="" or not g.grounded or g.running or g.slide>0 or g.wheel_held or g.casting>=0 or g.controls.down.has("fire"):
		cancel()
		return
	elapsed+=dt
	if elapsed>=(ticks+1)*HOLD*.25 and ticks<3:
		ticks+=1
		g.sfx.play("tick",.43)
	if elapsed<HOLD:return
	cancel()
	var follow=tracking() or g.pin==null
	step=1
	nearby=false
	sites[0].sign.text="已接收"
	g.log_raid("接收寻迹信号",2)
	var target=sites[1]
	target.sign.text="金湾密箱"
	var goods=g.container_contents(target.p,"strong")
	cache=g.add_case(target.p,"strong",goods,false,target.model)
	cache.room=target.index
	cache.relay=true
	g.city.districts[target.index].bins.append(cache)
	if follow:g.pin=target.p
	g.sfx.play("rare",.69)
	g.tell("密箱已解锁  ·  "+target.code+" "+target.name+"正门内侧",3.6)

func complete():
	if step!=1 or cache==null or not cache.known:return
	if tracking():g.pin=null
	step=2
	unsealed=true
	g.log_raid("开启金湾密箱",2)
	sites[1].sign.text="已开启"
	g.sfx.play("coin",.7)
	g.tell("寻迹完成  ·  成功撤离可另得 "+g.money(payout())+" 蛙币",3.)

func payout():
	return [12000,24000,36000,48000][g.difficulty]

func settle(win):
	if win and unsealed and reward==0:
		reward=payout()
		g.coins+=reward
	sites.clear()
	cache=null
