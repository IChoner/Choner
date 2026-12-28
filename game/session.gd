extends Node
var plans=preload("res://loadouts.gd").new()

var mobile=false
var preferred_map=0
var map_id=0:
	set(value):
		map_id=value
		GATES=LAB_GATES if value else BAY_GATES
		SPAWN=LAB_START if value else BAY_START
		ZNAMES=["南门","北门","直升机"] if value else ["南门","北门","转播车"]
		for j in ROOMS.size():ROOMS[j][4]=LAB_LIFTS[j] if value else BAY_LIFTS[j]
		ROOMS[0][0]="教务办公室" if value else "导演办公室"
		ROOMS[2][0]="校长办公室" if value else "台长办公室"
const MAP_NAMES=["金湾电视城","安科南区"]
var touch=preload("res://touch.gd").new()
var controls=preload("res://controls.gd").new()

func bind_name(id):
	if mobile:return touch.LABELS.get(id,"")
	return controls.label(id)

const Grid=preload("res://slots.gd")
const BASE_ITEMS=[
	["场记板",1350,2,1,0],["化妆镜",1880,1,1,0],["剧本初稿",2400,1,2,0],
	["录音磁带",3230,1,1,0],["首映票根",3980,1,1,0],["导演咖啡",5100,1,1,0],
	["外景胶卷",4900,1,1,1],["签名拍立得",5840,1,1,1],["古董收音机",6840,2,1,1],
	["荧光耳机",8380,1,2,1],["场务腕表",9910,1,1,1],["监视器",11330,2,2,1],
	["导演座椅",10130,2,2,2],["定焦镜头",13500,1,1,2],["试镜录像带",17100,2,1,2],
	["珊瑚唱片",18990,2,2,2],["限量工作证",24570,1,1,2],["纪念台标",37600,1,2,3],
	["绝版母带",39800,2,1,3],["胶片放映机",81400,2,2,3],["白金耳返",42100,2,1,3],
	["金话筒",760000,2,2,5],["星光奖杯",1176000,2,3,5],["金湾之眼",1242000,3,2,5],
	["干电池",1460,1,1,0],["苏打水",2330,1,1,0],["通告单",3450,1,2,0],
	["红色耳罩",7850,2,1,1],["遥控器",9320,1,2,1],["场务手机",11150,1,2,1],
	["即影相机",14310,2,1,2],["猫耳闹钟",11070,1,1,2],["录音器",15890,1,2,2],
	["航拍飞碟",79200,2,2,3],["古董风扇",13140,2,2,2],["聚光灯",76800,2,2,3],
	["道具箱",21560,2,1,2],["混音台",82500,2,2,3],["紫夜面具",40900,2,1,3],
	["神秘礼盒",85700,2,2,3],["冬日水晶球",190000,2,2,4],["白金唱片",202000,2,2,4],
	["首映纪念雕像",96100,1,2,4],["台长密码箱",315000,3,2,4],["极光蓝钻",211000,2,2,4],
	["影帝王冠",218000,2,2,4],["时光沙漏",1206000,2,3,5],["传世金蛙",872000,2,2,5],
	["门禁卡",2140,1,1,0],["备用风扇",3830,1,1,0],["内存条",7140,2,1,1],
	["演出领带",8910,1,2,1],["固态硬盘",11970,1,1,2],["荧光手柄",17910,2,1,2],
	["运算芯片",21200,1,1,3],["导播键盘",60600,3,1,3],["蓝晶数据盘",104000,2,1,4],
	["珍珠项链",196000,2,2,4],["量子核心",804000,2,2,5],["金湾怀表",406000,1,2,5],
	["奶蛙之心",11451419,1,1,5],
	["台长金印",842000,2,2,5],["黄金墨镜",415000,2,1,5],["绝密收视报告",788000,2,2,5],
	["赤潮罗盘",815000,2,2,5],["星河胶片",421000,2,1,5],["星港航灯",606000,1,3,5],
	["翡翠玉玺",879000,2,2,5],["琉璃锦鲤",637000,3,1,5],["双子耳坠",399000,1,2,5],
	["深海潜艇",1245000,3,2,5],["极光棱镜",438000,2,1,5],["黑金相机",827000,2,2,5],
	["月光竖琴",1189000,2,3,5],["赤焰宝珠",216000,1,1,5],["金湾塔钟",1220000,2,3,5],
	["天鹅晶雕",862000,2,2,5],["霓虹音箱",794000,2,2,5],["海皇三叉戟",648000,1,3,5],
	["青柠步枪",3200,4,1,1],["海盐冲锋枪",8100,3,2,1],["橘星步枪",23400,4,2,2],
	["紫电冲锋枪",56700,3,2,3],["金冕步枪",129600,4,2,4],["星芒步枪",11700,4,1,2],
	["花火霰弹枪",35550,4,1,2],["潮汐步枪",85050,4,2,3],["白鲸狙击枪",178200,5,2,4],
	["零度试剂",200000,1,1,5],
	["赤霞血清",416664,1,2,5],
	["星砂样本",866656,2,2,5],
	["量子晶圆",200396,1,1,5],
	["蛙眼芯片",208728,1,1,5],
	["星轨主板",868240,2,2,5],
	["白昼罗盘",200792,1,1,5],
	["暗物质环",836496,2,2,5],
	["星陨天球",869824,2,2,5],
	["潮汐电池",402376,1,2,5],
	["雷暴电芯",419040,1,2,5],
	["日冕反应堆",1307112,2,3,5],
	["冰川镜头",201584,1,1,5],
	["炽焰光瞳",419832,2,1,5],
	["天穹望远镜",654744,3,1,5],
	["雪域勋章",403960,1,2,5],
	["救援勋章",420624,1,2,5],
	["零号勋章",874576,2,2,5],
	["远征终端",404752,2,1,5],
	["深海终端",421416,2,1,5],
	["绝密终端",876160,2,2,5],
	["极光矿簇",202772,1,1,5],
	["熔岩矿簇",844416,2,2,5],
	["虚空矿簇",877744,2,2,5],
	["寒霜密钥",406336,1,2,5],
	["赤金密钥",423000,1,2,5],
	["相位密钥",439664,1,2,5],
	["黑蛙面甲",814256,2,2,5],
	["狂暴原核",211896,1,1,5],
	["零号王冠",880912,2,2,5],
	["蜂鸟手枪",4275,2,1,1],
	["落日转轮手枪",15525,2,1,1],
	["薄荷冲锋枪",12600,4,2,1],
	["赤隼突击步枪",29970,4,2,2],
	["磐石轻机枪",44100,4,2,2],
	["双月霰弹枪",21375,4,2,2],
	["逐风射手步枪",64350,4,2,3],
	["雪鸮狙击步枪",78300,5,2,3],
	["金蝉轻机枪",105750,4,2,4],
	["雷鸣霰弹枪",137250,4,2,4],
	["极光突击步枪",162000,4,2,4]]
