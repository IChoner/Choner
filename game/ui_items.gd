extends "res://ui_core.gd"

func capacity_badge(x,y,name_,w=136):
	var n=g.slots(g.bin_data(name_))
	var mx=g.capacity(g.bin_bounds(name_))
	pill(x,y,w,"%d / %d 格"%[n,mx],Color("ffded5") if n>=mx else Color("d5f2ed"),ROSE if n>=mx else SEA,16,35)

func warehouse():
	if g.overlay=="batch":
		bulk_screen()
		return
	var prep=g.tab=="prep"
	var d=g.depot
	var level=g.box_level[d] if d else g.store_level+1
	var pool=g.storage(d)
	glass(42,133,907,729,30,Color("f7fffff6"))
	for j in 6:
		var x=64+j*145
		var label=g.BOX_NAMES[j]
		btn(x,154,137,51,label,"depot:"+str(j),1 if j==d else (4 if j and not g.box_level[j] else 5),18)
		if j and not g.box_level[j]:dot(x+124,165,4,AMBER)
	title(73,247,g.BOX_NAMES[d],26)
	if level:
		pill(222,229,82,"%d 级"%level,HEAVY,WHITE,17,36)
		capacity_badge(316,229,"stash",126)
		btn(795,224,129,46,"一键整理","tidy:stash",5,17)
		if not d:
			filter_button(pool)
			if g.pending.size():btn(574,224,102,46,"待入库 %d"%g.pending.size(),"open:overflow",3,16)
			else:btn(574,224,102,46,"按价值","value_sort",0,16)
			btn(683,224,104,46,"批量出售","batch",1,16)
		else:
			filter_button(pool)
			btn(678,224,108,46,"批量出售","batch",1,16)
		draw_grid("stash",Rect2(75,291,841,439),84)
		if pool.is_empty():pill(281,487,428,"从主仓库移入对应物资" if d else "暂无物品，可在交易所选购物资",WHITE,GRAY,18,50)
	else:
		pill(228,229,135,"未解锁",MUTE,GRAY,17,36)
		box(70,286,850,437,Color("e5f4f4"),26,WHITE,2)
		var example=[0,g.SUPPLY+6,g.AMMO+4,g.armor_id(1,[5,9]),g.gun_item(4),60][d]
		for radius in [81,102,131]:ring(282,500,radius,Color("ffffffbb"),3)
		icon(282,500,example,168)
		title(466,404,g.BOX_NAMES[d],32)
		tx(468,459,["","药品、维修包和泡沫幕布","通用弹、穿甲弹和副枪弹","所有等级与耐久的头盔、护甲","各类主武器","探索获得的藏品"][d],19,DARK,true,0,409)
		tx(468,504,"独立容量   24 → 48 → 80 → 120 格",18,SEA,true)
		btn(467,553,374,64,"购买   ·   2,000,000 蛙币","open:box",2,20)
	seg(72,750,919,750,DIV)
	var obj=g.current_object()
	if obj!=null:
		var id=obj.id
		icon(111,804,id,68)
		tx(157,789,g.ITEMS[id][0],20,DARK,true,0,263)
		var sub=g.durability(id) if g.is_armor(id) else ("%d × %d 格"%[obj.w,obj.h])
		if id>=g.AMMO:sub="留库 "+g.money(g.stack_count(id))
		elif id in range(g.RIG,g.PACK):sub="%d 个物资位"%(id-g.RIG+2)
		elif id in range(g.PACK,g.AMMO):sub="%d 格背包"%g.capacity(g.DIMS[id-g.PACK])
		tx(157,821,sub,16,SEA,true)
		if g.equipment_slot(id)>=0:btn(440,776,144,55,"装入" if id>=g.AMMO else "装备","use_stored",2,18)
		elif not d and g.ITEMS[id][4]==5 and not g.museum[id]:btn(440,776,144,55,"入藏","open:keep",5,18)
		var target=0 if d else g.category(id)
		if d or target:
			var owned=d or g.box_level[target]>0
			btn(595,776,183,55,("移入" if owned else "查看")+g.BOX_NAMES[target],("sendbox:" if owned else "depot:")+str(target),5,17)
		btn(788,776,135,55,"解锁" if obj.get("locked",false) else "锁定","lock_item",1 if obj.get("locked",false) else 0,17)
	else:
		tx(72,803,"双击装备   ·   右键菜单   ·   Shift + 单击转存" if not g.mobile else "双击装备   ·   长按打开物品菜单",17,GRAY,true)
		if not d:btn(552,779,167,52,"黑市报价","store:5",0,17)
		if d and level in [1,2,3]:btn(461,779,258,52,"扩容  ·  "+g.money(g.box_cost()),"open:box",5,17)
		btn(734,779,187,52,"管理仓库" if prep else "出发配装","tab:stock" if prep else "tab:prep",1,18)
	if prep:deployment()
	else:inventory_detail(obj)

func inventory_detail(obj):
	glass(970,133,588,729,31,Color("f8fffff7"))
	title(1007,188,"物资详情",28)
	btn(1359,159,158,53,"出发配装","tab:prep",1,18)
	if obj==null:obj=under_mouse()
	if obj:
		var id=obj.id
		var it=g.ITEMS[id]
		box(1005,238,518,232,TINT[it[4]].lerp(WHITE,.3),23,WHITE,2)
		for radius in [91,106]:ring(1264,352,radius,Color("ffffffaa"),2)
		icon(1264,350,id,203)
		if id<g.AMMO:grade(1026,258,id)
		tx(1011,515,it[0],25,DARK,true,0,335)
		tx(1519,515,"× "+g.money(g.stack_count(id)) if id>=g.AMMO else g.money(it[1])+" 蛙币",21,SEA,true,1,176)
		if g.current_object()==null:pass
		elif id==g.HEART:btn(1008,552,252,53,"鉴赏原图","open:heart",1,18)
		elif id<g.AMMO:btn(1008,552,252,53,"旋转  "+g.bind_name("rotate"),"rotate",0,18)
		else:tx(1009,580,"按购价 80% 回收",17,GRAY)
		if g.current_object()==null:tx(1374,579,"点击物品选择",16,GRAY,true,.5)
		elif obj.get("locked",false):pill(1274,552,244,"已锁定出售",MUTE,GRAY,17,53)
		else:btn(1274,552,244,53,("出售数量" if id>=g.AMMO else "出售")+"  + "+g.money(g.sale_value(id)),"sell",5,17)
	else:
		box(1006,237,516,252,Color("e4f4f1"),23)
		for i in 3:
			icon(1128+136*i,336,[g.RIG+3,g.armor_id(0,[3,3]),g.PACK+2][i],129)
		tx(1264,445,"选择左侧物资查看详情",20,GRAY,true,.5)
		tx(1010,541,"主仓库可存放任意物品，扩展箱按类型收纳。",18,DARK,true)
		tx(1010,585,"主仓一键整理会自动分箱，未装下的物品留在原仓。",17,GRAY)
	seg(1009,636,1519,636,DIV)
	var d=g.depot
	var level=g.box_level[d] if d else g.store_level+1
	tx(1009,680,g.BOX_NAMES[d]+"   ·   "+("%d 级"%level if level else "待购买"),21,DARK,true)
	tx(1518,680,"估值 "+g.money(g.worth(g.storage(d))),19,SEA,true,1)
	if d:
		tx(1013,731,"每个扩展箱独立升级，最高 120 格。",18,GRAY)
		if level<4:btn(1009,767,509,62,("升级" if level else "购买")+"  ·  "+g.money(g.box_cost())+" 蛙币","open:box",2,20)
		else:pill(1009,767,509,"扩展箱已满级",MUTE,SEA,19,62)
	else:
		btn(1009,764,157,60,"全选本仓","sale_all_here",0,17)
		if level==5:pill(1180,764,341,"主仓库已满级  ·  180 格",MUTE,SEA,18,60)
		elif g.depot_done():btn(1180,764,341,60,"扩容  ·  "+g.money(g.STORAGE_PRICES[level-1]),"open:expand",2,19)
		else:btn(1180,764,341,60,"扩容任务   ·   撤离 %d / %d"%[g.stats[1],g.DEPOT_GOALS[level-1]],"tab:tasks",5,18)

