extends RefCounted

# Positions are in the game's 1600 by 900 canvas. Each finger owns a role
# until release, even when it moves over another button.
const CENTER=Vector2(205,656)
const BUTTONS=[
	["fire",120,387,65,"开火"],["shoot",1390,490,79,"开火"],
	["aim",1510,362,53,"瞄准"],["jump",1513,595,52,"跳跃"],
	["crouch",1382,652,51,"蹲"],["prone",1514,720,47,"趴"],
	["bag",435,82,44,"背包"],["pause",332,82,40,"暂停"],
	["view",1070,77,41,"视角"],["mark",1171,77,40,"标记"],
	["lean_l",1251,286,39,"左探"],["lean_r",1353,286,39,"右探"],
	["laugh",348,372,41,"大笑"],["shoulder",452,372,41,"换肩"],
	["wheel",440,739,58,"补给"],["smoke",547,631,44,"幕布"],
	["use",1195,580,61,"交互"],["rotate",1114,809,49,"换弹"],
	["switch",1114,697,46,"切枪"],["cycle",558,743,44,"换投"],["toss",1263,706,51,"投掷"]]
const LABELS={"forward":"摇杆","back":"","left":"","right":"","sprint":"外推","jump":"跳跃","crouch":"蹲","prone":"趴","fire":"开火","aim":"瞄准","lean_l":"左探","lean_r":"右探","view":"视角","shoulder":"换肩","mark":"标记","use":"交互","bag":"背包","map":"小地图","rotate":"双指","wheel":"补给","smoke":"幕布","laugh":"","switch":"切枪","cycle":"换投","toss":"投掷"}
const GUIDE=[
	["移动与观察","左下摇杆移动，推至外圈奔跑。右侧空白处滑动转向，点视角切换人称。"],
	["搜索与撤离","靠近目标点交互，拉闸、接收信号和特殊撤离需持续按住。点小地图查路线。"],
	["背包整理","双击物品拾取或放回。拖动时另一指轻点可旋转，拖到最右侧红区丢弃。"],
	["保险箱","长按物品快速转移，或直接拖入保险箱。撤离失败仍会保留箱内物资。"],
	["枪械","点切枪轮换主枪、副枪与刀。点换投选择投掷物，按住投掷滑动预瞄，松手投出。"],
	["补给","按住补给，向所需方向滑动并松开使用。移回起点取消，再点可打断治疗。"],
	["姿态","跑动时点蹲可滑铲。点趴伏地，点跳跃起身。点左探或右探切换，再点复位。"],
	["联机","电脑和手机使用同一版本。局域网粘贴邀请，异地由电脑开樱花隧道。"],
	["短时断线","双方保持游戏在前台，等待自动重连。切到后台太久可能无法恢复对局。"]]
var fingers={}
var move=Vector2.ZERO
var stick=CENTER
var menu_id=-1
var origin=Vector2.ZERO
var down_time=0
var last_up=-1000
var last_pos=Vector2.ZERO
var keyboard=false
var caps=false
var changed=false
var before=""
var sprint=false
var gesture=false

func reset(g):
	fingers.clear()
	move=Vector2.ZERO
	stick=center
	editing=-1
	sprint=false
	keyboard=false
	menu_id=-1
	last_up=-1000
	gesture=false
	g.dragging=false

func clear_play(g):
	reset(g)
	g.controls.down.clear()
	g.peek=0.
	g.close_wheel()
	g.tapped=false
	g.volley=0

func can_use(g):
	return (g.map_id==1 and g.city.nearby>=0) or g.near_item!=null or g.storm.near>=0 or g.market.near>=0 or g.relay.nearby

func enabled(g,id):
	if id=="use":return can_use(g) or g.controls.down.has("use")
	if id=="shoulder":return not g.first_person
	return true

func action(g,p):
	for spec in buttons:
		if enabled(g,spec[0]) and p.distance_to(Vector2(spec[1],spec[2]))<spec[3]+3:return spec[0]
	if p.distance_to(center)<151.*scale_pad:return "stick"
	if Rect2(23,18,272,250).has_point(p):return "map"
	if can_use(g) and Rect2(552,563,491,90).has_point(p):return "use"
	if Rect2(1220,794,350,83).has_point(p):return "rotate"
	if center==CENTER and p.x<376 and p.y>473:return "stick"
	return "look"

