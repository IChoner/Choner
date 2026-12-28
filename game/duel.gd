extends RefCounted

# Two peers over a framed TCP stream. Only authentication uses string payloads.
# The host owns hit tests and grants one exclusive lease per shared container.
const PORT=38621
const PROTO=3000
var recovery=preload("res://resume23.gd").new()
var server:TCPServer
var socket:StreamPeerTCP
var link:PacketPeerStream
var host=false
var state="idle"
var address=""
var message=""
var ips=[]
var deadline=0
var last_seen=0
var heartbeat=0
var opponent=-1
var arena=0
var tier=0
var guest_ready=false
var playing=false
var match_seed=0
var old_route=0
var previous_tier=0
var next_frame=0.
var target=Vector3.ZERO
var c_lock=-1
var pending=-1
var leased=null
var signature=0
var bodies={}
var drop_id=0
var fire_clock=0
var confirmed_rounds={}
var last_hit=-1
var g

# Direct LAN and local TCP tunnel share the game protocol.
var tunnel=false
var local_port="38621"
var secret=""
var reveal=false
var focus="address"
var selected=false
var tip=""
var query=-1
var remote_port=PORT
var crypto=Crypto.new()
var nonce=""
var client_nonce=""
var delay_ms=-1
var sent_at=-1
var retry_at=0
var chosen_ip=0

func parse_port(s):
	if s.length()>5 or s.is_empty():return 0
	for c in s:
		if not c in "0123456789":return 0
	var number=int(s)
	return number if number>0 and number<=65535 else 0

func endpoint(s):
	s=s.strip_edges().to_lower().replace("：",":").trim_prefix("tcp://")
	if s.count(":")>1:return []
	var name=s.get_slice(":",0)
	var port=parse_port(s.get_slice(":",1)) if ":" in s else PORT
	if tunnel and ":" not in s:return []
	if not port or name.is_empty() or name.length()>253 or name=="0.0.0.0":return []
	if name.is_valid_ip_address():return [name,port]
	var labels=name.split(".")
	if labels[-1].is_valid_int():return []
	for part in labels:
		if part.is_empty() or part.length()>63 or part.begins_with("-") or part.ends_with("-"):return []
		for c in part:
			if not c in "abcdefghijklmnopqrstuvwxyz0123456789-":return []
	return [name,port]

func valid_code(s):
	if s=="":return not tunnel
	if s.length()<8 or s.length()>24:return false
	for c in s:
		if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":return false
	return true

func set_focus(field):
	focus=field
	selected=field=="local_port"
	message=""
	tip=""

func paste(s):
	s=s.strip_edges().replace("：",":")
	if s.is_empty() or s.length()>300:
		message="剪贴板内容为空或过长"
		return
	if "#" in s or ":" in s or "." in s:focus="address"
	if focus=="address":
		var fields=s.split("#")
		var pair=endpoint(fields[0])
		if fields.size()>2 or pair.is_empty():
			message="地址格式有误，请粘贴域名或地址和端口"
			return
		if fields.size()==2 and not valid_code(fields[1]):
			message="邀请中的密码应为 8 至 24 位字母或数字"
			return
		if state=="listen" and fields.size()>1:
			message="请只粘贴樱花提供的公网地址和端口"
			return
		address=pair[0]+":"+str(pair[1])
		if fields.size()==2:
			secret=fields[1]
			reveal=false

	elif focus=="secret":
		if not valid_code(s):
			message="密码应为 8 至 24 位字母或数字"
			return
		secret=s
	else:
		if not parse_port(s):
			message="本机端口范围为 1 至 65535"
			return
		local_port=s
	message=""
	tip="已填入地址和密码" if "#" in s else "已粘贴"
	selected=false

func local_address():
	if tunnel:return "127.0.0.1:"+local_port
	if ips.is_empty():return ""
	return ips[chosen_ip]+":"+local_port

