extends "res://session.gd"

# All live containers share the same ticket type and the same placement functions.
var pointer=Vector2(800,450)
var search=null
var search_t=0.0
var player
var gold_taken=false
var drag={}
var collect_all=false
var result_protected=0
var last_loot=-1

func bin_data(key):
	match key:
		"stash":return storage(depot)
		"bag":return bag
		"safe":return safe_box
		"loot":
			if search!=null:return search.items
	return []

func bin_bounds(key):
	match key:
		"stash":return storage_size(depot)
		"bag":return dims
		"safe":return safe_size()
		"loot":
			if search!=null:return search.bounds
	return Vector2i.ZERO

func in_grid():
	return (screen=="base" and tab in ["stock","prep"] and overlay=="") or (screen=="field" and overlay in ["bag","loot"])

func current_object():
	if select_uid<0:return null
	var arr=bin_data(select_bin)
	var idx=Grid.find_uid(arr,select_uid)
	return arr[idx] if idx>=0 else null

func cancel_drag():
	drag={}
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func scan_duration(id):
	# An expensive find gets a little more suspense, with a hard upper bound.
	return .41+1.63*log(1.+ITEMS[id][1]/5500.)/log(1.+ITEMS[HEART][1]/5500.)

# Scan one ticket at a time, independent of array changes caused by looting.
# Keep a partially scanned ticket when reopening, then continue in reading order.
func scan_target():
	if search==null:return null
	var next=null
	for o in search.items:
		if o.scan<0:continue
		if o.scan>0:return o
		if next==null or o.y<next.y or (o.y==next.y and o.x<next.x):next=o
	return next

func todo():
	if search==null:return 0
	var n=0
	for o in search.items:
		if o.scan>=0:n+=1
	return n

func record_find(o):
	if o.seen:return
	o.seen=true
	last_loot=o.id


func changed(src,dst,item,back=null):
	if src=="loot":record_find(item)
	if dst=="loot" and back!=null:record_find(back)
	if search!=null:
		search.used=search.items.is_empty() and not Outfit.available(search,kit)
		search.model.visible=search.kind not in ["bag","vault"] or not search.used
		search.known=todo()==0
		if search.kind=="vault":gold_taken=search.used
	if src=="safe" or dst=="safe":
		save_profile(true)
	elif src=="stash":
		save_profile()
	select_bin=dst
	select_uid=item.uid
	if src!=dst:
		sfx.play("pick",0.6)
	else:
		sfx.play("click",0.44)

func rotate_item():
	if not drag.is_empty():
		if drag.obj.w!=drag.obj.h:
			drag.turned=not drag.turned
			drag.moved=true
			drag.grab=Vector2i(drag.grab.y,drag.grab.x)
		return
	var obj=current_object()
	if obj==null:
		tell("先选中一件物品",1.4)
		return
	if obj.w==obj.h:
		tell("方形物品无需旋转",1.1)
		return
	if Grid.rotate(bin_data(select_bin),bin_bounds(select_bin),select_uid):
		changed(select_bin,select_bin,obj)
	else:tell("这里转不开，拖到空位时按 "+bind_name("rotate")+" 旋转",1.8)

func quick_move(src,uid,to_bin=""):
	var dst=to_bin
	if dst=="":dst="safe" if src=="bag" else "bag"
	if src=="stash" or dst==src or bin_bounds(dst)==Vector2i.ZERO:return false
	var from=bin_data(src)
	var k=Grid.find_uid(from,uid)
	if k<0:return false
	var obj=from[k]
	if not Grid.quick(from,bin_data(dst),bin_bounds(dst),uid):
		tell({"safe":"保险箱","bag":"背包","loot":"容器"}[dst]+"没有足够的连续空格",1.5)
		return false
	changed(src,dst,obj)
	if dst=="safe":tell("已放入保险箱  ·  未撤离也能保留",1.4)
	return true

