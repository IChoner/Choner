extends "res://ui_items.gd"

func nav():
	glass(42,28,1516,82,32,Color("f8fffff2"))
	draw_texture_rect(title_icon,Rect2(61,41,56,56),false)
	tx(131,67,"奶蛙行动",25,DARK,true)
	seg(265,51,265,87,DIV,2)
	for i in 5:
		var x=286+i*145
		var name1=["home","stock","shop","gallery","tasks"][i]
		var sel=g.tab==name1 or (g.tab=="prep" and name1=="stock")
		var id="tab:"+name1
		if sel or id==hot:box(x,41,130,56,HEAVY if sel else Color("d8f3ef"),22)
		small_icon(x+30,68,["home","pack","cart","diamond","task"][i],LIGHT if sel else SEA,.79)
		tx(x+82,68,["休息室","仓库","交易所","收藏室","任务"][i],19,WHITE if sel else DARK,true,0.5)
		tag(x,41,130,56,id)
		if i==4 and (g.ready_count()>0 or g.mission_complete() or g.player_level()>g.bonus_level):dot(x+119,52,5,Color("fa734e"))
	var cc=g.money(g.coins)
	box(1083,43,219,52,Color("f0f6ed"),22)
	emblem(1110,69,1.30)
	tx(1140,70,cc,24,DARK,true,0,152,true)
	seg(1320,51,1320,87,DIV,2)
	for j in 3:
		var a=["open:help","open:options","open:quit"][j]
		var xx=1367+j*70
		dot(xx,69,25,Color("cef1ec") if a==hot else Color("ffffffd0"))
		if not j:tx(xx,67,"?",25,SEA,true,0.5)
		else:small_icon(xx,69,"settings" if j==1 else "exit",SEA,0.8)
		tag(xx-27,42,54,54,a)

func home():
	var d=g.difficulty
	var eligible=g.allows(d,g.gun_id)
	glass(58,133,425,710,35,Color("f7ffffef"))
	if g.map_id:lab_art()
	else:bay_art(d)
	btn(324,158,130,47,"切换地图","switch_map",5,18)
	btn(76,354,184,53,"风暴情报","open:storm",5,19)
	btn(273,354,192,53,"我的钥匙扣","open:keys",5,19)
	tx(83,443,"行动难度",19,DARK,true)
	tx(456,443,("12 分钟  /  %d 人 + 2 巡卫" if d>=2 else "12 分钟  /  %d 名常规对手")%g.BOT_COUNT[d],16,GRAY,true,1)
	box(76,465,390,59,Color("dfeef1"),22)
	for i in 4:
		var a="difficulty:"+str(i)
		var x=81+i*95
		var c=[SEA,Color("276fad"),Color("7a50a3"),Color("963e63")][i]
		if i==d or hot==a:box(x,470,94,49,c if i==d else WHITE,18)
		tx(x+47,494,g.LEVELS[i],19,WHITE if i==d else DARK,true,.5)
		tag(x,470,94,49,a)
	tx(85,553,"主楼二层录入掌纹  ·  一层乘梯进密库" if g.map_id else g.RISK[d],17,GRAY,false,0,368)
	var tone=SEA if eligible else ROSE
	pill(80,579,174,"限 %d 至 %d 级枪械"%[d+1,d+2],Color("ddf4ee") if eligible else Color("ffe6df"),tone,17,37)
	pill(267,579,195,"击退奖励   +%d 万"%int(g.KILL_PAY[d]/10000.),Color("fff0d5"),Color("935c14"),17,37)
	seg(82,632,458,632,DIV)
	small_icon(101,668,"pin",SEA,.85)
	tx(125,668,(("南门" if g.exit_at==1 else "北门") if g.map_id else ("外景街" if g.exit_at==1 else "后期楼"))+"   →   "+g.ZNAMES[g.exit_at],19,DARK,true)
	btn(332,646,128,45,"切换路线","route",0,17)
	var c=Color("17dbba") if hot=="start" else Color("30edc3")
	box(77,721,388,99,Color("098b84"),27)
	box(77,715,388,99,c,27,Color("acffe7"),2)
	tx(109,764,"出发配装",33,HEAVY,true)
	dot(409,764,29,HEAVY)
	arrow(409+sin(g.clock*3)*2,764,WHITE,1.05)
	tag(77,715,388,105,"start")
	glass(1158,133,384,503,34,Color("f7ffffef"))
	small_icon(1202,190,"shield",SEA,.93)
	tx(1234,190,"出发整备",25,DARK,true)
	btn(1394,164,120,65,"防具工坊","store:4",5,18)
	box(1180,246,340,116,Color("174958") if hot=="store:0" else HEAVY,22)
	for radius in [44,53]:ring(1246,304,radius,Color("acfbed22"),1.25)
	atlas_icon(1246,304,60+g.gun_id,116)
	tx(1313,284,g.GUNS[g.gun_id][0]+"  ·  "+g.TYPES[g.gun_id],20,WHITE,true)
	tx(1313,323,("免费保留  ·  换装" if g.gun_id==0 else "撤离失败丢枪  ·  换装") if eligible else "需要换装",16,LIGHT if eligible else AMBER,true)
	arrow(1491,306,LIGHT,.70)
	tag(1180,246,340,116,"store:0")
	for j in 4:
		var y=444+j*47
		var target="store:"+str(j+1) if j<2 else "workshop:"+str(j-2)
		if hot==target:box(1181,y-21,339,42,Color("dbf7ef"),14)
		if j>0:seg(1197,y-23,1504,y-23,DIV,1)
		if j<2:
			small_icon(1218,y,["pack","shield"][j],[SEA,Color("326ab2")][j],.79)
			tx(1252,y,[g.KITS[g.kit],"保险箱"][j],19,DARK,true)
			tx(1505,y,str(g.capacity(g.dims if j==0 else g.safe_size()))+" 格",18,GRAY,true,1)
		else:
			var a=g.armor[j-2]
			armor_mark(1218,y,j-2,Color(g.Outfit.COL[a[0]]),.67)
			tx(1252,y,g.Outfit.LABEL[j-2]+("  %d 级"%a[0] if a[0] else ""),19,DARK,true)
			tx(1505,y,("耐久  %d / %d"%[a[1],g.Outfit.HP[j-2][a[0]]] if a[1] else "待修复") if a[0] else "前往穿戴",17,SEA if a[1] else (ROSE if a[0] else GRAY),true,1)
		tag(1181,y-23,339,46,target)
	var ready=g.allows_ammo(d,g.grade)
	var ammo_line="%d 级弹  ·  带入 %d 发  ·  最高 %d 级"%[g.grade,g.carried(0),g.AMMO_MAX[d]] if ready else "%d 级弹超限  ·  最高 %d 级"%[g.grade,g.AMMO_MAX[d]]
	btn(1180,372,340,45,ammo_line+"   配装","tab:prep",5 if ready and g.carried(0)>0 else 3,17)
	glass(1158,655,384,188,31,Color("f7ffffef"))
	tx(1188,699,"奶蛙  %d 级"%g.player_level(),21,DARK,true)
	btn(1336,674,180,41,"近期战绩  ·  %d 局"%g.stats[0],"open:history",5,16)
	seg(1189,722,1509,722,DIV)
	tx(1188,755,"撤离率",16,GRAY,true)
	tx(1188,795,("%d%%"%roundi(100.*g.stats[1]/g.stats[0])) if g.stats[0]>0 else "—",28,SEA,true,0,115,true)
	seg(1310,748,1310,810,DIV)
	tx(1341,755,"最高带出",16,GRAY,true)
	tx(1341,795,g.money(g.stats[3]),25,DARK,true,0,174,true)
	glass(512,806,576,65,28,Color("f7ffffed"))
	btn(521,815,179,47,"双人对抗","duel",2,19)
	btn(708,815,166,47,"金湾黑市   →","store:5",5,18)
	btn(882,815,197,47,("停止大笑   " if g.preview_time>=0 else "捧腹大笑   ")+g.bind_name("laugh"),"preview",1,17)

var trail_key=[]
var trail=PackedVector2Array()
var trail_metres=0.

func route_path():
	if g.pin==null or g.storm.floor_id>=0:return PackedVector2Array()
	var origin=Vector2i(roundi(g.player.p.x),roundi(g.player.p.z))
	var key_=[g.city.get_instance_id(),origin,roundi(g.player.p.y),g.pin,g.city.authorized if g.map_id else false]
	if key_!=trail_key:
		trail_key=key_
		trail.clear()
		trail_metres=0.
		var destination=g.pin
		if g.map_id and g.city.in_cell(g.player.p)!=g.city.in_cell(g.pin):
			destination=g.city.BACK if g.city.in_cell(g.player.p) else (g.city.LOCK if g.city.authorized else g.city.BIOS)
		for point in g.city.loft.path(g,g.player.p,destination):
			if not trail.is_empty():trail_metres+=trail[-1].distance_to(Vector2(point))
			trail.append(Vector2(point))
	return trail

func route_draw(x,y,sc,full):
	var steps=route_path()
	if steps.size()<2:return
	var path=PackedVector2Array()
	for point in steps:path.append(Vector2(x,y)+point*sc)
	draw_polyline(path,Color("182f46ba"),5 if full else 3,true)
	draw_polyline(path,Color("ffb9f6"),2.3 if full else 1.5,true)
	if full:
		for i in range(0,path.size(),5):dot(path[i].x,path[i].y,2.7,WHITE)

func scanned(info):
	var n=0
	for c in info.bins:
		if c.credited:n+=1
	return n

func map_draw(x,y,sc,full):
	if g.map_id:
		abyss_draw(x,y,2.55 if full else .87,full)
		return
	var p=g.player.p
	var loc=Vector2(x+p.x*sc,y+p.z*sc)
	box(x-60*sc,y-48*sc,120*sc,96*sc,Color("183f49eb"),14)
	for i in range(-48,49,12):seg(x+i*sc,y-45*sc,x+i*sc,y+45*sc,Color("ffffff12"),1)
	for i in range(-36,37,12):seg(x-58*sc,y+i*sc,x+58*sc,y+i*sc,Color("ffffff12"),1)
	for info in g.city.districts:
		var rect=Rect2(Vector2(x,y)+info.area.position*sc,info.area.size*sc)
		var tint=Color(info.spec[2])
		var selected=g.pin!=null and g.pin in info.doors
		draw_rect(rect,Color(tint,.27 if selected else .13))
		draw_rect(rect,Color("ffb9f6") if selected else Color(tint,.78),false,2 if selected else 1)
	for clip in g.map_blocks:
		draw_rect(Rect2(Vector2(x,y)+clip.position*sc,clip.size*sc),Color("5c7c87"))
	var floor_=g.city.loft.page%3 if full else g.city.loft.level(p.y)
	if floor_>0:
		box(x-60*sc,y-48*sc,120*sc,96*sc,Color("0a2538aa"),14)
		if floor_==1:draw_rect(Rect2(x+41.2*sc,y-11*sc,5.6*sc,22*sc),Color("48a4a0"))
	for side in [-1,1]:
		if floor_>0:
			var r=Rect2(x+28*sc,y+(16.5*side-5.5)*sc,24*sc,11*sc)
			draw_rect(r,Color("367487"))
			draw_rect(r,GREEN,false,1.6)
			for f in g.city.loft.furniture:
				if f[0]==4.5*floor_:draw_rect(Rect2(Vector2(x,y)+f[1].position*sc,f[1].size*sc),Color("133346"))
		var sy=y+24*side*sc
		var end=54 if floor_==2 else 42
		seg(x+31*sc,sy,x+end*sc,sy,AMBER,2.7*sc)
		for j in range(32,end,2):seg(x+j*sc,sy-sc,x+j*sc,sy+sc,HEAVY,1.)
		seg(x+end*sc,sy,x+end*sc,sy-4*side*sc,AMBER,1.6*sc)
		if full:tx(x+29*sc,sy,"外梯",14,AMBER,true,1)
	route_draw(x,y,sc,full)
	for pos in g.city.entrances:
		if floor_>0:break
		dot(x+sc*pos.x,y+sc*pos.z,3.6 if full else 1.8,Color("71eaff"))
	for c in g.pickups:
		if c.used or c.kind=="vault" or not g.storm.same_floor(c):continue
		if g.city.loft.level(c.p.y)!=floor_:continue
		if not full and c.p.distance_to(g.player.p)>21:continue
		var pt=Vector2(x+c.p.x*sc,y+c.p.z*sc)
		draw_rect(Rect2(pt-Vector2.ONE*(3 if full else 2),Vector2.ONE*(6 if full else 4)),Color("efffff") if c.kind=="case" else AMBER)
	for i in 3:
		var q=g.GATES[i]
		var xx=x+q.x*sc
		var yy=y+q.z*sc
		var ok=g.exit_at==i or (i==2 and g.bus_ready())
		dot(xx,yy,10 if full else 5,GREEN if ok else Color("ec9c89"))
		if full:
			tx(xx,yy,g.ZNAMES[i].left(1),13,HEAVY,true,0.5)
			tx(xx+18,yy,g.ZNAMES[i],17,WHITE,true)
	if not g.gold_taken:dot(x,y,7 if full else 5,AMBER)
	if full:
		for info in g.city.districts:
			if floor_ and info.spec[0] in ["10","11"]:continue
			var center=Vector2(x,y)+info.area.get_center()*sc
			var tint=Color(info.spec[2])
			var sel=g.pin!=null and g.pin in info.doors
			box(center.x-14,center.y-10,28,20,Color("102f3c"),7,Color("ffb9f6") if sel else tint,1)
			tx(center.x,center.y,info.spec[0],15,tint,true,.5,26,true)
		for e in ([[0,-6,"培养室"],[0,30,"停机坪"]] if g.map_id else [[0,-6,"一号棚"],[43,39,"停车场"]]):
			pill(x+e[0]*sc-37,y+e[1]*sc-15,74,e[2],Color("092932cc"),WHITE,15,28)
	for i in g.ROOMS.size():
		if floor_>0:break
		var entry=g.storm.doors[i]
		var qx=x+entry.x*sc
		var qy=y+entry.z*sc
		var tone=GREEN if g.keyring[i]>0 or g.storm.opened[i] or g.storm.free_pass(i) else Color("aac0ca")
		if full:
			box(qx-22,qy-11,44,22,tone,8)
			tx(qx,qy,"%d号梯"%(i+1),13,HEAVY,true,.5,39)
		else:ring(qx,qy,3.8,tone,1.8)
	if g.storm.marker():
		var place=g.storm.location()
		var xy=Vector2(x+place.x*sc,y+place.z*sc)
		ring(xy.x,xy.y,(15 if full else 6)+1.7*sin(g.clock*4.),AMBER,2)
		if full:pill(xy.x-46,xy.y+13,92,g.storm.EVENTS[g.storm.event],AMBER,HEAVY,15,27)
	for sound in g.sound_mark:
		if not g.settings[5] or absf(sound.p.y-p.y)>5.:continue
		var xy=Vector2(x+sound.p.x*sc,y+sound.p.z*sc)
		ring(xy.x,xy.y,(2.-sound.time)*9.+3.,Color("ff9bbc",minf(1.,sound.time)),2.5)
	if g.relay.step<2 and (g.relay.tracking() or full):
		var loc2=g.relay.sites[g.relay.step].p
		var px=x+loc2.x*sc
		var py=y+loc2.z*sc
		var tone=GREEN if g.relay.step==0 else AMBER
		if not g.relay.tracking():
			dot(px,py,6,HEAVY)
			dot(px,py,3.6,tone)
			ring(px,py,8.+1.6*sin(3.*g.clock),tone,1.55)
	if full and g.city.loft.page==3:
		for i in 4:
			var point=g.market.points[i]
			var px=x+sc*point.x
			var py=y+sc*point.z
			var tint=GREEN if i>1 else AMBER
			ring(px,py,10,tint,2.)
			pill(clampf(px-44,347,963),py+13,92,g.market.NAMES[i],tint,HEAVY,15,26)
		for j in 3:
			var c=g.market.clues[j]
			var px=x+sc*c.p.x
			var py=y+sc*c.p.z
			dot(px,py,12,HEAVY)
			ring(px,py,12,GREEN if c.credited else AMBER,2)
			tx(px,py,str(j+1),16,WHITE,true,.5)
	if g.pin!=null:
		var wp=Vector2(x+g.pin.x*sc,y+g.pin.z*sc)
		ring(wp.x,wp.y,9,Color("ffbbfc"),3)
		dot(wp.x,wp.y,4,Color("ffbbfc"))
	var dir=Vector2(g.look.x,g.look.z).normalized()
	var r=13.0 if full else 9.0
	var a=PackedVector2Array([loc+dir*r*1.35,loc+dir.rotated(2.3)*r,loc+dir.rotated(-2.3)*r])
	draw_colored_polygon(a,WHITE)
	a.append(a[0])
	draw_polyline(a,SEA,2,true)