const LAB_ID=88
const GALLERY=[0,8,11,19,26,34,42,50,56]
const GUN_ITEM=79
var market=preload("res://market.gd").new()
var xp=0
var bonus_level=1
var lost_weapon=""
var bid_index=-1
var value_sort=false

func lose_gun():
	lost_weapon=""
	if gun_id==0:return
	lost_weapon=GUNS[gun_id][0]
	unlocked[gun_id]=false
	gun_id=0
	gun_focus=0

func equip_trophy():
	if screen!="base" or tab not in ["stock","prep"] or select_bin!="stash":return
	var pool=storage(depot)
	var index=Grid.find_uid(pool,select_uid)
	if index<0:return
	if pool[index].get("locked",false):tell("请先解锁装备");return
	var gun=item_gun(pool[index].id)
	if gun<0 or gun==gun_id:return
	var original=gun_id
	var obj=pool.pop_at(index)
	if original and not put(pool,gun_item(original),storage_size(depot)):
		pool.insert(index,obj)
		tell("换下的枪放不下，请先整理仓库");return
	if original:unlocked[original]=false
	unlocked[gun]=true
	if CAL[gun]!=CAL[original] and grade>1:
		load_limit=0
		grade=1
	gun_id=gun
	gun_focus=gun
	clear_selection()
	if depot==0:import_pending()
	save_profile()
	tell("已装备 "+GUNS[gun][0]+"  ·  "+allowed_maps(gun),2.)
	sfx.play("pick")

func player_level():
	return mini(60,1+floori(sqrt(float(xp)/100.)))

func sell_bid(index):
	if screen!="base" or tab!="shop" or shop_mode!=5 or index<0 or index>=6:return
	var quote=market.offers[index]
	if market.closed&(1<<index) or quote.id>=BASE_ITEMS.size():return
	for j in stash.size():
		if stash[j].id!=quote.id or stash[j].get("locked",false):continue
		stash.remove_at(j)
		market.closed|=1<<index
		coins+=quote.price
		clear_selection()
		import_pending()
		save_profile()
		tell("黑市成交  ·  +"+money(quote.price)+" 蛙币",2.)
		sfx.play("coin")
		return

# Name, key, uses per copy, shop price, front wall, outward direction, accent.
var ROOMS=[
	["导演办公室","导演钥匙",10,350000,Vector3(-29,0,-36),1,"54ebcb"],
	["高级服务器机房","电视台门禁卡",8,460000,Vector3(32,0,-11),1,"60cfff"],
	["台长办公室","台长钥匙",5,510000,Vector3(44,0,11),-1,"ffbf55"],
	["地下金库","金库钥匙",3,620000,Vector3(18,0,-38),1,"ffa573"],
	["隐藏收藏室","神秘黑卡",1,420000,Vector3(-25.7,0,17),-1,"d4b0ff"]]
var keyring=[10,0,0,0,0]
var gallery_page=0
func trade_key(index,buy):
	if screen!="base" or overlay!="keys" or index<0 or index>=ROOMS.size():return
	var data=ROOMS[index]
	if buy:
		if coins<data[3]:tell("蛙币不足");return
		coins-=data[3]
		keyring[index]+=data[2]
	else:
		if keyring[index]<1:return
		var uses=mini(keyring[index],data[2])
		coins+=floori(data[3]*.5*uses/data[2])
		keyring[index]-=uses
	sfx.play("coin")
	save_profile()

const HEART=60
const KILL_PAY=[50000,100000,150000,200000]
const PREMIUM_GOLD={"strong":[41,43,44,45,57],"server":[43,44],"vault":[43,44,45]}
const TIERS=["普通","精良","稀有","史诗","典藏","传世"]
const Outfit=preload("res://outfit.gd")
const RIG=204
const PACK=210
const AMMO=216
const SUPPLY=243
const RIG_COST=[0,36000,92000,185000,320000,560000]
const BOX_NAMES=["主仓库","药品箱","子弹箱","护甲头盔箱","武器箱","藏品箱"]
const BOX_PRICE=[2000000,3000000,5000000,8000000]
const BOX_SIZE=[Vector2i(6,4),Vector2i(8,6),Vector2i(10,8),Vector2i(12,10)]
var box_level=[0,0,0,0,0,0]
var stores=[[],[],[],[],[],[]]
var depot=0
var rig=1
var rig_focus=2
var rig_shop=false
var shop_grade=1
var qty_buy=false
var qty_grade=1
var ITEMS=make_catalog()
var armor=Outfit.empty()

func is_armor(id):
	return id>=BASE_ITEMS.size() and id<RIG

func armor_id(slot,part):
	if part[0]>0:
		for id in range(BASE_ITEMS.size(),RIG):
			var row=ITEMS[id]
			if row[5]==slot and row[6]==part[0] and row[7]==part[1]:return id
	return -1

func durability(id):
	var row=ITEMS[id]
	return "耐久 %d / %d"%[row[7],Outfit.HP[row[5]][row[6]]] if row[7] else "已损坏 · 可修复"

var aid=[0,0]
var arm_slot=1
var arm_level=1
var spares_view=false
var casting=-1
var cast_time=0.
var blocked=0
var treated=0
var gear_note=""
var gear_flash=0.
var gear_hit=-1
var gear_result=""
var hit_guard=0.
const KITS=["体验套装","标准套装","专业套装","远征套装","巡游套装","极地套装"]
const PRICES=[0,20000,62000,128000,245000,418000]
const DIMS=[Vector2i(4,3),Vector2i(5,4),Vector2i(6,5),Vector2i(7,6),Vector2i(8,6),Vector2i(8,7)]
const DEPOTS=[Vector2i(10,6),Vector2i(12,7),Vector2i(14,8),Vector2i(16,9),Vector2i(18,10)]
const SAFE_DIMS=[Vector2i(2,1),Vector2i(2,2),Vector2i(3,2)]
const STORAGE_PRICES=[50000,125000,260000,510000]
const SAFE_PRICES=[180000,685000]
const LOOT_SIZE=Vector2i(6,5)
const BAY_GATES=[Vector3(-46,0,40),Vector3(46,0,-40),Vector3(0,0,24)]
const BAY_START=[Vector3(-47,0,0),Vector3(-27,0,-33),Vector3(44,0,-3),Vector3(42,0,28),Vector3(-22,0,32),Vector3(20,0,-34),
	Vector3(6,0,20),Vector3(-12,0,15),Vector3(-52,0,-30),Vector3(26,0,-14),Vector3(-43,0,23),Vector3(26,0,34)]
