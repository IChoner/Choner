extends Control

const DARK=Color("103940")
const HEAVY=Color("0a333d")
const GRAY=Color("4d7079")
const SEA=Color("00766e")
const GREEN=Color("12e1b0")
const LIGHT=Color("bafbee")
const AMBER=Color("ffcc54")
const ROSE=Color("aa4439")
const WHITE=Color.WHITE
const PAPER=Color("f6fffee6")
const DIV=Color("29494a20")
const MUTE=Color("d2e7e8")
const PANEL=Color("103440e6")
const RARE=[Color("53717d"),Color("00805b"),Color("0f6eab"),Color("7340af"),Color("965507"),Color("bc342d")]
const TINT=[Color("f7fbff"),Color("adf0ce"),Color("b9deff"),Color("dfcaff"),Color("ffdd86"),Color("ffa99e")]
const LINE=[Color("a7bbc6"),Color("33c889"),Color("479ee3"),Color("ad79ed"),Color("f4ac22"),Color("f35550")]
const HEART_ART=preload("res://heart.png")
# Trace the supplied jewel's contour in source pixels for both its cutout and locked silhouette.
const HEART_EDGE=[390,151,391,115,405,85,436,58,474,43,511,42,549,59,560,56,580,25,612,6,651,2,677,9,700,34,708,71,739,87,759,111,768,152,801,154,837,165,872,185,907,219,928,249,969,277,983,301,983,330,966,353,942,365,923,429,888,488,840,541,823,584,834,619,846,648,841,664,819,668,805,664,785,672,752,660,738,669,702,668,642,730,556,665,532,671,462,650,417,676,393,680,371,669,347,667,346,645,371,619,395,574,322,497,292,451,273,413,224,394,203,371,201,345,215,315,242,287,276,271,314,230,351,208,362,184]
const ART=preload("res://catalog.png")
var grids={}
var scanning=null
var g
var hot=""
var buttons=[]
var boxes={}
var splash=0.0
var hud_font
var title_font
var title_icon=preload("res://icon.svg")

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title_font=SystemFont.new()
	title_font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","DengXian"])
	title_font.font_weight=900
	hud_font=SystemFont.new()
	hud_font.font_names=PackedStringArray(["Bahnschrift","Arial","Microsoft YaHei UI"])
	hud_font.font_weight=700

func at(p):
	for i in range(buttons.size()-1,-1,-1):
		if buttons[i][0].has_point(p):return buttons[i][1]
	return ""

func over(p):
	var a=at(p)
	if a!=hot:
		hot=a
		if a!="":g.sfx.play("hover",0.20)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if a!="" or grid_under(p)!="" else Input.CURSOR_ARROW)

func tag(x,y,w,h,a):
	buttons.append([Rect2(x,y,w,h),a])

func box(x,y,w,h,col,r=14,edge=Color.TRANSPARENT,sw=0):
	if w<=0 or h<=0:return
	if r==0:
		draw_rect(Rect2(x,y,w,h),col)
		if sw:draw_rect(Rect2(x,y,w,h),edge,false,sw)
		return
	var k=[col,r,edge,sw]
	if not boxes.has(k):
		var s=StyleBoxFlat.new()
		s.bg_color=col
		s.set_corner_radius_all(r)
		s.set_border_width_all(sw)
		s.border_color=edge
		s.corner_detail=12
		if boxes.size()>190:boxes.clear()
		boxes[k]=s
	draw_style_box(boxes[k],Rect2(x,y,w,h))

func glass(x,y,w,h,r=26,col=PAPER):
	box(x-3,y+10,w+6,h+2,Color("15384808"),r+4)
	box(x,y+5,w,h,Color("113e5313"),r)
	box(x,y,w,h,col,r,Color("ffffffed"),1.6)
	seg(x+r,y+1,x+w-r,y+1,Color("ffffffc9"),1.)

var widths={}
func text_width(ft,s,sz):
	var key=ft.get_instance_id()
	if not widths.has(key):widths[key]={}
	var sizes=widths[key]
	if not sizes.has(sz):sizes[sz]={}
	var memo=sizes[sz]
	if memo.has(s):return memo[s]
	var width=ft.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if memo.size()>=256:memo.clear()
	memo[s]=width
	return width

func tx(x,y,s,sz=20,col=DARK,b=false,align=0,limit=0,num=false):
	s=str(s)
	var ft=hud_font if num else (g.bold if b else g.font)
	var w=text_width(ft,s,sz)
	if limit and w>limit:
		sz=maxi(11,int(sz*limit/w))
		w=text_width(ft,s,sz)
	draw_string(ft,Vector2(round(x-align*w),round(y+sz*0.35)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func title(x,y,s,sz=42,color=DARK):
	draw_string_outline(title_font,Vector2(x,y+sz*0.36),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,2 if sz>=54 else 1,color)
	draw_string(title_font,Vector2(x,y+sz*0.36),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func dot(x,y,r,col):
	draw_circle(Vector2(x,y),r,col,true,-1,true)

func seg(x,y,a,b,c,w=2):
	draw_line(Vector2(x,y),Vector2(a,b),c,w,true)

func ring(x,y,r,col,w=2,pct=1.0):
	draw_arc(Vector2(x,y),r,-PI/2,-PI/2+TAU*clampf(pct,0,1),60,col,w,true)

func arrow(x,y,col,k=1):
	seg(x-10*k,y,x+12*k,y,col,3*k)
	seg(x+2*k,y-9*k,x+12*k,y,col,3*k)
	seg(x+2*k,y+9*k,x+12*k,y,col,3*k)

func wave(x,y,col,k=1):
	var heights=[6,15,24,11,18,7]
	for i in 6:
		var h=heights[i]*k
		box(x+i*6*k,y-h/2,k*3.7,h,col,2)

func pill(x,y,w,t,bg,fg,sz=17,h=32):
	box(x,y,w,h,bg,int(h/2))
	tx(x+w/2,y+h/2,t,sz,fg,true,0.5,w-12)

func key(x,y,s,w=32):
	box(x,y,w,29,Color("f4ffffed"),8,Color("2c485918"),1)
	tx(x+w/2,y+14,s,16,DARK,true,0.5,w-6)

func btn(x,y,w,h,t,a,fl=0,sz=20):
	var base=[Color("e3f2f2"),HEAVY,GREEN,Color("ffe3db"),WHITE,Color("bcf1e6")][fl]
	var ink=[DARK,WHITE,HEAVY,ROSE,DARK,SEA][fl]
	if hot==a:base=base.lerp(WHITE if fl==1 else SEA,0.12)
	box(x,y,w,h,base,int(minf(17,h/2)))
	tx(x+w/2,y+h/2,t,sz,ink,true,0.5,w-14)
	tag(x,y,w,h,a)

func emblem(x,y,k=1.0):
	dot(x,y,11*k,Color("ca8520"))
	dot(x,y-1*k,10*k,AMBER)
	ring(x,y-1*k,7.5*k,Color("ffe98b"),1.8*k)
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-6*k),Vector2(x+3*k,y),Vector2(x,y+4*k),Vector2(x-3*k,y)]),Color("ae6c16"))