func map_screen():
	glass(47,95,1506,718,35,Color("f3fbfbfa"))
	title(80,143,g.MAP_NAMES[g.map_id],30)
	var page=g.city.loft.page
	if g.map_id:
		abyss_screen(page)
		return
	for i in 3:btn(342+81*i,121,76,42,["地面","二层","天台"][i],"floor:"+str(i),1 if page==i else 0,17)
	btn(589,121,121,42,"黑市情报","floor:3",1 if page==3 else 2,17)
	if page in [1,2]:btn(719,121,120,42,"标记连廊" if page==1 else "标记天台","sky",5,17)
	var hx=853 if page in [1,2] else 730
	if g.pin!=null and g.storm.floor_id<0 and route_path().size()>1:
		var estimate=ceili(trail_metres/6.6)
		var extra=8 if g.pin==g.GATES[g.exit_at] else 0
		var warning=extra>0 and g.time_left<estimate+extra+5
		var suffix="  ·  另需停留 8 秒" if extra else ""
		tx(hx,144,"路线约 %d 米   ·   奔跑约 %d 秒"%[ceili(trail_metres),estimate]+suffix+("    /    长按清除" if g.mobile else "    /    右键清除"),17,ROSE if warning else SEA,true,0,1302-hx)
	elif g.storm.floor_id>=0:
		tx(hx,144,"身处地下   ·   返回地面后显示导航路线",17,SEA,true)
	else:
		tx(hx,144,"楼后外梯上楼    ·    轻点标记    ·    长按清除" if g.mobile else "楼后金色外梯上楼    ·    左键标记地点    ·    右键清除",17,SEA,true,0,1300-hx)
	small_icon(1330,144,"clock",SEA,.76)
	tx(1404,144,g.mmss(g.time_left),26,SEA,true,.5,91,true)
	btn(1481,116,51,51,"×","resume",0,25)
	if page==3:
		var m=g.market
		tx(77,200,"特殊撤离",21,DARK,true)
		tx(318,200,"长按 "+g.bind_name("use"),16,SEA,true,1)
		for j in 4:
			var y=224+68*j
			var selected=g.pin==m.points[j]
			box(69,y,255,61,Color("fce4f6") if selected else WHITE,16,DIV,1)
			tx(85,y+19,m.NAMES[j],17,DARK,true)
			tx(308,y+19,"%.1f 秒"%m.DURATIONS[j],15,SEA,true,1)
			tx(85,y+43,m.detail(g,j),15,GRAY,true,0,222)
			tag(69,y,255,61,"special:"+str(j))
		box(69,510,255,279,HEAVY,22)
		tx(86,543,"黑市密码",19,WHITE,true)
		tx(306,543,m.code_text(),21,GREEN,true,1)
		tx(86,575,"标记并搜完以下三处容器",15,LIGHT)
		for j in 3:
			var c=m.clues[j]
			var y=595+43*j
			var tint=GREEN if c.credited else WHITE
			box(82,y,228,38,Color("30696f") if g.pin==c.p else Color("254756"),12)
			tx(94,y+19,str(j+1)+"   "+g.city.districts[c.room].spec[1],15,tint,true)
			tx(299,y+19,g.CONTAINERS[c.kind],14,tint,true,1,92)
			tag(82,y,228,38,"special:"+str(j+4))
		btn(83,733,226,42,"标记 5 号梯  ·  密码免卡","special:7",5,16)
	elif page>0:
		var l=g.city.loft
		var list=l.deck_bins if page==1 else l.roof_bins
		tx(81,199,"二层搜点" if page==1 else "天台搜点",20,DARK,true)
		tx(315,199,"已搜 %d/%d"%[scanned({"bins":list}),list.size()],16,SEA,true,1)
		for j in list.size():
			var c=list[j]
			var y=241+j*46
			var name_="密令机箱" if c.kind=="pc" and page==2 else g.CONTAINERS[c.kind]
			var action="upstairs:"+str(j)
			var sel=g.pin==c.p
			box(69,y-20,255,40,Color("fae2f6") if sel else (Color("def6fc") if hot==action else WHITE),14,DIV,1)
			pill(78,y-14,44,"10" if c.p.z<0 else "11",HEAVY,GREEN if c.p.z<0 else AMBER,16,28)
			tx(134,y,name_,17,DARK,true)
			tx(307,y,"已搜" if c.credited else ("已标" if sel else "标记"),15,SEA if c.credited else GRAY,true,1)
			tag(69,y-20,255,40,action)
		box(69,595,255,191,HEAVY,21)
		tx(87,625,"双塔密令",20,WHITE,true)
		tx(305,625,"绝密 / 神秘",15,LIGHT,true,1)
		tx(87,662,l.status() if g.difficulty>=2 and not g.duel.playing else "两座天台各有一台密令机箱",15,GREEN,true,0,223)
		tx(87,694,"对抗局无巡卫" if g.duel.playing else ("完成后 2 号梯免钥匙" if g.difficulty>=2 else "更高难度有巡卫"),15,WHITE,true)
		var dest="机房" if l.unlocked() else ("机箱" if l.fragments<2 else "连廊")
		btn(86,722,220,45,"标记"+dest,"signal",5,17)
	else:
		var current=g.city.room_at(g.player.p) if g.player.p.y==0. else -1
		tx(81,199,"地面建筑",20,DARK,true)
		tx(315,199,"个人已搜",16,GRAY,true,1)
		var order=range(g.city.districts.size())
		order.sort_custom(func(a,b):return g.city.districts[a].spec[0]<g.city.districts[b].spec[0])
		for j in order.size():
			var i=order[j]
			var info=g.city.districts[i]
			var y=244+48*j
			var action="visit:"+str(i)
			var n=scanned(info)
			var sel=g.pin!=null and g.pin in info.doors
			var bg=Color("fae2f6") if sel else (Color("c7f3eb") if i==current else WHITE)
			box(69,y-21,255,42,Color("def6fc") if hot==action else bg,15,DIV,1)
			box(78,y-15,42,30,HEAVY,11)
			tx(99,y,info.spec[0],18,Color(info.spec[2]),true,.5,35,true)
			tx(131,y,info.spec[1],17,DARK,true)
			tx(308,y,"%d / %d"%[n,info.bins.size()],16,SEA if n else GRAY,true,1)
			tag(69,y-21,255,42,action)
		tx(80,776,"点击建筑名标记入口",16,SEA,true)
	map_draw(702,464,6,true)
	tag(342,176,720,576,"pin")
	box(1082,176,440,169,HEAVY,24)
	tx(1107,210,"指定撤离点",18,LIGHT,true)
	tx(1495,210,"停留 8 秒",17,LIGHT,true,1)
	dot(1117,252,7,GREEN)
	tx(1139,252,g.ZNAMES[g.exit_at],26,WHITE,true)
	btn(1368,231,128,43,"标记出口","mark_exit",5,17)
	seg(1108,286,1496,286,Color("ffffff3b"),1)
	tx(1108,315,g.ZNAMES[2]+"   ·   停留 5 秒",16,LIGHT,true)
	tx(1496,315,"04:00 至 02:00",16,GREEN if g.bus_ready() else WHITE,true,1)
	tx(1096,377,"地下电梯",20,DARK,true)
	tx(1507,377,"钥匙余次",16,GRAY,true,1)
	for i in g.ROOMS.size():
		var y=424+i*47
		var available=g.storm.opened[i] or g.storm.free_pass(i)
		var accent=SEA if g.keyring[i] or available else GRAY
		var action="locate:"+str(i)
		var bg=Color("fae2f6") if g.pin==g.storm.doors[i] else WHITE
		box(1082,y-20,440,40,Color("def6fc") if hot==action else bg,15,DIV,1)
		pill(1093,y-14,70,"%d号梯"%(i+1),Color("d8f7f0") if accent==SEA else Color("e7f0f3"),accent,15,28)
		tx(1182,y,g.ROOMS[i][0],17,DARK,true)
		tx(1499,y,"开放" if available else str(g.keyring[i]),17,accent,true,1)
		tag(1082,y-20,440,40,action)
	for i in 4:
		var x=373+175*i
		var y=777
		if i==0:dot(x,y,5,Color("ed9727") if page else Color("119cb6"))
		elif i==1:box(x-5,y-5,10,10,Color("ed9727"),2)
		elif i==2:ring(x,y,7,Color("e26995"),2)
		else:seg(x-9,y,x+9,y,Color("ce68bc"),3)
		tx(x+19,y,["建筑入口" if not page else "金色外梯","可搜容器","附近笑声","跨层路线"][i],16,GRAY,true)
	if g.duel.playing:
		box(1082,644,440,144,HEAVY,23)
		tx(1106,679,"双人争夺",21,GREEN,true)
		tx(1498,679,g.duel.latency(),16,WHITE,true,1)
		tx(1106,719,"两人共享物资，分别撤离。",18,WHITE,true)
		tx(1106,756,"没有电脑对手，打开菜单时对局仍在继续。",16,LIGHT)
		return
	var r=g.relay
	var done=r.step==2
	var tune=r.step==0
	var tone=GREEN if tune or done else AMBER
	box(1082,644,440,144,HEAVY,23)
	wave(1107,679,tone,.82)
	tx(1154,679,"金湾寻迹",19,WHITE,true)
	tx(1498,679,["第一步  ·  接收信号","第二步  ·  搜完密箱","第三步  ·  成功撤离"][r.step],16,tone,true,1)
	var place=g.ZNAMES[g.exit_at] if done else r.sites[r.step].code+"  "+r.sites[r.step].name
	tx(1106,721,place,21,WHITE,true,0,225)
	var hint="正门内侧长按 "+g.bind_name("use")+" 接收信号" if tune else ("任意出口撤离加奖 "+g.money(r.payout()) if done else "正门内侧，保底一件典藏品")
	tx(1106,759,hint,16,LIGHT,true,0,243)
	var state="标记出口" if done else ("取消追踪" if r.tracking() else "追踪目标")
	btn(1365,708,135,54,state,"mark_exit" if done else "trail",5 if r.tracking() else 2,17)