func take_contents():
	if search==null or not drag.is_empty():return
	if search.items.is_empty():
		collect_all=false
		return
	if todo()>0:
		collect_all=true
		return
	collect_all=false
	var list=search.items.duplicate()
	list.sort_custom(func(a,b):return ITEMS[a.id][1]>ITEMS[b.id][1])
	var actual=[]
	for o in list:
		if Grid.quick(search.items,bag,dims,o.uid):
			record_find(o)
			actual.append(o.id)
	if actual.is_empty():
		tell("背包放不下了  ·  拖到保险箱或整理空格",1.8)
		return
	search.used=search.items.is_empty() and not Outfit.available(search,kit)
	search.model.visible=search.kind not in ["bag","vault"] or not search.used
	if search.kind=="vault":gold_taken=search.used
	clear_selection()
	sfx.play("pick")
	var more=("  ·  另有装备" if Outfit.available(search,kit) else "") if search.items.is_empty() else "  ·  余 %d 件未装下"%search.items.size()
	tell("收入背包  %d 件     +%s"%[actual.size(),money(worth(actual))]+more,2,ITEMS[actual[0]][4])

# Repack on copies first. A fragmented case may benefit from a full repack,
# but never displace its existing contents when only some new items will fit.
func distribute_stash():
	var moved={}
	for d in range(1,6):
		if box_level[d]==0:continue
		var candidates=[]
		for o in stash:
			if category(o.id)==d:candidates.append(o)
		if candidates.is_empty():continue
		var bounds=storage_size(d)
		var pool=stores[d]
		var combined=pool.duplicate()
		combined.append_array(candidates)
		if Grid.size_of(combined)<=capacity(bounds) and Grid.arrange(combined,bounds):
			pool.assign(combined)
			for o in candidates:moved[o.uid]=true
		else:
			Grid.arrange(pool,bounds)
			candidates.sort_custom(func(a,b):return a.w*a.h>b.w*b.h)
			for o in candidates:
				if Grid.auto_place(o.duplicate(),pool,bounds):moved[o.uid]=true
	if not moved.is_empty():
		stash=stash.filter(func(o):return not moved.has(o.uid))
	return moved.size()

func tidy_bin(key):
	var by_value=key=="stash" and value_sort
	value_sort=false
	if key=="stash" and depot==0 and not by_value:
		var moved=distribute_stash()
		Grid.arrange(stash,depot_size())
		var waiting=pending.size()
		import_pending()
		clear_selection()
		save_profile()
		tell("已分箱 %d 件  ·  待入库转入 %d 件  ·  主仓剩余 %d 格"%[moved,waiting-pending.size(),capacity(depot_size())-slots(stash)],2.3)
		return
	if not bin_data(key).is_empty() and not Grid.arrange(bin_data(key),bin_bounds(key),ITEMS if by_value else []):
		tell("暂时无法排得更紧，已保留原布局",1.8)
		return
	if key=="stash" and depot==0:import_pending()
	clear_selection()
	if key!="bag":save_profile(screen=="field")
	tell({"bag":"背包","safe":"保险箱","stash":"仓库"}.get(key,"")+"已整理",1.1)

func grab_grid(ev):
	if not in_grid():return false
	if not ev.pressed:
		if ev.button_index==MOUSE_BUTTON_LEFT and not drag.is_empty():
			release_grid()
			return true
		return false
	if ev.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return false
	if not drag.is_empty():
		if ev.button_index==MOUSE_BUTTON_RIGHT:cancel_drag()
		return true
	var key=ui.grid_under(pointer)
	if key=="":return false
	var cell=ui.cell_at(key,pointer)
	var obj=ui.item_under(key,cell)
	collect_all=false
	if obj==null:
		clear_selection()
		return true
	if obj.scan>=0:
		tell("还在搜索中…" if is_same(obj,scan_target()) else "等待前一件搜完",.8)
		return true
	select_bin=key
	select_uid=obj.uid
	if key=="stash" and ev.button_index==MOUSE_BUTTON_RIGHT:
		call("panel","item_menu")
	elif key=="stash" and ev.shift_pressed:
		quick_store()
	elif key=="stash" and ev.double_click:
		call("act","use_stored")
	elif key!="stash" and (ev.button_index==MOUSE_BUTTON_RIGHT or ev.double_click):
		quick_move(key,obj.uid,"loot" if key=="bag" and search!=null and ev.double_click else "")
	elif ev.button_index==MOUSE_BUTTON_LEFT:
		drag={"origin":pointer,"src":key,"obj":obj,"turned":false,"moved":false,"grab":cell-Vector2i(obj.x,obj.y)}
	return true