const BAY_LIFTS=[Vector3(-29,0,-36),Vector3(32,0,-11),Vector3(44,0,11),Vector3(18,0,-38),Vector3(-25.7,0,17)]
const LAB_LIFTS=[Vector3(-47,0,71),Vector3(28,0,46),Vector3(-16,0,-76),Vector3(-68,0,-34),Vector3(55,0,21)]
const LAB_GATES=[Vector3(-16,0,90),Vector3(5,0,-77),Vector3(36,0,-44)]
const LAB_START=[Vector3(-16,0,75),Vector3(-79,0,44),Vector3(5,0,-72),Vector3(60,0,-13),Vector3(45,0,78),Vector3(-51,0,22),Vector3(-75,0,-21),Vector3(-29,0,-40),Vector3(36,0,-59),Vector3(53,0,52),Vector3(-83,0,-66),Vector3(4,0,22)]
var GATES=BAY_GATES
var SPAWN=BAY_START
var ZNAMES=["南门","北门","转播车"]
const SETTINGS=["音效音量","音乐音量","笑声音量","镜头灵敏度","镜头晃动","声音提示","全屏显示"]
const LEVELS=["普通","机密","绝密","神秘"]
const BOT_COUNT=[5,7,9,11]
const ATM=["晨光外景","海湾午后","霓虹黄昏","极光之夜"]
const RISK=["熟悉路线，稳稳带走第一箱","更多对手争抢道具，蓝品更常见","对手更敏捷，金色藏品概率提升","夜幕降临，高价值藏品最集中"]
const PRIMARY=20
const SIDE=20
const BLADE=21
const CAL=[1,0,1,0,1,2,3,1,4,0,0,0,2,1,3,2,4,2,3,1,0,0]
const BORE=["9 毫米","5.56 毫米","7.62 毫米","12 号","8.6 毫米"]
const FACTOR=[1,2,4,7,11,16]
var grade=1
var stock={}
const AMMO_MAX=[3,4,5,6]
const PLUS_NAMES=["清洁汽水","泡沫幕布","憋笑药"]
const PLUS_COST=[5000,3500,8000]
var side_stock=0
var side_limit=0
var kitplus=[0,0,0]
# Non-ammo stock is split into carried and stored. The latter is never deployed.
var parked=[0,0,0,0,0,0,0,0,0,0,0]
var supply_tab=0
var qty_slot=0
var qty_input=""
var qty_replace=false
var belt=[0,0,0,0,0,0]
var tactics=preload("res://tactics.gd").new()

func gun_item(j):
	return GUN_ITEM+j if j<9 else 118+j-9

func item_gun(id):
	if id>=GUN_ITEM and id<LAB_ID:return id-GUN_ITEM
	if id>=118 and id<129:return id-109
	return -1

func ammo_key(lv):
	return "%d_%d"%[CAL[gun_id],lv]

func available_ammo(lv=-1):
	if lv<0:lv=grade
	return reserve if lv==1 else stock.get(ammo_key(lv),0)

func credit_ammo(n):
	if grade==1:reserve+=n
	else:stock[ammo_key(grade)]=available_ammo()+n

func extra_buy(i):
	if i==6:purchase_stack(1,12,1800)
	elif i in range(6):purchase_stack(i+2,1,tactics.COST[i])

func restore_ammo(d):
	grade=clampi(int(d.get("ammo_grade",1)),1,6)
	side_stock=maxi(int(d.get("side_stock",0)),0)
	side_limit=clampi(int(d.get("side_limit",12)),0,side_stock)
	for pair in [["belt",belt],["kitplus",kitplus],["parked",parked]]:
		var extras=d.get(pair[0],[])
		if extras is Array and extras.size()==pair[1].size():
			for j in extras.size():
				if extras[j] is float or extras[j] is int:pair[1][j]=maxi(int(extras[j]),0)
	var rows=d.get("ammo_stock",{})
	if rows is Dictionary:
		for i in BORE.size():
			for lv in range(2,7):
				var k="%d_%d"%[i,lv]
				if rows.has(k):stock[k]=maxi(int(rows[k]),0)

const GUNS=[
	["青柠",0,2,.33,"44f7de","轻巧易控，适合近距离压制"],
	["海盐",18000,2,.235,"92dcff","短枪身，换弹快"],
	["橘星",52000,3,.26,"ff9365","稳定连射，适合中距离交火"],
	["紫电",126000,3,.192,"e890ff","大弹匣，近距离射速快"],
	["金冕",288000,4,.165,"ffda53","高射速与高伤害，注意控制后坐力"],
	["星芒",26000,4,.58,"8bffcb","半自动射击，适合中远距离点射"],
	["花火",79000,2,.72,"ff8fbc","每发散射三枚弹丸，近身威力大"],
	["潮汐",189000,3,.68,"69e6ff","一次扣动扳机最多连发三发"],
	["白鲸",396000,7,1.24,"67ebff","高倍率瞄准，命中头部造成双倍伤害"],
	["蜂鸟",9500,2,0.285,"5dd8e8","轻便手枪，换弹快，适合连续点射"],
	["落日",34500,4,0.51,"ffaf60","重型转轮，六发高伤弹仓"],
	["薄荷",28000,2,0.211,"72eac2","短枪管，快速开镜，近距压制"],
	["赤隼",66600,3,0.23,"ff7963","中距连射，后坐偏强"],
	["磐石",98000,2,0.158,"adc863","大容量弹鼓，卧姿压制更稳"],
	["双月",47500,2,0.49,"d79aff","双管速射，两发后需要换弹"],
	["逐风",143000,5,0.49,"78adff","高精度点射，快速回正"],
	["雪鸮",174000,6,1.03,"bdf6ff","高倍率镜，拉栓节奏轻快"],
	["金蝉",235000,3,0.151,"ffdf70","持续火力强，换弹耗时长"],
	["雷鸣",305000,3,0.61,"ff98ba","每发三枚弹丸，近距离爆发"],
	["极光",360000,4,0.55,"6ce9fc","三发短点射，适合中距交火"],
	["水滴",0,2,0.365,"76ffcc","应急副武器"],
	["荷刃",0,4,0.56,"95ffdf","近身挥击"]]