var marker_rows=[]
func world_mark(p,label,color):
	var diff=(p-g.player.p)
	var d=Vector2(diff.x,diff.z).length()
	var marked=label in ["标记","二层","天台"]
	var point=g.cam.unproject_position(p if marked else p+Vector3.UP*3.1)
	if marked and not g.cam.is_position_behind(p) and Rect2(32,118,1536,603).has_point(point):
		var radius=13.+1.5*sin(g.clock*5.)
		var shape=PackedVector2Array()
		for i in 5:shape.append(point+Vector2.UP.rotated(i*PI*.5)*radius)
		draw_polyline(shape,HEAVY,5,true)
		draw_polyline(shape,color,2.3,true)
		point.y-=64.
	var side=g.cam.global_basis.x.dot(diff)
	if g.cam.is_position_behind(p):point=Vector2(1494 if side>0 else 106,423)
	var x=clampf(point.x,107,1493)
	var y=clampf(point.y,254,525)
	if g.mobile:
		if x<290.:
			x=406.
			y=213.
		elif x>1290.:
			x=1438.
			y=202.
	if d<4 and not marked:return
	var w=clampf(label.length()*20+90,126,205)
	var placed=false
	for dy in [0.,-47.,47.,-94.,94.,-141.,141.,-188.,188.,-235.,235.]:
		var at=y+dy
		if at<(156. if g.mobile else 224.) or at>548.:continue
		var test=Rect2(x-w*.5-5,at-21,w+10,43)
		var blocked=false
		for used in marker_rows:
			if test.intersects(used):
				blocked=true
				break
		if not blocked:
			marker_rows.append(test)
			placed=true
			y=at
			break
	if not placed:return
	box(x-w/2,y-17,w,35,PANEL,15)
	tx(x,y,label+"   "+str(roundi(d))+" 米",16,color,true,0.5,w-10)
	if point.x<107 or point.x>1493 or g.cam.is_position_behind(p):
		var s=1 if x>800 else -1
		arrow(x+s*(w/2+14),y,color,s*0.67)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(x-5,y+22),Vector2(x+5,y+22),Vector2(x,y+29)]),color)

func hud():
	marker_rows.clear()
	marker_rows.append(Rect2(678,351,244,208))
	marker_rows.append(Rect2(22,22,272,250))
	if g.mobile:
		for spec in g.touch.buttons:
			if not g.touch.enabled(g,spec[0]):continue
			var radius=float(spec[3])+2.
			marker_rows.append(Rect2(spec[1]-radius,spec[2]-radius,2.*radius,2.*radius))
	var p=g.player
	var scoped=g.player.gun in [8,16] and g.focus_blend>.72
	if scoped:
		var center=Vector2(800,450)
		draw_arc(center,638.,0.,TAU,180,Color("071521e8"),598.,true)
		ring(800,450,336,Color("0c2636"),10)
		ring(800,450,329,Color("a6e6ed"),1.5)
		for j in 4:
			var v=Vector2.RIGHT.rotated(j*PI/2.)
			draw_line(center+v*14,center+v*332,Color("0d2538"),1.8,true)
			draw_line(center+v*213,center+v*329,Color("0d2538"),7,true)
			for k in range(1,8):
				var mid=center+v*k*26.
				var edge=v.orthogonal()*(10. if k%2==0 else 5.)
				draw_line(mid-edge,mid+edge,Color("10253a"),1.8,true)
		var meters=g.cam.position.distance_to(g.target_at_center())
		var distance="超出测距" if meters>=136.99 else "%d 米"%roundi(meters)
		pill(842,613,95,distance,PANEL,GREEN,16,31)
	var t=g.time_left
	if g.hurt>0:
		for j in 5:box(8*j,8*j,1600-16*j,900-16*j,Color.TRANSPARENT,0,Color(1,0.2,0.06,g.hurt*(0.56-j*0.10)),17)
	var sight=scoped or g.focus_blend>.45
	for c in g.pickups:
		if sight:break
		if c.used or c.kind=="vault" or c.has("relay") or absf(c.p.y-p.p.y)>2.2 or c.p.distance_squared_to(p.p)>100. or not g.storm.same_floor(c) or g.cam.is_position_behind(c.p):continue
		var marker=c.p+Vector3.UP*1.21
		if c.kind in g.INDOOR:
			marker=c.model.position+Vector3.UP*{"pc":.96,"brief":.62,"strong":1.47,"locker":2.59,"server":2.49,"cash":1.27,"audio":1.32,"film":1.32,"makeup":.77,"cooler":2.35}[c.kind]
			if g.cam.is_position_behind(marker):continue
		var at=g.cam.unproject_position(marker+Vector3.UP*.065*sin(g.clock*2.7))
		if at.x<25 or at.x>1570 or at.y<95 or at.y>738:continue
		if at.distance_squared_to(Vector2(800,450))<4900. or not g.visible_line(p.p,c.p):continue
		marker_rows.append(Rect2(at.x-14,at.y-14,28,28))
		var co=AMBER if c.kind=="bag" else LIGHT
		dot(at.x,at.y,13,PANEL)
		small_icon(at.x,at.y,"pack",co,0.51)
	for u in g.units:
		if u.n==0 or not u.alive or u.p.distance_to(p.p)>18 or g.cam.is_position_behind(u.p):continue
		if not g.visible_line(p.p,u.p):continue
		var pt=g.cam.unproject_position(u.p+Vector3.UP*2.22*u.size)
		if sight and pt.distance_squared_to(Vector2(800,450))<18225.:continue
		marker_rows.append(Rect2(pt.x-60,pt.y-25,120,88))
		box(pt.x-45,pt.y-14,90,34,PANEL,11)
		tx(pt.x,pt.y,u_name(u),15,WHITE,true,0.5)
		for j in 10:box(pt.x-38+j*8,pt.y+12,6,4,(AMBER if u.elite else LIGHT) if j<10.-10.*u.damage/u.max_hp else Color("70949a"),2)
	var st=g.storm
	if sight:pass
	elif st.floor_id<0:
		world_mark(g.GATES[g.exit_at],g.ZNAMES[g.exit_at],GREEN)
		if g.bus_ready():world_mark(g.GATES[2],g.ZNAMES[2],LIGHT)
		if g.relay.tracking():
			world_mark(g.pin,"寻迹电台" if g.relay.step==0 else "金湾密箱",Color("ffbbfc"))
		elif g.pin!=null and g.pin!=g.GATES[g.exit_at] and g.pin not in st.doors:world_mark(g.pin,(g.city.loft.NAMES[g.city.loft.level(g.pin.y)] if g.map_id else ["标记","二层","天台"][g.city.loft.level(g.pin.y)]),Color("ffbbfc"))
		if t<=360 and not g.gold_taken:world_mark(g.vault.p,"展柜",AMBER)
		if st.marker():world_mark(st.location(),st.EVENTS[st.event],GREEN if st.event==4 else AMBER)
		if st.parcel_marker!=null and not st.parcel_marker.used:world_mark(st.parcel_marker.p,("黑化奶蛙背包" if g.map_id else "台长背包"),AMBER)
		for i in st.doors.size():
			var p0=st.doors[i]
			if g.pin==p0 or (p0.distance_to(p.p)<11. and g.visible_line(p.p,p0)):world_mark(p0,"%d号梯"%(i+1),Color("ffbbfc") if g.pin==p0 else LIGHT)
	else:world_mark(g.ROOMS[st.floor_id][4]+Vector3(0,-10,3.78),"返回电梯",LIGHT)
	box(32,31,252,232,PANEL,24,Color("ffffff8a"),1)
	map_draw(158,139,1.90,false)
	var here=g.city.room_at(p.p)
	if g.map_id:
		var level_name=g.city.loft.NAMES[g.city.loft.level(p.p.y)]
		var zone_name=g.ROOMS[st.floor_id][0] if st.floor_id>=0 else (g.city.districts[here].spec[1] if here>=0 else "校园步道")
		tx(47,240,zone_name,17,GREEN,true)
		tx(269,240,level_name if st.floor_id<0 else "密室",16,WHITE,true,1)
	elif p.p.y>0.:
		var roof=p.p.y>=8.
		var bins=g.city.loft.roof_bins if roof else g.city.loft.deck_bins
		var title_="天台" if roof else "二层"
		var name_=("计算中心" if p.p.z<0. else "隔离病区") if g.map_id else ("后期楼" if p.p.z<0. else "媒体中心")
		var text_="楼后外梯" if absf(p.p.z)>22. else ("空中连廊" if absf(p.p.z)<11. else name_+" · "+title_)
		tx(49,240,text_,17,GREEN,true)
		tx(267,240,"已搜 %d/%d"%[scanned({"bins":bins}),bins.size()],16,WHITE,true,1)
	elif here>=0:
		var info=g.city.districts[here]
		var total=info.bins.size()
		var n=scanned(info)
		tx(49,240,info.spec[0]+"  "+info.spec[1],17,Color(info.spec[2]),true)
		tx(267,240,"已搜 %d/%d"%[n,total],16,GREEN if n==total else WHITE,true,1)
	else:
		tx(51,240,g.MAP_NAMES[g.map_id] if st.floor_id<0 else g.ROOMS[st.floor_id][0],17,WHITE,true)
		tx(267,240,g.LEVELS[g.difficulty],16,LIGHT,true,1)
	box(648,32,304,62,PANEL,26,Color("ffffff70"),1)
	var urgency=AMBER if t<60 else GREEN
	small_icon(681,63,"clock",urgency,.76)
	tx(758,63,g.mmss(t),35,AMBER if t<60 else WHITE,true,.5,119,true)
	seg(826,49,826,77,Color("ffffff45"),1.5)
	var n=0
	for u in g.units:
		if u.alive:n+=1
	if g.duel.playing and g.duel.state=="field":
		tx(886,51,"对手在场",16,LIGHT,true,.5)
		tx(886,75,g.duel.latency(),15,AMBER if g.duel.delay_ms>140 else GREEN,true,.5,110)
	else:tx(886,63,("正在重连" if g.duel.state=="recover" else "对手离场") if g.duel.playing else "%d 人在场"%n,17,LIGHT,true,.5)
	pill(1320,32,245,g.ZNAMES[g.exit_at]+"撤离   ·   8 秒",PANEL,LIGHT,18,45)
	if st.event>=0:
		box(1320,86,245,48,PANEL,16,Color("ffda7266"),1)
		dot(1340,110,5,AMBER)
		tx(1355,110,st.EVENTS[st.event],18,AMBER,true)
		tx(1545,110,g.mmss(st.left),19,WHITE,true,1)
	if st.floor_id<0 and g.relay.step<2:
		var obj=g.relay.sites[g.relay.step]
		var beacon=obj.body+Vector3.UP*(2.52+.065*sin(g.clock*3.1))
		if obj.body.distance_to(p.p)<11. and here==obj.index and not g.cam.is_position_behind(beacon):
			var at=g.cam.unproject_position(beacon)
			var tint=GREEN if g.relay.step==0 else AMBER
			if Rect2(36,116,1528,578).has_point(at):
				dot(at.x,at.y,18,PANEL)
				wave(at.x-11,at.y,tint,.65)
				ring(at.x,at.y,18,tint,2)
	if g.map_id and g.city.nearby>=0:
		box(555,577,490,59,PANEL,21,Color("ffffff77"),1)
		key(570,592,g.bind_name("use"),76)
		tx(840,606,g.city.prompt(),19,LIGHT,true,.5,368)
	elif g.market.near>=0:
		var m=g.market
		var j=m.near
		var t1=m.DURATIONS[j]
		box(556,572,488,77,PANEL,22,Color("81ffe8bb"),1)
		key(572,593,g.bind_name("use"),70)
		tx(826,596,"长按  ·  "+m.NAMES[j]+"   %.1f 秒"%maxf(0.,t1-m.progress),19,WHITE,true,.5)
		tx(826,627,m.detail(g,j),16,AMBER if j<2 else GREEN,true,.5)
		if m.progress>0:box(581,642,438*m.progress/t1,4,GREEN,2)
	elif g.near_gate>=0:
		var gate=g.near_gate
		var need=5 if gate>=2 else 8
		if gate==g.exit_at or gate==3 or (gate==2 and g.bus_ready() and t-120+0.000001>=5-g.player.ex):
			pill(604,577,392,"正在撤离    %.1f 秒"%maxf(0,need-p.ex),PANEL,GREEN,22,59)
			box(626,629,348*p.ex/need,5,GREEN,2)
		else:pill(594,581,412,g.ZNAMES[2]+"暂不可用" if gate==2 else "本局指定"+g.ZNAMES[g.exit_at]+"撤离",PANEL,AMBER,19,56)
	elif g.relay.nearby:
		var ongoing=g.relay.tuning
		var ratio=g.relay.elapsed/g.relay.HOLD
		box(587,573,426,72,PANEL,22,Color("81ffe8bb"),1.5)
		key(603,593,g.bind_name("use"),76)
		if ongoing:
			for j in 21:
				var h=7.+22.*absf(sin(j*.67+g.clock*5.))
				box(697+j*9,607-h*.5,5,h,GREEN if (j+.5)/21.<=ratio else Color("527980"),2)
			tx(990,607,"%d%%"%roundi(100.*ratio),22,WHITE,true,1)
			box(607,636,386*ratio,4,GREEN,2)
		else:tx(840,608,"长按接收信号   ·   金湾寻迹",20,LIGHT,true,.5,306)
	elif st.near>=0:
		box(604,577,392,59,PANEL,21,Color("ffffff77"),1)
		key(619,592,g.bind_name("use"),76)
		tx(843,606,st.prompt(),19,LIGHT,true,.5,275)
	elif g.near_item!=null and g.search==null:
		var c=g.near_item
		if c.kind=="vault" and t>360:pill(637,578,326,"展柜锁定  ·  06:00 开放",PANEL,WHITE,21,56)
		else:
			var rank=g.remaining_grade(c)
			var txt="搜索"+(("黑化奶蛙背包" if g.map_id else "台长背包") if c.has("director") else ("神秘空投" if c.has("airdrop") else g.CONTAINERS[c.kind]))
			if c.has("relay"):txt="搜索金湾密箱"
			if c.has("clue") and not c.credited:txt="密码线索  ·  "+g.CONTAINERS[c.kind]
			if c.has("upper") and c.p.y==9. and c.kind=="pc":txt="搜索密令机箱"
			if c.kind in g.PREMIUM_GOLD:txt+="  ·  高级"
			var tint=WHITE
			if rank>=0:
				tint=WHITE if rank==0 else LINE[rank]
				var action="查看" if c.known else "继续搜索"
				txt="%s  ·  最高%s  /  %d 件"%[action,g.TIERS[rank],c.items.size()]
			if c.known and g.Outfit.available(c,g.kit):
				if c.items.is_empty():txt="查看剩余装备与补给"
				else:txt="查看  ·  %d 件物资及装备"%c.items.size()
			box(623,576,354,60,PANEL,22,Color(tint,.76),1.5)
			var wide=g.bind_name("use").length()>1
			var w=88 if wide else 43
			box(635,585,w,42,tint,13)
			tx(635+w*.5,606,g.bind_name("use"),18 if wide else 25,HEAVY,true,.5,w-8)
			tx(800+w*.5,606,txt,19,WHITE,true,.5,314-w)
	# Read each source in the current camera frame, even after a quick turn.
	for hit_from in g.bearings:
		var local=hit_from.dir.rotated(Vector3.UP,-g.yaw)
		var a=atan2(local.z,local.x)
		var opacity=clampf(hit_from.left*2.,0.,1.)
		var rad=131.+6.*(1.-opacity)
		var origin=Vector2(800,450)
		var shade=Color("7dd8ff" if hit_from.shield else "ff765f",opacity)
		draw_arc(origin,rad,a-.34,a+.34,22,Color("301f26",opacity*.60),8.,true)
		draw_arc(origin,rad,a-.33,a+.33,22,shade,4.,true)
		var v=Vector2.RIGHT.rotated(a)
		var cap=PackedVector2Array([origin+v*(rad+18.),origin+v*(rad+6.)+v.orthogonal()*8.,origin+v*(rad+6.)-v.orthogonal()*8.])
		draw_colored_polygon(cap,shade)
	var hit=g.feedback>0
	var hit_color={"break":Color("5efbe8"),"precision":Color("ff856d"),"plate":Color("65cdff")}.get(g.impact_kind,AMBER)
	if g.confirm_left>0. and g.confirmation!="":
		pill(739,507,122,g.confirmation,PANEL,AMBER if "击退" in g.confirmation else LIGHT,16,30)
	var expand=g.weapon.peak*(4. if g.aimed else 9.)+minf(6.,p.speed)
	var axis=(15 if g.aimed else 21)+g.punch*161.+expand
	if hit:axis+=6.*smoothstep(.07,.19,g.feedback)
	var obstruct=g.weapon.blocked and g.reloading<=0 and g.overlay=="" and not hit
	if obstruct:
		ring(800,450,12,AMBER,2.5)
		seg(792,458,808,442,AMBER,2.5)
	for j in 4:
		if (scoped and not hit) or obstruct:break
		var off=Vector2.RIGHT.rotated(j*PI/2+(PI/4 if hit else 0))
		var cent=Vector2(800,450)
		draw_line(cent+off*(8+expand),cent+off*axis,Color("15363bba"),5,true)
		draw_line(cent+off*(8+expand),cent+off*axis,hit_color if hit else WHITE,2.5,true)
	if not obstruct:dot(800,450,2.85,Color("ff573e") if scoped else WHITE)
	var hp=10-p.damage
	var tone=GREEN if hp>3 else AMBER
	box(593,805,414,62,PANEL,23,Color("ffffff55"),1)
	box(614,832,24,8,tone,2)
	box(622,824,8,24,tone,2)
	tx(654,837,"%d"%hp,23,WHITE,true)
	for j in 10:box(697+j*28,829,24,15,tone if j<hp else Color("51737a"),4)
	for i in 2:
		var a=g.armor[i]
		if not a[0]:continue
		var x=607+198*i
		var shade=Color(g.Outfit.COL[a[0]]) if a[1] else Color("ff9578")
		box(x,762,188,38,PANEL,16,Color(shade,clampf(g.gear_flash-.6,0.,1.)) if i==g.gear_hit else Color.TRANSPARENT,1.5)
		armor_mark(x+24,781,i,shade,.56)
		box(x+47,777,92,8,Color("51737a"),4)
		if a[1]:box(x+47,777,92.*a[1]/g.Outfit.HP[i][a[0]],8,shade,4)
		tx(x+162,781,str(a[1]),17,WHITE if a[1] else shade,true,.5)
	if g.casting>=0:
		var duration=g.Outfit.TIME[g.casting]
		box(637,670,326,65,PANEL,18)
		tx(800,694,g.Outfit.MED[g.casting]+"    %.1f 秒    按 %s 取消"%[duration-g.cast_time,g.bind_name("wheel")],18,WHITE,true,.5,300)
		box(663,716,274,6,GRAY,3)
		box(663,716,274*g.cast_time/duration,6,GREEN,3)
	elif g.gear_flash>0.:pill(693,706,214,g.gear_note,PANEL,LIGHT,17,42)
	if g.mobile:
		if st.quiet>0.:pill(48,274,202,"憋笑中  %d 秒"%ceili(st.quiet),PANEL,LIGHT,17,40)
	else:
		if st.quiet>0.:pill(1419,680,146,"憋笑中  %d 秒"%ceili(st.quiet),PANEL,LIGHT,16,40)
		box(1221,728,180,60,PANEL,20,Color("ffffff55"),1)
		var extra=g.bind_name("wheel").length()>1
		key(1234,743,g.bind_name("wheel"),72 if extra else 28)
		if not extra:small_icon(1287,758,"med",GREEN,.82)
		tx(1314,758,"长按补给",17,LIGHT,true)
		if p.recover>0. and g.heals>0:
			box(1239,778,144,4,GRAY,2)
			box(1239,778,144*(1.-p.recover/5.),4,GREEN,2)
		box(1409,728,156,60,PANEL,20,Color("ffffff55"),1)
		extra=g.bind_name("smoke").length()>1
		key(1420,743,g.bind_name("smoke"),65 if extra else 28)
		if not extra:small_icon(1468,758,"smoke",Color("a5dcff"),.77)
		tx(1491,758,"幕布",16,LIGHT,true)
		tx(1552,758,str(g.mists),21,WHITE,true,1)
	box(1221,797,344,70,PANEL,23,Color("ffffff55"),1)
	g.tactics.draw(self)
	var active_id=g.player.gun
	var throwables=g.tactics
	if not g.mobile and throwables.counts[throwables.pick]>0:
		pill(1221,678,188,g.bind_name("toss")+"  "+throwables.NAMES[throwables.pick]+" ×"+str(throwables.counts[throwables.pick])+"   /   "+g.bind_name("cycle")+" 换投",PANEL,Color(throwables.COLORS[throwables.pick]).lightened(.36),16,40)
	atlas_icon(1270,831,60+active_id,78)
	tx(1320,819,g.GUNS[active_id][0],19,WHITE,true)
	tx(1320,844,("副枪" if active_id==g.SIDE else ("近战" if active_id==g.BLADE else "%d 级弹"%g.grade))+"  ·  "+g.MODES[active_id],15,LIGHT,true)
	if active_id==g.BLADE:
		tx(1500,831,"挥击" if g.mobile else g.bind_name("switch")+" 切枪",18,GREEN,true,.5)
		return
	seg(1445,814,1445,851,Color("ffffff44"),1)
	tx(1492,830,str(g.mag),31,WHITE if g.mag>4 else AMBER,true,1,43,true)
	tx(1500,835,"/ %d"%(g.ammo-g.mag),18,LIGHT,true,0,58,true)
	if g.reloading>0.:
		var progress=1.-g.reloading/g.LOAD_TIME[active_id]
		box(1260,859,266,4,GRAY,2)
		box(1260,859,266*progress,4,GREEN,2)
		pill(720,530,160,"换弹   %.1f 秒"%g.reloading,PANEL,GREEN,17,35)
	elif g.mag==0:pill(1448,808,107,"请切枪" if g.mobile else g.bind_name("switch")+" 切枪",HEAVY,AMBER,16,47)
	elif not g.mobile and g.mag<=4 and g.ammo>g.mag:tx(1429,820,g.bind_name("rotate"),15,AMBER,true,1,55)

