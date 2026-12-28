extends RefCounted

# Slots 0–2 are manual. Slot 3 records the actual kit before ammunition is issued.
var slots=[{},{},{},{}]
var selected=0
var preview={}
var history=[]
var starting_coins=0

func capture(g,label):
	var amounts=[]
	for i in 13:amounts.append(g.carried(i))
	return {"label":label,"gear":[g.gun_id,g.armor[0][0],g.armor[1][0],g.kit,g.rig],"grade":g.grade,"qty":amounts}

func restore(g,data):
	var rows=data.get("loadouts",[])
	if rows is Array:
		for i in mini(rows.size(),4):
			var p=rows[i]
			if not p is Dictionary or not p.get("gear") is Array or not p.get("qty") is Array:continue
			if p.gear.size()!=5 or p.qty.size()!=13:continue
			var limits=[g.PRIMARY-1,6,6,5,6,6]
			var values=p.gear+[p.get("grade")]+p.qty
			var ok=true
			for j in values.size():
				var v=values[j]
				if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or v<0 or v>(limits[j] if j<6 else 999999999) or v!=int(v):
					ok=false
					break
				values[j]=int(v)
			if not ok or values[4]==0 or values[5]==0:continue
			slots[i]={"label":str(p.get("label","方案")).left(10),"gear":values.slice(0,5),"grade":values[5],"qty":values.slice(6)}
	var records=data.get("raid_history",[])
	if records is Array:
		for row in records.slice(0,10):
			if row is Array and row.size()==8 and row.all(func(v):return v is String and v.length()<=48):history.append(row)

func item(g,i,v):
	if i==0:return g.gun_item(v)
	if i<3:return g.armor_id(i-1,g.Outfit.piece(i-1,v))
	return g.PACK+v if i==3 else g.RIG+v-1

func price(g,i,v):
	if i==0:return g.GUNS[v][1]
	if i<3:return g.Outfit.PRICE[i-1][v]
	return g.PRICES[v] if i==3 else g.RIG_COST[v-1]

func reason(g,p):
	if not g.allows(g.difficulty,p.gear[0]):return "主枪限用地图  ·  "+g.allowed_maps(p.gear[0])
	if not g.allows_ammo(g.difficulty,p.grade):return g.ammo_rule(g.difficulty)
	var used=0
	for i in [0,1,8,9,10,11,12]:
		if p.qty[i]:used+=1
	if used>p.gear[4]+1:return "胸挂容量不足，请调整后重新保存"
	return ""

func store_back(g,pools,id):
	var d=g.category(id)
	if d and g.accepts(d,id) and g.put(pools[d],id,g.storage_size(d)):return true
	return g.put(pools[0],id,g.depot_size())

# Simulate removal and returns on copies. Never save or change money during preview.
func quote(g,p):
	var bill={"total":0,"lines":[],"costs":[],"reason":reason(g,p),"pools":[],"needs":[],"sources":[]}
	if not bill.reason.is_empty():return bill
	var before=capture(g,"")
	var back=[]
	for d in 6:bill.pools.append(g.storage(d).duplicate(true))
	for i in 5:
		var v=p.gear[i]
		var old=before.gear[i]
		var id=item(g,i,v)
		var cost=0
		var source="已装配"
		var part=[0,0]
		if old==v:
			if i in [1,2]:part=g.armor[i-1]
		else:
			if price(g,i,old)>0:
				back.append(g.armor_id(i-1,g.armor[i-1]) if i in [1,2] else item(g,i,old))
			source="基础配置"
			if price(g,i,v)>0:
				var best=-1
				var bin=-1
				var pos=-1
				for d in [g.category(id),0]:
					for j in bill.pools[d].size():
						var o=bill.pools[d][j]
						if o.get("locked",false):continue
						var hp=0
						if i in [1,2]:
							if not g.is_armor(o.id):continue
							var r=g.ITEMS[o.id]
							if r[5]!=i-1 or r[6]!=v:continue
							hp=r[7]
						elif o.id!=id:continue
						if hp>best:
							best=hp
							bin=d
							pos=j
					if g.category(id)==0:break
				if bin<0:
					cost=price(g,i,v)
					source="采购"
				else:
					bill.pools[bin].remove_at(pos)
					source=g.BOX_NAMES[bin]
					if i in [1,2]:part=[v,best]
		if part[0]:
			cost=g.Outfit.repair_price(i-1,part)
			if cost:source+=" · 维修"
		bill.total+=cost
		bill.sources.append(source)
		bill.costs.append(cost)
	var ammo_id=g.AMMO if p.grade==1 else g.AMMO+2+g.CAL[p.gear[0]]*5+p.grade-2
	bill.ammo_id=ammo_id
	var counts={}
	for id in range(g.AMMO,g.ITEMS.size()):counts[id]=g.stack_count(id)
	counts[g.round_id()]=g.round_total(g.round_id())
	for i in 13:
		var id=ammo_id if i==0 else g.supply_id(i)
		var have=g.round_total(id) if i==0 else g.total_stock(i)
		var missing=maxi(0,p.qty[i]-have)
		counts[id]=maxi(0,have-p.qty[i])
		bill.needs.append(missing)
		var cost=g.ammo_cost(missing,p.grade) if i==0 else missing*g.unit_cost(i)
		bill.total+=cost
		if p.qty[i]>0:bill.lines.append([id,p.qty[i],missing,cost])
	# Free consumed stacks before placing swapped gear. Pending items stay pending.
	var seen={}
	for pool in bill.pools:
		for j in range(pool.size()-1,-1,-1):
			var id=pool[j].id
			if id<g.AMMO:continue
			if counts[id]==0:pool.remove_at(j)
			else:seen[id]=true
	for id in counts:
		if counts[id]>0 and not seen.has(id) and not g.pending.has(id):back.append(id)
	for id in back:
		if not store_back(g,bill.pools,id):
			bill.reason="仓库放不下换回的物资，请先整理"
			break
	if bill.total>g.coins:bill.reason="还差 "+g.money(bill.total-g.coins)+" 蛙币"
	return bill