func invite():
	var dest=address if tunnel else local_address()
	var pair=endpoint(dest)
	if not tunnel and dest=="":
		message="未发现局域网地址，请检查网络连接"
		return ""
	if pair.is_empty():
		message="请先粘贴樱花提供的公网地址和端口"
		return ""
	return pair[0]+":"+str(pair[1])+("#"+secret if secret!="" else "")

func copy_invite():
	var code=invite()
	if code!="":
		DisplayServer.clipboard_set(code)
		message=""
		tip="已复制邀请，内含密码，请只发给好友" if secret!="" else "已复制房主地址"

func editable():
	return state=="idle" or (state=="listen" and tunnel and host and focus=="address")

func type_address(code,ev):
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if state=="idle":lobby("join")
		return
	if not editable():return
	if ev.ctrl_pressed:
		if code==KEY_V:paste(DisplayServer.clipboard_get())
		elif code==KEY_C:DisplayServer.clipboard_set(get(focus))
		elif code==KEY_A:selected=true
		return
	if code==KEY_TAB and state=="idle":
		set_focus({"address":"secret","secret":"local_port","local_port":"address"}[focus])
		return
	var s=get(focus)
	var key=""
	if code==KEY_BACKSPACE:s="" if selected else s.left(maxi(0,s.length()-1))
	elif code==KEY_DELETE:s=""
	else:
		if ev.unicode>31:key=String.chr(ev.unicode).replace("：",":")
		elif code in [KEY_PERIOD,KEY_KP_PERIOD]:key="."
		elif code==KEY_SEMICOLON and ev.shift_pressed:key=":"
		elif code==KEY_MINUS:key="-"
		elif code>=KEY_0 and code<=KEY_9:key=str(code-KEY_0)
		elif code>=KEY_KP_0 and code<=KEY_KP_9:key=str(code-KEY_KP_0)
		elif code>=KEY_A and code<=KEY_Z:key=String.chr(code if ev.shift_pressed else code+32)
		if key=="":return
		var allowed="0123456789"
		if focus!="local_port":allowed+="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
		if focus=="address":allowed+=".:-"
		if key not in allowed:return
		if selected:s=""
		if s.length()<{"address":259,"secret":24,"local_port":5}[focus]:s+=key
	set(focus,s)
	selected=false
	message=""
	tip=""

func cancel_query():
	if query>=0:IP.erase_resolve_item(query)
	query=-1

func connect_ip(ip):
	if not ip.is_valid_ip_address() or ip=="0.0.0.0":
		close("域名未解析到有效地址")
		return
	if not tunnel and not private_ip(ip):
		close("局域网请用内网地址，公网请切换到樱花穿透")
		return
	socket=StreamPeerTCP.new()
	if socket.connect_to_host(ip,remote_port)!=OK:
		close("无法连接，请检查地址和端口")
		return
	state="connect"
	deadline=Time.get_ticks_msec()+10000

func latency():
	if state=="idle":return "已断开"
	if delay_ms<0:return "测速中"
	if Time.get_ticks_msec()-last_seen>3500 or (sent_at>=0 and Time.get_ticks_msec()-sent_at>2000):return "连接不稳"
	return str(delay_ms)+" 毫秒"

func private_ip(ip):
	if not ip.is_valid_ip_address() or ":" in ip:return false
	var parts=ip.split(".")
	if parts.size()!=4:return false
	return parts[0] in ["10","127"] or (parts[0]=="192" and parts[1]=="168") or (parts[0]=="172" and int(parts[1])>=16 and int(parts[1])<=31) or (parts[0]=="169" and parts[1]=="254")

func enter(game):
	g=game
	close()
	message=""
	chosen_ip=0
	set_focus("address")
	ips=[]
	for ip in IP.get_local_addresses():
		if private_ip(ip) and not ip.begins_with("127.") and ip not in ips:ips.append(ip)
	if ips.any(func(ip):return not ip.begins_with("169.254.")):ips=ips.filter(func(ip):return not ip.begins_with("169.254."))
	if game.testing:ips=["127.0.0.1"]
	game.panel("lan")