func supply_sector(center,angle,outer,inner,tint,edge):
	var path=PackedVector2Array()
	for j in 35:
		path.append(center+Vector2.RIGHT.rotated(angle+lerpf(-.764,.764,j/34.))*outer)
	for j in 35:
		path.append(center+Vector2.RIGHT.rotated(angle+lerpf(.744,-.744,j/34.))*inner)
	draw_colored_polygon(path,tint)
	path.append(path[0])
	draw_polyline(path,edge,1.6,true)

func supply_wheel():
	var center=Vector2(800,450)
	var selected=g.wheel_slot
	var intro=smoothstep(0.,.11,g.wheel_time-g.WHEEL_HOLD)
	var radius=231.+13.*intro
	draw_rect(Rect2(0,0,1600,900),Color("051c2859"))
	dot(800,450,radius+17,Color("072430af"))
	ring(800,450,radius+16,Color("d3fffe64"),1.5)
	for j in 64:
		var dir=Vector2.RIGHT.rotated(j*TAU/64.)
		draw_line(center+dir*(radius+9),center+dir*(radius+(15 if j%4==0 else 12)),Color("ccfffbb0"),1.6,true)
	for i in 4:
		var angle=(i-1)*PI*.5
		var chosen=selected==i
		var ready=g.wheel_block(i)==""
		var bg=Color("123643ec") if ready else Color("19343ee0")
		if chosen:bg=Color("c9fff2") if ready else Color("dae7e9")
		var fg=DARK if chosen else (WHITE if ready else Color("a0bbc3"))
		supply_sector(center,angle,radius+(6 if chosen else 0),105.,bg,GREEN if chosen else Color("b2e7ed60"))
		var p=center+Vector2.RIGHT.rotated(angle)*((radius+105.)*.5+(4 if chosen else 0))
		supply_icon(p.x,p.y-25,i,g.wheel_count(i)>0)
		tx(p.x,p.y+17,g.WHEEL_LABEL[i],20,fg,true,.5)
		tx(p.x,p.y+43,"× %d"%g.wheel_count(i),17,SEA if chosen else (LIGHT if ready else fg),true,.5)
	dot(800,450,96,Color("092d38fc"))
	ring(800,450,96,Color("b9f7ef96"),1.6)
	if selected<0:
		key(757,392,g.bind_name("wheel"),86)
		tx(800,454,"随身补给",23,WHITE,true,.5)
		tx(800,488,"滑动选择" if g.mobile else "移动鼠标选择",16,LIGHT,true,.5)
	else:
		var blocked=g.wheel_block(selected)
		var detail=["护盾 +8","头盔 +3  护甲 +5","抑制大笑 90 秒","护盾 +4"][selected]
		var time_="%.1f 秒"%g.Outfit.TIME[selected] if selected<2 else "立即生效"
		tx(800,413,g.WHEEL_LABEL[selected],22,WHITE,true,.5)
		tx(800,449,detail,16,LIGHT,true,.5,170)
		tx(800,486,blocked if blocked!="" else time_,17,AMBER if blocked!="" else GREEN,true,.5,154)
	var pos=center+g.wheel_vector.normalized()*105.
	if selected>=0:
		dot(pos.x,pos.y,8,HEAVY)
		dot(pos.x,pos.y,5,WHITE)
	pill(593,717,414,"松开使用    ·    滑回起点取消" if g.mobile else "松开 "+g.bind_name("wheel")+" 使用    ·    移回中心或 Esc 取消",PANEL,WHITE,17,38)

func u_name(u):
	if g.map_id and u.elite:return u.label
	if u.elite:return "黄金台长" if u.role=="台长" else "台长保镖"
	return "暴走奶蛙" if u.role=="暴走" else u.label

func result():
	var win=g.victory
	pill(68,194,176,"本 局 结 算",HEAVY,WHITE,18,39)
	btn(271,187,197,53,"行动回顾   →","recap",5,19)
	title(64,298,"撤离成功" if win else "行动结束",65,SEA if win else ROSE)
	tx(71,380,g.final_title,25,DARK,true,0,423)
	tx(71,414,g.field_report,18,SEA,true,0,410)
	tx(71,447,g.gear_result,17,GRAY,true,0,410)
	glass(62,475,405,316)
	tx(92,525,"带回估值",21,GRAY,true)
	tx(92,585,g.money(g.final_money),46,SEA,true,0,340,true)
	seg(92,609,439,609,DIV)
	for j in 4:
		tx(92,637+j*39,["行动时长","击退对手","击退奖励 · 已到账","遗失藏品"][j],18,GRAY)
		tx(433,637+j*39,[g.mmss(720.0-g.time_left),str(g.kills),"+"+g.money(g.bounty),g.money(g.all_value-g.final_money)][j],20,SEA if j==2 else DARK,true,1)
	if g.relay.unsealed and g.overlay=="":
		pill(552,791,496,"寻迹奖励已到账    +"+g.money(g.relay.reward)+" 蛙币" if g.relay.reward else "密箱已开启   ·   未撤离，无寻迹奖励",HEAVY,LIGHT,19,54)
	glass(1150,180,387,605,30)
	tx(1181,230,"本局带回" if g.pending.is_empty() else "带回  ·  %d 件待入库"%g.pending.size(),22,DARK,true)
	tx(1504,230,str(g.reward.size())+" 件",18,GRAY,true,1)
	var list=g.reward.duplicate()
	list.sort_custom(func(a,b):return g.ITEMS[a][1]>g.ITEMS[b][1])
	for j in mini(5,list.size()):
		var it=g.ITEMS[list[j]]
		var y=293+j*60
		box(1181,y-22,45,45,TINT[it[4]],11)
		art(1204,y,list[j],0.72)
		tx(1241,y,it[0],18,DARK,true)
		tx(1508,y,g.money(it[1]),18,RARE[it[4]],true,1)
	if list.is_empty():
		small_icon(1343,365,"pack",GRAY,2.0)
		tx(1343,445,"本局没有带回藏品",20,GRAY,false,0.5)
	elif list.size()>5:tx(1180,582,"以及另外 %d 件藏品"%(list.size()-5),18,GRAY)
	tx(1181,650,"经验 +%d    ·    奶蛙 %d 级"%[g.market.gained,g.player_level()],16,GRAY,true)
	tx(1181,620,("装备已保留" if win else ("丢失 "+g.lost_weapon if g.lost_weapon!="" else "已换免费套装"))+"   ·   保险箱带回 %d 件"%g.result_protected,17,SEA,true)
	btn(1178,677,161,76,"查看仓库","to_stock",5,20)
	btn(1151,799,386,58,"恢复上局配装" if not win else "补齐上局配装","restore_plan",1,20)
	btn(69,799,397,58,"近期战绩   ·   查看净收益","open:history",5,19)
	btn(1348,677,161,76,"回休息室","base",2,20)