func track_grid():
	if not drag.is_empty() and pointer.distance_squared_to(drag.origin)>25:
		drag.moved=true
		Input.set_default_cursor_shape(Input.CURSOR_DRAG)

func preview_grid():
	if drag.is_empty() or not drag.moved:return {}
	var dst=ui.grid_under(pointer)
	var o=drag.obj
	var wh=Vector2i(o.h,o.w) if drag.turned else Vector2i(o.w,o.h)
	var info={"dst":dst,"wh":wh,"turned":drag.turned,"plan":{},"cell":Vector2i.ZERO}
	if dst=="" or not in_grid():return info
	var cursor=ui.cell_at(dst,pointer)
	var src_items=bin_data(drag.src)
	var dst_items=bin_data(dst)
	var from_size=bin_bounds(drag.src)
	var to_size=bin_bounds(dst)
	info.cell=cursor-drag.grab
	info.plan=Grid.proposal(src_items,dst_items,from_size,to_size,o.uid,info.cell,drag.turned)
	# An intentional swap stays under the pointer. Prefer a free fit to a side collision.
	if not info.plan.is_empty() and (info.plan.other<0 or info.plan.has("group") or Grid.rect(dst_items[info.plan.other]).has_point(cursor)):return info
	if wh.x==wh.y:return info
	var best=100
	for turn in [true,false]:
		var size=Vector2i(wh.y,wh.x) if turn else wh
		var grab=Vector2i(drag.grab.y,drag.grab.x) if turn else drag.grab
		for y in size.y:
			for x in size.x:
				var offset=Vector2i(x,y)
				var cost=offset.distance_squared_to(grab)*2+(0 if turn else 1)
				if cost>=best:continue
				var trial=Grid.proposal(src_items,dst_items,from_size,to_size,o.uid,cursor-offset,drag.turned!=turn)
				if trial.is_empty():continue
				if trial.other>=0:
					if not turn or offset!=grab or (not trial.has("group") and not Grid.rect(dst_items[trial.other]).has_point(cursor)):continue
					return {"dst":dst,"wh":size,"plan":trial,"turned":not drag.turned,"cell":cursor-offset}
				best=cost
				info={"dst":dst,"wh":size,"plan":trial,"turned":drag.turned!=turn,"cell":cursor-offset}
	return info

func discarding():
	return not drag.is_empty() and drag.moved and drag.src=="bag" and pointer.x>=1548 and pointer.y>=0 and pointer.y<=900

func release_grid():
	track_grid()
	if drag.src=="stash" and drag.moved:
		var target=ui.at(pointer)
		if target.begins_with("qty:") and drag.obj.id>=AMMO:
			var supply_slot=drag.obj.id-SUPPLY+2 if drag.obj.id>=SUPPLY else int(drag.obj.id==AMMO+1)
			cancel_drag()
			if int(target.get_slice(":",1))==supply_slot:call("act","use_stored")
			else:tell("请放至对应的物资位")
			return
		if target.begins_with("depot:") or target.begins_with("slot:"):
			cancel_drag()
			if target.begins_with("depot:"):move_to_store(int(target.get_slice(":",1)))
			elif current_object()!=null and equipment_slot(current_object().id)==int(target.get_slice(":",1)):call("act","use_stored")
			else:tell("请拖到对应装备栏")
			return
	if discarding():
		var item=drag.obj
		cancel_drag()
		if Grid.find_uid(bag,item.uid)>=0:
			select_bin="bag"
			select_uid=item.uid
			call("act","drop")
		return
	var plan=preview_grid()
	if not plan.is_empty():
		if plan.plan.is_empty():
			tell("这里放不下，已回到原位",1.25)
		else:
			var to=bin_data(plan.dst)
			var back=to[plan.plan.other] if plan.plan.other>=0 else null
			if Grid.execute(bin_data(drag.src),to,plan.plan):
				if plan.dst=="loot" and plan.plan.has("group"):
					for pair in plan.plan.group:record_find(pair[0])
				changed(drag.src,plan.dst,drag.obj,back)
				if plan.dst=="safe" and drag.src!="safe":tell("已保险  ·  退场时也能带回",1.25)
	cancel_drag()