var settings=[0.75,0.42,0.88,0.5,1,1,0]
var coins=80000
var kit=1
var difficulty=0
var gun_id=0
var unlocked=[true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false]
const RANKS=[0,1,2,3,4,1,2,3,4,0,1,1,2,2,2,3,3,4,4,4,0,0]
const MODES=["连射","连射","连射","连射","连射","单发","散射","三连发","栓动","单发","单发","连射","连射","连射","散射","单发","栓动","连射","散射","三连发","单发","挥击"]
const TYPES=["轻型步枪","冲锋枪","突击步枪","冲锋枪","突击步枪","射手步枪","霰弹枪","突击步枪","狙击步枪","手枪","转轮手枪","冲锋枪","突击步枪","轻机枪","霰弹枪","射手步枪","狙击步枪","轻机枪","霰弹枪","突击步枪","手枪","近战"]
const MAGS=[20,28,24,32,30,10,6,24,5,15,6,24,30,60,2,14,7,75,8,33,12,1]
const LOAD_TIME=[1.32,1.24,1.6,1.42,1.64,1.46,1.85,1.55,2.1,1.02,1.67,1.17,1.78,2.95,1.14,1.75,1.92,3.38,2.07,1.63,1.1,1]
const ZOOM=[49.,53.,44.,51.,41.,32.,57.,39.,20.,54,44,52,43,48,57,30,24,46,55,37,55,65]
const KICK=[.012,.008,.017,.009,.015,.024,.042,.013,.048,0.009,0.029,0.007,0.021,0.017,0.039,0.022,0.036,0.022,0.046,0.014,0.01,0]
const CONTAINERS={"case":"外景物资箱","bag":"掉落背包","vault":"黄金展柜","locker":"储物柜","pc":"电脑机箱","server":"服务器","strong":"保险柜","brief":"手提箱","film":"胶片档案柜","makeup":"化妆箱","cash":"收银机","audio":"音频机架","cooler":"饮料冰柜"}
const INDOOR=["locker","pc","server","strong","brief","film","makeup","cash","audio","cooler"]
const PACKS=[[30,4500],[60,8400],[120,15600]]
const DEPOT_GOALS=[1,3,6,10]
const PASS_DURATION=43200.
# Per-caliber, per-grade liquidation value for the entire owned ammo pool.
# Assigned rounds stay in the pool until deployment. Only loose rounds are sellable.
var ammo_resale={}
var issued_value=0
var issued_count=0
var reserve=0
var ammo=0
var load_limit=0
var pass_left=0.
var pass_goals=[0,0,0]
var field_safe=false
var mission_count=0
var room_scans=0
var pass_tick=0.
var field_report=""
const TRACKS=["扩容","对抗","探索","回收","撤离","争夺战"]
# Title, condition, target and payout. Values are cumulative except explicit single-run records.
const CONTRACTS=[
	["初次交锋","累计击退 3 名对手",3,4500],
	["独挑大梁","单局击退 3 名对手",3,8000],
	["机密清场","机密或以上累计击退 6 名对手",6,11500],
	["幕后交锋","在楼内累计击退 3 名对手",3,9500],
	["王牌返场","单局击退 2 名对手并成功撤离",1,9500],
	["神秘来客","神秘难度累计击退 5 名对手",5,18000],
	["串门计划","单局搜完 3 栋不同建筑内的容器",3,7000],
	["数据巡检","搜完电脑机箱或服务器 5 次",5,6000],
	["底片修复","搜完胶片档案柜 3 次",3,6500],
	["下班打卡","搜完收银机或饮料冰柜 4 次",4,6200],
	["舞台幕后","搜完化妆箱或音频机架 4 次",4,7200],
	["黄金时刻","搜完地图中央的黄金展柜",1,11500],
	["整箱带走","成功撤离时单局带回 8 件物资",8,5600],
	["芯片回收","成功带回内存条、硬盘或运算芯片 5 件",5,6500],
	["光影档案","成功带回胶卷、录像带或绝版母带 4 件",4,8100],
	["珠光宝气","成功带回典藏或传世品 2 件",2,12500],
	["满载而归","成功撤离时单局带回估值达 20 万",200000,9000],
	["珍品护送","成功带回 1 件传世品",1,16000],
	["准时收工","累计成功撤离 3 次",3,6200],
	["速战速决","开局 3 分钟内带回至少 3 件物品",1,7000],
	["限时接应","乘转播车或直升机成功撤离",1,12500],
	["完好如初","整局未受伤且带回至少 4 件物品",1,11900],
	["双向通行","南门和北门各成功撤离一次",2,10500],
	["夜班归来","绝密或神秘成功撤离 2 次",2,14000],
	["初试锋芒","击碎任意地图二层的玻璃 3 扇",3,6000],
	["导控巡检","累计搜完二层的室内容器 6 次",6,12000],
	["双塔信号","单局搜完两栋楼的天台或三层机箱",2,17000],
	["清除巡卫","绝密或神秘累计击退 4 名巡卫",4,26000],
	["双塔密令","单局搜完两台顶层电脑并击退两名巡卫",1,38000],
	["精准一击","累计爆头击退 5 名对手",5,22000]]
var track=0
var progress=[]
var gate_bits=0
var near_gate=-1
var explored=[]
var unhurt=true
var claim_count=0

func advance(idx,amount=1,record=false):
	if progress[idx]<0:return
	var target=CONTRACTS[idx][2]
	progress[idx]=mini(target,maxi(amount,progress[idx]) if record else progress[idx]+amount)

func ready_count(which=-1):
	var n=0
	for j in progress.size():
		if which>0 and int(j/6)+1!=which:continue
		if progress[j]>=CONTRACTS[j][2]:n+=1
	return n

func claim_task(idx):
	if screen!="base" or idx<0 or idx>=progress.size() or progress[idx]<CONTRACTS[idx][2]:return
	coins+=CONTRACTS[idx][3]
	claim_count+=1
	progress[idx]=-1
	sfx.play("coin")
	tell("任务完成    + "+money(CONTRACTS[idx][3])+" 蛙币",1.7)
	save_profile()

func settle_tasks(win):
	if not win:return
	if kills>=2:advance(4)
	advance(12,reward.size(),true)
	for id in reward:
		if id in [50,52,54]:advance(13)
		if id in [6,14,18]:advance(14)
		if ITEMS[id][4]>=4:advance(15)
		if ITEMS[id][4]==5:advance(17)
	advance(16,final_money,true)
	advance(18)
	if time_left>=540. and reward.size()>=3:advance(19)
	if near_gate==2:advance(20)
	if unhurt and reward.size()>=4:advance(21)
	if near_gate in [0,1]:
		gate_bits|=1<<near_gate
		advance(22,2 if gate_bits==3 else 1,true)
	if difficulty>=2:advance(23)

func depot_done():
	return store_level<DEPOT_GOALS.size() and stats[1]>=DEPOT_GOALS[store_level]