func deployment():
	glass(970,133,588,729,31,Color("f8fffff7"))
	var d=g.difficulty
	title(1005,182,"出发配装",28)
	pill(1167,161,204,g.LEVELS[d]+"  ·  最高 %d 级弹"%g.AMMO_MAX[d],Color("d4f3eb"),SEA,17,42)
	btn(1386,158,139,48,"去采购","store:3",1,17)
	var legal=g.allows(d,g.gun_id)
	var ready=g.allows_ammo(d,g.grade) and g.carried(0)>0
	for i in 5:
		var x=1003 if i==0 or i%2 else 1271
		var y=221 if not i else (309 if i<=2 else 386)
		var w=522 if not i else 254
		var action="slot:"+str(i)
		var id=g.gun_item(g.gun_id)
		var label=g.GUNS[g.gun_id][0]+"   ·   "+g.BORE[g.CAL[g.gun_id]]
		var sub="%d 级枪   /   可用 %d 至 %d 级"%[g.RANKS[g.gun_id]+1,d+1,d+2]
		if i in [1,2]:
			var p=g.armor[i-1]
			id=g.armor_id(i-1,p)
			label=g.Outfit.LABEL[i-1]+("  ·  %d 级"%p[0] if p[0] else "")
			sub=g.durability(id) if p[0] else "未穿戴"
		if i==3:
			id=g.PACK+g.kit
			label=g.ITEMS[id][0]
			sub="%d 级   ·   %d 格"%[g.kit+1,g.capacity(g.dims)]
		if i==4:
			id=g.RIG+g.rig-1
			label="%d 级胸挂"%g.rig
			sub="已用 %d / %d 位"%[g.rig_used(),g.rig+1]
		box(x,y,w,77 if not i else 68,HEAVY if not i else WHITE,17,SEA if hot==action else DIV,1)
		if id>=0:icon(x+42,y+34,id,80 if not i else 62)
		else:armor_mark(x+42,y+34,i-1,Color("b9ced0"),.8)
		tx(x+87,y+21,label,18,WHITE if not i else DARK,true)
		tx(x+87,y+49,sub,15,(LIGHT if legal else AMBER) if not i else GRAY,true)
		if not i:tx(x+w-19,y+38,"点按装备可卸下",16,LIGHT,true,1)
		tag(x,y,w,72,action)
	var belt=g.supply_tab==1
	btn(1005,470,167,43,"胸挂物资","supply_tab:0",0 if belt else 1,17)
	btn(1182,470,148,43,"投掷袋","supply_tab:1",1 if belt else 0,17)
	btn(1342,470,182,43,"配装方案","plan:"+str(g.plans.selected),5,18)
	var items=range(2,8) if belt else [0,1,8,9,10,11,12]
	tag(1004,520,520,153,"slot:6" if belt else "slot:5")
	for j in items.size():
		var i=items[j]
		var x=1004+132*(j%4)
		var y=525+76*floori(j/4.)
		var n=g.carried(i)
		var action="qty:"+str(i)
		box(x,y,123,68,Color("d4f5ec") if n else WHITE,14,SEA if hot==action else DIV,1)
		tx(x+61,y+18,g.qty_name(i),16,DARK,true,.5,113)
		tx(x+61,y+46,"× "+g.money(n) if n else "未装入",17,SEA if n else GRAY,true,.5,112)
		tag(x,y,123,68,action)
	var state="可出发   ·   赠送汽水 %d、幕布 %d、憋笑药 1"%[g.free_supply(10),g.free_supply(11)]
	if not legal:state="枪械等级不符，请从仓库更换主武器"
	elif not ready:state="请从仓库装入 1 至 %d 级主枪弹"%g.AMMO_MAX[d]
	elif g.rig_used()>g.rig+1:state="胸挂空间不足，请先卸回仓库"
	tx(1007,710,state,17,SEA if ready and legal else ROSE,true,0,515)
	btn(1004,752,178,70,"选择主弹","auto_stack",5,19)
	btn(1195,752,329,70,"开始行动   ·   "+g.LEVELS[d],"deploy",2,22)

func collection():
	glass(42,132,1516,730,32,Color("f6fffff7"))
	var red=g.tier_pool[5]
	var seen=0
	for i in red:
		if g.museum[i]>0:seen+=1
	title(82,194,"传世收藏室",33)
	pill(283,175,151,"已入藏   %d / %d"%[seen,red.size()],HEAVY,WHITE,17,38)
	var offset=g.GALLERY[g.gallery_page]
	for j in 8:
		btn(459+113*j,167,108,53,["金湾经典","台长限定","黑市珍品","海湾秘宝","南区一组","南区二组","南区三组","南区四组"][j],"gallery:"+str(j),1 if j==g.gallery_page else 5,17)
	btn(1367,167,150,53,"%d / 8   →"%(g.gallery_page+1),"gallery_page",5,18)
	for n in range(g.GALLERY[g.gallery_page+1]-offset):
		var i=red[n+offset]
		var x=783+n*220 if offset==8 else 79+n*181+(90 if offset==19 else (181 if offset==50 else 0))
		var cx=x+86
		var item=g.ITEMS[i]
		var owned=g.museum[i]>0
		var heart=i==g.HEART
		var count=0
		for o in g.stash:
			if o.id==i:count+=1
		var accent=RARE[5] if owned else SEA
		var bg=(Color("ffe7df") if not heart else Color("baf2e5")) if owned else Color("e4efef")
		box(x,247,173,494,WHITE,25,DIV,1)
		box(x+6,256,161,267,bg,20)
		tx(x+17,288,"编号  %02d"%(n+1+offset),16,accent,true)
		pill(x+86,272,73,"超稀有" if heart else ("首领" if i>=115 else "传世"),TINT[5] if owned else WHITE,RARE[5] if owned else GRAY,15,31)
		ring(cx,403,73,Color("ffffffbc"),1.6)
		dot(cx,403,66,Color("ffffff55"))
		box(cx-62,492,124,9,Color("a43b352e") if owned else Color("16454523"),5)
		if owned:icon(cx,399,i,141)
		elif heart:heart_icon(cx,399,141,true)
		elif i>=g.LAB_ID:specimen(cx,399,i,141,true)
		elif i>=64:relic(cx,399,i,141,true)
		elif i>g.HEART:trophy(cx,399,i,141,true)
		else:
			var src=Rect2((i%8)*256,floori(i/8.)*256,256,256)
			draw_texture_rect_region(ART,Rect2(cx-70,329,141,141),src,Color.BLACK)
		tx(cx,560,item[0],22,DARK,true,.5)
		emblem(cx-60,608,.8)
		tx(cx+14,609,g.money(item[1]),19,accent,true,.5,119,true)
		if owned and heart:btn(x+10,661,153,55,"鉴赏原图","open:heart",1,18)
		elif owned:pill(x+10,661,153,"已永久入藏",Color("ffe0d9"),RARE[5],17,55)
		elif count>0:btn(x+10,661,153,55,"提交  ·  在库 %d"%count,"submit:"+str(i),1,16)
		else:pill(x+10,661,153,"暂无库存",Color("edf4f4"),GRAY,17,55)
	if offset==8:
		box(78,247,640,494,HEAVY,29)
		pill(117,304,182,"金湾风暴  /  01",AMBER,HEAVY,18,40)
		tx(119,406,"台长的秘密",46,WHITE,true)
		tx(120,473,"机密及以上，黄金台长可能带着两名保镖",21,LIGHT)
		tx(120,513,"在一号棚附近现身。留意他的低沉笑声。",21,LIGHT)
		tx(120,594,"击退后搜索专属背包，随机获得右侧一件藏品。",19,WHITE)
		for j in 28:
			var h=13.+55.*abs(sin(j*.65)*cos(j*.261))
			box(120+j*18,667-h*.5,10,h,GREEN if j<17 else Color("4e7377"),5)
	tx(86,797,"安科南区限定。最后三件仅从单人行动的黑化奶蛙背包获得。提交会消耗一件实物。" if offset>=26 else "每种只需提交一件。提交会消耗仓库中的实物，已入藏的物品不会被出售。",18,GRAY)
	btn(1310,769,210,54,"查看仓库","tab:stock",5,19)

func overflow():
	glass(404,77,792,746,32,Color("f8fffffc"))
	title(450,134,"待入库",32)
	tx(624,135,"%d 件"%g.pending.size(),20,SEA,true)
	btn(1094,109,58,50,"×","close",0,25)
	tx(450,193,"腾出连续空格后可转入仓库。处理完这些物品就能再次出发。",18,GRAY)
	for j in 6:
		var n=g.overflow_page*6+j
		if n>=g.pending.size():break
		var id=g.pending[n]
		var it=g.ITEMS[id]
		var y=257+j*76
		box(450,y-31,63,63,TINT[it[4]],13)
		icon(481,y,id,51)
		tx(537,y,it[0],20,DARK,true)
		tx(803,y,"%d × %d 格"%[it[2],it[3]],17,GRAY,true,1)
		btn(857,y-26,293,52,"出售    + "+g.money(g.sale_value(id)),"sellpending:"+str(n),0,18)
	var pages=maxi(1,ceili(g.pending.size()/6.))
	if g.overflow_page>0:btn(452,722,94,54,"上一页","overflow:-1",0,17)
	tx(626,749,"%d / %d"%[g.overflow_page+1,pages],18,GRAY,true,.5)
	if g.overflow_page+1<pages:btn(704,722,94,54,"下一页","overflow:1",0,17)
	btn(857,722,292,57,"转入仓库","claim",2,20)

func pack_heading(x,y,name_,title_,width):
	small_icon(x+11,y,"shield" if name_=="safe" else "pack",SEA,.84)
	tx(x+41,y,title_,24,DARK,true)
	capacity_badge(x+width-131,y-17,name_,131)