func steering(g,p):
	var raw=(p-stick)/scale_pad
	move=raw.limit_length(100.)/100.
	if move.length()<.115:move=Vector2.ZERO
	var run=raw.length()>(102. if sprint else 120.)
	if run!=sprint:
		sprint=run
		g.field_button("sprint",run)

func look(g,delta):
	var sens=(.00155+g.settings[3]*.0038)*(g.ZOOM[g.player.gun]/76. if g.aimed else 1.)
	g.yaw-=delta.x*sens
	g.pitch=clampf(g.pitch-delta.y*sens,-1.30 if g.first_person else -1.02,1.24 if g.first_person else .75)

func field_touch(g,e):
	var p=e.position
	var i=e.index
	if e is InputEventScreenDrag:
		if not fingers.has(i):return
		var info=fingers[i]
		var delta=p-info.last
		info.last=p
		match info.id:
			"stick":steering(g,p)
			"look","shoot","toss":
				if not g.wheel_held:look(g,delta)
			"wheel":
				g.wheel_vector=Vector2.ZERO
				g.wheel_motion(p-info.first)
		return
	if not e.pressed:
		if not fingers.has(i):return
		var id=fingers[i].id
		fingers.erase(i)
		if id=="stick":
			move=Vector2.ZERO
			stick=center
			sprint=false
			g.field_button("sprint",false)
		elif id in ["fire","shoot"]:
			for f in fingers.values():
				if f.id in ["fire","shoot"]:return
			g.field_button("fire",false)
		elif id=="wheel" and e.canceled:g.close_wheel()
		elif id=="toss" and e.canceled:g.controls.down.erase(id)
		elif id not in ["look","aim","lean_l","lean_r"]:g.field_button(id,false)
		return
	var id=action(g,p)
	for info in fingers.values():
		if info.id==id:return
	fingers[i]={"id":id,"first":p,"last":p}
	match id:
		"stick":
			stick=center if center!=CENTER or p.distance_to(center)<160. else Vector2(clampf(p.x,130.,260.),clampf(p.y,570.,742.))
			steering(g,p)
		"look":pass
		"bag","map","pause":g.panel(id)
		"aim":g.field_button("aim",not g.controls.down.has("aim"))
		"lean_l","lean_r":
			var on=g.controls.down.has(id)
			g.field_button("lean_l",false)
			g.field_button("lean_r",false)
			if not on:g.field_button(id,true)
		"shoot","fire":g.field_button("fire",true)
		_:g.field_button(id,true)

func click(g,p,pressed,dbl=false,button=MOUSE_BUTTON_LEFT):
	var ev=InputEventMouseButton.new()
	ev.position=p
	ev.button_index=button
	ev.pressed=pressed
	ev.double_click=dbl
	g._input(ev)

func menu_touch(g,e):
	var p=e.position
	var now=Time.get_ticks_msec()
	if e is InputEventScreenDrag:
		if e.index!=menu_id:return
		if p.distance_to(origin)>13.:gesture=true
		if not gesture:return
		var m=InputEventMouseMotion.new()
		m.position=p
		m.relative=p-g.pointer
		m.button_mask=MOUSE_BUTTON_MASK_LEFT
		g._input(m)
		return
	if e.pressed:
		if menu_id!=-1:
			if not g.drag.is_empty():
				gesture=true
				g.rotate_item()
			return
		if keyboard:
			key_action(g,g.ui.at(p))
			return
		var hit=g.ui.at(p)
		if g.overlay=="lan" and hit in ["lan:address","lan:secret","lan:local_port"]:
			g.act(hit)
			before=g.duel.get(g.duel.focus)
			changed=false
			caps=false
			keyboard=true
			return
		menu_id=e.index
		origin=p
		gesture=false
		down_time=now
		var dbl=now-last_up<335 and p.distance_to(last_pos)<36.
		if dbl:last_up=-1000
		click(g,p,true,dbl)
	elif e.index==menu_id:
		menu_id=-1
		if e.canceled:
			g.cancel_drag()
			g.dragging=false
			last_up=-1000
			return
		var held=now-down_time>475 and not gesture
		if held and not g.drag.is_empty():
			g.cancel_drag()
			click(g,origin,true,false,MOUSE_BUTTON_RIGHT)
		if held and g.overlay=="map":g.pin=null
		click(g,p if gesture else origin,false)
		if not gesture and not held:
			last_up=now
			last_pos=p
		else:last_up=-1000
		g.ui.hot=""