func small_icon(x,y,kind,co,k=1.0):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*k)
	if kind=="home":
		draw_polyline(PackedVector2Array([Vector2(-15,-1),Vector2(0,-14),Vector2(15,-1)]),co,2.7,true)
		draw_polyline(PackedVector2Array([Vector2(-11,-4),Vector2(-11,12),Vector2(11,12),Vector2(11,-4)]),co,2.6,true)
		box(-3,3,6,10,co,2)
	elif kind=="cart":
		draw_polyline(PackedVector2Array([Vector2(-15,-12),Vector2(-10,-12),Vector2(-6,5),Vector2(10,5),Vector2(14,-7),Vector2(-8,-7)]),co,2.65,true)
		for q in [-4,9]:dot(q,12,2.6,co)
	elif kind=="diamond":
		draw_polyline(PackedVector2Array([Vector2(-15,-4),Vector2(-8,-12),Vector2(8,-12),Vector2(15,-4),Vector2(0,13),Vector2(-15,-4)]),co,2.5,true)
		seg(-14,-4,14,-4,co,2)
		for s in [-1,1]:seg(0,12,s*6,-4,co,2)
	elif kind=="task":
		box(-11,-12,22,26,Color.TRANSPARENT,5,co,2.6)
		box(-6,-15,12,6,co,3)
		seg(-6,1,-2,6,co,2.6)
		seg(-2,6,6,-3,co,2.6)
	elif kind=="move":
		for j in 4:
			var direction=Vector2.RIGHT.rotated(j*PI*.5)
			var tip=direction*15.
			draw_line(Vector2.ZERO,tip,co,2.5,true)
			for side in [-1,1]:draw_line(tip,tip-direction*5.+direction.orthogonal()*side*5.,co,2.5,true)
	elif kind=="pack":
		box(-8,-16,16,9,Color.TRANSPARENT,4,co,2)
		box(-14,-11,28,26,Color.TRANSPARENT,6,co,2)
		box(-10,1,20,10,co,3)
		seg(-8,-5,8,-5,co,2)
	elif kind=="exit":
		ring(0,0,13,co,2.5)
		box(-5,-15,10,5,WHITE,2)
		seg(0,-17,0,-2,co,3)
	elif kind=="bubble":
		ring(0,1,13,co,2.4)
		draw_arc(Vector2(0,1),8,-2.9,-1.7,9,co,2.4,true)
		dot(11,-12,5,co)
		dot(-12,11,3,co)
	elif kind=="clock":
		ring(0,0,13,co,2.1)
		seg(0,-8,0,0,co,2.3)
		seg(0,0,6,4,co,2.3)
	elif kind=="settings":
		for i in 3:
			var yy=-9+9*i
			seg(-13,yy,13,yy,co,2)
			dot(6 if i==1 else -5,yy,3.7,co)
	elif kind=="close":
		seg(-8,-8,8,8,co,2.4)
		seg(-8,8,8,-8,co,2.4)
	elif kind=="shield":
		var pt=PackedVector2Array([Vector2(0,-14),Vector2(12,-9),Vector2(11,4),Vector2(0,15),Vector2(-11,4),Vector2(-12,-9),Vector2(0,-14)])
		draw_polyline(pt,co,2.4,true)
		seg(-5,0,-1,4,co,2)
		seg(-1,4,6,-4,co,2)
	elif kind=="med":
		box(-10,-10,20,25,Color.TRANSPARENT,5,co,2.3)
		box(-7,-16,14,6,co,2)
		seg(-6,2,6,2,co,3)
		seg(0,-4,0,8,co,3)
	elif kind=="focus":
		ring(0,0,10,co,2.2)
		for i in 4:
			var v=Vector2.RIGHT.rotated(i*PI/2)
			draw_line(7*v,16*v,co,2.4,true)
	elif kind=="smoke":
		dot(-10,5,7,co)
		dot(0,1,11,co)
		dot(11,5,7,co)
		box(-10,6,20,6,co,2)
		dot(12,-9,3,co)
	elif kind=="pin":
		ring(0,-3,10,co,2.2)
		dot(0,-3,3.5,co)
		seg(-8,3,0,15,co,2.3)
		seg(0,15,8,3,co,2.3)
	draw_set_transform(Vector2.ZERO)

func heart_icon(x,y,sz,locked=false,alpha=1.):
	var pts=PackedVector2Array()
	var tex=PackedVector2Array()
	for j in range(0,HEART_EDGE.size(),2):
		var v=Vector2(HEART_EDGE[j],HEART_EDGE[j+1])
		pts.append(Vector2(x,y)+(v-Vector2(592,367))*sz/800.)
		tex.append(v/HEART_ART.get_size())
	if locked:draw_colored_polygon(pts,Color.BLACK)
	else:draw_colored_polygon(pts,Color(1.,1.,1.,alpha),tex,HEART_ART)