func trade(a):
	var price=0
	var msg=""
	var sound="coin"
	match a:
		"buy":
			purchase_item(PACK+shop_focus,PRICES[shop_focus])
			return
		"buygun":
			purchase_item(gun_item(gun_focus),GUNS[gun_focus][1])
			return
		"expand":
			if not depot_done():
				tell("先完成仓库扩容任务")
				return
			price=STORAGE_PRICES[store_level]
			if coins>=price:
				store_level+=1
				import_pending()
				msg="仓库已扩至 %d 格"%capacity(depot_size())
		"expandsafe":
			if safe_level>=SAFE_PRICES.size():return
			price=SAFE_PRICES[safe_level]
			if coins>=price:
				safe_level+=1
				msg="保险箱已扩至 %d 格"%capacity(safe_size())
		"keep":
			var obj=current_object()
			if select_bin!="stash" or obj==null or depot!=0:return
			var id=obj.id
			if obj.get("locked",false):tell("请先解锁藏品");return
			if ITEMS[id][4]!=5 or museum[id]>0:return
			museum[id]=1
			sound="rare"
			msg="已入藏  ·  "+ITEMS[id][0]
			stash.remove_at(Grid.find_uid(stash,obj.uid))
			clear_selection()
			import_pending()
		"claim":
			var n=pending.size()
			import_pending()
			msg="已转入 %d 件"%(n-pending.size()) if n!=pending.size() else "还没有合适的空位，试试整理或扩容"
			sound="pick"
		_:return
	if coins<price:
		tell("还缺 "+money(price-coins)+" 蛙币，可在仓库出售藏品",2.4)
		return
	coins-=price
	sfx.play(sound)
	tell(msg,1.7)
	save_profile()

func recover_slot(index):
	if overlay!="loot" or search==null or not search.known or not drag.is_empty() or not Outfit.available(search,kit):return false
	var s=search.spares
	if index in [0,1]:
		if s.pair[index][0]==0:return false
		var old=armor[index]
		armor[index]=s.pair[index]
		s.pair[index]=old
		tell("已换上 %d 级 %s"%[armor[index][0],Outfit.LABEL[index]])
	elif index in [6,7]:
		var slot=index-6
		var id=armor_id(slot,s.pair[slot])
		if id<0:return false
		if not put(bag,id,dims):
			tell("背包空间不足，需要 2 × %d 格"%ITEMS[id][3])
			return false
		s.pair[slot]=[0,0]
		tell("已缴获 "+ITEMS[id][0]+"  ·  "+durability(id))
	elif index==5:
		if s.get("gun",-1)<0:return false
		var id=gun_item(s.gun)
		if not put(bag,id,dims):
			tell("背包空间不足，需要 %d × %d 格"%[ITEMS[id][2],ITEMS[id][3]])
			return false
		s.gun=-1
		tell("已装入背包  ·  "+ITEMS[id][0]+"，撤离后可装备",2.)
	elif index in [8,9]:
		var pack_item=index==8
		var level=s.pack if pack_item else s.get("rig",1)-1
		if level<=0:return false
		var id=(PACK if pack_item else RIG)+level
		if not put(bag,id,dims):tell("背包空间不足");return false
		if pack_item:s.pack=0
		else:s.rig=1
		tell("已缴获 "+ITEMS[id][0])
	elif index==2:
		if s.pack<=kit:return false
		var prev=kit
		kit=s.pack
		s.pack=prev
		dims=DIMS[kit]
		tell("背包扩至 %d 格  ·  下局按新套装补给"%capacity(dims))
	elif index in [3,4]:
		var i=index-3
		if s.aid[i]<=0:return false
		aid[i]+=1
		s.aid[i]-=1
		tell("获得"+Outfit.MED[i])
	else:return false
	search.used=search.items.is_empty() and not Outfit.available(search,kit)
	if search.used:search.model.visible=false
	if not Outfit.available(search,kit):spares_view=false
	clear_selection()
	sfx.play("pick")
	save_profile(true)
	return true

