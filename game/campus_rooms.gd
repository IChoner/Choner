extends "res://campus_land.gd"

# Ground and upper floors use the same local north/south wall convention.
func facade(x,z,w,d,y,tint,sign_,entry):
	for side in [-1,1]:
		var edge=z+side*d*.5
		var gap=2.1 if entry else 0.
		for s in [-1,1]:
			var cx=x+s*(w*.5+gap)*.5
			var span=w*.5-gap
			box(cx,y,edge,span,1.04,.35,tint)
			box(cx,y+3.34,edge,span,1.53,.35,tint)
			var count=ceili(span/2.9)
			if y==5 and side==1:
				for j in count:
					loft.pane(x+s*(gap+(j+.5)*span/count),edge,span/count-.21,.055)
					loft.windows[-1].position.y=y+2.11
			for i in count+1:
				var px=x+s*(gap+i*span/count)
				box(px,y+1.04,edge,.21,2.3,.35,STEEL)
				_b(px,y+2.47,edge+side*.23,.16,4.84,.36,tint)
			_b(cx,y+2.94,edge,span,.09,.32,STEEL)
			_b(cx,y+1.05,edge,span,.125,.54,IVORY)
		if entry:
			box(x,y+3.55,edge,4.35,1.4,.4,tint)
			_b(x,y+3.85,edge+side*.64,5.9,.21,1.65,IVORY)
			_b(x,y+3.35,edge+side*.24,5.08,.85,.2,TEAL)
			_tag(sign_,x,y+3.38,edge+side*.36,.49,IVORY,0 if side==1 else 180)
			for s in [-1,1]:_lit(x+s*2.03,y+1.52,edge+side*.1,.102,3.04,.38,SIGNAL)
		var ex=x+side*w*.5
		box(ex,y,z,.36,4.88,d,IVORY)
		_b(ex+side*.19,y+2.2,z,.13,2.52,d-.44,GLASS)
		for i in range(0,int(d),3):_b(ex+side*.25,y+2.5,z-d*.5+i,.29,5,.55,tint)
		_b(ex-side*.21,y+1,z,.12,1.95,d-.04,TEAL)
		_b(ex-side*.28,y+2,z,.12,.086,d-.04,OAK)
	for s in [-1,1]:
		_b(x,y+4.76,z+s*d*.5,w+.54,.45,.69,IVORY)
		_b(x+s*w*.5,y+4.76,z,.69,.46,d,IVORY)

func stair(x,z,y):
	slope(x-5,y,x+5,y+5,z,3.6,IVORY)
	for s in [-1,1]:
		var side=z+s*1.8
		_rect(x,side,9.9,.17,6.,false,y)
		_b(x,y+2.2,side,10.08,4.45,.31,TEAL)
		_tag("上 楼  →" if s==1 else "←  上 楼",x,y+2.15,side+.17*s,.53,IVORY,0 if s==1 else 180)
		_b(x,y+3.8,side+.18*s,10,.14,.06,SUN)
	_b(x-5,y+5.45,z,.14,1.,3.65,STEEL)
	_rect(x-5,z,.14,3.65,1.,false,y+5)
	loft.obstacle(Rect2(x-5.07,z-1.8,.14,3.6),y+5,1.)