func armor_mark(x,y,i,color,k=1.):
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*k)
	var shadow=color.darkened(.32)
	if i==0:
		dot(0,-2,21,HEAVY)
		dot(0,-3,18,color)
		box(-4,-21,8,19,WHITE,4)
		box(-24,-5,48,15,HEAVY,6)
		box(-18,-2,36,7,LIGHT,3)
		box(-24,0,9,18,shadow,4)
		box(15,0,9,18,shadow,4)
		box(-10,12,20,8,HEAVY,4)
	elif i==1:
		box(-20,-12,40,34,HEAVY,8)
		for s in [-1,1]:
			box(s*14-6,-21,12,25,color,4)
			box(s*14-5,-9,10,6,WHITE,3)
		box(-15,2,30,16,shadow,4)
		for j in 3:box(-13+9*j,4,8,12,color,2)
		box(-5,-7,10,5,WHITE,2)
	elif i==2:small_icon(x,y,"pack",SEA,1.25*k)
	else:
		box(-13,-20,26,18,Color.TRANSPARENT,6,HEAVY,4)
		box(-23,-12,46,33,shadow,8)
		box(-23,-14,46,30,color,8)
		if i==3:
			box(-11,-2,22,6,WHITE,2)
			box(-3,-10,6,22,WHITE,2)
		else:
			for s in [-1,1]:box(s*11-3,-15,6,31,HEAVY,2)
			box(-5,-4,10,9,WHITE,3)
	draw_set_transform(Vector2.ZERO)

func supply_icon(x,y,i,active=true):
	var c=[Color("ef6468"),Color("f4ab32"),Color("9481ea"),Color("22c8af")][i] if active else Color("78979e")
	if i<2:
		armor_mark(x,y,3+i,c,1.03)
	elif i==2:
		draw_set_transform(Vector2(x,y),-.80)
		box(-26,-12,52,25,HEAVY,12)
		box(-23,-9,46,19,WHITE,9)
		box(-23,-9,25,19,c,9)
		box(-10,-9,12,19,c,0)
		seg(1,-9,1,10,HEAVY,2)
		seg(-16,-5,-6,-5,WHITE,2)
		draw_set_transform(Vector2.ZERO)
	else:
		box(x-9,y-23,18,8,HEAVY,3)
		box(x-14,y-17,28,40,HEAVY,8)
		box(x-11,y-14,22,34,c,6)
		box(x-11,y-7,22,20,WHITE,2)
		box(x-7,y+1,14,4,SEA,1)
		box(x-2,y-4,4,14,SEA,1)

func equipment_art(x,y,id,sz,alpha):
	var co=Color(g.Outfit.COL[g.ITEMS[id][4]+1],alpha)
	if id>=g.SUPPLY:
		var i=id-g.SUPPLY
		if i>=6 and i!=9:
			draw_set_transform(Vector2(x,y),0.,Vector2.ONE*sz/61.)
			if i>=8:supply_icon(0,0,3 if i==8 else 2)
			else:armor_mark(x,y,i-3,Color("ef6468" if i==6 else "f4ab32"),sz/61.)
			draw_set_transform(Vector2.ZERO)
			return
		co=Color("46bced") if i==9 else Color(g.tactics.COLORS[i])
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*sz/68.)
	if id>=g.SUPPLY:
		ring(5,-20,7,HEAVY,3)
		box(-11,-21,19,9,HEAVY,4)
		box(-16,-14,32,36,co,11,HEAVY,2)
		seg(-14,2,14,2,WHITE,5)
	elif id>=g.AMMO:
		co=Color(g.Outfit.COL[g.round_grade(id)]) if id!=g.AMMO+1 else Color("81a8b6")
		for j in 3:
			var u=-24+j*17
			var v=abs(j-1)*7
			box(u,-26+v,14,44,HEAVY,7)
			box(u+2,-23+v,10,31,co,5)
			box(u+4,-19+v,3,13,WHITE,2)
			box(u+1,7+v,12,7,AMBER,2)
	elif id>=g.PACK:
		box(-11,-27,22,16,HEAVY,6)
		box(-25,-9,50,30,HEAVY,7)
		box(-20,-22,40,47,co,10,HEAVY,3)
		box(-16,1,32,19,co.darkened(.22),6,HEAVY,2)
		seg(-11,6,11,6,WHITE,2)
		box(-7,-15,14,6,WHITE,2)
	else:
		co=Color(g.Outfit.COL[id-g.RIG+1])
		for u in [-19,8]:
			box(u,-25,11,35,HEAVY,4)
			box(u+2,-22,7,20,co,3)
		box(-27,-7,54,30,HEAVY,7)
		for j in 4:
			box(-23+12*j,-10,10,28,co,3)
			box(-22+12*j,-6,8,5,WHITE,2)
			box(-21+12*j,7,6,7,co.darkened(.25),2)
	draw_set_transform(Vector2.ZERO)

func icon(x,y,id,sz,alpha=1.0,turn=false):
	if id>=g.RIG:
		equipment_art(x,y,id,sz,alpha)
		return
	if g.is_armor(id):
		var row=g.ITEMS[id]
		armor_mark(x,y,row[5],Color(Color(g.Outfit.COL[row[6]]),alpha),sz/66.)
		return
	if id>=g.LAB_ID and g.item_gun(id)<0:
		specimen(x,y,id,sz,false,alpha,turn)
		return
	if id>=g.GUN_ITEM:
		atlas_icon(x,y,60+g.item_gun(id),sz,alpha,turn)
		return
	if id>=64:
		relic(x,y,id,sz,false,alpha,turn)
		return
	if id>g.HEART:
		trophy(x,y,id,sz,false,alpha,turn)
		return
	if id==g.HEART:
		heart_icon(x,y,sz,false,alpha)
		return
	atlas_icon(x,y,id,sz,alpha,turn)