func bag_screen():
	var loot=g.overlay=="loot" and g.search!=null
	var shell=Color("f3fffff5")
	glass(42,47,1516,79,26,Color("f6fffff4"))
	wave(74,86,SEA,.92)
	tx(119,85,"搜索物资" if loot else "随身背包",25,DARK,true)
	seg(296,68,296,106,DIV)
	small_icon(338,86,"clock",SEA,.73)
	tx(370,87,g.mmss(g.time_left),23,DARK,true,0,120,true)
	tx(500,85,"护盾",18,GRAY,true)
	for j in 10:box(558+j*16,79,13,14,GREEN if j<10-g.player.damage else MUTE,3)
	tx(839,85,"携带估值",18,GRAY,true)
	emblem(949,86,1.)
	tx(976,87,g.money(g.worth(g.bag)+g.worth(g.safe_box)),25,SEA,true,0,245,true)
	btn(1353,61,180,51,"关闭" if g.mobile else "关闭   Esc","resume",1,19)
	glass(42,148,525,637,30,shell)
	glass(588,148,526,637,30,shell)
	glass(1135,148,423,282,29,shell)
	glass(1135,450,423,335,29,shell)
	if loot and g.spares_view:
		salvage()
	elif loot:
		var c=g.search
		var name_=("黑化奶蛙背包" if g.map_id else "台长背包") if c.has("director") else ("神秘空投" if c.has("airdrop") else g.CONTAINERS[c.kind])
		if c.has("relay"):name_="金湾密箱"
		if c.has("upper") and c.p.y==9. and c.kind=="pc":name_="密令机箱"
		tx(78,200,name_,25,DARK,true)
		if c.kind!="bag":
			var premium=c.kind in g.PREMIUM_GOLD or c.has("airdrop")
			pill(226,182,79,"高级" if premium else "普通",TINT[4] if premium else MUTE,RARE[4] if premium else GRAY,16,36)
		var n=g.todo()
		if n>0:
			wave(335,201,SEA,.64)
			tx(530,200,"搜索中  ·  待搜 %d 件"%(n-1) if n>1 else "正在搜索最后一件",17,SEA,true,1,162)
		else:tx(530,200,"已搜完  ·  余 %d 件"%c.items.size(),17,SEA,true,1)
		draw_grid("loot",Rect2(77,248,455,387),75)
		if c.used:pill(174,406,260,"已取完物资",WHITE,GRAY,19,56)
		if c.known and g.Outfit.available(c,g.kit):btn(76,644,457,44,"查看对手装备与补给    →","spares",1,18)
		else:tx(306,664,"双击拾取，双击背包物品可放回",17,GRAY,false,.5)
		if c.items.is_empty():btn(76,698,457,60,"返回行动" if g.mobile else "返回行动   Esc","resume",5,20)
		else:
			var label="搜索完自动装包…" if g.collect_all else ("搜完全部装包" if n>0 else "全部装入背包")
			btn(76,698,457,60,label,"take",2,20)
	else:loadout_info()
	pack_heading(623,200,"bag","背包",456)
	draw_grid("bag",Rect2(624,239,454,409),85)
	tx(624,664,g.KITS[g.kit],18,GRAY,true)
	tx(1076,664,g.money(g.worth(g.bag))+" 蛙币",18,SEA,true,1)
	btn(623,698,208,60,"整理背包","tidy:bag",5,19)
	btn(842,698,236,60,"高价优先入箱","protect",1,19)
	pack_heading(1168,198,"safe","保险箱",355)
	draw_grid("safe",Rect2(1167,233,359,130),76)
	tx(1169,394,("九格  "+g.pass_clock() if g.pass_left>0 else "本局结束到期") if g.field_safe else "退场也能带回",17,SEA,true)
	btn(1406,374,116,40,"整理","tidy:safe",5,16)
	var obj=g.current_object()
	var active=obj!=null
	if obj==null:obj=under_mouse()
	if obj!=null:
		var it=g.ITEMS[obj.id]
		box(1161,478,119,119,TINT[it[4]],18,LINE[it[4]],1)
		icon(1220,537,obj.id,97)
		tx(1303,491,it[0],21,DARK,true,0,226)
		tx(1303,525,g.TIERS[it[4]]+"   ·   %d × %d 格"%[obj.w,obj.h],17,RARE[it[4]],true)
		emblem(1315,560,.88)
		tx(1340,560,g.money(it[1]),21,SEA,true,0,190,true)
		var cells_used=obj.w*obj.h
		if g.is_armor(obj.id):tx(1303,594,g.durability(obj.id),16,SEA if it[7] else ROSE,true)
		elif cells_used>1:tx(1303,594,"每格约 "+g.money(roundi(float(it[1])/cells_used)),16,GRAY,true)
		elif it[4]==5 and g.museum[obj.id]==0:tx(1303,594,"尚未入藏",16,ROSE,true)
		if active:
			var key_name=g.select_bin
			if g.is_armor(obj.id) and key_name in ["bag","safe"]:btn(1162,629,169,50,"穿戴换装","equip_armor",5,18)
			elif obj.id==g.HEART:pill(1162,629,169,"超稀有  ·  钻石",Color("ffe3db"),ROSE,17,50)
			else:btn(1162,629,169,50,"旋转   "+g.bind_name("rotate"),"rotate",0,18)
			if key_name=="bag":
				btn(1345,629,187,50,"放到脚边","drop",3,18)
				btn(1162,697,370,60,"移入保险箱","quick:safe",1,19)
			else:
				if key_name=="loot":btn(1345,629,187,50,"装入保险箱","quick:safe",5,17)
				btn(1162,697,370,60,"移入背包","quick:bag",1,19)
		else:
			tx(1165,657,"左键选中，按住拖动",19,DARK,true)
			tx(1165,703,"长按快速转移，拖动时用另一指轻点旋转" if g.mobile else "右键快速转移，按 "+g.bind_name("rotate")+" 旋转",18,GRAY)
	else:
		tx(1168,505,"整理技巧",22,DARK,true)
		for j in 3:
			var y=562+j*50
			dot(1174,y,4,SEA)
			tx(1194,y,["等形交换，可换多件组合","长按在背包和保险箱间转移" if g.mobile else "右键在背包和保险箱间转移","拖到最右侧红区丢弃背包物品"][j],17,GRAY)
		tx(1168,733,"高价优先入箱只使用保险箱空格",17,SEA,true)
	if g.note_time<=0 or g.notice=="":
		pill(548,814,504,"整理期间对局继续    ·    轻点右上角关闭" if g.mobile else "整理期间对局继续    ·    Esc 关闭",PANEL,WHITE,17,43)
	if g.hurt>0:
		box(6,6,1588,888,Color.TRANSPARENT,0,Color(1.,.25,.07,g.hurt),13)
		pill(1214,810,310,"护盾受损，注意周围",ROSE,WHITE,19,48)

func loadout_info():
	tx(79,201,"行动装备  ·  %d 级胸挂"%g.rig,22,DARK,true)
	tx(530,200,g.LEVELS[g.difficulty]+"  ·  "+g.MAP_NAMES[g.map_id],17,SEA,true,1)
	box(77,236,456,120,Color("dff3f3"),21)
	atlas_icon(157,298,60+g.player.gun,150)
	tx(266,277,g.GUNS[g.player.gun][0]+"  ·  "+g.TYPES[g.player.gun],21,DARK,true)
	tx(266,320,"近战  ·  不消耗弹药" if g.player.gun==g.BLADE else "弹匣 %d    /    备弹 %d"%[g.mag,g.ammo-g.mag],17,SEA,true)
	for i in 2:
		var worn=g.armor[i][0]!=0
		gear_readout(78,374+80*i,i,340 if worn else 452)
		if worn:btn(428,375+80*i,102,66,"卸下","stow:"+str(i),5,18)
	seg(79,543,532,543,DIV)
	for i in 5:
		var x=84+(i%2)*224
		var y=576+floori(i/2.)*48
		if i==1:key(x-5,y-14,g.bind_name("smoke"),46)
		else:
			var slot=[3,-1,2,0,1][i]
			tx(x+15,y,["↑","→","↓","←"][slot],22,SEA,true,.5)
		tx(x+42,y,["清洁汽水","泡沫幕布","憋笑药","急救包","维修包"][i],18,DARK,true)
		tx(x+193,y,"× %d"%[g.heals,g.mists,g.storm.pills,g.aid[0],g.aid[1]][i],18,SEA,true,1)
	tx(525,675,"钥匙扣   %d 次"%g.keyring.reduce(func(a,b):return a+b),17,GRAY,true,1)
	tx(79,728,"长按 "+g.bind_name("wheel")+" 并按箭头方向移动鼠标，松开使用。",16,GRAY)

func shop():
	if g.shop_mode==4:
		armory()
		return
	glass(42,135,1516,728,31,Color("f6fffff5"))
	title(84,190,"交易所",32)
	for i in 6:
		var x=289+i*151
		btn(x,165,139,50,["枪械","背包胸挂","保险箱","弹药补给","防具医疗","金湾黑市"][i],"mode:"+str(i),1 if i==g.shop_mode else 0,19)
	tx(1517,191,["撤离失败丢枪，青柠免费","撤离成功会保留当前套装","扩容在下一次行动时生效","撤离成功，未用补给返库","","每局结算后刷新报价"][g.shop_mode],18,SEA,true,1)
	seg(84,237,1516,237,DIV,1)
	if g.shop_mode==0:arsenal()
	elif g.shop_mode==1:kit_shop()
	elif g.shop_mode==2:safe_shop()
	elif g.shop_mode==5:market_screen()
	else:supply()