func protect_best():
	if screen!="field" or overlay not in ["bag","loot"] or not drag.is_empty():return
	if bag.is_empty():tell("背包中没有物品",1.35);return
	var plan=Grid.protect_plan(bag,safe_box,safe_size(),ITEMS)
	if plan.is_empty():
		tell("保险箱没有合适的空格，已保留原布局",1.8)
		return
	var amount=0
	for pair in plan:
		var idx=Grid.find_uid(bag,pair[0])
		var obj=bag.pop_at(idx)
		Grid.apply_rect(obj,pair[1])
		obj.pop=.33
		safe_box.append(obj)
		amount+=ITEMS[obj.id][1]
	clear_selection()
	save_profile(true)
	sfx.play("pick",.8)
	tell("已保护 %d 件  ·  估值 %s 蛙币"%[plan.size(),money(amount)],2.)

# Tickets are selected by identity, independent of the item type, grid or position.
var sale_picks={}
var sale_focus=0
var sale_total=-1
var sale_single=false
var sale_from_pending=false
var sale_review_rows={}

func sale_start(single=false):
	sale_picks.clear()
	sale_review_rows.clear()
	sale_focus=0
	sale_total=-1
	sale_single=single
	sale_from_pending=false

func sale_count(id):
	return stack_count(id) if id>=AMMO else 1

func sale_toggle(uid):
	var pool=storage(depot)
	var at=Grid.find_uid(pool,uid)
	if at<0:return
	var id=pool[at].id
	if pool[at].get("locked",false):tell("物品已锁定");return
	if sale_picks.has(uid):
		sale_picks.erase(uid)
		sale_focus=0 if sale_picks.is_empty() else sale_picks.keys()[-1]
	elif sale_count(id)>0:
		sale_picks[uid]=[depot,id,sale_count(id)]
		sale_focus=uid

func sale_select_all():
	for o in storage(depot):
		if not o.get("locked",false) and not sale_picks.has(o.uid) and ITEMS[o.id][4]!=5:sale_toggle(o.uid)

func sale_summary():
	var coins_due=0
	var cells=0
	var red=0
	var bins={}
	for uid in sale_picks:
		var entry=sale_picks[uid]
		var id=entry[1]
		var n=entry[2]
		coins_due+=sale_value(id,n)
		if n==sale_count(id):cells+=ITEMS[id][2]*ITEMS[id][3]
		if ITEMS[id][4]==5:red+=1
		bins[entry[0]]=true
	return {"value":coins_due,"count":sale_picks.size(),"cells":cells,"red":red,"bins":bins.size()}

func review_sale():
	if sale_picks.is_empty():return
	sale_review_rows=sale_picks.duplicate(true)
	sale_total=sale_summary().value
	call("panel","sale_review")

func edit_sale_count():
	if not sale_picks.has(sale_focus):return
	var row=sale_picks[sale_focus]
	if row[1]<AMMO:return
	qty_input=str(row[2])
	qty_replace=true
	call("panel","sale_amount")

func sale_cancel():
	var back="overflow" if sale_from_pending else ""
	sale_start()
	call("panel",back)

func sell_batch():
	if screen!="base" or overlay!="sale_review" or sale_picks.is_empty():return
	# Validate the entire receipt before debiting even the first item.
	var valid=sale_review_rows==sale_picks and sale_total==sale_summary().value
	for uid in sale_picks:
		var row=sale_picks[uid]
		var d=row[0]
		var id=row[1]
		if row[2]<=0 or row[2]>sale_count(id):valid=false
		if d==-1:
			var idx=-uid-1
			if not sale_from_pending or idx<0 or idx>=pending.size() or pending[idx]!=id:valid=false
		else:
			var pool=storage(d)
			var idx=Grid.find_uid(pool,uid)
			if idx<0 or pool[idx].id!=id or pool[idx].get("locked",false):valid=false
	if not valid:
		sale_cancel()
		tell("库存有变化，请重新选择")
		return
	for uid in sale_picks:
		var row=sale_picks[uid]
		var d=row[0]
		var id=row[1]
		if id>=AMMO:debit_stack(id,row[2])
		if id<AMMO or stack_count(id)==0:
			if d==-1:pending.remove_at(-uid-1)
			else:
				var pool=storage(d)
				pool.remove_at(Grid.find_uid(pool,uid))
	coins+=sale_total
	var msg="已售出 %d 组   ·   +%s 蛙币"%[sale_picks.size(),money(sale_total)]
	clear_selection()
	import_pending()
	save_profile()
	if pending.is_empty():sale_from_pending=false
	sale_cancel()
	sfx.play("coin")
	tell(msg,2.)