func atlas_icon(x,y,id,sz,alpha=1.0,turn=false):
	if id>=69:
		field_icon(x,y,id-60,sz,alpha,turn)
		return
	if id==68:
		draw_set_transform(Vector2(x,y),-.19,Vector2.ONE*sz/400.)
		var ink=Color("10233c")
		var trim=Color("206082")
		var led=Color("56ffff")
		box(-185,-20,81,56,ink,12)
		box(-178,-13,61,37,WHITE,7)
		box(-120,-11,287,23,ink,6)
		box(121,-18,63,36,trim,8)
		for i in 3:box(134+i*15,-16,5,32,led,2)
		box(-98,-29,198,59,ink,12)
		box(-92,-24,183,31,WHITE,9)
		box(-23,-24,30,88,ink,7)
		box(-17,26,18,31,trim,4)
		box(-76,17,26,52,trim,7)
		for i in 5:box(14+i*14,-16,7,17,trim,3)
		box(-51,-56,54,29,trim,5)
		box(-95,-69,145,26,ink,10)
		for i in [-96,18]:
			box(i,-80,34,48,trim,8)
			box(i+7,-77,6,41,led,3)
		box(-90,-16,57,17,trim,5)
		box(-84,-12,44,7,led,3)
		draw_set_transform(Vector2.ZERO)
		return
	var src=Rect2((id%8)*256,floori(id/8.0)*256,256,256)
	var where=Vector2(round(x),round(y))
	if turn:
		draw_set_transform(where,PI*.5)
		where=Vector2.ZERO
	draw_texture_rect_region(ART,Rect2(where-Vector2.ONE*sz*.5,Vector2.ONE*sz),src,Color(1,1,1,alpha))
	if turn:draw_set_transform(Vector2.ZERO)

func art(x,y,id,k=1.0):
	icon(x,y,id,60.*k)

func grade(x,y,id):
	var t=g.ITEMS[id][4]
	pill(x,y,83,g.TIERS[t],TINT[t],RARE[t],16,31)

func rarity_key(x,y,step=89):
	for j in 6:
		dot(x+j*step,y,6,LINE[j])
		tx(x+14+j*step,y,g.TIERS[j],15,RARE[j],true)

func grid_under(p):
	if not g.in_grid():return ""
	for key_name in grids:
		if grids[key_name].rect.has_point(p):return key_name
	return ""

func cell_at(key_name,p):
	var d=grids[key_name]
	return Vector2i(((p-d.rect.position)/float(d.step)).floor())

func item_under(key_name,cell):
	for o in g.bin_data(key_name):
		if g.Grid.rect(o).has_point(cell):return o
	return null

func under_mouse():
	var k=grid_under(g.pointer)
	if k=="":return null
	var o=item_under(k,cell_at(k,g.pointer))
	if o!=null and o.scan<0:return o
	return null