func arsenal():
	var i=g.gun_focus
	var gun=g.GUNS[i]
	var batch=floori(i/7.)
	for h in 3:
		btn(82+h*177,248,168,46,["初始系列","机动系列","重装系列"][h],"gun:"+str(h*7),1 if h==batch else 5,18)
	for j in range(batch*7,mini(batch*7+7,g.PRIMARY)):
		var y=310+(j%7)*74
		var action="gun:"+str(j)
		var active=j==i
		var info=g.GUNS[j]
		box(82,y,523,59,Color("d3f0ed") if active else (Color("e3f6f4") if hot==action else WHITE),17,SEA if active else DIV,2 if active else 1)
		atlas_icon(137,y+28,60+j,71)
		tx(200,y+20,info[0]+"   ·   "+g.TYPES[j],19,DARK,true)
		tx(200,y+46,"%d 级  ·  "%(g.RANKS[j]+1)+g.allowed_maps(j),15,GRAY)
		if j==g.gun_id:pill(456,y+15,120,"使用中",HEAVY,WHITE,17,34)
		elif g.unlocked[j] or g.owns_gun(j):pill(456,y+15,120,"持有",Color("d2f6ee"),SEA,17,34)
		else:
			emblem(437,y+32,.90)
			tx(574,y+33,g.money(info[1]),20,DARK,true,1,113,true)
		tag(82,y,523,59,action)
	var bg=Color(gun[4]).lerp(WHITE,.64)
	box(638,264,880,334,bg,28,WHITE,2)
	for j in 3:
		ring(1074,431,110+j*24,Color("ffffffac"),2)
	for j in 32:
		var v=Vector2.RIGHT.rotated(TAU*j/32.)
		draw_line(Vector2(1074,431)+v*144,Vector2(1074,431)+v*(154 if j%4==0 else 149),Color("ffffffc0"),3.,true)
	pill(664,289,105,"%d 级"%(g.RANKS[i]+1),Color("ffffffb6"),DARK,16,34)
	atlas_icon(1076,423+sin(g.clock*2.1)*3,60+i,404)
	tx(675,565,gun[0]+"  ·  "+g.TYPES[i]+"  /  "+g.MODES[i],25,DARK,true)
	tx(1480,565,gun[5],18,DARK,true,1)
	var vals=[float(gun[2])/7.,.165/gun[3],g.MAGS[i]/32.]
	var captions=[str(gun[2])+(" × 3 格" if i in [6,14,18] else " 格"),"%.1f 次/秒"%(1./gun[3]),"%d 发"%g.MAGS[i]]
	tx(650,805,g.BORE[g.CAL[i]]+"     ·     换弹 %.2f 秒     ·     瞄准视野 %d°     ·     头部双倍伤害"%[g.LOAD_TIME[i],g.ZOOM[i]],16,SEA,true)
	for j in 3:
		var y=653+56*j
		tx(653,y,["单发伤害","射击频率","弹匣容量"][j],17,GRAY,true)
		box(752,y-6,222,12,MUTE,6)
		box(752,y-6,minf(1,vals[j])*222,12,SEA if j<2 else Color("10c397"),6)
		tx(1092,y,captions[j],18,DARK,true,1)
	tx(1327,635,"可带入   "+g.allowed_maps(i),18,SEA if g.allows(g.difficulty,i) else ROSE,true,.5)
	if i:btn(1150,678,352,65,"购买入库  ·  "+g.money(gun[1]),"open:buygun",2,20)
	else:pill(1150,678,352,"基础武器  ·  永久保留",MUTE,SEA,19,65)
	btn(1150,755,352,61,"前往配装","tab:prep",5,19)

func cells(cx,cy,sz,step,co):
	var start=Vector2(cx,cy)-Vector2(sz)*step*.5
	for j in sz.y:
		for i in sz.x:
			box(start.x+i*step+2,start.y+j*step+2,step-4,step-4,co,clampi(int(step*.17),4,14),Color("ffffffdf"),1)

func kit_shop():
	var rig=g.rig_shop
	btn(83,253,187,49,"背包","pack_shop",0 if rig else 1,19)
	btn(281,253,187,49,"胸挂","rig_shop",1 if rig else 0,19)
	tx(1513,277,"同种物资叠放一位   ·   可装主弹、副枪弹及五种医疗补给" if rig else "背包决定局内搜集空间及套装赠品",18,SEA,true,1)
	for j in 6:
		var x=82+j*242
		var sel=j==(g.rig_focus-1 if rig else g.shop_focus)
		var action=("rig_focus:"+str(j+1)) if rig else "shop:"+str(j)
		var co=Color(g.Outfit.COL[j+1])
		var id=(g.RIG if rig else g.PACK)+j
		box(x,321,226,338,co.lerp(WHITE,.68 if sel else .86),24,SEA if sel else WHITE,2)
		tx(x+113,361,g.ITEMS[id][0],21,DARK,true,.5)
		icon(x+113,459,id,148)
		tx(x+113,559,"%d 个物资位"%(j+2) if rig else "%d 级  ·  %d 格"%[j+1,g.capacity(g.DIMS[j])],19,DARK,true,.5)
		tx(x+113,611,g.money(g.RIG_COST[j] if rig else g.PRICES[j])+" 蛙币" if j else "基础装备",18,SEA,true,.5)
		tag(x,321,226,338,action)
	var k=g.rig_focus-1 if rig else g.shop_focus
	tx(90,719,"购买入库，出发前自由穿戴",23,DARK,true)
	tx(90,773,"撤离失败会失去穿戴的装备。一级胸挂和体验背包随时可用。",18,GRAY)
	btn(838,713,235,67,"出发配装","tab:prep",5,19)
	if not k:pill(1100,713,402,"已拥有基础装备",MUTE,SEA,20,67)
	else:btn(1100,713,402,67,"购买入库   ·   "+g.money(g.RIG_COST[k] if rig else g.PRICES[k]),"buy_rig" if rig else "open:buy",2,21)

func safe_shop():
	var level=g.safe_level
	for j in 3:
		var x=84+j*485
		var active=j==level and g.pass_left<=0.
		box(x,275,463,375,Color("d7f5ef") if active else WHITE,26,SEA if active else DIV,2)
		tx(x+33,323,"保险箱   %d 级"%(j+1),23,DARK,true)
		if j<=level:pill(x+321,305,107,"使用中" if active else "持有",HEAVY if active else MUTE,WHITE if active else GRAY,16,35)
		cells(x+231,455,g.SAFE_DIMS[j],79,Color("82d9c5") if j<=level else MUTE)
		tx(x+231,583,"%d 格  ·  %d × %d"%[g.capacity(g.SAFE_DIMS[j]),g.SAFE_DIMS[j].x,g.SAFE_DIMS[j].y],21,DARK,true,.5)
	btn(85,678,475,62,"限时九格    ·    "+(g.pass_clock() if g.pass_left>0 else "查看任务"),"tab:tasks",1,20)
	tx(85,770,"只要有足够的连续空格，任何品质都能存。拖动整理、交换和旋转方式与仓库相同。",18,GRAY)
	if level<g.SAFE_PRICES.size():
		btn(1080,706,434,68,"升至 %d 格    %s 蛙币"%[g.capacity(g.SAFE_DIMS[level+1]),g.money(g.SAFE_PRICES[level])],"open:expandsafe",2,20)
	else:pill(1080,706,434,"永久保险箱已满级",Color("d8f5f0"),SEA,21,68)