func pass_clock():
	var n=ceili(pass_left)
	return "%02d:%02d:%02d"%[n/3600,n/60%60,n%60]

func mission_complete():
	return pass_goals[0]>=6 and pass_goals[1]>=2 and pass_goals[2]>=2

func count_scan(c):
	if c.credited:return
	c.credited=true
	if c.kind=="vault":advance(11)
	if c.kind not in INDOOR:return
	if c.has("room") and c.room not in explored:
		explored.append(c.room)
		advance(6,explored.size(),true)
	if c.kind in ["pc","server"]:advance(7)
	if c.kind=="film":advance(8)
	if c.kind in ["cash","cooler"]:advance(9)
	if c.kind in ["makeup","audio"]:advance(10)
	room_scans+=1
	if difficulty<1 or field_safe:return
	pass_goals[0]=mini(6,pass_goals[0]+1)
	if c.kind in ["strong","server"]:pass_goals[1]=mini(2,pass_goals[1]+1)
	save_profile(true)

func claim_pass():
	if screen!="base" or pass_left>0 or not mission_complete():return
	pass_left=PASS_DURATION
	pass_goals=[0,0,0]
	save_profile()
	sfx.play("rare")
	tell("九格保险箱已启用，限时 12 小时",2.5)

func allows_ammo(d,lv):
	return d in range(4) and lv>=1 and lv<=AMMO_MAX[d]

func ammo_rule(d):
	return LEVELS[d]+"行动仅可带入 1 至 %d 级子弹"%AMMO_MAX[d]

func qty_name(i):
	if i==0:return "%d 级主枪弹"%grade
	if i==1:return "水滴手枪弹"
	if i<8:return tactics.NAMES[i-2]
	if i<10:return Outfit.MED[i-8]
	return PLUS_NAMES[i-10]

func free_supply(i):
	if i<10:return 0
	return [1+mini(kit,3),mini(kit,3),1][i-10]

func supply_pool(i):
	if i<8:return belt
	if i<10:return aid
	return kitplus

func pool_index(i):
	return i-(2 if i<8 else (8 if i<10 else 10))

func carried(i):
	if i==0:return mini(load_limit,available_ammo())
	if i==1:return mini(side_limit,side_stock)
	return supply_pool(i)[pool_index(i)]

func total_stock(i):
	if i==0:return available_ammo()
	if i==1:return side_stock
	return carried(i)+parked[i-2]

func unit_cost(i):
	if i==1:return 150
	if i<8:return tactics.COST[i-2]
	if i<10:return Outfit.COST[i-8]
	return PLUS_COST[i-10]

func supply_quote(i,target):
	var n=maxi(0,target-total_stock(i))
	if i!=0:return [n,n*unit_cost(i)]
	return [n,ammo_cost(n,grade)]

func refill_quote():
	return supply_quote(0,load_limit)

func set_carried(i,target):
	if screen!="base" or i not in range(13) or target<0:return false
	if i==0 and target>0 and not allows_ammo(difficulty,qty_grade):tell(ammo_rule(difficulty));return false
	if target>edit_total(i):tell("库存不足，请先在交易所购买");return false
	if target>0 and i not in range(2,8) and carried(i)==0 and rig_used()>=rig+1:
		tell("胸挂已满，请卸下其他物资或更换胸挂");return false
	if i==0:
		grade=qty_grade
		load_limit=target
	elif i==1:side_limit=target
	else:
		parked[i-2]=total_stock(i)-target
		var pool=supply_pool(i)
		pool[pool_index(i)]=target
	clear_selection()
	save_profile()
	tell(qty_name(i)+"  ·  已装配 %d"%target if target else "已卸回仓库")
	return true

func edit_total(i):
	return available_ammo(qty_grade) if i==0 else total_stock(i)

func ammo_cost(n,lv):
	var tail=n%120
	return (((n-tail)/120)*15600+mini(tail,30)*150+clampi(tail-30,0,30)*130+maxi(tail-60,0)*120)*FACTOR[lv-1]

func buy_ammo(n):
	if screen!="base" or n<0 or n>PACKS.size():return
	if not allows_ammo(difficulty,grade):tell(ammo_rule(difficulty));return
	var offer=refill_quote() if n==PACKS.size() else [PACKS[n][0],PACKS[n][1]*FACTOR[grade-1]]
	purchase_stack(0,offer[0],offer[1])

var first_person=false
var store_level=0
var safe_level=0
var stash=[]
var pending=[]
var safe_box=[]
var bag=[]
var museum=[]
var stats=[0,0,0,0]
var tab="home"
var overlay=""
var focus=-1
var page=0
var dims=Vector2i(5,4)
var heals=0
var mists=0
var data_path=""
var disk_ok=true
var protected_profile=false
var testing=false
var screen="base"
var reward=[]
var notice=""
var note_time=0.0
var toast_grade=-1
var clock=0.0
var sfx
var ui
var font:Font
var bold:Font
var exit_at=1
var victory=false
var time_left=720.0
var final_money=0
var all_value=0
var final_title=""
var kills=0
var bounty=0
var shop_focus=1
var shop_mode=0
var gun_focus=0
var select_bin=""
var select_uid=-1
var overflow_page=0
var migrated=false
var tier_pool=[[],[],[],[],[],[]]
var saved_backup=false

func allows(level,index):
	return RANKS[index] in [level,level+1]

func allowed_maps(index):
	var names=PackedStringArray()
	for d in LEVELS.size():
		if allows(d,index):names.append(LEVELS[d])
	return " / ".join(names)

func owns_gun(index):
	var id=gun_item(index)
	for pool in [stash,stores[4]]:
		for o in pool:
			if o.id==id:return true
	return false

func choice():
	for j in [difficulty+1,difficulty]+range(5,PRIMARY):
		if allows(difficulty,j) and unlocked[j]:return j
	return difficulty

func remaining_grade(c):
	var highest=-1
	if c.opened:
		if c.known and Outfit.available(c,kit):
			highest=maxi(c.spares.pack if c.spares.pack>kit else 0,maxi(c.spares.pair[0][0],c.spares.pair[1][0])-1)
			if c.spares.get("gun",-1)>=0:highest=maxi(highest,ITEMS[gun_item(c.spares.gun)][4])
		for o in c.items:highest=maxi(highest,ITEMS[o.id][4])
	return highest

func new_item(id):
	return Grid.ticket(id,ITEMS[id][2],ITEMS[id][3])

func slots(contents):
	return Grid.size_of(contents)

func put(contents,id,bounds):
	return Grid.auto_place(new_item(id),contents,bounds)

