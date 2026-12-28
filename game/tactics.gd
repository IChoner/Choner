extends RefCounted

const NAMES=["破片弹","闪光弹","烟雾弹","燃烧弹","笑声诱饵","大笑震爆弹"]
const COST=[12000,6500,3500,10500,2800,8800]
const COLORS=["f98c52","ffdc70","83bcea","f6656e","4cdcbc","c797ff"]
const RADIUS=[5.4,8.,3.,3.5,27.,6.]
var clips=[]
var swap=0.
var counts=[]
var pick=0
var live=[]
var fires=[]
var flash=0.
var delay=0.
var preview=PackedVector3Array()
var remote_counts=[0,0,0,0,0,0]
var last_ai=-8.
var extras=[]
var remote_throw_clock=0

func start(g):
	extras=g.kitplus.duplicate()
	g.kitplus.fill(0)
	g.heals+=extras[0]
	g.mists+=extras[1]
	g.storm.pills+=extras[2]
	var n=mini(g.side_limit,g.side_stock)
	g.side_stock-=n
	clips=[[g.ammo,g.mag],[n,mini(n,g.MAGS[g.SIDE])],[0,0]]
	counts=g.belt.duplicate()
	g.belt.fill(0)
	choose(0)

func choose(start):
	for j in 6:
		var k=(start+j)%6
		if counts[k]>0:
			pick=k
			return

func settle(g,win):
	clips[slot(g,g.player.gun)]=[g.ammo,g.mag]
	if win:
		g.return_rounds(clips[0][0])
		g.side_stock+=clips[1][0]
		g.belt=counts.duplicate()
		var remaining=[g.heals,g.mists,g.storm.pills]
		for i in 3:g.kitplus[i]=mini(extras[i],remaining[i])
	return clips[0][0]+clips[1][0]

func slot(g,id):
	return 0 if id<g.PRIMARY else (1 if id==g.SIDE else 2)

func equip(g,u,id):
	if u.gun==id:return
	u.gun=id
	u.body.gun.hide()
	u.body.gun.queue_free()
	u.body.equip(g.gun_model(id))

func change(g):
	if swap>0. or g.wheel_held or g.casting>=0 or g.player.laugh>1.37 or g.relay.tuning:return
	var i=slot(g,g.player.gun)
	clips[i]=[g.ammo,g.mag]
	i=(i+1)%3
	if i==1 and clips[i][0]==0:i=2
	equip(g,g.player,[g.gun_id,g.SIDE,g.BLADE][i])
	g.ammo=clips[i][0]
	g.mag=clips[i][1]
	g.volley=0
	g.tapped=false
	g.reloading=0.
	g.aimed=false
	g.focus_blend=0.
	g.handheld.hide()
	g.handheld.queue_free()
	g.view_model()
	g.weapon.chain=0
	g.weapon.last=9.
	g.weapon.peak=0.
	swap=.24
	g.sfx.play("lock")
	if g.duel.playing:g.duel.send(["equip",g.player.gun])

func heard(g,point,radius,source):
	if g.duel.playing:return
	for u in g.units:
		if not u.alive or u.n==0 or u.n==source or u.flee or u.guard or u.aim!=null or absf(point.y-u.p.y)>4.:continue
		var dist=point.distance_to(u.p)
		if dist>radius or (u.elite and dist>13.):continue
		if dist>radius*.62 and not g.visible_line(u.p,point):continue
		if u.role in ["鼠鼠","胆小"] and u.damage>2:continue
		u.threat=point+Vector3.RIGHT.rotated(Vector3.UP,u.n*1.7)*(.95-.21*g.difficulty)
		u.ttl=2.9+.62*g.difficulty
		u.planned=0.
		u.stand=0.

func origin(g):
	return g.feet(g.player)+Vector3.UP*(1.39-.46*g.low-.93*g.flat)

const STEP=1./60.
const FUSE=1.28
var bounce_marks=[]
var cached_origin=Vector3.INF
var cached_dir=Vector3.ZERO
var refresh_in=0.
var danger=false

func projectile(at,v):
	return {"point":at,"v":v,"left":FUSE,"bounces":0,"clock":0.}