func building(n,x,z,w,d,names,styles):
	var north=z-d*.5
	var south=z+d*.5
	var left=x-w*.5
	var right=x+w*.5
	var floors=names.size()
	var tint=CLAY if n not in [24,28,3] else STEEL
	reserved.append(Rect2(left-1,north-2.4,w+2,d+4.8))
	for i in floors:
		var y=i*5
		var entry=Vector3(x,0,south+1.45) if i==0 else Vector3(x+6,y,north+3 if i==1 else south-3)
		var code=region(names[i],x,z,w,d,y,["75edd0","8acbff","ffc681"][i],entry)
		if i==0:
			districts[code].doors.append(Vector3(x,0,north-1.45))
			_b(x,.017,z,w,.034,d,"d8cbb4" if n!=28 else ICE)
			for j in range(1,int(w),2):_b(left+j,.039,z,.026,.01,d,"ac9f89")
			for j in range(1,int(d),2):_b(x,.039,north+j,w,.01,.026,"ac9f89")
		else:
			var cut=north+3 if i==1 else south-3
			for r in [[left,north,right,cut-1.8],[left,cut+1.8,right,south],[left,cut-1.8,x-5,cut+1.8],[x+5,cut-1.8,right,cut+1.8]]:
				deck(r[0],r[1],r[2],r[3],y,"d7cbb8")
		facade(x,z,w,d,y,tint,names[i],i==0)
		if i+1<floors:stair(x,north+3 if i==0 else south-3,y)
		for j in range(3,int(w),5):
			for k in range(3,int(d),6):
				if (i+1<floors and absf(left+j-x)<5.5 and absf(north+k-(north+3 if i==0 else south-3))<2.1):continue
				_b(left+j,y+4.57,north+k,2.44,.19,.63,STEEL)
				_lit(left+j,y+4.46,north+k,2.27,.06,.48,"fff7da")
		furnish(code,styles[i],x,y,z,w,d,n)
		if floors>1:
			_tag("%d  层"%(i+1),left+.35,y+2.36,z,.67,TEAL,90)
			_tag("%d  层"%(i+1),right-.35,y+2.36,z,.67,TEAL,-90)
		_finish()
	var h=floors*5
	deck(left-.25,north-.25,right+.25,south+.25,h,IVORY,false)
	if n==9:
		for side in [-1,1]:
			for i in 49:
				var px=left+i*w/48.
				_b(px,9.6,z+side*(d*.5+.48),.22,11.2,.72,CLAY)
			_b(x,4.5,z+side*(d*.5+.87),17,1.31,.24,CLAY)
			_tag("安 徽 科 技 工 程 大 学",x,4.56,z+side*(d*.5+1.01),.87,"ffebac",0 if side==1 else 180)
		_b(x,h+.5,z,w+.9,.66,d+.9,IVORY)
		_b(x,h+1,z,19,.74,6,GLASS)
		for j in 13:_b(x-9+j*1.5,h+1.4,z,.12,.18,6,STEEL)
	elif n in [20,21]:
		for j in 11:_b(x,h+.2+j*.28,z,w+1.6-j*.72,.32,d+1.6-j*.87,"c34c32")
	elif n==3:
		for j in 3:
			var width=w-j*3.5
			var xx=left+width*.5
			var zz=z-j*1.8
			var depth=d-j*3.6
			_b(xx,h+2+j*4,zz,width,4,depth,GLASS)
			_b(xx,h+4+j*4,zz,width+.53,.35,depth+.53,IVORY)
			for k in range(0,int(width)+1,2):_b(left+k,h+2+j*4,zz,.12,4,depth+.08,IVORY)
			_b(xx,h+2+j*4,zz,width+.15,.14,depth+.14,IVORY)
		_tag("未 来 大 厦",x,4.41,south+.4,.52,IVORY)
	else:
		# Set back the service storeys to keep the playable windows clear.
		for j in (2 if n in [6,25,26,4] else 1):
			_b(x,h+1.4+j*2.9,z,w-.25,2.8,d-.25,GLASS)
			_b(x,h+2.8+j*2.9,z,w+.33,.35,d+.33,IVORY)
			for k in range(0,int(w)+1,3):_b(left+k,h+1.4+j*2.9,z,.52,2.8,d+.06,tint)
		_b(left+2,h+3.4+(2.9 if n in [6,25,26,4] else 0),z,3,1,2,STEEL)

func table(x,y,z,pc=false):
	box(x,y,z,2.25,.88,1.02,STEEL)
	_b(x,y+.9,z,2.42,.13,1.18,OAK)
	for s in [-1,1]:_b(x+s*.76,y+.44,z+.52,.62,.63,.05,IVORY)
	if pc:
		_b(x,y+1.18,z,.18,.5,.23,NAVY)
		box(x,y+1.23,z,1.29,.71,.14,INK)
		_lit(x,y+1.58,z+.08,1.16,.59,.04,"49a6b6")
		_b(x,y+1,z+.38,.81,.052,.26,INK)
	else:
		for j in 3:_b(x+.35,y+1+j*.066,z,.62,.064,.42,[TEAL,IVORY,CLAY][j])
	box(x,y,z+1,.77,.52,.67,TEAL)
	_b(x,y+.84,z+1.3,.75,.63,.11,OAK)

func shelf(x,y,z):
	box(x,y,z,2.5,2.72,.76,"815437")
	for i in 4:
		_b(x,y+.22+.62*i,z,2.6,.11,.94,OAK)
		for j in 9:
			var h=.35+((j*3+i)%4)*.058
			_b(x-1.06+j*.26,y+.28+i*.62+h*.5,z+.36,.21,h,.16,[TEAL,WINE,IVORY,STEEL,SUN][(i*2+j)%5])