func arrange(contents,bounds):
	return Grid.arrange(contents,bounds)

func depot_size():
	return DEPOTS[store_level]

func safe_size():
	return Vector2i(3,3) if pass_left>0 or field_safe else SAFE_DIMS[safe_level]

func capacity(sz):
	return sz.x*sz.y

func total_wealth():
	return worth(stash)+worth(pending)

func deposit(id):
	var dest=stock_target(id)
	if not put(storage(dest),id,storage_size(dest)):pending.append(id)

func import_pending():
	var left=[]
	for id in pending:
		var dest=stock_target(id)
		if not put(storage(dest),id,storage_size(dest)):left.append(id)
	pending=left
	overflow_page=clampi(overflow_page,0,maxi(0,ceili(pending.size()/6.0)-1))

func clear_selection():
	select_bin=""
	select_uid=-1
	focus=-1

func store_restore(rows):
	for row in rows:
		if not row is Array or row.size() not in [5,6]:continue
		var id=int(row[0])
		if id<0 or id>=ITEMS.size():continue
		var obj=new_item(id)
		var r=Rect2i(int(row[1]),int(row[2]),int(row[3]),int(row[4]))
		if (r.size==Vector2i(obj.w,obj.h) or r.size==Vector2i(obj.h,obj.w)) and Grid.fits(r,depot_size(),stash):
			Grid.apply_rect(obj,r)
			if row.size()==6 and row[5]==true:obj.locked=true
			stash.append(obj)
		else:deposit(id)

func init_profile():
	for tier in tier_pool:tier.clear()
	for i in BASE_ITEMS.size():
		if item_gun(i)<0:tier_pool[ITEMS[i][4]].append(i)
	var base=OS.get_user_data_dir() if OS.has_feature("android") else OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):
		base=ProjectSettings.globalize_path("res://").path_join("../tests/sandbox").simplify_path()
		if testing:base=OS.get_environment("FROG_TEST_DIR")
	var folder=base.path_join("存档")
	disk_ok=DirAccess.make_dir_recursive_absolute(folder)==OK
	data_path=folder.path_join("profile.json")
	progress.resize(CONTRACTS.size())
	progress.fill(0)
	museum.resize(BASE_ITEMS.size())
	museum.fill(0)
	var invalid=false
	for path in [data_path,data_path+".bak"]:
		if not FileAccess.file_exists(path):continue
		invalid=true
		var d=JSON.parse_string(FileAccess.get_file_as_string(path))
		if not d is Dictionary:continue
		var version=int(d.get("schema",0))
		if version>4:break
		if version not in [1,2,3,4]:continue
		if version>=2 and not d.get("stash",null) is Array:continue
		if version==1 and not d.get("stock",null) is Array:continue
		invalid=false
		saved_backup=path!=data_path
		touch.restore(d.get("touch",{}))
		if d.get("map",0)==1:
			preferred_map=1
			map_id=1
		controls.restore(d.get("controls",{}))
		armor=Outfit.restore(d.get("armor",[]))
		var existing=d.get("aid",[])
		if existing is Array and existing.size()==2:
			for i in 2:
				if existing[i] is float or existing[i] is int:aid[i]=maxi(int(existing[i]),0)
		var charges=d.get("keyring",[])
		if charges is Array and charges.size()==ROOMS.size():
			for j in ROOMS.size():keyring[j]=maxi(0,int(charges[j]))
		coins=maxi(0,int(d.get("coins",80000)))
		reserve=maxi(0,int(d.get("reserve",0)))
		restore_ammo(d)
		restore_prices(d)
		load_limit=maxi(int(d.get("load_limit",60)),0)
		pass_left=clampf(float(d.get("pass_left",0)),0.,PASS_DURATION)
		var tasks=d.get("contracts",[])
		if tasks is Array:
			for j in mini(tasks.size(),progress.size()):
				progress[j]=clampi(int(tasks[j]),-1,CONTRACTS[j][2])
				if progress[j]<0:claim_count+=1
		gate_bits=clampi(int(d.get("gate_bits",0)),0,3)
		var goals=d.get("pass_goals",[])
		if goals is Array and goals.size()==3:
			for j in 3:pass_goals[j]=clampi(int(goals[j]),0,[6,2,2][j])
		kit=clampi(int(d.get("kit",1)),0,DIMS.size()-1)
		safe_level=clampi(int(d.get("safe_level",0)),0,SAFE_DIMS.size()-1)
		store_level=clampi(int(d.get("store_level",0)),0,DEPOTS.size()-1)
		difficulty=clampi(int(d.get("difficulty",0)),0,3)
		exit_at=clampi(int(d.get("route",1)),0,1)
		first_person=bool(d.get("first_person",false))
		var owned=d.get("guns",[])
		if owned is Array:
			for j in mini(owned.size(),PRIMARY):unlocked[j]=bool(owned[j])
		unlocked[0]=true
		gun_id=clampi(int(d.get("gun",0)),0,PRIMARY-1)
		if not unlocked[gun_id]:gun_id=0
		gun_focus=gun_id
		for pair in [["museum",museum],["stats",stats],["settings",settings]]:
			var val=d.get(pair[0],[])
			if val is Array:
				for j in mini(val.size(),pair[1].size()):
					if val[j] is float or val[j] is int:
						pair[1][j]=clampf(float(val[j]),0,1) if pair[0]=="settings" else maxi(0,int(val[j]))
		if version==1:
			migrated=true
			var old=d.stock
			for j in mini(old.size(),BASE_ITEMS.size()):
				for n in maxi(0,int(old[j])):deposit(j)
		else:
			store_restore(d.stash)
			var remain=d.get("pending",[])
			if remain is Array:
				for id in remain:
					if int(id)>=0 and int(id)<ITEMS.size():pending.append(int(id))
		load_limit=mini(load_limit,available_ammo())
		restore_depots(d,version)
		plans.restore(self,d)
		var returned=0
		for id in museum.size():
			if museum[id]>0 and ITEMS[id][4]!=5:
				deposit(id)
				museum[id]=0
				returned+=1
		xp=maxi(0,int(d.get("xp",stats[1]*120+stats[2]*25)))
		bonus_level=clampi(int(d.get("bonus_level",1)),1,60)
		market.restore(self,d)
		if d.get("active",false):
			if d.get("risk",false):lose_gun()
			if version==1:
				var kept=int(d.get("insured",-1))
				if kept>=0 and kept<ITEMS.size():deposit(kept)
			else:
				for row in d.get("safe",[]):
					if row is Array and row.size()>=1 and int(row[0])>=0 and int(row[0])<ITEMS.size():deposit(int(row[0]))
			stats[0]+=1
			kit=0
			rig=1
			load_limit=0
			side_limit=0
			armor=Outfit.empty()
			aid=[0,0]
			save_profile()
			tell("上局未撤离，保险箱内物品已送回。",4)
		elif returned>0:
			save_profile()
			tell("收藏室仅收传世品，已退回 %d 件物品"%returned,4.)
		elif migrated:
			tell("仓库升级完成  ·  已保留 %d 件藏品"%(stash.size()+pending.size()),3.1)
		break
	if invalid:
		protected_profile=true
		disk_ok=false
	dims=DIMS[kit]
	sync_stacks()
	if market.offers.is_empty():market.refresh(self)