func close(reason=""):
	recovery.clear()
	cancel_query()
	delay_ms=-1
	sent_at=-1
	reveal=false
	tip=""
	nonce=""
	client_nonce=""
	if link!=null:link.stream_peer=null
	if socket!=null:socket.disconnect_from_host()
	if server!=null:server.stop()
	server=null
	socket=null
	link=null
	state="idle"
	guest_ready=false
	opponent=-1
	c_lock=-1
	pending=-1
	leased=null
	signature=0
	message=reason

func valid_loadout(d):
	if not g.pending.is_empty():return "请先处理待入库物品"
	if not g.disk_ok:return "请先检查存档目录"
	if not g.allows_ammo(d,g.grade):return g.ammo_rule(d)
	if g.carried(0)<1:return "请先在出发配装中装入主枪弹"
	if g.rig_used()>g.rig+1:return "请先整理胸挂"
	if not g.unlocked[g.gun_id] or not g.allows(d,g.gun_id):return "需装备 %d 至 %d 级枪械"%[d+1,d+2]
	return ""

func lobby(action):
	if g.overlay!="lan" or g.screen!="base":return
	if action=="stop":
		if host:
			secret=""
			address=""
		close()
		return
	if state=="room":
		if action=="ready" and not host:
			guest_ready=not guest_ready
			send(["ready",int(guest_ready)])
		elif action=="start" and host and guest_ready:
			match_seed=g.rng.randi_range(100,2000000000)
			send(["go",match_seed])
			launch()
		return
	if action=="reveal":
		reveal=not reveal
		return
	if action=="copy" and state=="listen":
		copy_invite()
		return
	if action=="cycle" and ips.size()>1:
		chosen_ip=(chosen_ip+1)%ips.size()
		tip=""
		return
	if action=="address" and (state=="idle" or (state=="listen" and tunnel)):
		set_focus("address")
		return
	if action=="paste" and editable():
		set_focus("address")
		paste(DisplayServer.clipboard_get())
		return
	if state!="idle":return
	if action in ["lan","tunnel"]:
		if tunnel!=(action=="tunnel"):
			tunnel=action=="tunnel"
			secret=""
			address=""
			reveal=false
			set_focus("address")
		return
	if action in ["local_port","secret"]:
		set_focus(action)
		return
	if action=="random":
		secret=crypto.generate_random_bytes(6).hex_encode()
		reveal=false
		set_focus("secret")
		return
	message=""
	tip=""
	if action=="host":
		arena=g.map_id
		tier=g.difficulty
		message=valid_loadout(tier)
		if message!="":return
		if parse_port(local_port)==0:
			message="本机端口范围为 1 至 65535"
			return
		local_port=str(int(local_port))
		if tunnel and secret=="":secret=crypto.generate_random_bytes(6).hex_encode()
		if not valid_code(secret):
			message="房间密码应为 8 至 24 位字母或数字"
			return
		server=TCPServer.new()
		if server.listen(int(local_port),"127.0.0.1" if g.testing or tunnel else "0.0.0.0")!=OK:
			close("端口被占用，请更换本机端口并同步修改映射")
			return
		host=true
		state="listen"
		set_focus("address")
		retry_at=0
	elif action=="join":
		var pair=endpoint(address)
		if pair.is_empty():
			message="请输入有效的域名或地址和端口，例如 game.example.com:12345"
			return
		if not valid_code(secret):
			message="请粘贴完整邀请，或填写 8 至 24 位房间密码"
			return
		host=false
		remote_port=pair[1]
		if pair[0].is_valid_ip_address():connect_ip(pair[0])
		else:
			query=IP.resolve_hostname_queue_item(pair[0],IP.TYPE_IPV4)
			if query<0:
				close("域名解析失败，请检查拼写")
				return
			state="resolve"
			deadline=Time.get_ticks_msec()+8500