func modal():
	draw_rect(Rect2(0,0,1600,900),Color("06253578"))
	buttons.clear()
	var mode=g.overlay
	if mode in ["plans","plan_name","filter","item_menu","history"]:
		prepare_modal(mode)
		return
	if mode=="layout":
		g.touch.editor(self)
		return
	if mode=="lan":
		lan_panel()
		return
	if mode=="rounds":
		glass(345,158,910,582,32,Color("f6fffffc"))
		title(391,218,"选择主枪弹",30)
		btn(1141,190,67,54,"×","resume",0,24)
		var d=g.difficulty
		tx(394,277,g.GUNS[g.gun_id][0]+"  ·  "+g.BORE[g.CAL[g.gun_id]]+"      "+g.ammo_rule(d),19,SEA,true)
		for j in 6:
			var lv=j+1
			var x=389+415*(j%2)
			var y=310+107*floori(j/2.)
			var allowed=g.allows_ammo(d,lv)
			var total=g.available_ammo(lv)
			var action="round:"+str(lv)
			var equipped=g.grade==lv and g.carried(0)>0
			box(x,y,399,96,WHITE if allowed else MUTE,18,SEA if hot==action or equipped else DIV,2)
			icon(x+46,y+46,g.round_id(lv),67)
			tx(x+93,y+29,"%d 级"%lv+("通用弹" if j==0 else "穿甲弹"),19,DARK,true)
			tx(x+93,y+64,"共 %d 发"%total+("  ·  已装 %d"%g.carried(0) if equipped else ""),16,GRAY,true,0,179)
			pill(x+274,y+25,107,("装入" if total else "去购买") if allowed else "禁带",Color("d3f6ea") if allowed else Color("e6edef"),SEA if allowed else GRAY,17,45)
			if allowed:tag(x,y,399,96,action)
		tx(395,680,"主枪一次使用一种弹药，换弹种时原有子弹会退回仓库。",18,GRAY)
		return
	if mode=="quantity":
		quantity_panel()
		return
	if mode=="keypad":
		glass(502,116,596,670,30,Color("f4fffffa"))
		title(545,175,"隐藏收藏室",30)
		btn(998,144,56,47,"×","resume",0,23)
		tx(544,230,"本局密码   "+g.market.code_text()+"   ·   开门不消耗黑卡",19,SEA,true)
		box(544,259,512,78,HEAVY,21)
		for j in 3:tx(672+128*j,297,g.market.typed[j] if g.market.typed.length()>j else "—",36,GREEN,true,.5)
		for j in 12:
			var k=["1","2","3","4","5","6","7","8","9","del","0","enter"][j]
			btn(544+(j%3)*174,357+94*floori(j/3.),164,82,{"del":"退格","enter":"开门"}.get(k,k),"digit:"+k,1 if j==11 else 5,25)
		tx(800,750,"轻点数字输入密码" if g.mobile else "支持键盘输入  ·  按回车确认",17,GRAY,true,.5)
		return
	if mode=="recap":
		recap_screen()
		return
	if mode=="sale_review":
		sale_review()
		return
	if mode=="sale_amount":
		sale_amount_panel()
		return
	if mode=="bindings":
		bindings_screen()
		return
	if mode=="map":
		map_screen()
		return
	if mode=="overflow":
		overflow()
		return
	if mode in ["bag","loot"]:
		bag_screen()
		return
	if mode in ["keys","storm"]:
		storm_panel(mode=="keys")
		return
	if mode=="heart":
		glass(163,123,1274,654,38,Color("f3fffcfb"))
		btn(1348,153,58,51,"×","close",0,27)
		box(192,182,822,536,HEAVY,26)
		draw_texture_rect(HEART_ART,Rect2(203,203,800,495),false)
		pill(1054,230,167,"传世   /   超稀有",Color("ffe3db"),ROSE,17,38)
		title(1050,323,"奶蛙之心",46)
		tx(1055,390,"一颗被奶蛙抱得紧紧的心形钻石。",18,GRAY)
		seg(1055,428,1389,428,DIV)
		for j in 3:
			tx(1055,473+j*51,["材质","占用空间","高级容器掉落率"][j],19,GRAY)
			tx(1388,473+j*51,["钻石","1 × 1 格","0.8%"][j],20,SEA,true,1)
		seg(1055,616,1389,616,DIV)
		emblem(1072,664,1.25)
		tx(1388,665,g.money(g.ITEMS[g.HEART][1])+" 蛙币",29,DARK,true,1)
		return
	if mode=="help":
		glass(309,97,982,706,34,Color("f6fffffa"))
		title(359,168,"行动指南",38)
		btn(1184,134,62,55,"×","close",0,27)
		var rows=[
			["移动与观察","{forward} {left} {back} {right} 移动，{sprint} 起身或奔跑，{jump} 跳跃，{view} 切视角，{shoulder} 换肩。"],
			["搜索容器","按 {use} 交互，物品逐件揭晓。双击拾取已搜出的物品，Esc 关闭。"],
			["整理背包","{bag} 背包，双击可放回容器。拖至最右侧丢弃，{rotate} 旋转。"],
			["保险箱","右键转移到保险箱。九格限时箱通过任务获得，退场保留箱内物品。"],
			["枪械","{fire} 开火，按住 {aim} 瞄准，{rotate} 换弹，{switch} 轮换主枪、副枪和刀。"],
			["随身道具","长按 {wheel} 选补给，{smoke} 幕布，按 {cycle} 切换投掷物，按住 {toss} 预瞄，松开投掷。"],
			["姿态","{prone} 趴下，{crouch} 下蹲或滑铲。按住 {lean_l} / {lean_r} 左右探头，{laugh} 大笑。"],
			["展柜与撤离","剩 6 分钟展柜开放。常规撤离停 8 秒，限时撤离剩 4 到 2 分钟停 5 秒。"],
			["行动地图","{map} 切换地图楼层，{mark} 标记。电视城走外梯，安科南区走内梯上楼。"]]
		if g.mobile:rows=g.touch.GUIDE
		var labels={}
		for id in g.controls.keys:labels[id]=g.bind_name(id)
		for j in rows.size():
			var y=248+j*56
			seg(360,y-27,1240,y-27,DIV,1)
			tx(360,y,rows[j][0],20,SEA,true)
			tx(529,y,rows[j][1].format(labels),19,DARK,false,0,714)
		tx(360,750,"金湾寻迹",20,SEA,true)
		tx(529,750,"在地图追踪电台，长按 "+g.bind_name("use")+" 解锁异地密箱。搜完后撤离可获额外蛙币。",18,DARK,true,0,708)
		return
	if mode=="license":
		glass(305,85,990,730,30,Color("f6fffffc"))
		title(350,141,"引擎许可与素材来源",29)
		btn(1186,115,65,50,"×","close",0,26)
		tx(350,765,"大笑原声来自 yugh6《奶蛙桌宠》    github.com/yugh6/Naiwa",16,GRAY)
		var row=0
		for line in Engine.get_license_text().split("\n"):
			tx(350,199+row*20,line,15,GRAY,false,0,904)
			row+=1
		return
	if mode=="options":
		glass(448,105,704,690,34,Color("f6fffffa"))
		title(507,174,"设置",36)
		if g.mobile:
			btn(667,143,145,55,"触控指南","open:help",0,19)
			btn(820,143,194,55,"自定义布局","layout",2,19)
		else:btn(769,143,245,55,"自定义按键    →","open:bindings",1,20)
		btn(1040,142,61,57,"×","close",0,28)
		for i in g.SETTINGS.size():
			var y=258+i*69
			tx(508,y,"高清画面与阴影" if g.mobile and i==6 else g.SETTINGS[i],21,DARK,true)
			var val=g.settings[i]
			if i<4:
				btn(729,y-22,48,44,"−","set:%d:-0.1"%i,0,23)
				box(799,y-5,159,10,Color("cde3e0"),5)
				box(799,y-5,159*val,10,SEA,5)
				tx(983,y,"%d%%"%roundi(val*100),17,DARK,true,0.5)
				btn(1038,y-22,48,44,"+","set:%d:0.1"%i,0,22)
			else:
				btn(940,y-23,148,46,"开启" if val else "关闭","set:"+str(i),5 if val else 0)
		if g.mobile:
			tx(508,747,"帧率上限",21,DARK,true)
			btn(704,724,152,48,str(g.touch.fps)+" 帧","framerate",5,19)
		else:tx(511,743,"大笑原声取自《奶蛙桌宠》",16,GRAY,true)
		btn(913,727,176,43,"许可与来源","open:license",0,17)
		return
	if mode=="contracts":
		missions()
		return
	if mode=="pause":
		glass(574,159,452,584,32,Color("f6fffffa"))
		tx(800,226,"联机对局仍在继续" if g.duel.playing else "暂停行动",28,DARK,true,0.5)
		for j in 6:
			btn(615,276+72*j,370,58,["继续行动","任务进度","行动指南","设置","放弃本局","退出游戏"][j],["resume","open:contracts","open:help","open:options","open:forfeit","open:exitmatch"][j],[2,5,0,0,0,3][j],21)
		return
	glass(481,294,638,316,30,Color("f6fffffa"))
	var d=g.difficulty
	var pick=g.choice()
	var keep_desc="请先选择红色传世品。"
	if mode=="keep" and g.current_object()!=null:keep_desc="将消耗一件%s，入藏后无法再出售。"%g.ITEMS[g.current_object().id][0]
	var quote=g.market.offers[g.bid_index]
	var a={
		"offer":["出售"+g.ITEMS[quote.id][0]+"？","从仓库扣除一件，获得 "+g.money(quote.price)+" 蛙币。本期只能成交一次。","确认成交","accept_offer"],
		"restricted":["请调整枪械",g.LEVELS[d]+"仅限 %d 至 %d 级枪械，当前装备为"%[d+1,d+2]+g.GUNS[g.gun_id][0]+"。","返回配装","recommended"],
		"forfeit":["提前退场？","失去出战枪、背包、防具和补给。免费青柠与保险箱保留。","确认退场","end"],
		"exitmatch":["退出游戏？","本局记为失败，失去枪械与背包，保留保险箱和免费青柠。","确认退出","exitmatch"],
		"quit":["退出游戏？","仓库、收藏和游戏设置已保存在本地。","退出游戏","quit"],
		"buy":["购买背包？",g.KITS[g.shop_focus]+"将放入主仓库，当前装备不变。","购买入库","buy"],
		"box":["扩展"+g.BOX_NAMES[g.depot]+"？","花费 "+g.money(g.box_cost())+" 蛙币，容量提升至 %d 格。"%g.capacity(g.BOX_SIZE[mini(g.box_level[g.depot],3)]),"确认支付","buy_box"],

		"buygun":["购买"+g.GUNS[g.gun_focus][0]+"？","花费 "+g.money(g.GUNS[g.gun_focus][1])+" 蛙币，枪械将存入仓库。","购买入库","buygun"],
		"expand":["升级仓库？","花费 "+g.money(g.STORAGE_PRICES[mini(g.store_level,g.STORAGE_PRICES.size()-1)])+" 蛙币，已摆好的物品不会移动。","确认升级","expand"],
		"expandsafe":["升级保险箱？","花费 "+g.money(g.SAFE_PRICES[mini(g.safe_level,g.SAFE_PRICES.size()-1)])+" 蛙币，永久增加可保护的格子。","确认升级","expandsafe"],
		"keep":["收入收藏室？",keep_desc,"永久收藏","keep"]
	}.get(mode,["返回","关闭当前页面。","返回","resume"])
	tx(800,363,a[0],32,DARK,true,0.5)
	tx(800,432,a[1],20,GRAY,false,0.5,572)
	btn(531,500,252,68,"取消","close",0,21)
	btn(804,500,263,68,a[2],a[3],3 if mode in ["forfeit","exitmatch","quit"] else 1,21)