func equip_armor():
	if not drag.is_empty() or not in_grid():return false
	if select_bin not in (["stash"] if screen=="base" else ["safe","bag"]):return false
	var obj=current_object()
	if obj==null or not is_armor(obj.id) or obj.get("locked",false):return false
	var row=ITEMS[obj.id]
	var slot=row[5]
	var old=armor_id(slot,armor[slot])
	if old>=0:
		# Same slot always has the same footprint. Keep the original grid rotation.
		obj.id=old
		obj.pop=.33
	else:
		var pool=bin_data(select_bin)
		pool.remove_at(Grid.find_uid(pool,obj.uid))
		if screen=="base" and depot==0:import_pending()
	armor[slot]=[row[6],row[7]]
	clear_selection()
	save_profile(screen=="field")
	tell("已穿戴 "+row[0]+("  ·  旧件已换回原格" if old>=0 else ""))
	return true

func stow_armor(slot):
	if slot not in [0,1] or not drag.is_empty():return false
	var base=screen=="base" and (tab=="prep" or (tab=="shop" and shop_mode==4)) and overlay==""
	if not base and not (screen=="field" and overlay=="bag"):return false
	var id=armor_id(slot,armor[slot])
	if id<0:return false
	var key="stash" if base else "bag"
	if not (put(stash,id,depot_size()) if base else put(bag,id,dims)):
		tell("空间不足，需要 2 × %d 格"%ITEMS[id][3])
		return false
	armor[slot]=[0,0]
	clear_selection()
	save_profile(not base)
	tell(ITEMS[id][0]+(" 已存入仓库" if base else " 已放入背包"))
	return true

func equipment_slot(id):
	if item_gun(id)>=0:return 0
	if is_armor(id):return 1+ITEMS[id][5]
	if id>=AMMO:return 5 if id<SUPPLY or id>=SUPPLY+6 else 6
	if id>=PACK:return 3
	if id>=RIG:return 4
	return -1

func wear_container(id):
	var pool=storage(depot)
	var idx=Grid.find_uid(pool,select_uid)
	if idx<0 or pool[idx].id!=id or id<RIG or id>=AMMO:return
	if pool[idx].get("locked",false):return
	var chest=id<PACK
	var level=id-RIG+1 if chest else id-PACK+1
	if chest and rig_used()>level+1:tell("请先卸下多余的胸挂物资");return
	var old=rig if chest else kit+1
	if old==level:tell("已穿戴相同等级");return
	if old==1:pool.remove_at(idx)
	else:pool[idx].id=(RIG if chest else PACK)+old-1
	if chest:rig=level
	else:
		kit=level-1
		dims=DIMS[kit]
	clear_selection()
	import_pending()
	save_profile()
	tell("已穿戴 "+ITEMS[id][0])

func unequip(slot):
	if screen!="base" or tab!="prep":return
	if slot in [1,2]:stow_armor(slot-1);return
	var id=-1
	if slot==0 and gun_id:id=gun_item(gun_id)
	elif slot==3 and kit:id=PACK+kit
	elif slot==4 and rig>1:
		if rig_used()>2:tell("请先卸下多余的胸挂物资");return
		id=RIG+rig-1
	if id<0:tell("基础装备始终可用");return
	var target=stock_target(id)
	if not put(storage(target),id,storage_size(target)):tell("仓库空间不足");return
	if slot==0:
		unlocked[gun_id]=false
		gun_id=0
		gun_focus=0
		if grade>1:grade=1;load_limit=0
	elif slot==3:
		kit=0
		dims=DIMS[kit]
	else:rig=1
	clear_selection()
	save_profile()
	tell("已存入"+BOX_NAMES[target])

func quick_store():
	var obj=current_object()
	if obj==null or select_bin!="stash":return
	var target=0 if depot else category(obj.id)
	if target==depot:tell("此物品仅可存放在主仓库");return
	if target and not box_level[target]:tell("请先购买"+BOX_NAMES[target]);return
	move_to_store(target)

func toggle_lock():
	var o=current_object()
	if not in_grid() or select_bin!="stash" or o==null:return
	o.locked=not o.get("locked",false)
	save_profile()
	tell(("已锁定本堆出售，仍可装入" if o.id>=AMMO else "已锁定，出售和配装将跳过此物品") if o.locked else "已解锁")