# Prove possession of a room code without sending the code itself.
func proof(role,gun):
	var content=JSON.stringify([role,PROTO,nonce,client_nonce,tier,gun,arena])
	var key=("frog-room/"+secret).to_utf8_buffer()
	return crypto.hmac_digest(HashingContext.HASH_SHA256,key,content.to_utf8_buffer())

func verify_proof(role,gun,tag):
	return tag is String and tag.length()==64 and crypto.constant_time_compare(proof(role,gun).hex_encode().to_utf8_buffer(),str(tag).to_utf8_buffer())

func listen_again(reason):
	if link!=null:link.stream_peer=null
	if socket!=null:socket.disconnect_from_host()
	socket=null
	link=null
	state="listen"
	message=reason
	opponent=-1
	retry_at=Time.get_ticks_msec()+500

func handshake(a):
	var cmd=a[0]
	if not host and cmd=="hello" and nonce=="":
		if a.size()!=7 or a[1]!=PROTO or (a[6]!=0 and a[6]!=1) or int(a[2]) not in [0,1,2,3] or int(a[3]) not in range(g.PRIMARY) or not a[4] is String or a[4].length()!=32:
			close("版本不一致，请双方更新至 3.0.0")
			return
		if (a[5]!=0)!=(secret!=""):
			close("请填写房间密码" if a[5]!=0 else "此房间无需密码，请清空密码")
			return
		arena=int(a[6])
		tier=int(a[2])
		message=valid_loadout(tier)
		if message!="":
			close(g.LEVELS[tier]+"房间  ·  "+message)
			return
		opponent=int(a[3])
		nonce=a[4]
		client_nonce=crypto.generate_random_bytes(16).hex_encode()
		send(["join",PROTO,g.gun_id,client_nonce,proof("guest",g.gun_id).hex_encode()])
	elif host and cmd=="join":
		if a.size()!=5 or a[1]!=PROTO or int(a[2]) not in range(g.PRIMARY) or not g.allows(tier,int(a[2])) or not a[3] is String or a[3].length()!=32:
			listen_again("版本或装备不匹配，仍在等待好友")
			return
		client_nonce=a[3]
		if not verify_proof("guest",int(a[2]),a[4]):
			send(["reject"])
			state="reject"
			deadline=Time.get_ticks_msec()+250
			return
		opponent=int(a[2])
		send(["accepted",proof("host",g.gun_id).hex_encode()])
		server.stop()
		state="room"
		message=""
		tip=""
	elif not host and cmd=="accepted" and a.size()==2 and nonce!="":
		if not verify_proof("host",opponent,a[1]):
			close("房主验证失败，请核对邀请")
			return
		state="room"
	elif not host and cmd=="reject":close("房间密码错误，请重新输入")

func attach():
	nonce=""
	client_nonce=""
	heartbeat=0
	sent_at=-1
	delay_ms=-1
	deadline=Time.get_ticks_msec()+8500
	link=PacketPeerStream.new()
	link.stream_peer=socket
	socket.set_no_delay(true)
	state="auth"
	last_seen=Time.get_ticks_msec()
	if host:
		nonce=crypto.generate_random_bytes(16).hex_encode()
		send(["hello",PROTO,tier,g.gun_id,nonce,int(secret!=""),arena])

func send(a):
	if state=="field" and a[0] not in ["ping","pong","pos","bye"]:
		a=recovery.track(a)
	wire(a)

func wire(a):
	if link!=null and socket.get_status()==StreamPeerTCP.STATUS_CONNECTED:
		link.put_packet(JSON.stringify(a).to_utf8_buffer())