func _draw():
	if g==null:return
	buttons.clear()
	grids.clear()
	if g.screen=="base":
		nav()
		if g.tab=="home":home()
		elif g.tab=="shop":shop()
		elif g.tab=="gallery":collection()
		elif g.tab=="tasks":missions()
		else:warehouse()
	elif g.screen=="loading":
		draw_rect(Rect2(0,0,1600,900),HEAVY)
		wave(753,364,GREEN,3.0)
		tx(800,459,g.MAP_NAMES[g.map_id],44,WHITE,true,0.5)
		tx(800,613,g.bind_name("map")+" 打开地图  ·  黑市情报可标记密码线索和特殊撤离点",18,WHITE,true,.5,896)
		tx(800,532,g.LEVELS[g.difficulty]+"   ·   "+g.ATM[g.difficulty]+"   ·   正在准备行动…",20,LIGHT,true,0.5)
	elif g.screen=="result":result()
	elif g.screen=="field" and g.overlay not in ["loot","bag","map"]:hud()
	if g.screen=="field" and g.storm.fade>0.:draw_rect(Rect2(0,0,1600,900),Color(HEAVY,g.storm.fade/.28))
	if g.screen=="field" and g.wheel_open():supply_wheel()
	if g.screen=="field" and g.overlay=="" and g.tactics.flash>0.:
		draw_rect(Rect2(0,0,1600,900),Color(.94,.99,1.,.94*smoothstep(0.,.8,g.tactics.flash)))
	if g.mobile and g.screen=="field" and g.overlay=="":g.touch.hud(self)
	if g.overlay not in ["","batch"]:modal()
	if g.mobile and g.touch.keyboard and g.overlay=="lan":g.touch.draw_keyboard(self)
	if g.duel.state=="recover":
		var left=g.duel.recovery.seconds()
		buttons.clear()
		draw_rect(Rect2(0,0,1600,900),Color("09283992"))
		glass(496,332,608,236,36,Color("f2fffffa"))
		ring(568,407,33,MUTE,5)
		ring(568,407,33,SEA,5,float(left)/20.)
		tx(568,406,left,24,SEA,true,.5)
		tx(628,389,"正在恢复连接",27,DARK,true)
		tx(628,429,"对局已暂停，正在等待好友重新连接",17,GRAY,true)
		seg(540,471,1060,471,DIV)
		tx(800,516,"超时后可独自撤离，断线不计入击杀。",18,SEA,true,.5)
		return
	if g.duel.state in ["loaded","load"]:
		box(550,379,500,118,HEAVY,29)
		tx(800,437,"正在同步双方物资与出生点…",24,GREEN,true,.5)
	if g.note_time>0 and g.notice!="" and g.overlay!="bindings":
		var width=clampf(g.notice.length()*21+82,298,872)
		var col=PANEL if g.toast_grade<0 else TINT[g.toast_grade]
		var fg=WHITE if g.toast_grade<0 else RARE[g.toast_grade]
		var yy=125 if g.overlay=="" and (g.screen!="base" or g.tab=="home") else 810
		if g.screen=="base" and g.tab=="shop" and g.shop_mode==4:yy=738
		if g.screen=="base" and g.tab in ["stock","prep"] and g.overlay=="":yy=92
		if g.overlay in ["loot","bag"]:
			pill(800-width/2,810,width,g.notice,col,fg,19,51)
		else:pill(800-width/2,yy,width,g.notice,col,fg,19,51)
	if not g.drag.is_empty() and g.drag.moved and g.in_grid():drag_hint()
	if not g.disk_ok:
		pill(528,854,544,"存档格式异常，原文件已保护" if g.protected_profile else "存档写入失败，请检查游戏目录写入权限",Color("ffdfd8"),ROSE,17,36)

func storm_panel(keys):
	glass(152,85,1296,730,34,Color("f5fffefd"))
	title(210,153,"我的钥匙扣" if keys else "金湾风暴",38)
	pill(458,134,174,"地下通行凭证" if keys else "3.0.0   /   情报站",HEAVY,WHITE,16,36)
	btn(1329,125,65,52,"×","close",0,26)
	btn(1112,125,198,52,"查看风暴情报" if keys else "查看钥匙扣","open:storm" if keys else "open:keys",5,18)
	if keys:
		tx(211,214,"搜完容器有机会额外获得钥匙。自动随身携带，退场保留，同局每扇门仅首次扣次数。",19,GRAY)
		for i in 5:
			var r=g.ROOMS[i]
			var y=247+i*96
			var tone=Color(r[6])
			box(202,y,1196,86,WHITE,19,DIV,1)
			box(214,y+9,95,68,HEAVY,16)
			box(224,y+19,75,48,tone,9)
			box(231,y+27,15,10,HEAVY,3)
			seg(231,y+59,263,y+59,HEAVY,3)
			tx(277,y+46,"%d号"%(i+1),16,HEAVY,true,.5)
			tx(334,y+29,r[1],21,DARK,true)
			tx(334,y+59,r[0],16,GRAY)
			tx(595,y+43,"可用  %d 次"%g.keyring[i],19,SEA if g.keyring[i] else GRAY,true)
			var uses=mini(r[2],g.keyring[i])
			var price=floori(.5*r[3]*uses/r[2])
			btn(773,y+16,292,54,"购买 %d 次   ·   "%r[2]+g.money(r[3]),"keybuy:"+str(i),1,18)
			if uses:btn(1081,y+16,298,54,"卖出 %d 次   ·   "%uses+g.money(price),"keysell:"+str(i),5,18)
			else:pill(1081,y+16,298,"暂无可出售次数",Color("eff5f4"),GRAY,17,54)
		tx(211,766,"按 "+g.bind_name("map")+" 打开行动地图，点击右侧房间标记电梯，到达后按 "+g.bind_name("use")+" 乘梯。",18,SEA,true)
	else:
		pill(968,196,424,"黄金展柜  ·  "+g.LEVELS[g.difficulty]+"专属格抽红 %d%%"%roundi(100*g.VAULT_RED[g.difficulty]),Color("ffead7"),Color("904320"),17,37)
		tx(211,215,"每局随机发生 1 至 3 次事件。按 "+g.bind_name("map")+" 查看目标位置，粉色声波表示附近有奶蛙大笑。",19,GRAY,false,0,725)
		for i in 6:
			var x=204+(i%2)*605
			var y=253+floori(i/2.)*115
			var tone=[AMBER,LIGHT,Color("97efff"),Color("ffbdad"),GREEN,Color("f5baef")][i]
			box(x,y,584,101,HEAVY,20)
			box(x+17,y+19,61,63,tone,15)
			tx(x+48,y+51,"0"+str(i+1),24,HEAVY,true,.5)
			tx(x+98,y+34,preload("res://storm.gd").EVENTS[i],21,WHITE,true)
			tx(x+98,y+70,preload("res://storm.gd").TIPS[i].replace("{use}",g.bind_name("use")),17,LIGHT,false,0,461)
		tx(212,645,"黑化奶蛙" if g.map_id else "黄金台长",22,DARK,true)
		tx(366,645,"主楼二层录入掌纹，一层乘梯进校史密库。单人首领半血狂暴，掉落三种限定传世品之一。" if g.map_id else "机密、绝密、神秘出现率分别为 48%、72%、100%。台长背包里有一件专属传世品。",18,GRAY)
		tx(212,703,"笑声追踪",22,DARK,true)
		tx(366,703,"搜到红色藏品可能引来对手。长按 "+g.bind_name("wheel")+" 选择憋笑药，可压住 90 秒的自动大笑。",18,GRAY)
		tx(212,760,"探头观察",22,DARK,true)
		tx(366,760,"按住 "+g.bind_name("lean_l")+" / "+g.bind_name("lean_r")+" 侧身。第三人称保持镜头水平，按 "+g.bind_name("shoulder")+" 换肩。",18,GRAY)

func bindings_screen():
	var c=g.controls
	var changed=c.count_changed()
	glass(95,55,1410,790,36,Color("f4fffefd"))
	title(145,121,"自定义按键",36)
	pill(370,100,168,"3.0.0  /  双人争夺",HEAVY,LIGHT,16,38)
	if c.trial:
		btn(1210,94,242,54,"结束试键    Esc","bind:cancel",1,19)
	else:
		btn(911,94,165,54,"试试按键","bind:trial",1,19)
		btn(1091,94,164,54,"恢复默认","bind:reset",0,19)
		btn(1270,94,181,54,"返回设置","close",5,19)
	tx(148,176,"按下任意键，对应操作会亮起。试键期间不会消耗物资。" if c.trial else "点击操作后按下新键，修改自动保存。遇到重复键，可确认交换。",18,GRAY)
	tx(1449,176,"试键中" if c.trial else ("已修改 %d 项"%changed if changed else "默认布局"),17,SEA,true,1)
	for col in 3:
		var x=141+col*447
		var tint=[Color("00786d"),Color("346bab"),Color("7355ad")][col]
		var wash=tint.lerp(WHITE,.89)
		box(x,211,425,532,WHITE,26,DIV,1)
		box(x+14,225,397,59,wash,18)
		small_icon(x+47,254,["move","focus","pack"][col],tint,.9)
		tx(x+78,254,["移动与姿态","战斗与视角","交互与物资"][col],22,tint,true)
		tx(x+387,254,["01","02","03"][col],19,tint,true,1,48,true)
		for row in c.GROUPS[col].size():
			var id=c.GROUPS[col][row]
			var y=313+row*50
			var a="bind:"+id
			var on=c.trial and c.down.has(id)
			var edited=c.keys[id]!=c.DEFAULTS[id]
			if on or (hot==a and not c.trial):box(x+13,y-26,399,52,wash,15)
			if edited:dot(x+22,y,4,tint)
			tx(x+35,y,c.NAMES[id],19,DARK,true)
			if id in ["sprint","aim","lean_l","lean_r","wheel"]:tx(x+227,y,"按住",15,GRAY,false,1)
			box(x+245,y-18,146,39,tint if on else (wash if edited else Color("f0f6f6")),12,tint if edited else DIV,1)
			tx(x+318,y,c.label(id),18,WHITE if on else (tint if edited else DARK),true,.5,125)
			if not c.trial:tag(x+13,y-26,399,52,a)
		if col==1:
			seg(x+30,678,x+395,678,DIV,1)
			tx(x+32,704,["","对准地面标记，再按同一处清除。","补给轮盘松开即用，回到中心取消。"][col],16,GRAY)
	tx(148,792,"Esc  取消 / 暂停      F1  指南      F11  全屏",17,GRAY,true)
	tx(1448,792,c.note if c.note!="" else ("试按键盘或鼠标" if c.trial else "支持键盘、鼠标按键和侧键"),18,SEA,true,1,645)
	if c.capture=="" and not c.reset_pending:return
	buttons.clear()
	draw_rect(Rect2(0,0,1600,900),Color("092b3994"))
	glass(475,278,650,344,35,Color("f5fffffe"))
	if c.conflict!="" or c.reset_pending:
		var reset=c.reset_pending
		title(532,347,"恢复默认键位？" if reset else "交换按键？",32)
		if reset:
			tx(534,419,"将恢复全部 22 项操作的默认按键。",21,DARK,true)
			tx(534,466,"音量、灵敏度和游戏进度不变。",18,GRAY)
		else:
			for j in 2:
				var id=[c.capture,c.conflict][j]
				var other=[c.conflict,c.capture][j]
				var y=408+j*60
				tx(536,y,c.NAMES[id],20,DARK,true)
				pill(738,y-22,133,c.label(id),MUTE,GRAY,17,44)
				arrow(903,y,SEA,.8)
				pill(940,y-22,133,c.label(other),Color("bdffec"),SEA,17,44)
		btn(532,528,252,59,"取消","bind:cancel",0,19)
		btn(799,528,274,59,"确认恢复" if reset else "确认交换","apply_keys",2,20)
	else:
		tx(800,344,"为「"+c.NAMES[c.capture]+"」设置新键",27,DARK,true,.5)
		box(590,388,420,86,HEAVY,23)
		dot(655,431,6+2*sin(g.clock*5),GREEN)
		tx(818,431,"按下键盘键或鼠标键",24,WHITE,true,.5)
		tx(800,520,c.note if c.warning else "当前按键    "+c.label(c.capture),18,ROSE if c.warning else SEA,true,.5,570)
		tx(800,569,"Esc 取消    ·    F1 和 F11 保留为系统操作",17,GRAY,true,.5)