func advance(g,a):
	var slice=minf(STEP,a.left)
	a.left=maxf(0.,a.left-slice)
	if a.bounces>=3:return false
	a.v.y-=17.*slice
	var q=a.point+a.v*slice
	var wall=g.ray(a.point,q)
	if not wall.is_empty():
		a.point=wall.position+wall.normal*.134
		a.v=a.v.bounce(wall.normal)*.34
		a.bounces+=1
		return true
	a.point=q
	return false

func trace(g):
	if not g.controls.down.has("toss") or counts[pick]<=0 or g.overlay!="" or delay>0. or swap>0. or g.casting>=0 or g.relay.tuning or g.wheel_held or g.player.laugh>1.37:
		preview.clear()
		return
	var p=origin(g)
	if preview.size()>0 and refresh_in>0. and p.distance_squared_to(cached_origin)<.0001 and g.look.distance_squared_to(cached_dir)<.000001:
		danger=pick in [0,1,3,5] and visible(g,preview[-1],g.player,RADIUS[pick])
		return
	cached_origin=p
	cached_dir=g.look
	refresh_in=.15
	preview.clear()
	bounce_marks.clear()
	var a=projectile(p,g.look*14.+Vector3.UP*4.2)
	for i in 78:
		var bounced=advance(g,a)
		var last=a.left<=0. or a.bounces==3
		if bounced or last or i%3==2:
			if bounced and not last:bounce_marks.append(preview.size())
			preview.append(a.point)
		if last:break
	danger=pick in [0,1,3,5] and visible(g,a.point,g.player,RADIUS[pick])

func draw(ui):
	var g=ui.g
	if preview.is_empty() or not g.controls.down.has("toss"):return
	var col=Color("ff946c") if danger else Color(COLORS[pick]).lightened(.45)
	for i in preview.size():
		if g.cam.is_position_behind(preview[i]):continue
		var q=g.cam.unproject_position(preview[i])
		var last=i==preview.size()-1
		ui.dot(q.x,q.y,5 if last else 2.7,col)
		if i in bounce_marks:ui.ring(q.x,q.y,7,col,2.)
		if last:
			ui.ring(q.x,q.y,14,col,2.5)
			ui.pill(clampf(q.x-91,10.,1408.),clampf(q.y-60,15.,835.),182,("注意自伤" if danger else NAMES[pick])+"   %d 米"%roundi(preview[i].distance_to(g.player.p)),ui.PANEL,col,17,33)

func use(g):
	if counts[pick]<=0:
		g.tell("投掷袋为空，出发前可在仓库装填")
		return
	if delay>0. or swap>0. or g.casting>=0 or g.relay.tuning or g.wheel_held or g.player.laugh>1.37:return
	var at=origin(g)
	var v=g.look*14.+Vector3.UP*4.2
	if g.duel.playing:g.duel.send(["toss",pick,at.x,at.y,at.z,v.x,v.y,v.z])
	launch(g,0,pick,at,v)
	delay=1.25
	g.reloading=0.
	g.volley=0
	g.player.cd=maxf(.37,g.player.cd)
	counts[pick]-=1
	choose(pick+1)

func launch(g,owner,k,at,v):
	var node=Node3D.new()
	g.field.add_child(node)
	node.position=at
	g.gear.model=node
	g.gear.disk(0,0,0,.112,.245,COLORS[k],Vector3.ZERO,.09,12)
	g.gear.disk(0,.128,0,.072,.066,"202c42",Vector3.ZERO)
	g.gear.hoop(0,.015,0,.107,.015,"fff1cd",Vector3.ZERO)
	g.gear.hoop(.06,.18,0,.053,.012,"ffdf79")
	g.units[owner].arm=.26
	var a=projectile(at,v)
	a.node=node
	a.owner=owner
	a.k=k
	live.append(a)
	g.audio_at("throw",at,18.)

func visible(g,at,u,r):
	var p=g.feet(u)+Vector3.UP*(.87*u.size-(.58*g.flat+.23*g.low if u.n==0 else 0.))
	return p.distance_to(at)<r and g.ray(at,p).is_empty()