var weave
func carbon():
	if weave!=null:return weave
	var img=Image.create(256,256,false,Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var i=(x+y)/2
			var j=(x-y+256)/2
			var u=i if ((i/5+j/5)%2)==0 else j
			var v=.098+.014*(u%5)+.035*(u%2)
			img.set_pixel(x,y,Color(v,v+.036,v+.068))
	weave=ImageTexture.create_from_image(img)
	return weave

func search_card(r,o):
	var entrance=smoothstep(0.,.13,g.search_t)
	r=r.grow(-(1.-entrance)*minf(7.,r.size.x*.08))
	var x=r.get_center().x
	var y=r.get_center().y
	var w=r.size.x
	var h=r.size.y
	var a=r.position.x
	var b=r.position.y
	box(a,b,w,h,Color("1b2834"),11,Color("668090"),1)
	var cover=r.grow(-4.)
	draw_texture_rect_region(carbon(),cover,Rect2(Vector2.ZERO,cover.size))
	if not is_same(o,scanning):return
	box(a,b,w,h,Color.TRANSPARENT,12,Color("42e3c0"),2)
	var progress=clampf(o.scan/g.scan_duration(o.id),0.,1.)
	var angle=o.scan*TAU*1.68
	var radius=clampf(minf(w,h)*.155,7.,18.)
	var step=clampf(minf(w,h)*.093,4.,13.)
	var dx=x+cos(angle)*step-3
	var dy=y+sin(angle)*step-5
	var axis=Vector2.RIGHT.rotated(.78+.26*sin(angle))
	var tip=Vector2(dx,dy)+axis*radius*1.94
	var stem=Vector2(dx,dy)+axis*radius
	draw_line(stem,tip,Color("0a212cec"),6.,true)
	draw_line(stem,tip,WHITE,4.,true)
	dot(tip.x,tip.y,2.,WHITE)
	dot(dx,dy,radius,Color("63dfcb68"))
	ring(dx,dy,radius,WHITE,2.9)
	draw_arc(Vector2(dx,dy),radius*.61,-2.87,-1.62,12,Color("dcffffdb"),2.,true)
	box(a+9,r.end.y-10,w-18,4,Color("0c202d"),2)
	box(a+9,r.end.y-10,(w-18)*progress,4,GREEN,2)

func tile(r,o,selected=false,hover=false,alpha=1.,turned=false):
	if o.scan>=0:
		search_card(r,o)
		return
	var id=o.id
	var item=g.ITEMS[id]
	var t=item[4]
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var h=r.size.y
	if id>=g.AMMO:
		box(x,y,w,h,Color(TINT[t],alpha),9,HEAVY if selected else LINE[t],2 if selected else 1)
		icon(x+w*.5,y+h*.39,id,h*.73,alpha)
		var qty=g.stack_count(id)
		var picked=g.overlay=="batch" and g.sale_picks.has(o.uid)
		var label=str(g.sale_picks[o.uid][2]) if picked else str(qty)
		pill(x+2,y+h*.68,w-4,label,SEA if picked else HEAVY,WHITE,mini(15,int(w*.26)),h*.30)
		if id<g.SUPPLY and id!=g.AMMO+1:tx(x+5,y+10,str(g.round_grade(id)),13,DARK,true)
		return
	var pulse=clampf(o.pop/.40,0.,1.)
	var bg=TINT[t].lerp(WHITE,.16 if hover else 0.)
	var edge=HEAVY if selected else (SEA if hover else LINE[t])
	var rim=3 if selected else (2 if hover or t>=4 else 1)
	var radius=clampi(int(minf(w,h)*.15),6,15)
	box(x,y,w,h,Color(bg,alpha),radius,Color(edge,alpha),rim)
	if t>0:box(x+5,y+5,w-10,(h-9)*.46,Color(1,1,1,.19*alpha),radius-3)
	var named=(h>=68 and w>=56) or (w>=123 and h>=60)
	var shortwide=w>=123 and h<91
	var sub=20. if named and not shortwide else 0.
	var max_size=minf(minf(w,h-sub)-9,155.)
	if id==g.HEART:max_size+=4.
	var sideways=(o.w!=item[2])!=turned
	if shortwide:
		var icon_width=minf(h,w*.42)
		icon(x+icon_width*.5,y+h*.5,id,(icon_width-9)*(1.+.1*pulse),alpha,sideways)
		tx(x+icon_width+2,y+h*.5,item[0],15,Color(DARK,alpha),true,0,w-icon_width-8)
	else:
		icon(x+w*.5,y+(h-sub)*.5+1,id,max_size*(1.+.10*pulse),alpha,sideways)
		if named:tx(x+w*.5,y+h-15,item[0],15,Color(DARK,alpha),true,.5,w-8)
	if g.is_armor(id):
		box(x+6,y+6,w-12,5,Color(HEAVY,.27*alpha),3)
		if item[7]>0:box(x+6,y+6,(w-12)*item[7]/float(g.Outfit.HP[item[5]][item[6]]),5,Color(SEA,alpha),3)
		else:seg(x+7,y+8,x+w-7,y+8,ROSE,3)
	if pulse>0:
		box(x,y,w,h,Color(1,1,1,.65*pulse),radius)
		ring(x+w*.5,y+h*.45,(1.-pulse)*minf(w,h)*.56,Color(1,1,1,pulse),2.)
	if selected:
		dot(x+w-9,y+9,6,HEAVY)
		dot(x+w-9,y+9,2.6,GREEN)

func draw_grid(key_name,area,max_step):
	if key_name=="loot":scanning=g.scan_target()
	var bounds=g.bin_bounds(key_name)
	var step=floori(minf(max_step,minf(area.size.x/bounds.x,area.size.y/bounds.y)))
	var size_px=Vector2(bounds)*step
	var p=(area.get_center()-size_px*.5).round()
	grids[key_name]={"step":step,"rect":Rect2(p,size_px)}
	var background=Color("d1e6e7") if key_name!="safe" else Color("bce7dc")
	box(p.x-5,p.y-5,size_px.x+10,size_px.y+10,background,14,Color("ffffffcb"),1)
	var occupied={}
	var list=g.bin_data(key_name)
	for obj in list:
		for j in obj.w:
			for i in obj.h:occupied[Vector2i(obj.x+j,obj.y+i)]=true
	var over=grid_under(g.pointer)==key_name
	var pos=cell_at(key_name,g.pointer)
	for y in bounds.y:
		for x in bounds.x:
			var cell=Vector2i(x,y)
			if occupied.has(cell):continue
			var q=p+Vector2(cell)*step
			var hover=over and pos==cell
			box(q.x+2,q.y+2,step-4,step-4,Color("ffffffcc") if hover else Color("f5fcfc9c"),clampi(int(step*.14),6,11))
			if key_name=="safe":
				small_icon(q.x+step*.5,q.y+step*.5,"shield",Color("157b6e3d"),.74)
			elif step>58:
				dot(q.x+step*.5,q.y+step*.5,2,Color("244c591d"))
	for o in list:
		var selected=o.uid==g.select_uid and g.select_bin==key_name
		var ghosted=selected and not g.drag.is_empty() and g.drag.moved
		var r=Rect2(p+Vector2(o.x,o.y)*step,Vector2(o.w,o.h)*step).grow(-2.)
		tile(r,o,selected,over and g.Grid.rect(o).has_point(pos),.28 if ghosted else 1.)
		if key_name=="stash" and g.overlay!="batch" and not g.match_filter(o.id):
			box(r.position.x,r.position.y,r.size.x,r.size.y,Color("e7f5f5d4"),9)
		if key_name=="stash" and o.get("locked",false):
			var lx=r.end.x-12
			var ly=r.position.y+12
			dot(lx,ly,11,HEAVY)
			ring(lx,ly-2,4,AMBER,2)
			box(lx-6,ly-1,12,8,AMBER,2)
		if key_name=="stash" and g.overlay=="batch":
			var action="pick_sale:"+str(o.uid)
			var chosen=g.sale_picks.has(o.uid)
			var end=r.end
			var radius=clampi(int(step*.14),6,14)
			if chosen or hot==action:
				box(r.position.x,r.position.y,r.size.x,r.size.y,Color("08c89b33") if chosen else Color("ffffff33"),radius,SEA if chosen else HEAVY,3 if chosen else 2)
			if chosen:
				var cx=end.x-12
				var cy=r.position.y+12
				dot(cx,cy,11,WHITE)
				dot(cx,cy,9,SEA)
				seg(cx-5,cy,cx-1,cy+4,WHITE,2.5)
				seg(cx-1,cy+4,cx+5,cy-4,WHITE,2.5)
			tag(r.position.x-2,r.position.y-2,r.size.x+4,r.size.y+4,action)

func drag_hint():
	var plan=g.preview_grid()
	if plan.is_empty():return
	var d=g.drag
	if d.src=="bag":
		box(1548,141,49,648,ROSE if g.discarding() else Color("903834c8"),19)
		for i in 4:tx(1572,412+i*30,"松开丢弃"[i],19,WHITE,true,.5)
		if g.discarding():
			pill(1276,807,258,"丢弃  ·  "+g.ITEMS[d.obj.id][0],ROSE,WHITE,18,48)
			return
	var valid=not plan.plan.is_empty()
	var color=Color("01b998") if valid else Color("e06553")
	var data=grids[plan.dst] if plan.dst!="" else grids[d.src]
	var wh=Vector2(plan.wh)*data.step
	var q=g.pointer-(Vector2(d.grab)+Vector2(.5,.5))*data.step
	if plan.dst!="":
		var frame=Rect2(data.rect.position+Vector2(plan.cell)*data.step,wh)
		var clip=frame.intersection(data.rect)
		if clip.has_area():box(clip.position.x+1,clip.position.y+1,clip.size.x-2,clip.size.y-2,Color(color,.32),11,color,3)
		if valid:q=frame.position
	var r=Rect2(q,wh).grow(-3.)
	tile(r,d.obj,false,false,.80,plan.turned)
	var hint="松开交换" if valid and plan.plan.other>=0 else ("松开放置" if valid else "无法放置")
	if valid and plan.turned!=d.turned:hint="自动旋转"
	if valid and plan.plan.has("group"):hint="交换 %d 件"%plan.plan.group.size()
	var anchor=Vector2(clampf(g.pointer.x,105.,1495.),clampf(r.end.y+8,8.,835.))
	pill(anchor.x-92,anchor.y,184,hint+"  ·  "+g.bind_name("rotate")+" 旋转",HEAVY if valid else ROSE,WHITE,16,34)

func trophy(x,y,id,sz,locked=false,alpha=1.,turn=false):
	draw_set_transform(Vector2(x,y),PI*.5 if turn else 0.,Vector2.ONE*sz/100.)
	var gold=Color(Color.BLACK if locked else Color("ffb61e"),alpha)
	var honey=Color(Color.BLACK if locked else Color("a85617"),alpha)
	var shine=Color(Color.BLACK if locked else Color("fff1ac"),alpha)
	var ink=Color(Color.BLACK if locked else Color("142633"),alpha)
	var jade=Color(Color.BLACK if locked else Color("34dfc1"),alpha)
	if id==61:
		box(-38,9,76,28,honey,7)
		box(-38,4,76,24,gold,7,honey,2)
		box(-33,9,66,6,shine,3)
		box(-26,-6,52,15,honey,5)
		box(-22,-10,44,12,gold,4)
		dot(0,-21,21,honey)
		dot(0,-23,19,gold)
		for s in [-1,1]:
			dot(s*12,-34,10,shine)
			dot(s*12,-34,7,jade)
			dot(s*12,-35,4,ink)
		seg(-8,-20,0,-16,ink,3)
		seg(0,-16,8,-20,ink,3)
		dot(0,21,8,honey)
		dot(0,21,5,jade)
	elif id==62:
		seg(-44,-22,44,-22,honey,7)
		seg(-44,-24,44,-24,shine,3)
		for s in [-1,1]:
			var xx=s*23
			box(xx-22,-18,44,43,honey,17)
			box(xx-22,-20,44,41,ink,16,gold,4)
			seg(xx-11,3,xx+1,-10,jade,4)
			seg(xx-3,7,xx+8,-5,shine,2)
			dot(s*43,-16,4,shine)
	else:
		box(-36,-39,70,81,honey,8)
		box(-31,-43,69,80,shine,7,honey,2)
		box(-26,-34,59,36,ink,5)
		for j in 7:
			var h=[7,11,6,14,21,13,24][j]
			box(-20+7*j,-4-h,4,h,jade,1)
		for j in 3:seg(-21,10+j*8,4,10+j*8,honey,3)
		dot(22,21,14,honey)
		dot(22,19,12,gold)
		ring(22,19,8,honey,2)
	draw_set_transform(Vector2.ZERO)

func facet(points,col):
	var pts=PackedVector2Array()
	for k in range(0,points.size(),2):pts.append(Vector2(points[k],points[k+1]))
	draw_colored_polygon(pts,col)

func relic(x,y,id,sz,locked=false,alpha=1.,turn=false):
	draw_set_transform(Vector2(x,y),PI*.5 if turn else -.09,Vector2.ONE*sz/106.)
	var gold=Color("ffbb45",alpha)
	var ink=Color("122d48",alpha)
	var copper=Color("ac5426",alpha)
	var ice=Color("e8fffc",alpha)
	var jewel=Color(["f34232","a574ff","ff7e37","20c796","ff5154","249bc7","07a79e","4dcdf9","198dad","fd9971","ff4113","427bb2","9e96ea","20eadd","16b7be"][id-64],alpha)
	var light=jewel.lightened(.45)
	var dark=jewel.darkened(.47)
	if locked:
		ink=Color.BLACK
		gold=ink
		copper=ink
		jewel=ink
		ice=ink
		light=ink
		dark=ink
	match id:
		64:
			ring(0,-39,8,copper,5)
			dot(0,2,41,copper)
			dot(0,0,39,gold)
			dot(0,0,34,ink)
			ring(0,0,28,ice,1.2)
			for i in 16:
				var v=Vector2.RIGHT.rotated(TAU*i/16)
				draw_line(v*24,v*31,gold,2)
			facet([-9,0,17,-29,7,4],jewel)
			facet([-9,0,-17,29,7,4],ice)
			dot(0,0,5,gold)
		65:
			box(-40,-25,80,54,ink,6,gold,3)
			for j in 7:
				for side in [-1,1]:box(-35+j*11,side*19,6,5,ice,1)
			box(-35,-12,70,27,dark,2)
			facet([-34,14,-13,-8,0,5,18,-5,35,14],jewel)
			dot(12,-5,6,gold)
			for j in 6:dot(-29+j*11,-8+sin(j*5.)*4,1.5,ice)
		66:
			ring(0,-34,12,copper,5)
			box(-25,-26,50,63,ink,11)
			box(-19,-18,38,48,jewel,12)
			box(-13,-13,23,34,light,10)
			box(-6,-8,10,24,ice,4)
			for h in [-25,3,28,37]:box(-27,h,54,6,gold,3)
			for s in [-1,1]:seg(13*s,-20,13*s,29,copper,3)
		67:
			box(-33,-4,66,43,dark,6)
			box(-33,-12,66,42,jewel,6)
			box(-29,-8,58,29,light,6)
			box(-34,16,68,8,gold,3)
			for s in [-1,1]:
				dot(s*15,-24,12,dark)
				dot(s*15,-26,9,jewel)
				dot(s*15,-26,4,ink)
			box(-24,-23,48,17,jewel,7)
			seg(-9,-16,8,-16,ink,2)
			facet([-5,8,0,1,6,8,0,14],copper)
		68:
			facet([-18,0,-45,-24,-39,1,-45,21],dark)
			facet([-12,-4,-14,-32,18,-15,15,19,-10,26],gold)
			facet([-32,0,-7,-18,22,-16,44,-1,27,17,0,20],jewel)
			facet([-29,0,-4,-18,12,-18,-6,16],ice)
			facet([2,2,20,-16,39,-3,14,0],light)
			dot(27,-5,6,ink)
			dot(28,-6,2,ice)
		69:
			for s in [-1,1]:
				var a=20*s
				ring(a,-27,12,gold,4)
				dot(a,-15,6,copper)
				facet([a, -12,a-16,17,a,41,a+16,17],dark)
				facet([a,-12,a-16,17,a+8,21],jewel)
				facet([a,-12,a-5,14,a+11,14],ice)
				facet([a-16,17,a+5,21,a,41],light)
		70:
			box(-13,-26,24,23,ink,5)
			box(-6,-34,5,16,copper,2)
			box(-6,-35,16,6,gold,2)
			box(-44,-6,13,14,gold,4)
			box(-39,-15,83,42,dark,20)
			box(-38,-16,81,32,jewel,16)
			for a in [-19,1,21]:
				dot(a,1,9,gold)
				dot(a,1,6,ink)
				dot(a-2,-1,2,ice)
			for s in [-1,1]:box(-47,12*s-7,7,17,gold,3)
		71:
			facet([-44,18,-7,-39,24,-28,44,25,0,39],dark)
			facet([-44,18,-7,-39,0,39],jewel)
			facet([-7,-39,24,-28,0,39],light)
			facet([0,39,24,-28,44,25],ink)
			facet([-44,18,0,8,44,25,0,39],gold)
			facet([-7,-39,1,8,-24,10],ice)
		72:
			box(-19,-33,37,21,copper,4)
			box(-42,-22,84,58,ink,9,gold,3)
			box(-38,-18,76,12,gold,4)
			box(-35,-4,19,33,copper,5)
			dot(8,7,26,copper)
			dot(8,6,23,gold)
			dot(8,6,19,ink)
			dot(8,6,13,jewel)
			dot(4,2,6,ice)
			dot(30,-12,4,jewel)
		73:
			for j in 7:seg(-25+j*8,-30+j*3,-25+j*8,30-j*4,ink,2)
			seg(-27,35,32,0,copper,9)
			seg(-27,35,-27,-34,gold,10)
			seg(-27,-34,16,-16,gold,8)
			ring(23,-10,13,gold,6)
			box(-39,31,45,11,copper,5)
			for a in [-34,0,32]:dot(-27,a,6,jewel)
		74:
			dot(0,-4,35,copper)
			dot(0,-6,33,dark)
			dot(-2,-8,28,jewel)
			dot(-6,-12,20,light)
			dot(-13,-18,9,ice)
			for s in [-1,1]:facet([0,31,40*s,4,32*s,31],gold)
			box(-31,30,62,12,copper,5)
			box(-28,30,56,6,gold,3)
		75:
			box(-25,-18,50,59,ink,5,gold,3)
			facet([-35,-16,0,-44,35,-16],copper)
			facet([-26,-19,0,-40,24,-19],gold)
			for s in [-1,1]:box(17*s-4,0,8,37,jewel,2)
			dot(0,-2,20,gold)
			dot(0,-2,16,ice)
			seg(0,-2,0,-14,ink,3)
			seg(0,-2,10,0,ink,3)
			dot(0,24,7,gold)
			box(-32,37,64,6,copper,2)
		76:
			facet([-41,-6,-17,6,10,9,31,0,24,25,0,38,-29,20],dark)
			facet([-41,-6,-11,-5,17,9,0,35,-27,17],light)
			facet([-38,-5,10,14,0,32],ice)
			seg(19,10,29,-21,jewel,11)
			seg(29,-21,20,-31,light,11)
			dot(16,-31,10,light)
			facet([10,-33,-8,-26,10,-25],gold)
			dot(14,-33,3,ink)
			box(-32,37,62,5,gold,2)
		77:
			box(-29,-42,58,84,ink,9,gold,3)
			for k in [-22,14]:
				var radius=13 if k<0 else 20
				dot(0,k,radius,dark)
				ring(0,k,radius,jewel,3)
				dot(0,k,radius*.57,ink)
				dot(0,k,radius*.32,light)
			for a in [-1,1]:
				for b in [-1,1]:dot(22*a,35*b,2,ice)
		78:
			seg(0,-28,0,43,copper,9)
			seg(-1,-28,-1,43,gold,4)
			for s in [-1,1]:
				seg(0,2,25*s,-10,gold,6)
				seg(25*s,-10,25*s,-30,gold,6)
				facet([16*s,-26,27*s,-39,34*s,-24],jewel)
			facet([-10,-24,0,-47,10,-24,0,-12],light)
			dot(0,2,9,dark)
			dot(-1,1,6,jewel)
	if not locked and sz>90:
		var r=4.+2.5*sin(g.clock*3.+id)
		seg(21-r,-21,21+r,-21,ice,1.8)
		seg(21,-21-r,21,-21+r,ice,1.8)
	draw_set_transform(Vector2.ZERO)

func specimen(x,y,id,sz,locked=false,alpha=1.,turn=false):
	var n=id-88
	var v=n%3
	draw_set_transform(Vector2(x,y),PI*.5 if turn else -.13,Vector2.ONE*sz/104.)
	var c=Color(["2ddbef","ff4b5d","9957ff","24cdaa","ff783d","286bce","74ecff","946bed","ffd563","2affcc","f78c28","ed375a","349af0","ff611f","c683ff","86dbff","f8414f","ffa612","0ce9bb","4795eb","ec457e","9aeaff","ff682a","bb69ff","23bbe5","fc6351","bc52fa","fa3463","ff4016","f5bd3d"][n],alpha)
	var a=Color("12233e",alpha)
	var b=Color("fff9d8",alpha)
	var m=Color("ffbe54",alpha) if v else Color("9ac5e8",alpha)
	var shadow=c.darkened(.46)
	if locked:
		a=Color.BLACK
		b=a
		m=a
		c=a
		shadow=a
	match floori(n/3.):
		0:
			var w=17+v*5
			box(-w,-26,2*w,65,a,11)
			box(4-w,-22,2*w-8,55,c,8)
			box(-15,-40,30,18,m,4)
			box(-18,-31,36,6,b,2)
			for j in 3:seg(w-10,j*9-9,w-5,j*9-9,b,2)
			for j in v+1:dot(-6+j*4,16-j*12,5,b)
			seg(8-w,-14,8-w,9,b,3)
		1,6:
			for j in range(-24,25,8):
				box(j,-38,4,76,m,1)
				box(-39,j,78,4,m,1)
			box(-34,-32,68,64,a,10,m,3)
			box(-27,-25,54,50,shadow,6,c,2)
			if n<6:
				ring(0,0,14,m,4)
				for j in v+1:dot(j*9-4*v,0,4,b)
			else:
				for j in 4:box(-18,-17+j*10,34-(j*8+v*3)%27,5,b if j==0 else c,2)
				dot(19,15,4,m)
		2,9:
			if n==27:
				facet([-39,-34,0,-24,39,-34,32,19,0,42,-32,19],a)
				for s in [-1,1]:
					facet([s*34,-17,s*4,-5,s*7,6,s*29,1],c)
					seg(s*24,11,s*6,27,m,4)
				box(-5,-21,10,42,shadow,2)
			elif n==29:
				facet([-44,-30,-20,-5,0,-40,20,-5,44,-30,32,25,-32,25],m)
				box(-36,24,72,10,a,3,m,2)
				for j in [-1,0,1]:dot(j*22,11,7,shadow)
				dot(0,0,7,b)
			else:
				dot(0,0,32,a)
				ring(0,0,34,m,5)
				dot(0,0,22,c)
				facet([-11,12,-4,-5,13,-18,5,6],b)
				for j in 3+v:
					var p=Vector2.RIGHT.rotated(j*TAU/(3+v))*35.
					dot(p.x,p.y,6,b)
				if n==28:ring(0,0,41,c,3)
		3:
			box(-23,-34,46,70,a,9,m,4)
			box(-12,-41,24,10,b,3)
			for j in 4+v:box(-16,-24+j*9,32,6,c if j else b,2)
			box(-19,22,38,6,m,2)
		4:
			box(-42,-16,72,32,a,6)
			for j in v+1:box(-36+j*11,-19,6,38,m,3)
			dot(16,0,28,m)
			dot(16,0,23,a)
			dot(16,0,17,c)
			dot(21,4,10,shadow)
			dot(10,-6,6,b)
		5:
			facet([-26,-39,26,-39,14,-9,-14,-9],c)
			seg(0,-38,0,-12,m,8)
			dot(0,11,28,a)
			ring(0,11,25,m,5)
			for j in 4+v:
				var p=Vector2.UP.rotated(TAU*j/(4+v))*16.
				seg(0,11,p.x,p.y+11,c,7)
			dot(0,11,7,b)
		7:
			for j in [-1,1,0]:
				var h=-39+abs(j)*(21-v*5)
				var z=j*21
				facet([z-14,h+17,z,h,z+14,h+17,z+9,33,z-7,33],shadow)
				facet([z-14,h+17,z,h,z,33,z-7,33],c)
				facet([z-14,h+17,z,h,z-4,h+18],b)
			box(-34,30,68,8,m,4)
		8:
			box(-6,-11,12,53,m,3)
			for j in v+1:box(0,32-j*9,17,6,m,2)
			dot(0,-17,24,a)
			ring(0,-17,22,m,5)
			dot(0,-17,14,c)
			facet([0,-30,7,-17,0,-6,-7,-17],b)
	draw_set_transform(Vector2.ZERO)

func field_icon(x,y,k,sz,alpha,turn):
	draw_set_transform(Vector2(x,y),-.22+(PI*.5 if turn else 0.),Vector2.ONE*sz/400.)
	var c=Color(g.GUNS[k][4],alpha)
	var hi=c.lightened(.56)
	var ink=Color("15293f",alpha)
	var dark=Color("334a64",alpha)
	var brass=Color("ffd374",alpha)
	var pistol=k in [9,10,20]
	var heavy=k in [13,17]
	var shot=k in [14,18]
	if k==g.BLADE:
		box(-145,-16,113,32,ink,9)
		box(-50,-46,18,93,brass,6)
		draw_colored_polygon(PackedVector2Array([Vector2(-32,-29),Vector2(170,-28),Vector2(100,25),Vector2(-32,25)]),hi)
		seg(-25,21,102,21,c,9)
		draw_set_transform(Vector2.ZERO)
		return
	var left=-113 if pistol else -94
	if not pistol:
		box(-177,-21,108,31,ink,8)
		box(-184,-29,57,75,ink,9)
		box(-178,-23,43,52,c,8)
		box(-167,-12,27,9,hi,3)
		box(47,-16,134,19,ink,5)
		box(150,-21,37,29,dark,5)
		for j in 3:box(157+j*9,-19,4,22,c,2)
	seg(left+44,14,left+25,80,ink,39)
	seg(left+43,16,left+28,77,dark,25)
	box(left+8,73,39,11,c,3)
	ring(left+72,23,19,ink,6)
	if heavy:
		box(-18,10,80,73,ink,12)
		for j in 6:box(-11+j*11,24,7,43,brass,3)
		seg(107,0,139,62,ink,8)
	elif not pistol and not shot:
		seg(6,8,22,76,ink,38)
		seg(6,8,22,75,dark,25)
		box(4,69,44,11,c,5)
	var width=238 if pistol else (223 if k!=11 else 187)
	box(left,-37,width,64,ink,10)
	box(left+4,-32,width-9,35,c,7)
	box(left+10,-30,width-29,8,hi,4)
	box(left+6,6,width-21,12,dark,5)
	for j in 5:box(left+12+j*12,-20,6,18,ink,2)
	if shot:
		box(42,-4,128,29,dark,6)
		for j in 5:box(59+j*13,-3,7,23,brass,3)
	elif k in [15,16]:
		box(-43,-67,52,39,ink,6)
		box(-81,-73,142,28,dark,7)
		for t in [-77,39]:
			box(t,-82,29,46,ink,7)
			box(t+6,-80,10,40,c,4)
	elif k==10:
		dot(-7,0,45,ink)
		dot(-7,0,36,dark)
		for j in 6:dot(-7+cos(j*TAU/6)*21,sin(j*TAU/6)*21,7,brass)
	elif not pistol:
		box(-51,-60,54,32,ink,6)
		box(-44,-55,42,14,hi,4)
	if k==19:
		for j in 3:box(34+j*21,-42,10,68,hi,4)
	draw_set_transform(Vector2.ZERO)