func launch():
	recovery.start(self)
	secret=""
	address=""
	old_route=g.exit_at
	previous_tier=g.difficulty
	g.map_id=arena
	g.difficulty=tier
	g.exit_at=1 if host else 0
	playing=true
	state="load"
	fire_clock=0
	confirmed_rounds.clear()
	next_frame=0.
	drop_id=0
	last_hit=-1
	bodies.clear()
	g.start_game()

func synced():
	target=g.units[1].p
	for j in g.pickups.size():
		g.pickups[j].net_id=j
		bodies[j]=g.pickups[j]
	state="loaded"
	send(["loaded",layout_hash()])

func layout_hash():
	var ids=[]
	for c in g.pickups:
		ids.append(c.items.map(func(o):return o.id))
	return hash(ids)

func lost(reason):
	if host and state in ["auth","reject"]:
		listen_again("连接未通过验证，仍在等待好友")
		return
	if playing and g.screen=="field":
		if state=="field" and g.units[1].alive and recovery.begin(self):return
		var was_loading=state in ["load","loaded"]
		close(reason)
		if was_loading:
			g.finish(true,"联机中止  ·  装备已退回",true)
			g.go_home()
			g.tell("同步失败，弹药与装备已退回",3.)
			return
		var u=g.units[1]
		u.alive=false
		u.body.visible=false
		g.tell("对方已断开  ·  可继续搜索并撤离",4.)
	else:close(reason)

func tick(dt):
	if state=="idle":return
	var now=Time.get_ticks_msec()
	if state=="recover":
		recovery.tick(self,now)
		return
	if state=="resolve":
		var result=IP.get_resolve_item_status(query)
		if result==IP.RESOLVER_STATUS_DONE:
			var resolved=IP.get_resolve_item_address(query)
			cancel_query()
			connect_ip(resolved)
		elif result!=IP.RESOLVER_STATUS_WAITING or now>deadline:close("域名解析失败，请检查樱花地址")
		return
	if state=="listen":
		if now>=retry_at and server.is_connection_available():
			socket=server.take_connection()
			if not private_ip(socket.get_connected_host()) or (tunnel and socket.get_connected_host()!="127.0.0.1"):
				socket.disconnect_from_host()
				socket=null
				return
			attach()
		return
	if socket==null:return
	socket.poll()
	var status=socket.get_status()
	if state=="reject":
		if now>=deadline or status!=StreamPeerTCP.STATUS_CONNECTED:listen_again("密码不符，已拒绝加入，房间仍开放")
		return
	if state=="auth" and now>deadline:
		lost("验证超时，请确认端口和游戏版本")
		return
	if state=="connect":
		if status==StreamPeerTCP.STATUS_CONNECTED:attach()
		elif status!=StreamPeerTCP.STATUS_CONNECTING or now>deadline:close("连接失败，请检查房主是否建房、地址及端口映射")
		return
	if state=="closing" and (now>deadline or status!=StreamPeerTCP.STATUS_CONNECTED):
		close()
		return
	if status!=StreamPeerTCP.STATUS_CONNECTED:
		lost("对方已离开房间")
		return
	if state=="load":return
	for n in 100:
		if link==null or link.get_available_packet_count()==0:break
		var packet=link.get_packet()
		if packet.size()>(512 if state=="auth" else 32768):
			lost("收到不兼容的消息")
			return
		var data=JSON.parse_string(packet.get_string_from_utf8())
		if not data is Array or data.is_empty() or not data[0] is String or data.size()>125:continue
		var valid=true
		for i in range(1,data.size()):
			if state=="auth" and data[i] is String and data[i].length()<=64:
				if (data[0]=="hello" and i==4) or (data[0]=="join" and i in [3,4]) or (data[0]=="accepted" and i==1):continue
			if not (data[i] is float or data[i] is int) or not is_finite(data[i]) or absf(data[i])>5000000000.:
				valid=false
				break
		if not valid:continue
		last_seen=now
		receive(data)
		if state in ["idle","load","listen","reject","recover"]:return
	if now-last_seen>(30000 if state=="loaded" else (8500 if state=="auth" else (4700 if state=="field" else 12000))):
		lost("连接超时，请重新加入")
		return
	if state in ["room","field"] and now>=heartbeat and (sent_at<0 or now-sent_at>=5000):
		heartbeat=now+1200
		sent_at=now
		send(["ping",now])
	if state=="field":
		next_frame-=dt
		if next_frame<=0.:
			next_frame=.04
			push_state()
			publish(false)

