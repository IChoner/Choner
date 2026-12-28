extends RefCounted

# A match can resume only while both processes still have its live state.
const WINDOW_MS=20000
var cutoff=0
var probe_until=0
var retry=0
var remote_ip=""
var seed_key=PackedByteArray()
var challenge=""
var response=""
var sent=0
var received=0
var queue=[]
var attempts=0
var resumed=0
var overflow=false

func clear():
	cutoff=0
	seed_key=PackedByteArray()
	challenge=""
	response=""
	sent=0
	received=0
	queue.clear()
	overflow=false
	resumed=0

func start(d):
	clear()
	seed_key=d.proof("resume",d.match_seed)
	if not d.host:remote_ip=d.socket.get_connected_host()

# Positions are replaceable snapshots. Persistent changes are ordered, kept
# until acknowledged, then replayed only if the other side missed them.
func track(a):
	sent+=1
	var packet=a+[sent]
	if queue.size()<384:queue.append(packet)
	else:overflow=true
	return packet

func acknowledge(id):
	if id>sent or id<0:return
	while not queue.is_empty() and queue.front()[-1]<=id:queue.pop_front()

func accept(d,a):
	if a.size()<2:return false
	var seq=int(a.pop_back())
	if seq<=received:
		d.wire(["seen",received])
		return false
	if seq!=received+1:
		d.lost("消息不同步")
		return false
	received=seq
	d.wire(["seen",seq])
	return true

func reset_peer(d,now):
	if d.link!=null:d.link.stream_peer=null
	if d.socket!=null:d.socket.disconnect_from_host()
	d.link=null
	d.socket=null
	retry=now+450
	challenge=""
	response=""

func begin(d):
	var now=Time.get_ticks_msec()
	if seed_key.is_empty() or overflow:return false
	if cutoff==0:
		cutoff=now+WINDOW_MS
		attempts=0
	reset_peer(d,now)
	if d.host:retry=now
	d.state="recover"
	d.delay_ms=-1
	d.sent_at=-1
	if d.g.mobile:d.g.touch.clear_play(d.g)
	d.g.controls.leave()
	d.g.tapped=false
	d.g.peek=0.
	d.g.close_wheel()
	d.g.cancel_drag()
	d.g.note_time=0.
	return true

func seconds():
	return maxi(0,ceili(float(cutoff-Time.get_ticks_msec())/1000.))

func tag(d,side,cursor):
	var s=JSON.stringify([challenge,response,side,cursor])
	return d.crypto.hmac_digest(HashingContext.HASH_SHA256,seed_key,s.to_utf8_buffer()).hex_encode()

func matches(d,side,cursor,signature):
	if not signature is String or signature.length()!=64 or cursor<0 or cursor>sent:return false
	if not queue.is_empty() and cursor<queue.front()[-1]-1:return false
	if queue.is_empty() and cursor!=sent:return false
	return d.crypto.constant_time_compare(tag(d,side,cursor).to_utf8_buffer(),signature.to_utf8_buffer())

func sign_in(d,a):
	if not a is Array or a.size()!=4 or not a[0] is String or not a[1] is String or a[1].length()!=32:return false
	if not (a[2] is int or a[2] is float) or not is_finite(a[2]) or a[2]<0 or a[2]>10000000:return false
	var cursor=int(a[2])
	if not d.host and a[0]=="challenge" and challenge=="":
		challenge=a[1]
		response=d.crypto.generate_random_bytes(16).hex_encode()
		d.wire(["response",response,received,tag(d,"guest",received)])
		return true
	if d.host and a[0]=="response" and response=="":
		response=a[1]
		if not matches(d,"guest",cursor,a[3]):return false
		d.wire(["resume",challenge,received,tag(d,"host",received)])
	elif not d.host and a[0]=="resume" and challenge!="" and challenge==a[1]:
		if not matches(d,"host",cursor,a[3]):return false
	else:return false
	acknowledge(cursor)
	if d.server!=null:d.server.stop()
	d.state="field"
	d.last_seen=Time.get_ticks_msec()
	d.heartbeat=0
	d.next_frame=.04
	d.fire_clock=0
	d.push_state()
	for msg in queue:d.wire(msg)
	d.publish(false)
	resumed+=1
	d.g.tell("连接已恢复  ·  继续行动",2.)
	return true

func tick(d,now):
	if now>=cutoff:
		d.lost("重连超时")
		return
	if now<retry:return
	if d.socket==null:
		if d.host:
			if d.server==null:d.server=TCPServer.new()
			if not d.server.is_listening():
				if d.server.listen(int(d.local_port),"127.0.0.1" if d.g.testing or d.tunnel else "0.0.0.0")!=OK:
					retry=now+500
					return
			if not d.server.is_connection_available():return
			d.socket=d.server.take_connection()
			var ip=d.socket.get_connected_host()
			if not d.private_ip(ip) or (d.tunnel and ip!="127.0.0.1"):
				reset_peer(d,now)
				return
		else:
			d.socket=StreamPeerTCP.new()
			if d.socket.connect_to_host(remote_ip,d.remote_port)!=OK:
				reset_peer(d,now)
				return
		attempts+=1
		probe_until=now+2700
	d.socket.poll()
	var status=d.socket.get_status()
	if now>=probe_until or status in [StreamPeerTCP.STATUS_NONE,StreamPeerTCP.STATUS_ERROR]:
		reset_peer(d,now)
		return
	if status!=StreamPeerTCP.STATUS_CONNECTED:return
	if d.link==null:
		d.link=PacketPeerStream.new()
		d.link.stream_peer=d.socket
		d.socket.set_no_delay(true)
		if d.host:
			challenge=d.crypto.generate_random_bytes(16).hex_encode()
			d.wire(["challenge",challenge,0,""])
	if d.link.get_available_packet_count()>0:
		var packet=d.link.get_packet()
		if packet.size()>512 or not sign_in(d,JSON.parse_string(packet.get_string_from_utf8())):
			reset_peer(d,now)