func furnish(id,style,x,y,z,w,d,n):
	var left=x-w*.5
	var right=x+w*.5
	var north=z-d*.5
	var south=z+d*.5
	var broad=w>=20
	var tall=n in [9,3,23,20,28]
	var kinds={"展":["film","brief"],"机":["pc","server"],"阅":["film","brief"],"课":["locker","brief"],"办":["pc","brief"],"医":["cooler","makeup"],"仓":["locker","audio"],"宿":["locker","makeup"],"食":["cash","cooler"]}[style]
	var kind="strong" if (n==9 and y==0) or (n in [3,20,28,23] and y==5) else kinds[1]
	bin(id,kinds[0] if y<10 else "pc",left+1.8,y,north+1.,0,kinds[0] in ["pc","brief","cash"] or y==10)
	if w>=16 or n in [21,36]:bin(id,kind,right-1.85,y,south-1.1,180,kind=="brief")
	if tall and w>=20:
		for s in [-1,1]:
			var xx=x+s*(w*.5-4.35)
			if d>=14 and n!=28:
				for t in [-1,1]:
					box(xx,y,z+t*(d*.25+.84),.23,4.7,d*.5-1.68,IVORY)
					_b(xx,y+1,z+t*(d*.25+.84),.26,1.86,d*.5-1.68,TEAL)
				_b(xx,y+4,z,.25,1.45,3.4,TEAL)
				_tag("资料室" if s<0 else "值班室",xx-s*.15,y+3.69,z,.38,IVORY,-90*s)
				if s<0:shelf(left+2.24,y,south-1.)
				else:table(right-2.1,y,north+1.1,true)
	if n==9:
		if y==0:panel_at(LOCK,"密库专梯",CORAL,1)
		if y==5:panel_at(BIOS,"录入掌纹",SIGNAL,-1)
		for s in [-1,1]:
			for j in [-1,1]:
				var xx=x+8*s
				var zz=z+5.65*j
				box(xx,y,zz,.78,4.8,.78,CLAY)
				_b(xx,y+1.27,zz,.94,.15,.94,SUN)
				if y==5:shelf(xx+s*3.3,y,zz)
				elif y==10:table(xx+s*3.3,y,zz,true)
				else:exhibit(xx+s*3.3,y,zz)
		return
	var offset=minf(4.4,w*.24)
	for s in [-1,1]:
		var xx=x+offset*s
		var zz=z+(.04 if tall else -.56)
		if tall and y==5 and n==3:zz=z-.64
		if not tall and w<16 and s==-1:continue
		match style:
			"展":exhibit(xx,y,zz)
			"机","办","课":
				table(xx,y,zz,style!="课")
				if w>25:table(xx+s*4.2,y,zz,style=="机")
			"阅":
				shelf(xx,y,zz)
				if w>26:shelf(xx+s*4.4,y,zz)
			"宿":
				box(xx,y,z,2.35,.56,1.37,OAK)
				_b(xx,y+.63,z,2.29,.18,1.37,IVORY)
				_b(xx,y+.77,z,1.31,.15,1.3,TEAL)
				_b(xx+.81,y+.84,z,.45,.21,1.14,IVORY)
				for a in [-1,1]:
					_b(xx+a*1.16,y+1.12,z,.12,2.24,1.46,STEEL)
				_b(xx,y+2.04,z,2.33,.23,1.37,OAK)
				_b(xx,y+2.23,z,2.33,.17,1.37,IVORY)
			"医":
				box(xx,y,zz,2.54,.82,1.34,ICE)
				_b(xx+.89,y+.95,zz,.64,.24,1.26,IVORY)
				_b(xx-.42,y+.88,zz,1.56,.18,1.37,"75bfbe")
				_post(xx-1.25,zz,y,y+2.6,.04,STEEL)
				_b(xx-1.1,y+2.18,zz,.26,.52,.22,BLUE)
			"仓":
				for j in 2:box(xx,y+j*1.13,zz,2,1.1,1.47,OAK)
				_b(xx,y+1.14,zz,.24,2.3,1.5,STEEL)
			"食":
				box(xx,y,z,2.5,.9,1.3,IVORY)
				for j in [-1,1]:box(xx,y,z+j*1.2,2.5,.48,.45,CLAY)
				for j in 3:_post(xx-.8+.8*j,z,y+.9,y+1.04,.26,TEAL)
	if style=="课" and (not tall or y>0):
		_b(x-w*.5+.31,y+2.4,z,.14,2.31,4.9,OAK)
		_b(x-w*.5+.4,y+2.4,z,.08,2.12,4.7,"134636")
		_tag("高等数学    第三讲",left+.46,y+2.83,z,.33,IVORY,90)
		_tag("函数的极限与连续",left+.46,y+2.15,z,.28,IVORY,90)
	elif style=="医" and y==0:
		_b(x+3.48,y+3.5,south+.51,1.36,.4,.19,RED)
		_b(x+3.48,y+3.5,south+.51,.4,1.36,.19,RED)
	if tall and style=="课" and y==0:
		var board_z=north+4.99
		_b(x,y+2.63,board_z,6.5,2.36,.16,OAK)
		_b(x,y+2.63,board_z+.1,6.32,2.2,.09,"17473f")
		_tag("高等数学    第三讲",x,y+3.06,board_z+.17,.4,IVORY)
		_tag("函数的极限与连续",x,y+2.31,board_z+.17,.32,IVORY)
		for i in 5:_b(x+1.6+i*.2,y+1.59,board_z+.23,.15,.06,.1,IVORY)
	if broad and not tall and w>=21:shelf(left+2,y,south-.84)
	if style=="课" and w>25 and not tall:
		for j in [-1,1]:
			for k in [4.4,8.6]:table(x+j*k,y,z+2.21)
	if style=="机" and w>25:
		for j in [-1,1]:table(x+j*8.6,y,z+2.4,true)

func exhibit(x,y,z):
	box(x,y,z,1.97,1.16,1.84,IVORY)
	_b(x,y+1.19,z,2.12,.11,1.94,TEAL)
	_post(x,z,y+1.22,y+1.42,.54,OAK)
	for i in 4:_b(x,y+1.95,z,.82,1.03,.82,SUN,Basis(Vector3.UP,i*.39)*Basis(Vector3.BACK,.65))