func receive(a):
	var cmd=a[0]
	var n=a.size()
	if cmd=="ping" and n==2 and state in ["room","field","loaded"]:
		send(["pong",a[1]])
		return
	if cmd=="pong" and n==2:
		if sent_at>=0 and a[1]==sent_at:
			delay_ms=maxi(1,Time.get_ticks_msec()-sent_at)
			sent_at=-1
		return
	if state=="closing":
		if cmd=="bye":close()
		return
	if state=="auth":
		handshake(a)
		return
	if state=="room":
		if host and cmd=="ready" and n==2:guest_ready=a[1]==1
		if not host and cmd=="go" and n==2 and guest_ready:
			match_seed=int(a[1])
			launch()
		return
	if state=="loaded" and cmd=="loaded" and n==2:
		if int(a[1])!=layout_hash():
			lost("地图不同步")
			return
		state="field"
		g.tell("双人争夺开始  ·  只有撤离才能带出物资",3.)
		push_state()
		return
	if state!="field" or g.screen!="field":return
	if cmd=="seen":
		if n==2:recovery.acknowledge(int(a[1]))
		return
	if cmd=="pos":
		if n==20:recovery.cutoff=0
	elif cmd!="bye":
		if not recovery.accept(self,a):return
		n=a.size()
	var u=g.units[1]
	match cmd:
		"pos":
			if n!=20:return
			var pos=point(a,1)
			if not inside(pos):return
			target=pos
			if u.p.distance_to(pos)>3.:u.p=pos
			u.height=clampf(a[4],0.,5.)
			u.dir=Vector3.FORWARD.rotated(Vector3.UP,a[5])
			u.body.tilt=clampf(a[6],-1.3,1.3)*.58
			u.body.crouch=clampf(a[7],0.,1.)
			u.body.prone=clampf(a[8],0.,1.)
			u.body.lean=clampf(a[9],-1.,1.)
			u.body.skid=clampf(a[10],0.,1.)
			u.body.air=a[11]>0
			u.speed=clampf(a[12],0.,12.)
			u.damage=clampi(int(a[13]),0,9)
			u.search=clampf(a[14],0.,1.)
			if not host and absf(g.time_left-a[15])>.28:g.time_left=clampf(a[15],0.,720.)
			var h=clampi(int(a[16]),0,6)
			var b=clampi(int(a[17]),0,6)
			var k=clampi(int(a[18]),0,5)
			if u.armor[0][0]!=h or u.armor[1][0]!=b or u.pack!=k:
				u.armor=[g.Outfit.piece(0,h),g.Outfit.piece(1,b)]
				u.pack=k
				u.body.wear(u.armor,k)
			u.reload=a[19]>0
		"equip":
			if n==2 and int(a[1]) in [u.original,g.SIDE,g.BLADE]:g.tactics.equip(g,u,int(a[1]))
		"toss":
			if n!=8 or not u.alive:return
			var k=int(a[1])
			var at=point(a,2)
			var v=point(a,5)
			if k not in range(6) or g.tactics.remote_throw_clock>Time.get_ticks_msec()+950 or at.distance_to(target)>5. or not inside(at) or v.length()>19.:return
			g.tactics.remote_throw_clock=maxi(Time.get_ticks_msec(),g.tactics.remote_throw_clock)+1000
			g.tactics.remote_counts[k]+=1
			g.tactics.launch(g,1,k,at,v)
		"blast":
			if not host and n==6 and int(a[1]) in [0,1] and int(a[2]) in range(6) and inside(point(a,3)):
				g.tactics.explode(g,int(a[1]),int(a[2]),point(a,3))
		"shot":
			if n!=10 or int(a[8])!=u.gun or not g.allows_ammo(tier,int(a[9])) or not u.alive or a[7]<1:return
			var at=point(a,1)
			var dir=point(a,4)
			if not inside(at) or at.distance_to(target)>5. or absf(dir.length()-1.)>.02:return
			var now=Time.get_ticks_msec()
			# Allow a small backlog when TCP batches a burst into one frame.
			var step_ms=97 if u.gun in [7,19] else int(g.GUNS[u.gun][3]*965.)
			if fire_clock>now+step_ms:return
			fire_clock=maxi(now-step_ms,fire_clock)+step_ms
			u.arm=.135
			var advance_time=clampf(delay_ms*.0005,0.,.075) if host else 0.
			g.launch_round(u,at,dir.normalized(),int(a[7]),advance_time,int(a[9]) if u.gun==u.original else 1)
		"hurt":
			if n==5 and not host and g.allows_ammo(tier,int(a[4])) and int(a[1]) in [-1,0,1] and int(a[3]) in [u.original,g.SIDE,g.BLADE]:g.hit(g.player,1,int(a[1]),int(a[2]),int(a[3]),clampi(int(a[4]),1,6))
		"ack":
			if n!=6 or a[5]<0 or a[5]>g.raid_shots+g.melee_ids.size():return
			g.raid_harm+=clampi(int(a[1]),0,10)
			if a[5]>0 and not confirmed_rounds.has(int(a[5])):
				confirmed_rounds[int(a[5])]=true
				if g.melee_ids.has(int(a[5])):g.melee_hits+=1
				else:g.raid_hits=mini(g.raid_shots,g.raid_hits+1)
			g.signal_hit(int(a[2]),int(a[3]),a[4]>0)
		"laugh":
			u.laugh=3.
			g.audio_at("laugh",u.p,25.)
			if u.p.distance_to(g.player.p)<25.:g.sound_mark.append({"p":u.p,"time":2.})
		"fog":
			if n==4 and point(a,1).distance_to(target)<5.:g.cloud(point(a,1))
		"window":
			if n==2 and int(a[1]) in range(g.city.loft.windows.size()):
				var pane=g.city.loft.windows[int(a[1])]
				pane.collision_layer=0
				pane.visible=false
		"power":g.market.power=90.
		"drop":
			if n==6 and inside(point(a,2)) and int(a[5]) in range(g.AMMO) and int(a[1])>=1000 and not bodies.has(int(a[1])) and bodies.size()<700:
				var c=g.add_case(point(a,2),"bag",[int(a[5])],true)
				c.net_id=int(a[1])
				bodies[c.net_id]=c
		"ask","grant","busy","box","release":container_message(a)
		"end":
			if n<2:return
			if int(a[1])==1 and n>=14:
				u.rig=clampi(int(a[13]),1,6)
				u.items=[]
				for i in range(14,n):
					if int(a[i]) in range(g.AMMO):g.put(u.items,int(a[i]),Vector2i(8,7))
				if inside(point(a,2)):u.p=point(a,2)
				u.pack=clampi(int(a[5]),0,5)
				u.armor=g.Outfit.restore([[a[6],a[7]],[a[8],a[9]]])
				u.saved_aid=[maxi(int(a[10]),0),maxi(int(a[11]),0)]
				var own_damage=int(a[12])==-2
				g.defeat(u,1 if own_damage else 0,-1 if own_damage else int(a[12]))
				if own_damage:g.tell("对手因自身投掷物退场，未计入击退")
			else:
				u.alive=false
				u.body.visible=false
				g.tell("对手已撤离，尽快带出物资" if a[1]==2 else "对手已退场，可继续撤离",3.)
			send(["bye"])
			close()
		"bye":close()