func handle(g,e):
	if g.overlay=="layout":edit_event(g,e)
	elif g.screen=="field" and g.overlay=="":field_touch(g,e)
	else:menu_touch(g,e)

func key_action(g,code):
	var d=g.duel
	if code=="kb:cancel":
		d.set(d.focus,before)
		d.message=""
		keyboard=false
	elif code=="kb:done":
		keyboard=false
		d.selected=false
		d.message=""
	elif code=="kb:case":caps=not caps
	elif code=="kb:paste":
		d.paste(DisplayServer.clipboard_get())
		if d.message=="":keyboard=false
	elif code=="kb:clear":
		d.set(d.focus,"")
		changed=true
	elif code=="kb:del":
		d.set(d.focus,d.get(d.focus).left(-1))
		changed=true
	elif code.begins_with("kbchar:"):
		var c=code.substr(7)
		var ev=InputEventKey.new()
		ev.unicode=c.unicode_at(0)
		d.selected=not changed and d.focus=="local_port"
		d.type_address(0,ev)
		changed=true

func draw_keyboard(ui):
	var d=ui.g.duel
	ui.buttons.clear()
	ui.box(0,0,1600,900,Color("06273894"),0)
	ui.glass(151,156,1298,612,38,Color("f0fffffc"))
	var text=d.get(d.focus)
	if d.focus=="secret" and not d.reveal:text="•".repeat(text.length())
	if text.length()>52:text="…"+text.right(51)
	ui.tx(197,218,{"address":"联机地址","secret":"房间密码","local_port":"本机端口"}[d.focus],26,ui.DARK,true)
	ui.box(349,187,760,62,ui.WHITE,18,ui.SEA,2)
	ui.tx(371,218,text+"│",23,ui.SEA,true,0,716)
	ui.btn(1124,186,129,64,"粘贴","kb:paste",5,22)
	ui.btn(1265,186,135,64,"清空","kb:clear",0,22)
	var rows=["1234567890","qwertyuiop","asdfghjkl.","zxcvbnm-:"]
	for j in rows.size():
		var chars=rows[j].to_upper() if caps else rows[j]
		for i in chars.length():
			var c=chars[i]
			var ok=d.focus=="address" or (j==0 or (d.focus=="secret" and c not in ".-:"))
			var x=197+i*121
			var y=278+j*87
			if ok:ui.btn(x,y,111,76,c,"kbchar:"+c,4,29)
			else:ui.box(x,y,111,76,Color("dceeed"),17)
	ui.btn(1286,539,111,76,"退格","kb:del",0,20)
	ui.btn(197,652,192,73,"取消","kb:cancel",0,22)
	if d.focus!="local_port":ui.btn(403,652,190,73,"小写" if caps else "大写","kb:case",5,22)
	ui.tx(837,689,d.message if d.message!="" else "也可以直接粘贴房主的完整邀请",18,ui.ROSE if d.message!="" else ui.GRAY,true,.5,456)
	ui.btn(1085,652,311,73,"完成","kb:done",2,23)

