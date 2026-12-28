extends RefCounted
# A placement is transactional. Nothing in the source array is changed until both
# rectangles have passed collision and boundary checks, including when swapping.
static var serial=0
static func ticket(id:int,w:int,h:int):
	serial+=1
	return {"id":id,"x":0,"y":0,"w":w,"h":h,"uid":serial,"seen":false,"scan":-1.0,"pop":0.0}
static func rect(o):
	return Rect2i(o.x,o.y,o.w,o.h)
static func size_of(items):
	var used=0
	for o in items:used+=o.w*o.h
	return used
static func find_uid(items,uid):
	for i in items.size():
		if items[i].uid==uid:return i
	return -1
static func contains(r:Rect2i,bounds):
	return r.size.x>0 and r.size.y>0 and Rect2i(Vector2i.ZERO,bounds).encloses(r)
static func fits(r:Rect2i,bounds,items,skip=-1,other=-1):
	if not contains(r,bounds):return false
	for i in items.size():
		if i==skip or i==other:continue
		if r.intersects(rect(items[i])):return false
	return true
static func apply_rect(o,r):
	o.x=r.position.x
	o.y=r.position.y
	o.w=r.size.x
	o.h=r.size.y
static func spot(o,items,bounds):
	if o.w*o.h+size_of(items)>bounds.x*bounds.y:return Rect2i()
	var s=Vector2i(o.w,o.h)
	for orientation in 2:
		for y in range(bounds.y-s.y+1):
			for x in range(bounds.x-s.x+1):
				var r=Rect2i(x,y,s.x,s.y)
				if fits(r,bounds,items):return r
		if s.x==s.y:break
		s=Vector2i(s.y,s.x)
	return Rect2i()
static func auto_place(o,items,bounds):
	var dest=spot(o,items,bounds)
	if not dest.has_area():return false
	apply_rect(o,dest)
	items.append(o)
	return true
static func proposal(src,dst,src_size,dst_size,uid,at:Vector2i,swap_axes:bool):
	var i=find_uid(src,uid)
	if i<0 or src[i].scan>=0:return {}
	var first=rect(src[i])
	var s=first.size
	if swap_axes:s=Vector2i(s.y,s.x)
	var target=Rect2i(at,s)
	if not contains(target,dst_size):return {}
	var same=is_same(src,dst)
	var j=-1
	var covered=[]
	for k in dst.size():
		if same and k==i:continue
		if target.intersects(rect(dst[k])):
			if dst[k].scan>=0:return {}
			covered.append(k)
			j=k
	if covered.size()>1:
		if same and target.intersects(first):return {}
		var area=0
		var group=[]
		for index in covered:
			var tile=rect(dst[index])
			if not target.encloses(tile):return {}
			area+=tile.get_area()
			var rel=tile.position-target.position
			var size=tile.size
			if swap_axes:
				rel=Vector2i(rel.y,target.size.x-rel.x-size.x)
				size=Vector2i(size.y,size.x)
			group.append([dst[index],Rect2i(first.position+rel,size)])
		if area!=target.get_area():return {}
		return {"index":i,"other":j,"same":same,"place":target,"group":group,"indices":covered}
	var back=Rect2i()
	if j>=0:
		var other=rect(dst[j])
		back=Rect2i(first.position,first.size if swap_axes and other==target else other.size)
		if same and back.intersects(target):return {}
		if not fits(back,src_size,src,i,j if same else -1):return {}
	return {"index":i,"other":j,"same":same,"place":target,"back":back}
static func execute(src,dst,plan):
	if plan.is_empty():return false
	var i=plan.index
	var j=plan.other
	var obj=src[i]
	apply_rect(obj,plan.place)
	if plan.has("group"):
		for pair in plan.group:apply_rect(pair[0],pair[1])
		if not plan.same:
			src.remove_at(i)
			for n in range(plan.indices.size()-1,-1,-1):dst.remove_at(plan.indices[n])
			for pair in plan.group:src.append(pair[0])
			dst.append(obj)
		return true
	if j>=0:
		var second=dst[j]
		apply_rect(second,plan.back)
		if not plan.same:
			src[i]=second
			dst[j]=obj
	elif not plan.same:
		src.remove_at(i)
		dst.append(obj)
	return true