func point(a,i):
	return Vector3(a[i],a[i+1],a[i+2])
func inside(p):
	if arena==1:return absf(p.x)<=106 and absf(p.z)<=97 and p.y>=-11 and p.y<19
	return absf(p.x)<=61 and absf(p.z)<=49 and p.y>=-11 and p.y<19
func push_state():
	var u=g.player
	send(["pos",u.p.x,u.p.y,u.p.z,u.height,g.yaw,g.pitch,g.low,g.flat,g.lean,g.slide_pose,int(not g.grounded),u.speed,u.damage,int(g.search!=null),g.time_left,g.armor[0][0] if g.armor[0][1]>0 else 0,g.armor[1][0] if g.armor[1][1]>0 else 0,g.kit,int(g.reloading>0.)])

func step(u,dt):
	u.p=u.p.lerp(target,1.-exp(-dt*25.))

func ended(win):
	if not playing:return
	publish(true)
	if state=="field":
		if not g.player.alive:
			var info=["end",1,g.player.p.x,g.player.p.y,g.player.p.z,g.kit,g.armor[0][0],g.armor[0][1],g.armor[1][0],g.armor[1][1],g.aid[0],g.aid[1],last_hit,g.rig]
			for o in g.bag:info.append(o.id)
			send(info)
		else:send(["end",2 if win else 0])
	playing=false
	bodies.clear()

	if link!=null:
		state="closing"
		deadline=Time.get_ticks_msec()+1800
	else:close()