func save_profile(active=false):
	if protected_profile:return
	if not active:sync_stacks()
	var f=FileAccess.open(data_path+".tmp",FileAccess.WRITE)
	if f==null:
		disk_ok=false
		return
	var encoded=[]
	for i in range(1,6):encoded.append(Grid.encode(stores[i]))
	var data={"schema":4,"loadouts":plans.slots,"raid_history":plans.history,"rig":rig,"box_level":box_level,"stores":encoded,"bonus_level":bonus_level,"xp":xp,"risk":active,"board":market.encode(),"sold":market.closed,"armor":armor,"aid":aid,"keyring":keyring,"contracts":progress,"gate_bits":gate_bits,"reserve":reserve,"ammo_stock":stock,"ammo_resale":ammo_resale,"side_stock":side_stock,"side_limit":side_limit,"parked":parked,"kitplus":kitplus,"belt":belt,"ammo_grade":grade,"load_limit":load_limit,"pass_left":pass_left,"pass_goals":pass_goals,"coins":coins,"kit":kit,"stash":Grid.encode(stash),"pending":pending,"museum":museum,
		"map":preferred_map,"touch":touch.serialize(),"stats":stats,"settings":settings,"controls":controls.keys,"active":active,"safe":Grid.encode(safe_box) if active else [],
		"safe_level":safe_level,"store_level":store_level,"gun":gun_id,"guns":unlocked,
		"difficulty":difficulty,"first_person":first_person,"route":exit_at}
	f.store_string(JSON.stringify(data))
	f.flush()
	var err=f.get_error()
	f.close()
	if err!=OK:
		disk_ok=false
		return
	if FileAccess.file_exists(data_path) and not saved_backup:
		DirAccess.copy_absolute(data_path,data_path+".bak")
	disk_ok=DirAccess.rename_absolute(data_path+".tmp",data_path)==OK
	if disk_ok:saved_backup=false

func tell(s,duration=2.3,tier=-1):
	notice=s
	note_time=duration
	toast_grade=tier

func money(n):
	if n<0:return "−"+money(-n)
	var s=str(int(n))
	var a=""
	while s.length()>3:
		a=","+s.right(3)+a
		s=s.left(s.length()-3)
	return s+a

func mmss(t):
	var secs=maxi(0,ceili(t))
	return "%02d:%02d"%[int(secs/60.0),secs%60]

func worth(contents):
	var total=0
	for i in contents:
		var id=i.id if i is Dictionary else i
		total+=sale_value(id)
	return total

func fitting_cost():
	return Outfit.PRICE[arm_slot][arm_level]-Outfit.credit(arm_slot,armor[arm_slot])

func order(action,index=0):
	if screen!="base" or tab!="shop" or shop_mode!=4:return
	var i=arm_slot
	var part=armor[i]
	var amount=0
	match action:
		"wear":
			purchase_item(armor_id(i,Outfit.piece(i,arm_level)),Outfit.PRICE[i][arm_level])
			return
		"fix":
			amount=Outfit.repair_price(i,part)
			if amount==0:return
			if coins>=amount:part[1]=Outfit.HP[i][part[0]]
		"stockaid":
			if index not in [0,1]:return
			purchase_stack(index+8,1,Outfit.COST[index])
			return
		_:return
	if coins<amount:tell("还差 "+money(amount-coins)+" 蛙币");return
	coins-=amount
	sfx.play("coin")
	save_profile()
	tell(("已补充"+Outfit.MED[index] if action=="stockaid" else ("耐久已恢复" if action=="fix" else "已穿戴"+Outfit.LABEL[i]))+"   "+("− " if amount>=0 else "+ ")+money(abs(amount)),1.8)

# The legacy item numbers and durability variants are immutable save/network IDs.
func make_catalog():
	var catalog=Outfit.catalog(BASE_ITEMS)
	for i in 6:catalog.append(["%d级%s胸挂"%[i+1,Outfit.NAMES[i+1]],RIG_COST[i]*4/5,2,2,mini(i,4)])
	for i in 6:catalog.append([KITS[i].trim_suffix("套装")+"背包",PRICES[i]*4/5,2,3,mini(i,4)])
	catalog.append(["1级通用弹",0,1,1,0])
	catalog.append(["水滴手枪弹",0,1,1,0])
	for bore in BORE:
		for lv in range(2,7):catalog.append(["%d级 · %s"%[lv,bore],0,1,1,mini(lv-1,4)])
	for label in preload("res://tactics.gd").NAMES+Outfit.MED+PLUS_NAMES:
		catalog.append([label,0,1,1,1])
	return catalog

func storage(i):
	return stash if i==0 else stores[i]

func storage_size(i):
	if i==0:return depot_size()
	return BOX_SIZE[maxi(0,box_level[i]-1)]

func category(id):
	if id>=SUPPLY:return 1 if id>=SUPPLY+6 else 0
	if id>=AMMO:return 2
	if id>=RIG:return 0
	if is_armor(id):return 3
	if item_gun(id)>=0:return 4
	return 5

func accepts(i,id):
	return i==0 or (i in range(1,6) and box_level[i]>0 and category(id)==i)

func box_cost():
	return BOX_PRICE[mini(3,box_level[depot])]

func buy_box():
	if screen!="base" or depot not in range(1,6) or box_level[depot]>=4:return
	if coins<box_cost():tell("还差 "+money(box_cost()-coins)+" 蛙币");return
	coins-=box_cost()
	box_level[depot]+=1
	import_pending()
	save_profile()
	tell(BOX_NAMES[depot]+"已扩至 %d 格"%capacity(storage_size(depot)))
	sfx.play("coin")