func supply():
	var lv=g.shop_grade
	var d=g.difficulty
	var cap=g.AMMO_MAX[d]
	var eligible=g.allows_ammo(d,lv)
	var colors=["859ba8","15af90","3e94d8","956ad9","d49523","e76660"]
	tx(87,273,g.GUNS[g.gun_id][0]+"   /   "+g.BORE[g.CAL[g.gun_id]],21,DARK,true,0,260)
	pill(360,250,232,g.LEVELS[d]+"  ·  最高 %d 级弹"%cap,Color("d1f6ed") if eligible else Color("ffe3db"),SEA if eligible else ROSE,18,45)
	btn(622,250,273,45,"前往出发配装","tab:prep",1,18)
	btn(910,250,390,45,"自选购买数量  ·  %d 级弹"%lv,"qty:0",5,18)
	if g.coins<4500 and g.reserve==0:btn(1320,250,192,45,"领取起步补助","grant",2,18)
	else:btn(1320,250,192,45,"背包胸挂","mode:1",1,18)
	for j in 6:
		var x=85+j*240
		var locked=j+1>cap
		var c=Color("94a6ae") if locked else Color(colors[j])
		var chosen=lv==j+1
		box(x,313,226,99,Color("e6eeef") if locked else c.lerp(WHITE,.70 if chosen else .89),18,(ROSE if locked else c) if chosen else WHITE,3 if chosen else 1)
		for h in 2:
			box(x+18+h*21,339-h*7,16,53,c,7,WHITE,1)
			box(x+21+h*21,342-h*7,9,17,WHITE,4)
			box(x+21+h*21,379-h*7,10,5,Color("ffe9ab"),2)
		tx(x+76,344,str(j+1)+" 级"+("  ·  禁带" if locked else ("通用弹" if j==0 else "穿甲弹")),19,GRAY if locked else DARK,true)
		tx(x+76,382,"库存  "+g.money(g.available_ammo(j+1)),17,GRAY,true,0,137)
		if chosen:dot(x+208,331,6,ROSE if locked else SEA)
		if not locked:tag(x,313,226,99,"cal:"+str(j+1))
	for j in 3:
		var pair=g.PACKS[j]
		if eligible:btn(85+j*480,431,466,54,"购买 %d 发    ·    %s 蛙币"%[pair[0],g.money(pair[1]*g.FACTOR[lv-1])],"ammo:"+str(j),1,19)
	if not eligible:
		btn(85,431,1426,54,"当前 %d 级弹已留库    ·    切换至 1 级通用弹"%lv,"cal:1",3,19)
	tx(86,515,"一级弹通用，穿甲弹按口径存放。购买后先入库，出发前在配装页选择携带数量。",17,GRAY,false,0,950)
	btn(1064,493,447,44,"查看仓库","tab:stock",0,18)
	seg(85,544,1511,544,DIV,1)
	var med=g.supply_tab==1
	btn(85,558,158,44,"投掷道具","supply_tab:0",0 if med else 1,18)
	btn(255,558,158,44,"医疗补给","supply_tab:1",1 if med else 0,18)
	tx(1510,580,"点选卡片购买入库   ·   同类补给可叠放",17,SEA,true,1)
	for j in (5 if med else 6):
		var i=j+(8 if med else 2)
		var w=288 if med else 240
		var x=85+j*w
		var action="qty:"+str(i)
		var n=g.carried(i)+g.free_supply(i)
		box(x,613,w-14,133,WHITE,18,SEA if hot==action else DIV,1)
		dot(x+41,654,28,Color("e9f4f6"))
		if med and i!=11:supply_icon(x+41,654,[0,1,3,-1,2][j])
		else:
			var c=Color("62c4db") if med else Color(g.tactics.COLORS[j])
			ring(x+47,638,7,HEAVY,3)
			box(x+31,637,19,9,HEAVY,4)
			box(x+26,643,29,30,c,10,HEAVY,2)
			seg(x+29,656,x+52,656,WHITE,4)
		tx(x+81,640,g.qty_name(i),19,DARK,true)
		tx(x+81,670,g.money(g.unit_cost(i))+" / 件",16,GRAY)
		var note="购买   ·   已存 %d"%g.parked[i-2]
		pill(x+10,693,w-34,note,Color("d5f6eb") if n else MUTE,SEA if n else GRAY,17,42)
		tag(x,613,w-14,133,action)
	tx(86,792,"水滴手枪   ·   副武器",19,DARK,true)
	tx(330,792,"库存 %d 发   /   携带 %d 发    ·    不带弹时跳过副枪"%[g.side_stock,g.carried(1)],17,GRAY,false,0,530)
	btn(880,766,258,53,"购买副枪弹","qty:1",5,18)
	btn(1152,766,359,53,"购买 12 发   ·   1,800","extra:6",1,19)

func quantity_panel():
	var i=g.qty_slot
	var amount=int(g.qty_input)
	var buy=g.qty_buy
	var stock=g.edit_total(i)
	var gift=g.free_supply(i)
	var cost=g.ammo_cost(amount,g.qty_grade) if i==0 else amount*g.unit_cost(i)
	var shortfall=cost-g.coins if buy else 0
	var current=g.carried(i) if i or g.qty_grade==g.grade else 0
	var step=30 if i==0 else (12 if i==1 else 5)
	glass(321,123,958,654,38,Color("f4fffffc"))
	title(373,186,"%d 级主枪弹"%g.qty_grade if i==0 else g.qty_name(i),31)
	pill(624,165,168,"采购入库" if buy else "仓库配装",Color("dcf6ef"),SEA,17,40)
	btn(1168,156,64,55,"×","resume",0,25)
	box(369,237,429,159,HEAVY,24)
	tx(397,272,"购买数量" if buy else ("额外带入" if i>=10 else "带入数量"),19,LIGHT,true)
	tx(762,272,"装备保持不变" if buy else ("套装另送 %d"%gift if i>=10 else "输入 0 卸下"),17,GREEN,true,1)
	tx(582,342,g.money(amount),49,WHITE,true,.5,388,true)
	if g.qty_replace:seg(502,379,662,379,GREEN,3)
	for j in 4:
		var delta=[-step,-1,1,step][j]
		var k=("+" if delta>0 else "")+str(delta)
		btn(369+j*110,411,99,55,k,"num:"+k,5,21)
	for j in 4:
		var y=506+j*44
		tx(374,y,(["当前留库","本次购买","购买后留库","已装配"] if buy else ["可分配总量","已装配","调整后留库","本局含赠品"])[j],18,GRAY,true)
		tx(788,y,g.money(([stock-current,amount,stock-current+amount,current] if buy else [stock,current,maxi(0,stock-amount),amount+gift])[j]),21,SEA if j==1 else DARK,true,1,285,true)
	seg(825,239,825,654,DIV,1)
	for j in 12:
		var k=["1","2","3","4","5","6","7","8","9","clear","0","del"][j]
		btn(855+(j%3)*128,237+floori(j/3.)*82,118,73,("清空" if k=="clear" else ("退格" if k=="del" else k)),"num:"+k,0 if j in [9,11] else 4,19 if j in [9,11] else 27)
	if buy:pill(855,567,374,"合计  "+g.money(cost)+" 蛙币",MUTE,SEA,18,65)
	else:btn(855,567,374,65,"带上全部库存","num:all",5,19)
	seg(372,671,1227,671,DIV,1)
	tx(375,715,"余额  "+g.money(g.coins)+" 蛙币",19,GRAY,true,0,411)
	var label="购买入库" if buy else ("确认带入" if amount else "卸回仓库")
	if not buy and amount>stock:label="库存不足，请先采购"
	if shortfall>0:label="还差 "+g.money(shortfall)+" 蛙币"
	btn(850,686,379,59,label,"num:ok",3 if shortfall>0 else 2,20)

func missions():
	glass(42,132,1516,730,32,Color("f6fffff8"))
	title(82,192,"行动任务",33)
	for i in g.TRACKS.size():
		var x=263+i*149
		btn(x,168,135,49,g.TRACKS[i],"track:"+str(i),1 if g.track==i else 5,19)
		if g.ready_count(i)>0 and i>0 or i==0 and g.mission_complete():dot(x+111,181,5,Color("fa734e"))
	if g.screen=="field":btn(1309,168,210,49,"返回暂停" if g.mobile else "返回暂停   Esc","close",1,18)
	else:
		var ammo_bonus=30*(g.player_level()-g.bonus_level)
		if ammo_bonus:btn(1170,168,180,49,"领 %d 发等级补给"%ammo_bonus,"level_bonus",2,16)
		else:pill(1170,168,180,"奶蛙 %d 级"%g.player_level(),MUTE,SEA,17,49)
		tx(1519,194,"已领奖 %d / %d"%[g.claim_count,g.CONTRACTS.size()],17,GRAY,true,1)
	if g.track>0:
		contracts()
		return
	box(79,244,856,553,WHITE,27,DIV,1)
	box(94,259,826,142,Color("cef3ec"),22)
	cells(179,330,Vector2i(3,3),30,Color("30bba6"))
	tx(264,303,"九格保险箱   /   12 小时",27,HEAVY,true)
	tx(264,355,"机密、绝密、神秘可推进    ·    到期后可重新完成",18,SEA,true)
	var active=g.pass_left>0.
	var values=g.pass_goals
	for j in 3:
		var y=453+73*j
		var needed=[6,2,2][j]
		var now=needed if active else values[j]
		var done=now>=needed
		dot(132,y,13,SEA if done else MUTE)
		tx(132,y,str(j+1),15,WHITE if done else GRAY,true,.5)
		tx(164,y,["搜完室内容器","其中搜完服务器或保险柜","成功撤离"][j],20,DARK,true)
		box(495,y-6,248,12,MUTE,6)
		if now:box(495,y-6,248.*now/needed,12,SEA,6)
		tx(877,y,"%d / %d"%[now,needed],20,SEA if done else GRAY,true,1)
	seg(114,644,895,644,DIV)
	tx(121,685,"仅消耗对局时间，暂停与离线不计时。",17,GRAY)
	tx(121,723,"局中到期仍保护本局，下局恢复永久容量。",17,GRAY)
	if active:pill(594,673,296,"剩余  "+g.pass_clock(),HEAVY,WHITE,21,65)
	elif g.screen=="field":pill(594,673,296,"回大厅领取" if g.mission_complete() else "任务进行中",MUTE,GRAY,19,65)
	elif g.mission_complete():btn(594,673,296,65,"领取九格保险箱","claim_pass",2,20)
	else:btn(594,673,296,65,"前往整备","tab:home",1,20)
	box(956,244,564,553,WHITE,27,DIV,1)
	title(994,305,"仓库扩容",26)
	pill(1352,286,128,"%d 级"%(g.store_level+1),HEAVY,WHITE,17,38)
	tx(995,359,"累计成功撤离 %d 次，达标后在仓库付费升级。"%g.stats[1],17,GRAY)
	for j in 4:
		var y=399+j*65
		var ready=g.stats[1]>=g.DEPOT_GOALS[j]
		var state="已扩容" if j<g.store_level else ("已达标" if ready else "未达标")
		box(987,y,503,55,Color("e4f7f2") if ready else Color("f0f5f6"),14)
		tx(1003,y+27,"%d 格"%g.capacity(g.DEPOTS[j+1]),17,DARK,true)
		tx(1093,y+27,"撤离 %d 次"%g.DEPOT_GOALS[j],16,GRAY)
		tx(1328,y+27,g.money(g.STORAGE_PRICES[j]),17,DARK,true,1)
		tx(1464,y+27,state,17,SEA if ready else GRAY,true,1)
	if g.screen=="field":btn(992,683,493,66,"继续行动","resume",2,20)
	else:btn(992,683,493,66,"前往仓库","tab:stock",5,20)