# Layered bay skyline. One color palette per light phase on the map.
func bay_art(d):
	var sky=Color(["499bad","2675aa","735b99","122445"][d])
	var haze=Color(["ffe995","82eee3","ff995e","319695"][d])
	var sea=Color(["266374","165d78","4d4267","16315b"][d])
	var land=Color(["234756","13495e","41304d","142440"][d])
	var light=Color(["fff1ae","fff5ce","ffe09a","9cfdee"][d])
	var edge=PackedVector2Array()
	var ramp=PackedColorArray()
	for k in 4:
		var center=[Vector2(443,172),Vector2(443,314),Vector2(98,314),Vector2(98,172)][k]
		for i in 11:
			var v=center+Vector2.RIGHT.rotated((k-1+i*.1)*PI/2.)*24.
			edge.append(v)
			ramp.append(sky.lerp(haze,clampf((v.y-148.)/135.,0.,1.)))
	draw_polygon(edge,ramp)
	var sun=Vector2(331,[237.,206.,255.,211.][d])
	for i in 3:dot(sun.x,sun.y,54-i*10,Color(light,.10))
	dot(sun.x,sun.y,28 if d!=3 else 19,light)
	if d==3:
		for j in 40:dot(96.+(j*139)%344,161.+(j*37)%76,1.+.55*sin(g.clock*2.+j),WHITE)
	else:
		for i in 6:
			var x=145.+(i*111)%251+13.*sin(.15*g.clock+i)
			var y=180+(i*29)%67
			seg(x,y,x+23+i*4,y,Color(WHITE,.54),2.6)
	# Two planes of windows, a harbour and a broadcast mast.
	for layer in 2:
		for i in 28:
			var top=289-((33*i+19*layer)%48)+layer*13
			var x=77+i*14
			var col=sea.lerp(haze,.46 if layer==0 else .20)
			box(x,top,14+(i%3)*2,304-top,col,0)
			if i%3==0:box(x+4,top-6,8,6,col,0)
			if layer==1:
				for j in 3:box(x+2,top+4+j*5,9,2,Color(light,.65),0)
	var ink=land
	box(375,223,9,77,ink,0)
	seg(362,298,377,218,ink,4)
	seg(396,298,382,218,ink,4)
	for j in range(5):
		var x0=7+j*2
		var y=231+j*13
		seg(379-x0,y,379+x0,y,ink,2)
		seg(379-x0,y,381+x0,y+13,ink,1.6)
	seg(379,161,379,223,ink,3)
	dot(379,162,3+sin(g.clock*4)*1.2,Color("ff7466"))
	for j in range(3):
		box(365-j*2,193+j*8,29+j*4,7,ink,3)
		box(368-j*2,195+j*8,23+j*4,2,light,1)
	box(352,215,54,8,ink,3)
	box(360,223,39,5,ink,1)
	for s in [-1,1]:
		for j in [12,20]:
			var a=PI if s<0 else 0.
			draw_arc(Vector2(379,177),j,a-.71,a+.71,12,Color(WHITE,.82),1.5,true)
	for i in 2:
		var x=402+i*31
		box(x,259-i*23,27,49+i*23,ink,0)
		for n in range(4+i*3):box(x+3,264-i*23+6*n,18,2,light if n%3==0 else sky,0)
	box(74,300,393,12,sea,0)
	box(74,306,393,32,sea,16)
	for i in range(14):
		var xp=243+(i*57)%194+4*sin(g.clock+i)
		seg(xp,306+i%7*4,xp+13,306+i%7*4,Color(light,.49),1.5)
	var shade=PackedColorArray()
	for v in edge:shade.append(Color(land,clampf(.98-(v.x-125.)*.0038,.04,.97)))
	draw_polygon(edge,shade)
	pill(92,168,129,"3.0.0  安卓互通" if g.mobile else "3.0.0  双人争夺",Color("0a253dbf"),LIGHT,15,32)
	title(93,241,g.MAP_NAMES[g.map_id],40,WHITE)
	tx(96,286,g.ATM[d],20,light,true)

func recap_screen():
	glass(54,73,1492,754,36,Color("f1fcfcfc"))
	title(94,129,"行动回顾",31)
	pill(259,109,166,g.LEVELS[g.difficulty]+"   ·   "+("撤离成功" if g.victory else "行动结束"),HEAVY,LIGHT,17,39)
	tx(931,130,"跨层路线投影    ·    密室记在电梯口" if g.history_lab else "地面路线    ·    地下活动记在电梯口",17,GRAY,true,1)
	pill(962,107,323,"最远击退  %d 米    ·    爆头击退  %d"%[g.weapon.longest,g.weapon.heads],Color("d6f6ec"),SEA,17,42)
	btn(1309,100,192,53,"返回结算" if g.mobile else "返回结算    Esc","resume",0,18)
	var origin=Vector2(520,435)
	var sc=2.52 if g.history_lab else 5.48
	box(94,166,850,540,HEAVY,25)
	var colors=[GREEN,LIGHT,AMBER,Color("ff9663"),Color("ff839a"),GREEN if g.victory else Color("ff9279")]
	for j in range(-48,49,12):
		var a=j*sc
		seg(origin.x+a,185,origin.x+a,685,Color("ffffff12"),1)
		seg(204,origin.y+a,837,origin.y+a,Color("ffffff12"),1)
	if g.history_lab:draw_texture_rect(CAMPUS_MAP,Rect2(origin-Vector2.ONE*112*sc,Vector2.ONE*224*sc),false)
	for clip in g.map_blocks:
		draw_rect(Rect2(origin+clip.position*sc,clip.size*sc),Color("365a64"))
	for entry in g.history_rooms:
		var col=Color(entry[1][2])
		var rect=Rect2(origin+entry[0].position*sc,entry[0].size*sc)
		draw_rect(rect,Color(col,.12))
		draw_rect(rect,Color(col,.68),false,1.)
		var pos=rect.get_center()
		if not g.history_lab or entry[0].size.y>=13:pill(pos.x-37,pos.y-13,74,entry[1][1],PANEL,col,14,26)
	if not g.history_lab:pill(483,421,74,"一号棚",PANEL,WHITE,14,27)
	for j in 3:
		var pt=(g.LAB_GATES if g.history_lab else g.BAY_GATES)[j]
		var xy=origin+Vector2(pt.x,pt.z)*sc
		dot(xy.x,xy.y,6,GREEN if j==g.exit_at else Color("a4b7b9"))
		tx(xy.x+14,xy.y,(["南门","北门","直升机"] if g.history_lab else ["南门","北门","转播车"])[j],15,LIGHT,true)
	var path=PackedVector2Array()
	var now=g.recap_cursor
	var head=origin+g.footprints[0]*sc
	path.append(head)
	for j in range(1,g.footprints.size()):
		var angle=g.path_time[j]
		var target=origin+g.footprints[j]*sc
		if angle>now:
			var f=clampf((now-g.path_time[j-1])/maxf(.0001,angle-g.path_time[j-1]),0.,1.)
			if f>0. and target.distance_squared_to(head)>.01:
				head=head.lerp(target,f)
				path.append(head)
			break
		if target.distance_squared_to(head)>.01:
			head=target
			path.append(head)
	if path.size()>1:
		draw_polyline(path,Color("122730"),6,true)
		draw_polyline(path,Color("59f7cd"),3.2,true)
	for e in g.incidents:
		if e[0]>now+.001:break
		var xy=origin+e[3]*sc
		dot(xy.x,xy.y,7,HEAVY)
		dot(xy.x,xy.y,4.8,colors[e[2]])
	ring(head.x,head.y,13.+sin(g.clock*3.),WHITE,2.2)
	dot(head.x,head.y,6.5,WHITE)
	btn(98,730,110,53,"暂停" if g.recap_play else ("重播" if now>=g.last_recap-.01 else "播放"),"movie",1,18)
	box(225,753,718,8,MUTE,4)
	var fill=718.*now/g.last_recap
	if fill>0.:box(225,753,fill,8,SEA,4)
	for e in g.incidents:dot(225.+718.*e[0]/g.last_recap,757,4.,SEA)
	dot(225+fill,757,11,HEAVY)
	dot(225+fill,757,6,GREEN)
	tag(216,736,738,43,"seek")
	tx(225,792,g.mmss(now),16,GRAY,true,0,105,true)
	tx(942,792,g.mmss(g.last_recap),16,GRAY,true,1,105,true)
	tx(581,793,"拖动时间轴或点击右侧记录查看位置",16,GRAY,true,.5)
	box(973,169,527,145,WHITE,24,DIV,1)
	var ratio=("%d%%"%roundi(100.*g.raid_hits/g.raid_shots)) if g.raid_shots else "—"
	for i in 4:
		var x=1043+i*126
		if i>0:seg(x-64,202,x-64,281,DIV)
		tx(x,212,["移动距离","搜完容器","命中率","造成伤害"][i],16,GRAY,true,.5)
		tx(x,262,[str(roundi(g.travel_m))+" 米",str(g.record_scans)+" 处",ratio,str(g.raid_harm)+" 格"][i],23,SEA,true,.5,117)
	tx(988,360,"行动记录",23,DARK,true)
	if g.harm_taken:tx(1120,360,"受伤 %d 格  ·  抵消 %d 格"%[g.harm_taken,g.blocked],16,ROSE,true,0,204)
	tx(1490,360,"%d / %d 页"%[g.recap_page+1,ceili(g.incidents.size()/6.)],17,GRAY,true,1)
	var current=g.incident_index()
	for row in 6:
		var j=g.recap_page*6+row
		if j>=g.incidents.size():break
		var e=g.incidents[j]
		var y=416+51*row
		var id="incident:"+str(j)
		var bg=HEAVY if current==j else (Color("c6f7ec") if hot==id else WHITE)
		box(973,y-22,527,44,bg,15,DIV,1)
		dot(999,y,7,colors[e[2]] if current==j else colors[e[2]].darkened(.22))
		tx(1023,y,g.mmss(e[0]),18,LIGHT if current==j else GRAY,true,0,80,true)
		tx(1115,y,e[1],18,WHITE if current==j else DARK,true,0,346)
		tag(973,y-22,527,44,id)
	if g.recap_page>0:btn(975,721,143,49,"上一页","recappage:-1",5,17)
	if (g.recap_page+1)*6<g.incidents.size():btn(1354,721,143,49,"下一页","recappage:1",5,17)
	tx(1236,745,"枪 %d/%d    ·    刀 %d/%d"%[g.raid_hits,g.raid_shots,g.melee_hits,g.melee_ids.size()] if not g.melee_ids.is_empty() else "命中 %d / %d 发"%[g.raid_hits,g.raid_shots],17,GRAY,true,.5,213)

func net_input(x,y,w,field,hint):
	var d=g.duel
	var text=d.get(field)
	var focused=d.focus==field
	var active=focused and d.selected
	if field=="secret" and not d.reveal:text="•".repeat(text.length())
	var empty=text==""
	if empty:text=hint
	elif text.length()>int((w-33)/12.):text="…"+text.right(int((w-33)/12.)-1)
	if focused and not empty and not active and sin(g.clock*5.)>0:text+="│"
	box(x,y,w,50,Color("c7f5ec") if active else WHITE,15,SEA if focused else Color("bad7d9"),2 if focused else 1)
	tx(x+15,y+25,text,17 if empty else 20,GRAY if empty else SEA,not empty,0,w-30)
	tag(x,y,w,50,"lan:"+field)

func lan_panel():
	var d=g.duel
	glass(220,68,1160,764,38,Color("f6fffffb"))
	title(274,135,"双人争夺",36)
	var idle=d.state=="idle"
	if idle:
		if g.mobile:
			if g.carried(0)<=0:btn(1024,107,213,54,"先装入主弹" if g.available_ammo() else "先购买子弹","mobile_ammo",2,19)
			else:pill(1025,113,210,"可与电脑 3.0.0 联机",Color("d1f6ed"),SEA,17,42)
		box(615,105,370,58,Color("e0f1f2"),24)
		btn(621,111,178,46,"局域网直连","lan:lan",0 if d.tunnel else 1,18)
		btn(801,111,178,46,"樱花穿透","lan:tunnel",1 if d.tunnel else 0,18)
	else:
		pill(470,115,145,"樱花穿透" if d.tunnel else "局域网直连",HEAVY,GREEN,17,40)
		if d.state=="room":
			dot(1106,135,6,Color("ed9323") if d.delay_ms>140 else SEA)
			tx(1123,135,d.latency(),19,SEA,true)
	btn(1272,110,58,49,"×","close",0,26)
	box(268,190,1064,167,HEAVY,26)
	var room=d.state=="room"
	var tier=d.tier if room else g.difficulty
	for j in 2:
		var x=300+j*600
		var id=g.gun_id if j==0 else d.opponent
		var color=GREEN if j==0 else AMBER
		if id>=0:atlas_icon(x+70,273,60+id,147)
		else:
			ring(x+70,272,45,Color("6997a4"),2)
			tx(x+70,272,"？",36,LIGHT,true,.5)
		tx(x+154,232,"我的装备" if j==0 else ("对手装备" if room else "等待对手"),17,color,true)
		tx(x+154,276,g.GUNS[id][0]+"  ·  "+g.TYPES[id] if id>=0 else "空席",23,WHITE,true)
		tx(x+154,316,("携弹 %d 发"%mini(g.load_limit,g.available_ammo())) if j==0 else (("已准备" if d.guest_ready else "等待准备") if room and d.host else ("房主" if room else "仅限两人加入")),17,LIGHT,true)
	tx(800,216,g.MAP_NAMES[d.arena if room else g.map_id],17,LIGHT,true,.5)
	tx(800,256,g.LEVELS[tier],27,WHITE,true,.5)
	pill(722,287,156,"限 %d 至 %d 级"%( [tier+1,tier+2] ),Color("2c5161"),LIGHT,16,36)
	var route=d.local_address()
	if idle:
		tx(282,408,"房间密码",19,DARK,true)
		net_input(385,383,360,"secret","建房留空自动生成，加入需填写" if d.tunnel else "可选，双方填写相同密码")
		btn(756,383,83,50,"隐藏" if d.reveal else "显示","lan:reveal",0,17)
		btn(849,383,95,50,"随机","lan:random",5,17)
		tx(1309,408,"8 至 24 位字母或数字  ·  区分大小写",16,GRAY,true,1)
		seg(284,454,1315,454,DIV)
		tx(283,487,"房主",21,DARK,true)
		tx(737,487,"樱花映射到本机端口" if d.tunnel else "将本机地址发给好友",16,GRAY,true,1)
		tx(284,538,"本机端口",17,GRAY,true)
		net_input(376,513,121,"local_port","端口")
		tx(737,538,"127.0.0.1" if d.tunnel else (d.ips[d.chosen_ip] if d.ips else "未发现内网地址"),18,SEA,true,1,222)
		btn(282,579,455,60,"创建"+g.LEVELS[tier]+"房间","lan:host",1,21)
		seg(785,476,785,637,DIV,1.5)
		tx(832,487,"好友",21,DARK,true)
		tx(1311,487,"粘贴完整邀请可自动填入密码",16,GRAY,true,1)
		net_input(832,513,377,"address","樱花域名:端口" if d.tunnel else "房主地址，默认端口 38621")
		btn(1218,513,94,50,"粘贴","lan:paste",5,18)
		btn(832,579,480,60,"加入房间","lan:join",2,21)
	elif d.state=="listen":
		tx(283,409,"等待好友加入",24,DARK,true)
		tx(1310,409,("樱花本地目标    " if d.tunnel else "本机地址    ")+(route if route!="" else "未检测到内网地址"),20,SEA,true,1)
		if d.tunnel:
			net_input(282,447,652,"address","粘贴樱花提供的公网域名和端口，用于生成邀请")
			btn(946,447,116,50,"粘贴","lan:paste",5,18)
		else:
			tx(282,472,"复制邀请发给同一局域网内的好友",19,GRAY,true)
			if d.ips.size()>1:btn(861,447,201,50,"切换本机地址","lan:cycle",5,17)
		btn(1076,447,237,50,"复制邀请","lan:copy",2,19)
		tx(284,536,"房间密码",17,GRAY,true)
		tx(389,536,("未设置" if d.secret=="" else (d.secret if d.reveal else "•".repeat(d.secret.length()))),20,SEA,true,0,365)
		if d.secret!="":btn(762,514,97,44,"隐藏" if d.reveal else "显示","lan:reveal",0,17)
		tx(1310,536,"请勿公开分享邀请",16,GRAY,true,1)
		btn(670,581,260,56,"关闭房间","lan:stop",0,19)
	else:
		var state={"resolve":"正在解析域名","connect":"正在连接房主","auth":"正在核对版本与密码","reject":"正在拒绝无效邀请","room":"两名玩家已就位"}.get(d.state,"连接中")
		tx(800,429,state,26,DARK,true,.5)
		var peer=route if d.host else d.address
		if peer.length()>68:peer="…"+peer.right(67)
		tx(800,491,("房主  ·  " if d.host else "连接至  ·  ")+peer,20,SEA,true,.5,975)
		btn(496,565,249,59,"离开房间" if room else "取消连接","lan:stop",0,19)
		if room and not d.host:btn(764,565,336,59,"取消准备" if d.guest_ready else "准备出发","lan:ready",2,20)
		elif room and d.guest_ready:btn(764,565,336,59,"开始对抗","lan:start",2,20)
		else:pill(764,565,336,"等待对手准备" if room else "等待连接",MUTE,GRAY,18,59)
	var warn=d.message!=""
	var note="双方使用各自装备，独立撤离。失败会失去出战枪、背包和防具。"
	if d.tip!="":note=d.tip
	if warn:note=d.message
	box(268,662,1064,134,Color("e6f5f6"),24)
	tx(800,691,note,19,ROSE if warn else SEA,true,.5,1010)
	if room:
		tx(800,735,"好友准备后由房主开始对抗。双方从不同地点入场，争夺同一批物资。",17,DARK,true,.5)
		tx(800,770,"打开菜单不会暂停对局。断线后自动重连 20 秒，超时可独自撤离。",16,GRAY,true,.5)
	elif d.tunnel:
		tx(800,735,"建议由电脑开樱花隧道并创建房间。手机点粘贴，填入电脑发来的完整邀请后加入。" if g.mobile else "房主在樱花创建 TCP 隧道，本地地址填 127.0.0.1，端口填 "+d.local_port+"。建房后粘贴公网地址并复制邀请。",17,DARK,true,.5,1000)
		tx(800,770,"好友无需安装樱花，粘贴邀请即可加入。请使用相同版本，只与可信好友游玩。",16,GRAY,true,.5)
	else:
		tx(800,735,"同一局域网内，房主建房并复制邀请，好友点击粘贴后加入。异地游玩请切换至樱花穿透。",17,DARK,true,.5,1000)
		tx(800,770,"双方需使用相同版本。仅与可信好友游玩，菜单不暂停对局。",16,GRAY,true,.5)