func restore_depots(d,version):
	var levels=d.get("box_level",[])
	var rows=d.get("stores",[])
	if levels is Array and rows is Array and levels.size()==6 and rows.size()==5:
		for i in range(1,6):
			box_level[i]=clampi(int(levels[i]),0,4)
			if not rows[i-1] is Array:continue
			for row in rows[i-1]:
				if not row is Array or row.size() not in [5,6]:continue
				var id=int(row[0])
				if id<0 or id>=ITEMS.size():continue
				var o=new_item(id)
				var rect=Rect2i(int(row[1]),int(row[2]),int(row[3]),int(row[4]))
				if accepts(i,id) and rect.size in [Vector2i(o.w,o.h),Vector2i(o.h,o.w)] and Grid.fits(rect,storage_size(i),stores[i]):
					Grid.apply_rect(o,rect)
					if row.size()==6 and row[5]==true:o.locked=true
					stores[i].append(o)
				else:deposit(id)
	if version<4:
		# Previously owned spare guns become physical items exactly once.
		for j in range(1,PRIMARY):
			if unlocked[j] and j!=gun_id:
				deposit(gun_item(j))
				unlocked[j]=false
	rig=clampi(int(d.get("rig",maxi(1,rig_used()-1))),1,6)

func round_id(lv=-1):
	if lv<0:lv=grade
	return AMMO if lv==1 else AMMO+2+CAL[gun_id]*5+lv-2

func round_grade(id):
	return 1 if id<=AMMO+1 else 2+(id-AMMO-2)%5

func supply_id(i,lv=-1):
	if i==0:return round_id(lv)
	return AMMO+1 if i==1 else SUPPLY+i-2

func rig_used():
	var used=0
	for i in [0,1,8,9,10,11,12]:
		if carried(i)>0:used+=1
	return used

func ammo_stock_key(id):
	return "%d_%d"%[floori((id-AMMO-2)/5.),round_grade(id)]

func round_total(id):
	if id==AMMO:return reserve
	if id==AMMO+1:return side_stock
	return stock.get(ammo_stock_key(id),0)

func stack_count(id):
	if id<SUPPLY:
		var loaded=side_limit if id==AMMO+1 else (load_limit if id==round_id() else 0)
		return maxi(0,round_total(id)-loaded)
	return parked[id-SUPPLY]

func restore_prices(data):
	var saved=data.get("ammo_resale",{})
	ammo_resale.clear()
	for id in range(AMMO,SUPPLY):
		if id==AMMO+1:continue
		var n=round_total(id)
		if n==0:continue
		var key=str(id)
		var prior=saved.get(key,null) if saved is Dictionary else null
		var fallback=ammo_cost(n,round_grade(id))*4/5
		ammo_resale[key]=clampi(int(prior),0,120*n*FACTOR[round_grade(id)-1]) if prior is int or prior is float else fallback

func round_value(id):
	if ammo_resale.has(str(id)):return ammo_resale[str(id)]
	return ammo_cost(round_total(id),round_grade(id))*4/5

func fractional_value(amount,count,n):
	if n<=0 or count<=0:return 0
	if n>=count:return amount
	# Keep fractional leftovers in the remaining pool, including on split sales.
	return (amount/count)*n+floori(float(amount%count)*n/count)

func sale_value(id,n=-1):
	if id<AMMO:return ITEMS[id][1]
	if n<0:n=stack_count(id)
	if id==AMMO+1:return n*120
	if id>=SUPPLY:return n*(unit_cost(id-SUPPLY+2)*4/5)
	return fractional_value(round_value(id),round_total(id),n)

func debit_stack(id,n):
	if id>=SUPPLY:
		parked[id-SUPPLY]-=n
	elif id==AMMO+1:side_stock-=n
	else:
		ammo_resale[str(id)]=round_value(id)-sale_value(id,n)
		if id==AMMO:reserve-=n
		else:stock[ammo_stock_key(id)]=round_total(id)-n

func issue_rounds(n):
	issued_count=n
	issued_value=sale_value(round_id(),n)
	debit_stack(round_id(),n)

func return_rounds(n):
	var id=round_id()
	ammo_resale[str(id)]=round_value(id)+fractional_value(issued_value,issued_count,n)
	credit_ammo(n)
	issued_count=0
	issued_value=0

func sync_stacks():
	# The grid only holds a stack's position. Amounts are never duplicated in save data.
	var found={}
	for i in 7:
		var pool=storage(i) if i<6 else pending
		for j in range(pool.size()-1,-1,-1):
			var id=pool[j].id if i<6 else pool[j]
			if id<AMMO:continue
			if found.has(id) or stack_count(id)<=0:pool.remove_at(j)
			else:found[id]=true
	for id in range(AMMO,ITEMS.size()):
		if stack_count(id)>0 and not found.has(id):deposit(id)

func stock_target(id):
	var i=category(id)
	if i>0 and accepts(i,id) and Grid.spot(new_item(id),stores[i],storage_size(i)).has_area():return i
	return 0

func purchase_item(id,price):
	if screen!="base" or price<=0:return false
	if coins<price:tell("还差 "+money(price-coins)+" 蛙币");return false
	var dest=stock_target(id)
	if not put(storage(dest),id,storage_size(dest)):
		tell("仓库空间不足，请先整理或扩容")
		return false
	coins-=price
	sfx.play("coin")
	save_profile()
	tell(ITEMS[id][0]+" 已放入"+BOX_NAMES[dest])
	return true

func purchase_stack(i,n,cost,lv=-1):
	if screen!="base" or n<=0 or cost<=0:return false
	if coins<cost:tell("还差 "+money(cost-coins)+" 蛙币");return false
	if lv<0:lv=grade
	if i==0 and not allows_ammo(difficulty,lv):tell(ammo_rule(difficulty));return false
	var id=supply_id(i,lv)
	if stack_count(id)==0:
		var dest=stock_target(id)
		if not put(storage(dest),id,storage_size(dest)):
			tell("仓库空间不足，请先整理或扩容")
			return false
	if i==0:
		ammo_resale[str(id)]=round_value(id)+cost*4/5
		if lv==1:reserve+=n
		else:stock[ammo_key(lv)]=available_ammo(lv)+n
	elif i==1:side_stock+=n
	else:parked[i-2]+=n
	coins-=cost
	save_profile()
	sfx.play("coin")
	tell(ITEMS[id][0]+" × %d 已入库，可在出发配装中装入"%n)
	return true

func move_to_store(target):
	if screen!="base" or tab not in ["prep","stock"] or select_bin!="stash" or depot==target:return
	var pool=storage(depot)
	var idx=Grid.find_uid(pool,select_uid)
	if idx<0:return
	var id=pool[idx].id
	if not accepts(target,id):tell("该箱未购买或物品类型不符");return
	if not Grid.quick(pool,storage(target),storage_size(target),select_uid):
		tell("目标仓库空间不足");return
	clear_selection()
	if depot==0:import_pending()
	save_profile()
	tell("已移入"+BOX_NAMES[target])