func contracts():
	var accent=[SEA,Color("af4f3c"),Color("166ea0"),Color("76479c"),SEA,Color("196889")][g.track]
	var wash=accent.lerp(WHITE,.872)
	for j in 6:
		var idx=(g.track-1)*6+j
		var task=g.CONTRACTS[idx]
		var x=80+735*(j%2)
		var y=249+182*int(j/2)
		var current=g.progress[idx]
		var got=current<0
		if got:current=task[2]
		var ready=current>=task[2]
		var pct=clampf(float(current)/task[2],0.,1.)
		box(x,y,705,164,WHITE,23,accent if ready and not got else DIV,1.5)
		box(x+19,y+18,49,45,wash,15)
		tx(x+44,y+40,"%02d"%(idx+1),20,accent,true,.5,40,true)
		tx(x+87,y+40,task[0],23,DARK,true)
		tx(x+26,y+86,task[1],18,GRAY,true,0,446)
		box(x+26,y+125,257,10,MUTE,5)
		if pct>0.:box(x+26,y+125,pct*257,10,accent,5)
		tx(x+306,y+130,g.money(current)+" / "+g.money(task[2]),17,accent,true,0,200)
		emblem(x+534,y+44,.92)
		tx(x+661,y+44,"+"+g.money(task[3]),21,DARK,true,1,111,true)
		if ready and not got and g.screen=="field":pill(x+501,y+83,178,"回大厅领取",wash,accent,17,55)
		elif ready and not got:btn(x+501,y+83,178,55,"领取奖励","reward:"+str(idx),2,19)
		else:pill(x+501,y+83,178,"已领取" if got else "进行中",wash if got else Color("f2f6f7"),accent if got else GRAY,17,55)
	tx(83,821,"绝密和神秘有巡卫。双塔密令生效后，2 号梯高级服务器机房本局免钥匙。" if g.track==5 else "未标注难度的任务在所有地图均可推进。单局任务保留最好成绩，奖励每项领取一次。",17,GRAY)
	tx(1514,821,"待领取   %d 项"%g.ready_count(),18,SEA,true,1)

func gear_readout(x,y,i,w):
	var part=g.armor[i]
	var lv=part[0]
	var co=Color(g.Outfit.COL[lv])
	box(x,y,w,69,Color("eaf4f4"),16)
	armor_mark(x+37,y+35,i,co,.92)
	tx(x+74,y+21,g.Outfit.LABEL[i]+("  %d 级"%lv if lv else "  未穿戴"),17,DARK,true)
	var total=g.Outfit.HP[i][lv]
	tx(x+w-18,y+21,("%d / %d"%[part[1],total] if part[1] else "已损坏") if lv else "—",17,SEA if part[1] else ROSE,true,1)
	box(x+75,y+44,w-94,8,Color("cadfe1"),4)
	if total and part[1]:box(x+75,y+44,(w-94)*float(part[1])/total,8,co,4)
	if g.screen=="base":tag(x,y,w,69,"protection:"+str(i))

func armory():
	var i=g.arm_slot
	var lv=g.arm_level
	var old=g.armor[i]
	var color=Color(g.Outfit.COL[lv])
	glass(42,133,439,729,32,Color("f6fffff8"))
	title(75,186,"防具工坊",31)
	btn(319,158,128,46,"交易所","mode:0",5,18)
	for slot in 2:btn(75+slot*192,228,181,51,g.Outfit.LABEL[slot],"protection:"+str(slot),1 if i==slot else 0,20)
	for j in range(1,7):
		var x=75+((j-1)%3)*127
		var y=302+floori((j-1)/3.)*110
		var tone=Color(g.Outfit.COL[j])
		var selected=lv==j
		var action="grade:"+str(j)
		box(x,y,117,99,tone.lerp(WHITE,.64 if selected else .85),19,HEAVY if selected else (tone if hot==action else DIV),2)
		armor_mark(x+59,y+37,i,tone,1.03)
		tx(x+59,y+78,"%d 级  "%j+g.Outfit.NAMES[j],16,DARK,true,.5)
		if old[0]==j:dot(x+100,y+15,5,SEA)
		tag(x,y,117,99,action)
	box(75,532,371,130,HEAVY,20)
	tx(98,561,g.Outfit.NAMES[lv]+g.Outfit.LABEL[i],21,WHITE,true)
	tx(423,561,"耐久  %d"%g.Outfit.HP[i][lv],18,color,true,1)
	tx(98,600,"每次最多抵消 %d 格，至少损失 1 格护盾"%(2 if lv>=4 else 1),17,LIGHT)
	tx(98,632,"购买后存入仓库，当前穿戴不变",16,LIGHT,true)
	btn(75,680,371,58,"购买入库    "+g.money(g.Outfit.PRICE[i][lv]),"wear",2,20)
	var cost=g.Outfit.repair_price(i,old)
	if cost:btn(75,748,371,45,"修复身上的"+g.Outfit.LABEL[i]+"    "+g.money(cost),"fix",0,17)
	else:tx(79,771,"缴获的防具也可从仓库穿戴。",17,GRAY)
	btn(75,803,371,44,"前往出发配装","tab:prep",5,17)
	glass(1119,133,439,729,32,Color("f6fffff8"))
	title(1152,186,"随身装备",29)
	btn(1385,158,139,46,"背包套装","mode:1",5,18)
	for j in 2:gear_readout(1152,228+j*82,j,372)
	tx(1156,424,"医疗与维修",22,DARK,true)
	tx(1522,424,"按需携带",16,GRAY,true,1)
	for j in 2:
		var y=456+j*146
		box(1152,y,372,132,WHITE,18,DIV,1)
		armor_mark(1191,y+40,j+3,Color("f0686a" if j==0 else "f0aa3f"),.97)
		tx(1229,y+28,g.Outfit.MED[j]+"   × "+str(g.aid[j]),19,DARK,true,0,194)
		tx(1505,y+28,str(g.Outfit.TIME[j])+" 秒",17,GRAY,true,1)
		tx(1229,y+58,"恢复 8 格护盾" if j==0 else "头盔 +3  /  护甲 +5 耐久",17,GRAY)
		btn(1167,y+78,342,42, "购买入库    ·    "+g.money(g.Outfit.COST[j])+" / 包","qty:"+str(j+8),5,17)
	tx(1155,778,"撤离成功会保留防具和剩余补给。",17,GRAY)
	tx(1155,812,"撤离失败会失去穿戴装备和补给。",17,ROSE,true)
	pill(586,810,428,"试穿  ·  "+g.Outfit.NAMES[lv]+g.Outfit.LABEL[i]+"    /    左右拖动查看",PANEL,LIGHT,18,50)

func salvage():
	var s=g.search.spares
	tx(77,199,"对手装备",25,DARK,true)
	if s.get("rig",1)>1:btn(195,176,167,45,"缴获 %d 级胸挂"%s.rig,"recover:9",1,16)
	btn(371,176,160,45,"返回物资","spares",5,17)
	for i in 5:
		var y=243+i*88
		var title_=""
		var desc=""
		var tone=Color("82cad1")
		var label=""
		if i<2:
			var a=s.pair[i]
			title_=g.Outfit.LABEL[i]+("   %d 级"%a[0] if a[0] else "")
			tone=Color(g.Outfit.COL[a[0]])
			desc="耐久 %d/%d   ·   2 × %d 格"%[a[1],g.Outfit.HP[i][a[0]],i+2] if a[0] else "未携带"
			if a[0]:
				label="换装" if g.armor[i][0] else "穿戴"
				if not a[1]:desc="已损坏 · 可维修" 
		elif i==2:
			title_=g.KITS[s.pack]
			desc="%d 格   ·   身上 %d 格"%[g.capacity(g.DIMS[s.pack]),g.capacity(g.dims)]
			if s.pack>g.kit:label="扩容"
			elif s.pack:label="缴获"
		else:
			tone=Color("f0686a" if i==3 else "f0aa3f")
			title_=g.Outfit.MED[i-3]+"   × %d"%s.aid[i-3]
			desc="已带 %d 包"%g.aid[i-3]
			if s.aid[i-3]:label="拿取"
		box(77,y,455,78,WHITE,17,DIV,1)
		armor_mark(113,y+38,i,tone,.92)
		tx(153,y+25,title_,19,DARK,true)
		tx(153,y+55,desc,16,GRAY,false,0,238)
		if label:
			var warn=i<2 and (not s.pair[i][1] or (s.pair[i][0]<g.armor[i][0] and g.armor[i][1]>0))
			if i<2:
				btn(330,y+13,89,52,"缴获","recover:"+str(i+6),1,18)
				btn(427,y+13,89,52,label,"recover:"+str(i),0 if warn else 5,18)
			else:
				if i==2 and label=="扩容":btn(330,y+13,72,52,"缴获","recover:8",1,16)
				btn(407,y+15,110,48,label,"recover:8" if i==2 and label=="缴获" else "recover:"+str(i),5,18)
		else:tx(463,y+39,"—",19,GRAY,true,.5)
	var gun=s.get("gun",-1)
	if gun>=0:
		var it=g.ITEMS[g.gun_item(gun)]
		box(77,683,455,77,Color("dcf5f2"),17)
		atlas_icon(114,720,60+gun,72)
		tx(153,706,it[0],19,DARK,true)
		tx(153,736,"%d × %d 格   ·   "%[it[2],it[3]]+g.money(it[1])+" 蛙币",16,SEA,true)
		btn(407,697,110,48,"缴获","recover:5",1,18)
	else:tx(80,717,"武器已取走，换下的防具留在这里。",17,SEA,true)