func hud(ui):
	var g=ui.g
	if g.wheel_open():return
	var ink=Color("092c3fb0",.69*opacity)
	var edge=Color("e5ffff85",.52*opacity)
	var bright=Color("8cfde5")
	var active=Color("09a78bbc")
	var x=stick.x
	var y=stick.y
	ui.draw_set_transform(stick,0.,Vector2.ONE*scale_pad)
	x=0
	y=0
	ui.dot(x,y,112,Color("0a2d4061"))
	ui.ring(x,y,110,bright if sprint else edge,3)
	ui.ring(x,y,77,Color("e7ffff3d"),2)
	for j in 2:
		var t=y-137.-j*11.
		ui.seg(x-18,t+10,x,t,bright if sprint else edge,4)
		ui.seg(x,t,x+18,t+10,bright if sprint else edge,4)
	var knob=move*74.
	ui.dot(knob.x,knob.y,43,Color("c5fffab0") if not sprint else bright)
	ui.ring(knob.x,knob.y,42,ui.WHITE,2.)
	if sprint:ui.pill(x-47,y+122,94,"奔跑",ink,bright,18,37)
	ui.draw_set_transform(Vector2.ZERO)
	for spec in buttons:
		var id=spec[0]
		if not enabled(g,id):continue
		var r=spec[3]
		x=spec[1]
		y=spec[2]
		var label=spec[4]
		var firing=id in ["fire","shoot"]
		var held=g.controls.down.has("fire" if firing else id)
		if id=="aim":held=g.aimed
		if id=="crouch":
			held=g.stance==1
			label="滑铲" if g.running else ("起身" if held else "下蹲")
		if id=="prone":
			held=g.stance==2
			label="起身" if held else "趴下"
		if id=="jump" and g.stance==2:label="起身"
		if id=="cycle":label="换投"
		if id=="toss":label=g.tactics.NAMES[g.tactics.pick].left(2)+"×"+str(g.tactics.counts[g.tactics.pick])
		if id=="rotate":held=g.reloading>0.
		if id=="use":label="长按" if g.market.near>=0 or g.relay.nearby else ("搜索" if g.near_item!=null else "交互")
		ui.dot(x,y,r,active if held else (Color("006f70dc",.87*opacity) if id=="use" else ink))
		ui.ring(x,y,r-1,bright if held or id=="use" or firing else edge,3 if held else 2)
		if firing:
			ui.ring(x,y,r*.53,Color("caffeeb9"),2.5)
			for j in 4:
				var arm=Vector2.RIGHT.rotated(PI*.5*j)
				var a=Vector2(x,y)+arm*(r*.41)
				var b=Vector2(x,y)+arm*(r*.70)
				ui.seg(a.x,a.y,b.x,b.y,bright,4)
		if id=="wheel":
			ui.small_icon(x,y-14,"med",bright,1.)
			ui.tx(x,y+20,"长按补给",17,ui.WHITE,true,.5)
		elif id=="smoke":
			ui.tx(x,y-10,label,18,ui.WHITE,true,.5)
			ui.tx(x,y+14,g.mists,18,bright,true,.5)
		else:ui.tx(x,y,label,23 if id=="use" else (16 if id=="toss" else (18 if firing else 20)),Color(ui.WHITE,opacity),true,.5)

var buttons=BUTTONS.duplicate(true)
var center=CENTER
var scale_pad=1.
var opacity=1.
var fps=60
var draft=[]
var focus=1
var editing=-1
var offset=Vector2.ZERO
var shade=1.
var lower=false
var warning=""

func serialize():
	var rows=[]
	for s in buttons:rows.append([s[1],s[2],s[3]])
	rows.append([center.x,center.y,roundi(scale_pad*112.)])
	return {"fps":fps,"alpha":opacity,"rows":rows}

func keep_in(b):
	var margin=b[3]+(10 if b[0]!="stick" else 14)
	b[1]=clampi(roundi(b[1]),margin,1600-margin)
	b[2]=clampi(roundi(b[2]),margin,900-margin)

func restore(d):
	if not d is Dictionary:return
	fps=30 if d.get("fps",60)==30 else 60
	if typeof(d.get("alpha")) in [TYPE_FLOAT,TYPE_INT]:opacity=clampf(d.alpha,.4,1.)
	var rows=d.get("rows",[])
	if not rows is Array:return
	if rows.size()==BUTTONS.size()-2:
		rows=rows.duplicate(true)
		for j in range(BUTTONS.size()-3,BUTTONS.size()):rows.insert(rows.size()-1,BUTTONS[j].slice(1,4))
	if rows.size()!=BUTTONS.size()+1:return
	var all=BUTTONS.duplicate(true)
	all.append(["stick",205,656,112,"摇杆"])
	for i in all.size():
		var a=rows[i]
		if not a is Array or a.size()!=3:return
		for n in a:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT]:return
		var b=all[i]
		b[1]=a[0]
		b[2]=a[1]
		b[3]=clampi(roundi(a[2]),maxi(35,roundi(b[3]*.7)),roundi(b[3]*1.45))
		keep_in(b)
	var pad=all.pop_back()
	buttons=all
	center=Vector2(pad[1],pad[2])
	scale_pad=pad[3]/112.
	stick=center