static func quick(src,dst,bounds,uid):
	var k=find_uid(src,uid)
	if k<0 or src[k].scan>=0 or is_same(src,dst):return false
	if not auto_place(src[k],dst,bounds):return false
	src.remove_at(k)
	return true
static func rotate(src,bounds,uid):
	var k=find_uid(src,uid)
	if k<0 or src[k].scan>=0:return false
	var box=rect(src[k])
	var dims=Vector2i(box.size.y,box.size.x)
	for row in dims.y:
		for col in dims.x:
			var p=box.position-Vector2i(col,row)
			var changed=Rect2i(p,dims)
			if fits(changed,bounds,src,k):
				apply_rect(src[k],changed)
				return true
	return false
static func arrange(src,bounds,values=[]):
	if src.size()<2 and src.size()>0:
		src[0].x=0
		src[0].y=0
		return true
	var work=src.duplicate(true)
	if not values.is_empty():work.sort_custom(func(a,b):return values[a.id][1]>values[b.id][1])
	else:work.sort_custom(func(a,b):return (a.w*a.h*1000000+a.id)>(b.w*b.h*1000000+b.id))
	var placed=[]
	for obj in work:
		if not auto_place(obj,placed,bounds):return false
	src.assign(placed)
	return true
static func encode(items):
	var out=[]
	for a in items:
		var row=[a.id,a.x,a.y,a.w,a.h]
		if a.get("locked",false):row.append(true)
		out.append(row)
	return out

# Up to nine safe cells. A bitmask represents a complete placement, including
# the user's already protected items. Descending masks prevent using a ticket twice.
static func mask_for(r:Rect2i,width:int):
	var bits=0
	for y in range(r.position.y,r.end.y):
		for x in range(r.position.x,r.end.x):bits|=1<<(x+y*width)
	return bits

static func protect_plan(src,dst,bounds,catalog):
	var cells=bounds.x*bounds.y
	if cells<1 or cells>9 or src.is_empty():return []
	var initial=0
	for item in dst:initial|=mask_for(rect(item),bounds.x)
	var limit=1<<cells
	if initial==limit-1:return []
	var best=initial
	var score=PackedInt64Array()
	score.resize(limit)
	score.fill(-1)
	score[initial]=0
	var moves={}
	moves[initial]=[]
	var options={}
	var order=src.duplicate()
	order.sort_custom(func(a,b):return catalog[a.id][1]>catalog[b.id][1])
	var used={}
	for o in order:
		if o.scan>=0:continue
		var size=Vector2i(maxi(o.w,o.h),mini(o.w,o.h))
		var prev=used.get(size,0)
		if (prev+1)*o.w*o.h>cells:continue
		used[size]=prev+1
		if not options.has(size):
			var possible=[]
			var dims=size
			for face in 2:
				for y in range(bounds.y-dims.y+1):
					for x in range(bounds.x-dims.x+1):
						var r=Rect2i(Vector2i(x,y),dims)
						var mask=mask_for(r,bounds.x)
						if (mask&initial)==0:possible.append([mask,r])
				if dims.x==dims.y:break
				dims=Vector2i(dims.y,dims.x)
			options[size]=possible
		if options[size].is_empty():continue
		for bits in range(limit-1,initial-1,-1):
			if score[bits]<0:continue
			var value=score[bits]+catalog[o.id][1]
			for pair in options[size]:
				if bits&pair[0]:continue
				var combined=bits|pair[0]
				if score[combined]>=value:continue
				score[combined]=value
				moves[combined]=moves[bits]+[[o.uid,pair[1]]]
				if value>score[best]:best=combined
	return moves[best]