func apply_plan(g):
	if g.screen!="base" or g.overlay!="plans" or slots[selected].is_empty():return
	var p=slots[selected]
	var b=quote(g,p)
	if b.reason!="" or preview.get("total",-1)!=b.total or preview.get("needs")!=b.needs or preview.get("sources")!=b.sources or preview.get("costs")!=b.costs:
		preview=b
		g.tell(b.reason if b.reason!="" else "库存已变化，请重新核对")
		return
	for d in 6:g.storage(d).assign(b.pools[d])
	g.unlocked[g.gun_id]=false
	g.unlocked[0]=true
	g.gun_id=p.gear[0]
	g.gun_focus=g.gun_id
	g.unlocked[g.gun_id]=true
	for i in 2:g.armor[i]=g.Outfit.piece(i,p.gear[i+1])
	g.kit=p.gear[3]
	g.dims=g.DIMS[g.kit]
	g.rig=p.gear[4]
	g.grade=p.grade
	var n=b.needs[0]
	if n:
		g.ammo_resale[str(b.ammo_id)]=g.round_value(b.ammo_id)+g.ammo_cost(n,g.grade)*4/5
		g.credit_ammo(n)
	g.load_limit=p.qty[0]
	g.side_stock+=b.needs[1]
	g.side_limit=p.qty[1]
	for i in range(2,13):
		g.parked[i-2]=g.total_stock(i)+b.needs[i]-p.qty[i]
		g.supply_pool(i)[g.pool_index(i)]=p.qty[i]
	g.coins-=b.total
	g.clear_selection()
	g.sync_stacks()
	g.import_pending()
	g.save_profile()
	g.panel("")
	g.sfx.play("pick")
	g.tell("配装完成  ·  支出 "+g.money(b.total)+" 蛙币" if b.total else "已使用库存完成配装")

func record(g,win):
	var p=slots[3]
	if p.is_empty():return
	# Estimate replacement cost at current store prices, excluding free supplies.
	var after=capture(g,"")
	var loss=0
	for i in 5:
		if p.gear[i]!=after.gear[i]:loss+=price(g,i,p.gear[i])
	for i in 13:
		var n=maxi(0,p.qty[i]-after.qty[i])
		loss+=g.ammo_cost(n,p.grade) if i==0 else g.unit_cost(i)*n
	var total=g.final_money+g.coins-starting_coins-loss
	var accuracy=("%d%%"%roundi(100.*g.raid_hits/g.raid_shots)) if g.raid_shots else "—"
	var best=g.ITEMS[g.reward[0]][0] if g.reward.size() else "—"
	history.push_front([g.MAP_NAMES[g.map_id]+" · "+g.LEVELS[g.difficulty],"撤离" if win else "失败",g.mmss(g.last_recap),str(g.kills),accuracy,str(g.raid_harm),best,("+" if total>0 else "")+g.money(total)])
	history.resize(mini(history.size(),10))