func start_edit(g):
	draft=buttons.duplicate(true)
	draft.append(["stick",center.x,center.y,roundi(scale_pad*112.),"摇杆"])
	shade=opacity
	warning=""
	lower=false
	g.panel("layout")

func conflict():
	for i in draft.size():
		var b=draft[i]
		var p=Vector2(b[1],b[2])
		if Rect2(23,18,272,250).grow(b[3]*.5).has_point(p):return "请避开小地图"
		for j in i:
			var a=draft[j]
			if p.distance_to(Vector2(a[1],a[2]))<maxf(a[3],b[3])+6.:return "请分开「"+b[4]+"」和「"+a[4]+"」"
	return ""

func adjust(g,cmd):
	var b=draft[focus]
	var normal=112 if focus==BUTTONS.size() else BUTTONS[focus][3]
	match cmd:
		"shift":lower=not lower
		"small","big":
			b[3]=clampi(b[3]+(5 if cmd=="big" else -5),maxi(35,roundi(normal*.7)),roundi(normal*1.45))
			keep_in(b)
		"fade","show":shade=clampf(shade+(.1 if cmd=="show" else -.1),.4,1.)
		"default":
			draft=BUTTONS.duplicate(true)
			draft.append(["stick",205,656,112,"摇杆"])
			shade=1.
		"cancel":g.panel("options")
		"save":
			if conflict()!="":return
			buttons=draft.slice(0,BUTTONS.size()).duplicate(true)
			center=Vector2(draft[-1][1],draft[-1][2])
			scale_pad=draft[-1][3]/112.
			opacity=shade
			g.panel("options")
			g.save_profile(g.screen=="field")
			g.tell("触控布局已保存")
	warning=conflict()

func edit_event(g,e):
	var p=e.position
	if e is InputEventScreenDrag:
		if editing==e.index:
			var b=draft[focus]
			b[1]=p.x+offset.x
			b[2]=p.y+offset.y
			keep_in(b)
			warning=conflict()
		return
	if not e.pressed:
		if editing==e.index:editing=-1
		return
	if editing>=0:return
	var hit=g.ui.at(p)
	if hit.begins_with("edit:"):
		adjust(g,hit.get_slice(":",1))
		return
	var best=999.
	for i in draft.size():
		var b=draft[i]
		var delta=Vector2(b[1],b[2])-p
		if delta.length()<=b[3]+6 and delta.length()<best:
			best=delta.length()
			focus=i
			offset=delta
			editing=e.index

func editor(ui):
	ui.draw_rect(Rect2(0,0,1600,900),Color("102d45ec"))
	for x in range(0,1600,50):ui.seg(x,0,x,900,Color("b4fff513"),1)
	for y in range(0,900,50):ui.seg(0,y,1600,y,Color("b4fff513"),1)
	ui.box(23,18,272,250,Color("81bddb33"),36)
	ui.tx(155,140,"小地图",22,ui.LIGHT,true,.5)
	for i in draft.size():
		var b=draft[i]
		var col=Color("68ffce") if focus==i else Color("d7f7ff")
		ui.dot(b[1],b[2],b[3],Color("178b89" if i==focus else "134560",shade))
		ui.ring(b[1],b[2],b[3],col,4 if i==focus else 2)
		ui.tx(b[1],b[2],b[4],20,col,true,.5)
	var y=724 if lower else 165
	ui.glass(506,y,597,153,30,Color("eefffff9"))
	ui.tx(534,y+31,draft[focus][4]+"  ·  直径 "+str(draft[focus][3]*2),17,ui.DARK,true)
	ui.tx(807,y+31,"不透明度 %d%%"%roundi(shade*100.),17,ui.DARK,true)
	for a in [[675,8,48,"−","small"],[730,8,48,"+","big"],[932,8,48,"−","fade"],[987,8,48,"+","show"],[525,62,128,"移动面板","shift"],[662,62,125,"恢复默认","default"],[798,62,114,"取消","cancel"],[923,62,157,"保存布局","save"]]:
		ui.btn(a[0],y+a[1],a[2],46,a[3],"edit:"+a[4],2 if a[4]=="save" else 0,18)
	ui.tx(806,y+130,warning if warning!="" else "拖动调整位置，选中按键可调整大小",17,Color("c13b31") if warning!="" else ui.SEA,true,.5)
