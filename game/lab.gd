extends "res://campus_rooms.gd"

func arena(x,z,sport):
	var side=-1 if sport else 1
	var name_="篮球馆" if sport else "知行礼堂"
	var id=region(name_,x,z,22,24,0,"ffc16c",Vector3(x,0,z+13.5))
	districts[id].doors.append(Vector3(x,0,z-13.5))
	reserved.append(Rect2(x-12,z-13,24,26))
	var hub=x-side*1.5
	# Long rectangular nave with a semicircular wall facing the quad.
	_post(hub,z,-.24,.033,12,"c99661" if sport else "986156")
	_post(hub,z,9.6,10.1,12.46,IVORY)
	_b(x-side*6,.018,z,11,.04,24,"c99661" if sport else "986156")
	_b(x-side*6,10,z,11.5,.6,24.9,STEEL)
	box(x-11*side,0,z,.48,10,24,CLAY)
	for i in 24:
		var a=PI*(i+.5)/24.-PI*.5
		var nx=side*cos(a)
		var nz=sin(a)
		var pos=Vector3(hub+12*nx,0,z+12*nz)
		var rot=Basis(Vector3.UP,atan2(nx,nz))
		var edge=i in [0,1,22,23]
		var h=3.8 if edge else 0.
		_b(pos.x,(h+9.75)*.5,pos.z,1.68,9.75-h,.34,GLASS,rot)
		_b(pos.x+nx*.31,(h+9.75)*.5,pos.z+nz*.31,.34,9.75-h,.56,CLAY,rot)
		_b(pos.x,4.32,pos.z,1.7,.43,.85,IVORY,rot)
		if not edge:
			_b(pos.x,1.,pos.z,1.68,2.,.46,TEAL,rot)
			for j in [-.4,.4]:
				var q=pos+rot.x*j
				loft.obstacle(Rect2(q.x-.41,q.z-.41,.82,.82),0,10)
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(1.68,9.75-h,.35)
		shape.transform=Transform3D(rot,pos+Vector3.UP*(h+9.75)*.5)
		_body.add_child(shape)
	for s in [-1,1]:
		box(x-side*6.5,0,z+12*s,9,9.8,.46,CLAY)
		_b(x,6.88,z+12*s,4.3,6.24,.51,GLASS)
		_b(x,3.57,z+12*s,5.5,.95,.69,TEAL)
		_tag(name_,x,3.58,z+12.4*s,.53,IVORY,0 if s==1 else 180)
		bin(id,"locker" if sport else "audio",x-side*8,0,z+10.72*s,0 if s==-1 else 180)
	for j in range(-10,11,4):
		_b(x-side*6,10.51,z+j,11.4,.32,2.75,GLASS)
		_b(x,8.8,z+j,13,.52,.52,STEEL)
		_lit(x,8.48,z+j,10,.16,.24,IVORY)
	if sport:
		for j in range(-7,8):_b(x+j,.047,z,.98,.014,19.9,"c2844a" if j%2 else "ce955a")
		for i in 40:
			var a=TAU*i/40.
			_b(x+sin(a)*2,.065,z+cos(a)*2,.36,.015,.13,IVORY,Basis(Vector3.UP,a))
		_b(x,.065,z,13,.02,.1,IVORY)
		for s in [-1,1]:
			_b(x+6.5*s,.065,z,.12,.02,19,IVORY)
			_b(x,.065,z+s*9.5,13,.02,.13,IVORY)
			_b(x,.059,z+s*7.4,4.6,.018,4,TEAL)
			hoop(x,z+s*9,0 if s<0 else 180)
			for k in range(3):
				box(x+8+k,0,z+4*s,1,.59+k*.44,6,STEEL)
				_b(x+8+k,.68+k*.44,z+4*s,.74,.18,6,SKY)
		bin(id,"cooler",x-7,0,z,90)
	else:
		box(x,0,z-7,13,.59,4.6,OAK)
		box(x,0,z-9.3,13,7,.36,WINE)
		_b(x,4.5,z-9,9.5,4.52,.24,IVORY)
		_tag("知 行 讲 堂",x,4.5,z-8.8,.93,TEAL)
		for s in [-1,1]:
			for j in 4:
				box(x+s*4.3,0,z+j*2,5.35,.49,.86,WINE)
				for k in 5:_b(x+s*(2.2+k*1.04),.86,z+j*2+.41,.98,.96,.19,"b94e38")
			for j in 4:_post(x+s*(5+.42*j),z-8,.55,7.7,.32,"a33133")
		bin(id,"brief",x,0,z-3.7,0,true)

func vault_hall():
	var id=region("校史密库",43,0,26,22,-10,"ff9977",BACK)
	deck(30,-11,56,11,-10,"495461")
	deck(30,-11,56,11,-4,NAVY,false)
	for s in [-1,1]:
		box(43,-10,10.8*s,26,6,.4,TEAL)
		box(43+12.8*s,-10,0,.4,6,22,NAVY)
		_lit(43,-5,10.54*s,26,.08,.12,SUN)
		_lit(43+12.52*s,-5,0,.14,.08,22,SUN)
		for j in 4:
			shelf(35+j*5,-10,10*s)
			_lit(35+j*5,-4.5,0,.24,.16,18,IVORY)
		for xx in [37,49]:
			box(xx,-10,5*s,2.18,2.47,2.12,CLAY)
			_b(xx,-8,5*s,2.26,.11,2.22,SUN)
		bin(id,"strong" if s==1 else "film",54,-10,s*7,-90)
	_tag("安 科  ·  校 史 密 库",55.52,-6.1,0,.72,SUN,-90)
	panel_at(BACK,"返回主楼",SIGNAL,-1)
	lamp(44,-5.7,0,"ffc799",14.)
	_finish()