const CAMPUS_MAP=preload("res://campus_map.png")
func lab_art():
	box(74,148,393,190,Color("143c40"),24)
	dot(359,239,57,Color("ffca78"))
	for j in 3:
		var base=304-34*j
		var span=142-23*j
		box(294,base-24,span,29,Color("904832"),2)
		box(292,base-28,span+5,5,Color("ffeac0"),1)
		for i in range(0,span-12,13):box(300+i,base-22,10,17,Color("215062"),1)
	for j in 12:
		var px=276+j*14
		dot(px,307,9+(j*13)%14,Color("327562"))
	pill(92,168,146,"3.0.0   安科印记",Color("235954"),GREEN,16,32)
	title(94,241,"安科南区",34,WHITE)
	tx(96,290,"未来大厦  ·  校史密库",17,LIGHT,true)

func abyss_draw(x,y,sc,full):
	var city=g.city
	var nav=city.loft
	var p=g.player.p
	var page=nav.page if full else nav.level(p.y)
	var z=[0,5,10,0,-5,-10][page]
	var center=Vector2(x,y)
	var extent=Vector2(107,99)*sc
	var rect_map=Rect2(center-extent,extent*2.)
	var origin_map=Vector2(5.,13.)*1024./224.
	draw_texture_rect_region(CAMPUS_MAP,rect_map,Rect2(origin_map,Vector2(1024,1024)-origin_map*2.),Color.WHITE if z==0 else Color(.54,.61,.65))
	for d in city.districts:
		if d.y!=z:continue
		var rect=Rect2(center+d.area.position*sc,d.area.size*sc)
		draw_rect(rect,Color("213546"))
		draw_rect(rect,Color(d.spec[2]),false,1.)
	if full:
		for b in nav.bars:
			if b[1]>z or b[1]+b[2]<=z or b[0].size.length()<2.5:continue
			draw_rect(Rect2(center+b[0].position*sc,b[0].size*sc),Color("76939a"))
	for a in nav.ramps:
		if z not in [a[2],a[4]]:continue
		var mid=center+a[0].get_center()*sc
		var color=AMBER if maxf(a[2],a[4])>0 else Color("73dbff")
		var width=a[0].size.x*sc
		box(mid.x-width*.5,mid.y-1.6*sc,width,3.2*sc,color,2.)
		if full and page!=3:tx(mid.x,mid.y,"上行" if z==minf(a[2],a[4]) else "下行",13,HEAVY,true,.5)
	route_draw(x,y,sc,full)
	if full:
		for d in city.districts:
			if d.y!=z:continue
			var pos=center+d.area.get_center()*sc
			if page==3 or z<0:continue
			if z==0 and d.area.size.y<10 and d.spec[0] not in ["01","03"] and g.pin not in d.doors:continue
			if z==0 and d.area.size.x<12:continue
			pill(pos.x-14,pos.y-12,28,d.spec[0],HEAVY,Color(d.spec[2]),14,24)
		if z==0 and page!=3:
			for j in 5:
				var v=g.storm.doors[j]
				pill(x+v.x*sc-21,y+v.z*sc-10,42,str(j+1)+"号梯",PANEL,GREEN,13,22)
		if page==3:
			for j in 3:
				var a=g.market.clues[j]
				pill(x+a.p.x*sc-14,y+a.p.z*sc-12,28,str(j+1),GREEN if a.credited else AMBER,HEAVY,14,24)
	for c in g.pickups:
		if c.used or c.floor_id>=0 or c.p.y!=z or (not full and c.p.distance_to(p)>23.):continue
		dot(x+c.p.x*sc,y+c.p.z*sc,3.1 if full else 1.8,AMBER if c.kind!="bag" else WHITE)
	if z==0 or not full:
		for j in 3:
			var a=g.GATES[j]
			var col=GREEN if j==g.exit_at or (j==2 and g.bus_ready()) else Color("ff8e73")
			dot(x+a.x*sc,y+a.z*sc,8 if full else 4,col)
			if full:pill(x+a.x*sc-33,y+a.z*sc+(-34 if j==0 else 11),66,g.ZNAMES[j],HEAVY,col,14,24)
	if full:
		for entry in [[city.BIOS,"掌纹台"],[city.LOCK,"专用梯"],[city.BACK,"返回梯"],[g.market.points[1],"弃包撤离"],[g.market.points[2],"配电闸"],[g.market.points[3],"货梯"]]:
			var a=entry[0]
			if a.y==z and page!=3 and (a in [city.BIOS,city.LOCK,city.BACK] or g.pin==a):
				var rise=-32 if a in [city.BIOS,city.LOCK] else (28 if a==city.BACK else 0)
				if rise:seg(x+a.x*sc,y+a.z*sc,x+a.x*sc,y+a.z*sc+rise,GREEN,2)
				pill(x+a.x*sc-35,y+a.z*sc-12+rise,70,entry[1],Color("0d222e"),GREEN,14,24)
	for sound in g.sound_mark:
		if g.settings[5] and absf(sound.p.y-z)<4:ring(x+sound.p.x*sc,y+sound.p.z*sc,6+(2.-sound.time)*8,ROSE,2)
	if g.storm.marker():
		var target=g.storm.location()
		ring(x+target.x*sc,y+target.z*sc,10 if full else 5,AMBER,2)
	if g.relay.step<2 and (full or g.relay.tracking()) and z==0:
		var target=g.relay.sites[g.relay.step].p
		ring(x+target.x*sc,y+target.z*sc,8 if full else 4,GREEN,2)
	if g.pin!=null:
		ring(x+g.pin.x*sc,y+g.pin.z*sc,8,Color("ffaff3"),2.8)
	var loc=center+Vector2(p.x,p.z)*sc
	var dir=Vector2(g.look.x,g.look.z).normalized()
	var size_=14. if full else 9.
	var arrow_=PackedVector2Array([loc+dir*size_*1.3,loc+dir.rotated(2.35)*size_,loc+dir.rotated(-2.35)*size_])
	draw_colored_polygon(arrow_,WHITE)
	arrow_.append(arrow_[0])
	draw_polyline(arrow_,SEA,2,true)

func abyss_screen(page):
	var c=g.city
	var n=c.loft
	var j=0
	for i in [0,1,2,5,3]:
		btn(326+j*113,119,108,46,"黑市" if i==3 else n.NAMES[i],"floor:"+str(i),1 if page==i else 5,17)
		j+=1
	var dist=route_path().size()
	tx(1022,143,("引导约 %d 米"%ceili(trail_metres)) if dist>1 else "轻点地图标记",17,SEA,true)
	tx(1371,143,g.mmss(g.time_left),23,DARK,true,.5)
	btn(1481,116,51,51,"×","resume",0,25)
	map_draw(702,464,2.55,true)
	tag(346,205,711,518,"pin")
	tx(348,761,"黄条  楼梯       黄点  物资       粉线  导航路线       白色  自己的位置",16,GRAY,true)
	tx(78,211,"黑市密码" if page==3 else n.NAMES[page]+"区域",20,DARK,true)
	var y=243
	if page==3:
		tx(307,211,g.market.code_text(),18,SEA,true,1)
		for i in 3:
			var bin_=g.market.clues[i]
			btn(74,y,248,51,str(i+1)+"    "+c.districts[bin_.room].spec[1],"special:"+str(i+4),1 if bin_.credited else 0,17)
			y+=60
		btn(74,y,248,52,"标记 5 号梯","special:7",5,17)
	else:
		var ids=[]
		for i in c.districts.size():
			if n.level(c.districts[i].y)==page:ids.append(i)
		var pages=maxi(1,ceili(ids.size()/5.))
		var index=clampi(c.list_page,0,pages-1)
		for i in ids.slice(index*5,index*5+5):
			var d=c.districts[i]
			var s=d.spec[0]+"   "+d.spec[1]+"    %d/%d"%[scanned(d),d.bins.size()]
			btn(74,y,248,48,s,"visit:"+str(i),1 if g.pin in d.doors else 0,16)
			y+=54
		if pages>1:
			c.list_page=index
			btn(74,522,78,46,"上一页","campuslist:-1",5,15)
			tx(198,545,"%d / %d"%[index+1,pages],17,DARK,true,.5)
			btn(244,522,78,46,"下一页","campuslist:1",5,15)
	box(74,591,248,184,HEAVY,22)
	tx(94,623,"校史密库  ·  "+("已授权" if c.authorized else "未授权"),19,GREEN,true)
	tx(94,661,"中轴主楼二层西厅录掌纹",16,WHITE)
	tx(94,690,"一层东厅乘坐专用梯",16,WHITE)
	var here=c.in_cell(g.player.p)
	btn(89,709,218,49,"标记返回梯" if here else ("标记专用梯" if c.authorized else "标记掌纹台"),"abyss:target",2,17)
	box(1080,197,442,154,HEAVY,22)
	tx(1106,230,"指定出口  ·  "+g.ZNAMES[g.exit_at]+"停留 8 秒",18,WHITE,true)
	btn(1375,211,126,42,"标记出口","mark_exit",5,16)
	tx(1106,281,"直升机  ·  04:00 至 02:00",17,LIGHT,true)
	btn(1375,261,126,42,"停机坪","abyss:heli",5,16)
	tx(1106,325,"三层机箱位于主楼与未来大厦",16,GREEN,true)
	for i in 4:
		var xx=1081+220*(i%2)
		var yy=365+57*floori(i/2.)
		btn(xx,yy,211,49,g.market.NAMES[i],"special:"+str(i),5,17)
	for i in 5:
		var uses="开放" if g.storm.opened[i] or g.storm.free_pass(i) else str(g.keyring[i])+" 次"
		btn(1081,488+45*i,431,40,"%d 号梯     "%(i+1)+g.ROOMS[i][0]+"      "+uses,"locate:"+str(i),0,16)
	if g.duel.playing:tx(1091,752,"双人争夺  ·  个人授权，共享战利品",17,SEA,true)
	else:
		tx(1091,752,"寻迹进度  %d / 2"%g.relay.step,16,SEA,true)
		btn(1264,728,248,48,"标记出口" if g.relay.step>=2 else "追踪寻迹目标","mark_exit" if g.relay.step>=2 else "trail",5,17)