func market_screen():
	box(79,258,1442,99,HEAVY,24)
	wave(110,306,GREEN,1.)
	tx(164,295,"金湾黑市",25,WHITE,true)
	tx(164,329,"收购单只接受仓库实物，每单限一件。结算后换一批，离线保留。",17,LIGHT)
	var trades=0
	for n in 6:
		if g.market.closed&(1<<n):trades+=1
	tx(1459,304,"第 %03d 期     /     已成交 %d 单"%[g.stats[0]+1,trades],19,GREEN,true,1)
	for j in 6:
		var q=g.market.offers[j]
		var it=g.ITEMS[q.id]
		var x=80+483*(j%3)
		var y=378+207*floori(j/3.)
		var done=g.market.closed&(1<<j)
		var count=0
		for obj in g.stash:
			if obj.id==q.id and not obj.get("locked",false):count+=1
		var tint=RARE[it[4]]
		box(x,y,469,193,WHITE,23,SEA if count>0 and not done else DIV,1)
		box(x+14,y+15,135,161,TINT[it[4]].lerp(WHITE,.3),19)
		icon(x+81,y+96,q.id,119)
		tx(x+169,y+38,it[0],21,DARK,true,0,168)
		pill(x+345,y+20,101,"溢价 %d%%"%q.bonus,Color("ffedda"),Color("ac551f"),16,34)
		emblem(x+183,y+84,.88)
		tx(x+206,y+84,g.money(q.price),27,SEA,true,0,203,true)
		tx(x+170,y+121,"常规 "+g.money(it[1]),15,GRAY,true)
		tx(x+170,y+153,"在库 %d 件"%count,17,DARK,true)
		if done:pill(x+314,y+124,132,"已成交",MUTE,GRAY,17,49)
		elif count:btn(x+314,y+124,132,49,"出售一件","offer:"+str(j),1,17)
		else:pill(x+314,y+124,132,"缺货",MUTE,GRAY,17,49)
	tx(86,819,"黑市收购主仓库中的武器与藏品。已入藏物品与奶蛙之心不参与。",17,GRAY)
	btn(1310,795,206,48,"查看仓库","tab:stock",5,17)

func bulk_screen():
	buttons.clear()
	var d=g.depot
	var bill=g.sale_summary()
	glass(42,133,907,729,30,Color("f7fffff8"))
	var grouped=[0,0,0,0,0,0]
	for row in g.sale_picks.values():
		if row[0]>=0:grouped[row[0]]+=1
	for j in 6:
		var x=64+j*145
		if j and not g.box_level[j]:
			pill(x,154,137,g.BOX_NAMES[j],MUTE,GRAY,17,51)
			continue
		btn(x,154,137,51,g.BOX_NAMES[j],"depot:"+str(j),1 if j==d else 5,18)
		if grouped[j]:pill(x+102,144,38,str(grouped[j]),SEA,WHITE,14,24)
	title(73,247,g.BOX_NAMES[d],26)
	capacity_badge(230,229,"stash",132)
	tx(918,246,"点选物品，再点一次取消   ·   切换仓库保留选择",17,SEA,true,1)
	draw_grid("stash",Rect2(75,291,841,439),84)
	if g.storage(d).is_empty():pill(300,487,382,"这里暂无可出售的物品",WHITE,GRAY,18,50)
	seg(72,750,919,750,DIV)
	btn(71,774,163,58,"全选本仓","sale_all",5,18)
	btn(247,774,161,58,"清空选择","sale_none",0,18)
	tx(920,804,"全选跳过红色和锁定物品",17,GRAY,true,1)
	glass(970,133,588,729,31,Color("f8fffff9"))
	title(1007,187,"批量出售",29)
	btn(1369,157,154,52,"退出多选","sale_back",0,17)
	var row=g.sale_picks.get(g.sale_focus,[])
	if not row.is_empty():
		var id=row[1]
		box(1006,237,518,180,Color("e0f3f0"),24,WHITE,2)
		dot(1092,327,70,Color("ffffffc0"))
		icon(1092,327,id,131)
		tx(1182,275,g.ITEMS[id][0],22,DARK,true,0,308)
		var desc="× "+g.money(row[2])
		if id>=g.AMMO:desc="出售 %s / %s"%[g.money(row[2]),g.money(g.stack_count(id))]
		elif g.is_armor(id):desc=g.durability(id)
		tx(1182,322,g.BOX_NAMES[row[0]]+"   ·   "+desc,17,GRAY,true,0,307)
		tx(1182,374,"+ "+g.money(g.sale_value(id,row[2])),23,SEA,true,0,175 if id>=g.AMMO else 304)
		if id>=g.AMMO:btn(1364,347,140,52,"改数量","sale_amount",1,18)
	else:
		box(1006,237,518,180,Color("e5f5f2"),24)
		for j in 3:icon(1162+j*102,300,[g.RIG+3,g.AMMO+3,g.SUPPLY+6][j],88)
		tx(1264,378,"在左侧仓库勾选要出售的物品",20,DARK,true,.5)
	tx(1010,463,"已选 %d 组   ·   来自 %d 个仓库"%[bill.count,bill.bins],19,DARK,true)
	tx(1518,463,"可腾出 %d 格"%bill.cells,18,SEA,true,1)
	seg(1009,503,1519,503,DIV)
	tx(1010,548,"预计到账",19,GRAY,true)
	emblem(1028,611,1.4)
	tx(1063,611,g.money(bill.value),38,DARK,true,0,438,true)
	tx(1010,678,"含 %d 件红色藏品，确认前请仔细核对"%bill.red if bill.red else "胸挂、背包、防具与补给按购价的 80% 回收",18,ROSE if bill.red else GRAY,true)
	tx(1010,716,"已穿戴装备、已装配补给和待入库物品不参与多选。",17,GRAY)
	if bill.count:btn(1007,762,515,69,"核对出售   ·   %d 组"%bill.count,"sale_confirm",2,21)
	else:pill(1007,762,515,"请先选择物品",MUTE,GRAY,19,69)

func sale_amount_panel():
	var id=g.sale_picks[g.sale_focus][1]
	var n=int(g.qty_input)
	var count=g.sale_count(id)
	var step=30 if id<g.SUPPLY else 5
	glass(321,123,958,654,38,Color("f4fffffc"))
	title(373,186,"出售数量",30)
	tx(592,186,g.ITEMS[id][0],22,SEA,true)
	btn(1168,156,64,55,"×","sale_back",0,25)
	box(369,237,429,159,HEAVY,24)
	tx(397,272,"出售",19,LIGHT,true)
	tx(762,272,"最多 "+g.money(count),17,GREEN,true,1)
	tx(582,342,g.money(n),49,WHITE,true,.5,388,true)
	for j in 4:
		var delta=[-step,-1,1,step][j]
		var k=("+" if delta>0 else "")+str(delta)
		btn(369+j*110,411,99,55,k,"num:"+k,5,21)
	for j in 3:
		var y=510+j*49
		tx(374,y,["留库数量","出售后剩余","本组可得"][j],18,GRAY,true)
		var figure=[count,maxi(0,count-n),g.sale_value(id,mini(n,count))][j]
		tx(788,y,g.money(figure),23,SEA if j==2 else DARK,true,1,273,true)
	seg(825,239,825,654,DIV,1)
	for j in 12:
		var k=["1","2","3","4","5","6","7","8","9","clear","0","del"][j]
		btn(855+(j%3)*128,237+floori(j/3.)*82,118,73,("清空" if k=="clear" else ("退格" if k=="del" else k)),"num:"+k,0 if j in [9,11] else 4,19 if j in [9,11] else 27)
	btn(855,567,374,65,"出售整组","num:all",5,19)
	seg(372,671,1227,671,DIV,1)
	tx(375,715,"回收价为购价的 80%   ·   已装配数量保留",18,GRAY,true)
	btn(850,686,379,59,("核对出售" if g.sale_single else "保存数量") if n>0 and n<=count else "数量超出范围","num:ok",2 if n>0 and n<=count else 3,20)