func harm(g,u,owner,n,effect):
	if g.duel.playing and u.n!=0:return
	g.hit(u,owner,1,0,-1,1,n,effect)

func explode(g,owner,k,at):
	g.burst(at,COLORS[k])
	if k==2:
		g.cloud(at)
		return
	if k==4:
		g.audio_at("laugh",at,27.)
		if at.distance_to(g.player.p)<27.:g.sound_mark.append({"p":at,"time":2.})
		heard(g,at,27.,owner)
		return
	g.audio_at("break",at,29.)
	heard(g,at,19.,owner)
	if k==3:
		var node=Node3D.new()
		g.field.add_child(node)
		node.position=at
		g.gear.model=node
		for i in 26:
			var off=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*sqrt(i*.41)
			if g.ray(at,at+off).is_empty():
				g.gear.orb(off.x,.026,off.z,1.2,.12,1.2,"ff631078")
				g.gear.orb(off.x,.21,off.z,.57,.52,.57,"ffbf259b")
				var flame=g.gear.disk(off.x,.43,off.z,.28,1.,"ff782798",Vector3(8,0,i%5*5-10),.015,9)
				flame.scale.y=.79+.25*(i%3)
				g.gear.disk(off.x,.28,off.z,.18,.58,"ffec86cf",Vector3.ZERO,.015,8)
		batch_flames(node)
		fires.append({"node":node,"at":at,"owner":owner,"left":4.3,"tick":0.})
		return
	for u in g.units:
		if not u.alive or not visible(g,at,u,RADIUS[k]):continue
		if k==0:
			var amount=clampi(10-roundi(u.p.distance_to(at)*1.6),2,9)
			harm(g,u,owner,amount,k)
			if g.screen!="field":return
		elif k==1:
			if u.n==0:
				var facing=g.look.dot(g.cam.position.direction_to(at))
				flash=maxf(flash,1.65 if facing>0. else .53)
			elif not g.duel.playing:
				u.blind=2.1
				u.aim=null
		elif k==5 and (u.n==0 or not g.duel.playing):
			u.cool=0.
			g.laugh(u)

func batch_flames(node):
	var groups={}
	for piece in node.get_children():
		var key=[piece.mesh,piece.material_override]
		if not groups.has(key):groups[key]=[]
		groups[key].append(piece.transform)
		piece.free()
	for key in groups:
		var mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=key[0]
		mesh.instance_count=groups[key].size()
		for j in mesh.instance_count:mesh.set_instance_transform(j,groups[key][j])
		var layer=MultiMeshInstance3D.new()
		layer.multimesh=mesh
		layer.material_override=key[1]
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(layer)

func update(g,dt):
	refresh_in-=dt
	trace(g)
	swap=maxf(0.,swap-dt)
	delay=maxf(0.,delay-dt)
	flash=maxf(0.,flash-dt)
	for j in range(live.size()-1,-1,-1):
		var a=live[j]
		a.clock+=dt
		while a.left>0. and a.clock+.000001>=minf(a.left,STEP):
			a.clock-=minf(a.left,STEP)
			advance(g,a)
		a.node.position=a.point
		if a.bounces<3:a.node.rotate_x(dt*8.)
		if a.left<=0.:
			var at=a.node.position
			a.node.queue_free()
			live.remove_at(j)
			if not g.duel.playing or g.duel.host:
				if g.duel.playing:g.duel.send(["blast",1-a.owner,a.k,at.x,at.y,at.z])
				explode(g,a.owner,a.k,at)
				if g.screen!="field":return
	for j in range(fires.size()-1,-1,-1):
		var f=fires[j]
		f.left-=dt
		f.tick-=dt
		f.node.scale.y=(.88+.22*sin(f.left*17.))*minf(1.,f.left*2.) if f.left>0. else .01
		if f.tick<=0. and f.left>0.:
			g.burst(f.at+Vector3.UP*.35,"ffb731")
			f.tick=.72
			for u in g.units:
				if u.alive and visible(g,f.at,u,3.5):
					harm(g,u,f.owner,2,3)
					if g.screen!="field":return
		if f.left<=0.:
			f.node.queue_free()
			fires.remove_at(j)