func request(c):
	if state!="field" or not c.has("net_id"):return true
	if c_lock==c.net_id:
		g.tell("另一名玩家正在搜索",1.3)
		return false
	if not host:
		if pending<0:
			pending=c.net_id
			send(["ask",pending])
		return false
	leased=c
	signature=0
	return true

func publish(final):
	if leased==null:return
	if state=="field":
		var msg=["release" if final else "box",leased.net_id,int(leased.known),int(leased.used)]
		for o in leased.items:msg.append(o.id)
		if final or hash(msg)!=signature:
			signature=hash(msg)
			send(msg)
	if final:
		leased=null
		signature=0

func container_message(a):
	if a.size()<2:return
	var id=int(a[1])
	if not bodies.has(id):return
	var c=bodies[id]
	if a[0]=="ask" and host:
		if c_lock>=0 or is_same(c,leased) or c.used or target.distance_to(c.p)>5.:
			send(["busy",id])
		else:
			c_lock=id
			send(["grant",id])
		return
	if a[0]=="busy" and not host:
		pending=-1
		g.tell("容器已被占用或已搜空",1.3)
		return
	if a[0]=="grant" and not host and id==pending:
		pending=-1
		leased=c
		signature=0
		g.nearest_pickup()
		if g.overlay=="" and is_same(c,g.near_item) and g.grounded and g.slide<=0.:g.open_loot(c)
		else:publish(true)
		return
	if a[0] not in ["box","release"] or a.size()<4 or a.size()>34:return
	if host and c_lock!=id or is_same(c,leased):return
	var contents=[]
	for i in range(4,a.size()):
		var value=int(a[i])
		if value not in range(g.AMMO):return
		var it=g.new_item(value)
		it.scan=-1. if a[2]==1 else 0.
		if not g.Grid.auto_place(it,contents,c.bounds):return
	c.items=contents
	c.known=a[2]==1
	c.opened=true
	c.used=c.items.is_empty()
	if c.kind in ["vault","bag"]:c.model.visible=not c.used
	if c.kind=="vault":g.gold_taken=c.used
	if c.has("clue") and c.known:c.credited=true
	if a[0]=="release":c_lock=-1
	elif not host:c_lock=id

func dropped(c,id):
	if state!="field":return
	drop_id+=1
	c.net_id=1000+drop_id*2+int(host)
	bodies[c.net_id]=c
	send(["drop",c.net_id,c.p.x,c.p.y,c.p.z,id])