func sale_review():
	var bill=g.sale_summary()
	glass(405,200,790,496,33,Color("f6fffffc"))
	title(457,265,"确认出售",32)
	pill(914,237,226,"已选 %d 组"%bill.count,HEAVY,WHITE,18,46)
	var i=0
	for row in g.sale_picks.values():
		if i==6 or (i==5 and bill.count>6):break
		var id=row[1]
		var x=459+i*115
		box(x,313,103,105,TINT[g.ITEMS[id][4]],18,WHITE,1)
		icon(x+52,357,id,79)
		pill(x+9,385,85,"× "+g.money(row[2]),HEAVY,WHITE,14,27)
		i+=1
	if bill.count>6:
		box(1034,313,103,105,MUTE,18)
		tx(1085,349,"另有",16,GRAY,true,.5)
		tx(1085,382,"%d 组"%(bill.count-5),21,SEA,true,.5)
	tx(459,477,"确认后到账",20,GRAY,true)
	tx(1140,477,"+ "+g.money(bill.value)+" 蛙币",30,SEA,true,1,500)
	tx(459,536,"包含 %d 件红色藏品，出售后无法撤销。"%bill.red if bill.red else "只出售本次所选物品，出售后无法撤销。",19,ROSE if bill.red else GRAY,true)
	btn(460,585,258,65,"返回修改","sale_back",0,20)
	btn(732,585,409,65,"确认出售","sale_commit",3 if bill.red else 1,21)

func filter_button(pool):
	var on=g.filter_grade>=0 or g.filter_type>=0 or g.filter_name!=""
	var count=0
	if on:
		for o in pool:
			if g.match_filter(o.id):count+=1
	btn(454,224,111,46,"匹配 %d"%count if on else "筛选","filter",1 if on else 0,16)

func prepare_modal(mode):
	if mode=="item_menu":
		var o=g.current_object()
		if o==null:return
		tag(0,0,1600,900,"close")
		var x=clampf(g.pointer.x+12,58,1240)
		var y=clampf(g.pointer.y-26,45,480)
		glass(x,y,296,378,25,Color("f6fffffd"))
		icon(x+47,y+49,o.id,66)
		tx(x+91,y+47,g.ITEMS[o.id][0],20,DARK,true,0,184)
		var target=0 if g.depot else g.category(o.id)
		var locked=o.get("locked",false)
		var actions=[["装入数量" if o.id>=g.AMMO else "装备","use_stored",g.equipment_slot(o.id)>=0 and (not locked or o.id>=g.AMMO)],["移入"+g.BOX_NAMES[target],"move",target!=g.depot],["旋转","rotate",o.w!=o.h],["解除锁定" if locked else "锁定物品","lock",true],["出售数量" if o.id>=g.AMMO else "出售","sell",not locked]]
		for i in actions.size():
			var a=actions[i]
			if a[2]:btn(x+18,y+91+55*i,260,48,a[0],"menu:"+a[1],3 if i==4 else (5 if i==0 else 0),18)
			else:pill(x+18,y+91+55*i,260,a[0],Color("ecf4f4"),Color("8ea9a9"),17,48)
		return
	if mode=="history":
		glass(164,74,1272,752,35,Color("f6fffffd"))
		title(218,137,"近期战绩",33)
		tx(418,137,"最近十次行动  ·  从本版开始记录",18,SEA,true)
		btn(1300,107,90,51,"关闭","close",0,18)
		var xs=[230,498,606,716,820,922,1091,1365]
		var names=["地图与难度","结果","用时","击退","命中率","伤害","最高价值带出","预计净收益"]
		for j in 8:tx(xs[j],206,names[j],17,GRAY,true,0 if not j else (1 if j==7 else .5))
		for i in g.plans.history.size():
			var a=g.plans.history[i]
			var y=258+i*51
			if i%2==0:box(206,y-23,1188,46,Color("e1f4f1"),13)
			for j in 8:
				var color=DARK
				if j==1:color=SEA if a[j]=="撤离" else ROSE
				if j==7:color=ROSE if a[j].begins_with("−") else SEA
				tx(xs[j],y,a[j],18,color,true,0 if not j else (1 if j==7 else .5),[220,90,105,90,90,93,195,156][j])
		if g.plans.history.is_empty():tx(800,467,"完成一次行动后，在这里回顾战绩",24,GRAY,true,.5)
		tx(223,778,"预计净收益 = 带回估值 + 局内到账 − 遗失装备和消耗品的补购价。未扣防具磨损。",17,GRAY,true)
		return
	if mode in ["plan_name","filter"]:
		var filter_mode=mode=="filter"
		glass(463,192,674,510 if filter_mode else 358,32,Color("f6fffffd"))
		title(533,252,"筛选仓库" if filter_mode else "保存当前配装",29)
		btn(1002,223,68,52,"×","close",0,24)
		if filter_mode:
			for i in 7:
				var x=510+i*83
				btn(x,391,78,48,"全部" if not i else g.TIERS[i-1],"filter_grade:"+str(i-1),1 if g.draft_grade==i-1 else 0,16)
				btn(x,461,78,48,["全部","其他","药品","子弹","防具","枪械","藏品"][i],"filter_type:"+str(i-1),1 if g.draft_type==i-1 else 0,16)
			tx(532,552,"只高亮匹配的物品，保留原有摆放位置。",17,GRAY,true)
			btn(531,603,182,58,"重置","filter_clear",0,19)
			btn(731,603,338,58,"显示匹配物品","label_ok",2,19)
		else:
			var prev=g.plans.slots[g.plans.selected]
			tx(536,405,("将覆盖「"+prev.label+"」") if not prev.is_empty() else "包含五个装备位、弹药等级和全部携带数量",18,GRAY,true)
			btn(534,448,532,62,"确认保存","label_ok",2,20)
		return
	var m=g.plans
	glass(165,67,1270,769,35,Color("f6fffffd"))
	title(217,134,"配装方案",33)
	pill(412,111,225,g.LEVELS[g.difficulty]+"  ·  最高 %d 级弹"%g.AMMO_MAX[g.difficulty],MUTE,SEA,17,43)
	tx(1246,134,"余额   "+g.money(g.coins),21,DARK,true,1)
	btn(1294,105,91,54,"关闭","close",0,18)
	for i in 4:
		var label=m.slots[i].get("label","空方案") if i<3 else "上局配装"
		btn(212+i*297,185,284,56,("%02d    "%(i+1) if i<3 else "")+label,"plan:"+str(i),1 if m.selected==i else 0,19)
	var p=m.slots[m.selected]
	if p.is_empty():
		for i in 3:
			var id=[g.gun_item(g.gun_id),g.PACK+g.kit,g.RIG+g.rig-1][i]
			dot(595+i*205,407,89,Color("def5ef"))
			icon(595+i*205,407,id,148)
		tx(800,563,"还没有上局配装" if m.selected==3 else "保存现在的装备和物资，下次可直接补齐",25,DARK,true,.5)
		tx(800,619,"优先使用库存，缺件按交易所价格补购。确认前不会扣款。",19,GRAY,true,.5)
		if m.selected<3:btn(540,696,520,72,"保存当前配装","plan_write",2,22)
		return
	var b=m.preview
	tx(221,285,"装备来源",21,DARK,true)
	tx(785,285,"物资明细",21,DARK,true)
	tx(1372,285,"携带数量     /     需补购     /     费用",16,GRAY,true,1)
	seg(739,277,739,672,DIV)
	for i in 5:
		var id=m.item(g,i,p.gear[i])
		var y=349+i*71
		box(215,y-32,489,64,WHITE,16,DIV,1)
		if id>=0:icon(262,y,id,69)
		else:armor_mark(262,y,i-1,GRAY,.67)
		tx(315,y-11,g.ITEMS[id][0] if id>=0 else g.Outfit.LABEL[i-1]+" · 空",18,DARK,true,0,210)
		if b.sources.size():
			tx(315,y+13,b.sources[i],15,SEA,true)
			tx(680,y,g.money(b.costs[i]) if b.costs[i] else "—",18,DARK,true,1)
	var line=0
	for i in 13:
		if not p.qty[i]:continue
		var y=330+line*27
		if line%2==0:box(777,y-13,603,26,Color("e4f4f2"),8)
		tx(790,y,"%d 级主枪弹"%p.grade if not i else g.qty_name(i),16,DARK,true,0,222)
		tx(1110,y,g.money(p.qty[i]),16,DARK,true,1,98)
		if b.lines.size():
			var a=b.lines[line]
			tx(1222,y,g.money(a[2]) if a[2] else "—",16,SEA,true,1,94)
			tx(1368,y,g.money(a[3]) if a[3] else "—",16,DARK,true,1,134)
		line+=1
	if line==0:tx(1079,473,"未保存弹药和补给",19,GRAY,true,.5)
	seg(215,686,1383,686,DIV)
	tx(218,718,b.reason if b.reason else ("自动补至满耐久  ·  跳过锁定装备" if p.qty[0] else "方案未带主枪弹，出发前需要另行装入"),17,ROSE if b.reason or not p.qty[0] else GRAY,true,0,660)
	if m.selected<3:btn(215,749,290,57,"用当前配装覆盖","plan_write",0,18)
	tx(953,765,"预计支出   "+g.money(b.total)+" 蛙币" if b.costs.size() else "当前难度不可用",21,DARK,true,1,401)
	if b.reason:pill(992,733,388,"无法应用",MUTE,GRAY,20,64)
	else:btn(992,733,388,64,"确认支付并配装" if b.total else "使用库存配装","plan_apply",2,21)
