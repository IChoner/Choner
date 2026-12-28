extends RefCounted
# A piece is [grade, remaining points]. Worn pieces are separate from valuables.
const LABEL=["头盔","护甲"]
const NAMES=["未穿戴","薄荷","海蓝","极光","暮紫","琥珀","赤曜"]
const COL=["8ca7aa","75d6b1","69c9f5","6b91fe","b490fa","ffbb4c","ff725d"]
const PRICE=[[0,12000,26000,48000,88000,155000,245000],[0,21000,45000,86000,156000,276000,450000]]
const HP=[[0,1,2,3,4,5,6],[0,2,4,6,8,10,12]]
const MED=["急救包","维修包"]
const COST=[16000,26000]
const TIME=[2.7,3.2]
# Appended after the original catalog. Never reorder: these IDs are saved and sent over LAN.
static func catalog(base):
	var items=base.duplicate()
	for slot in 2:
		for lv in range(1,7):
			for hp in HP[slot][lv]+1:
				var title="%d级%s%s"%[lv,NAMES[lv],LABEL[slot]]
				items.append([title,PRICE[slot][lv]*4/5,2,2+slot,mini(4,lv-1),slot,lv,hp])
	return items

static func empty():
	return [[0,0],[0,0]]

static func piece(slot,lv):
	return [lv,HP[slot][lv]]

static func restore(rows):
	var pair=empty()
	if rows is Array and rows.size()==2:
		for i in 2:
			var r=rows[i]
			if not r is Array or r.size()!=2:continue
			if not (r[0] is float or r[0] is int) or not (r[1] is float or r[1] is int):continue
			var lv=clampi(int(r[0]),0,6)
			pair[i]=[lv,clampi(int(r[1]),0,HP[i][lv])]
	return pair

static func absorb(gear,damage,grade=1):
	if grade>1 and grade>=gear[0]:
		gear[1]=maxi(0,gear[1]-1)
		return 0
	# A direct hit always costs at least one shield segment.
	var amount=mini(gear[1],mini(maxi(0,damage-1),2 if gear[0]>=4 else 1))
	gear[1]-=amount
	return amount

static func repair_price(i,gear):
	var lv=gear[0]
	if not lv:return 0
	return ceili(float(HP[i][lv]-gear[1])/HP[i][lv]*PRICE[i][lv]*.38/100.)*100

static func credit(i,gear):
	var lv=gear[0]
	if not lv:return 0
	return floori(.35*PRICE[i][lv]*gear[1]/HP[i][lv]/100.)*100

static func available(c,kit):
	if not c.has("spares"):return false
	var s=c.spares
	return s.get("gun",-1)>=0 or s.pair[0][0]>0 or s.pair[1][0]>0 or s.pack>0 or s.get("rig",1)>1 or s.aid[0]+s.aid[1]>0

static func generate(rank,elite,chief):
	var lv=clampi(rank,0,6)
	if elite:lv=6 if chief else 4
	return [piece(0,maxi(0,lv-1) if not elite else lv),piece(1,lv)]
