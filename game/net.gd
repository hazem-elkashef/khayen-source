class_name Net
extends Node
# networking: LAN room hosting, discovery, join, RPCs, rate limits
var m
const RATE_MV := 45.0
const RATE_REQ := 12.0
var VER := str(ProjectSettings.get_setting("application/config/version","0.0"))
var rl := {}
var drops := {}
var last_err := ""
var jt := 0.0
var jip := ""
const ALPHA := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
var snap_bytes := 0
var ping_ms := -1
var ping_t := 0.0
var snap_n := 0
var loss_t := 0.0
var snap_last := 0
var mv_n := 0
var ping_min := 999999
var ping_max := 0
var ping_sum := 0
var ping_cnt := 0
var loss_pct := 0.0

# A short code for the host address: the last two octets plus a check character.
# The guest takes the first two octets from its own address, so both must be on the same network.
func code_for(ip:String)->String:
	var p=ip.split(".")
	if p.size()!=4: return ""
	var c=int(p[2]); var d=int(p[3]); var v=(c<<8)|d; var out=""
	out+=ALPHA[(v>>15)&31]; out+=ALPHA[(v>>10)&31]; out+=ALPHA[(v>>5)&31]; out+=ALPHA[v&31]
	out+=ALPHA[(c+d)%32]
	return out

func ip_from_code(code:String)->String:
	var k=code.strip_edges().to_upper().replace("-","").replace(" ","")
	if k.length()!=5: return ""
	var v=0
	for i in 4:
		var x=ALPHA.find(k[i]); if x<0: return ""
		v=(v<<5)|x
	var c=(v>>8)&255; var d=v&255
	if (c+d)%32 != ALPHA.find(k[4]): return ""
	var mine=ips(); if mine.size()==0: return ""
	var q=mine[0].split(".")
	if q.size()!=4: return ""
	return "%s.%s.%d.%d"%[q[0],q[1],c,d]

func my_code()->String:
	var a=ips(); return code_for(a[0]) if a.size()>0 else ""

@rpc("any_peer","call_remote","unreliable") func ping(t:int):
	if multiplayer.is_server(): pong.rpc_id(multiplayer.get_remote_sender_id(),t)

@rpc("authority","call_remote","unreliable") func pong(t:int):
	ping_ms=Time.get_ticks_msec()-t
	ping_min=mini(ping_min,ping_ms); ping_max=maxi(ping_max,ping_ms); ping_sum+=ping_ms; ping_cnt+=1
func leave(t):
	return m.leave(t)

var L:
	get: return m.L
	set(value): m.L = value
var P:
	get: return m.P
	set(value): m.P = value
var bt:
	get: return m.bt
	set(value): m.bt = value
func cast(w,d):
	return m.cast(w, d)
var cfg:
	get: return m.cfg
	set(value): m.cfg = value
func column(parent,w:=560,sep:=12):
	return m.column(parent, w, sep)
var force_imp:
	get: return m.force_imp
	set(value): m.force_imp = value
var found:
	get: return m.found
	set(value): m.found = value
var lob:
	get: return m.lob
	set(value): m.lob = value
func lobby(solo:bool,guest:=false):
	return m.lobby(solo, guest)
var look:
	get: return m.look
	set(value): m.look = value
var me:
	get: return m.me
	set(value): m.me = value
func menu():
	return m.menu()
var mode:
	get: return m.mode
	set(value): m.mode = value
var nm:
	get: return m.nm
	set(value): m.nm = value
func play(n):
	return m.play(n)
func screen(c:Control):
	return m.screen(c)
var sim:
	get: return m.sim
	set(value): m.sim = value
func toast(t:String,c:=UI.INK):
	return m.toast(t, c)
var udp:
	get: return m.udp
	set(value): m.udp = value

# A player's name is shown to everyone else, so keep it to 14 plain characters.
func clean_name(n:String)->String:
	var out=""
	var s=n.strip_edges()
	for i in s.length():
		var c=s.unicode_at(i)
		if c<32 or c==127: continue
		if c>=0x200B and c<=0x200F: continue
		if c>=0x202A and c<=0x202E: continue
		if c>=0x2066 and c<=0x2069: continue
		if c==0xFEFF: continue
		out+=String.chr(c)
	out=out.strip_edges()
	if out.length()>14: out=out.substr(0,14).strip_edges()
	return out if out!="" else "بحّار"

# Per-device limit on how much one phone can send us, so a broken build cannot flood the room.
func allow(id:int,ch:String,lim:float)->bool:
	var now=Time.get_ticks_msec(); var k="%d:%s"%[id,ch]; var e=rl.get(k)
	if e==null: e={"t":now,"n":0.0}; rl[k]=e
	var dt=(now-int(e["t"]))/1000.0
	if dt>0.0: e["n"]=maxf(0.0,float(e["n"])-lim*dt); e["t"]=now
	e["n"]=float(e["n"])+1.0
	if float(e["n"])<=lim*1.5: return true
	drops[id]=int(drops.get(id,0))+1
	if int(drops[id])>400 and multiplayer.is_server():
		last_err="قطعنا جهاز بيبعت بيانات أكتر من اللازم"
		multiplayer.multiplayer_peer.disconnect_peer(id); drops.erase(id); rl.erase(k)
	return false

# One block of plain facts for the lobby, plus the last real error we hit.
func diag()->Array:
	var a=ips(); var out=["عنوان الجهاز: %s"%(" / ".join(a) if a.size()>0 else "مفيش شبكة")]
	if multiplayer.is_server():
		out.append("متصلين: %d من 14"%maxi(0,lob.size()-1))
		out.append("الغرفة ظاهرة على الشبكة: %s"%("أيوه" if udp!=null else "لأ — البث مقفول"))
		out.append("البورت: %d"%D.PORT)
		out.append("كود الغرفة: %s"%my_code())
	elif multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		out.append("حالة الغرفة: %s"%("متصل" if udp_on() else "بيدخل..."))
		out.append("البينج: %s  ·  الفقد: %.0f%%"%([("%d ms"%ping_ms) if ping_ms>=0 else "—",loss_pct]))
	else: out.append("مش متصل بغرفة")
	out.append("الإطارات: %d/ث ·  اللقطة: %d بايت  ·  البينج: %s  ·  الفقد: %.0f%%"%[Engine.get_frames_per_second(),snap_bytes,("%d ms"%ping_ms) if ping_ms>=0 else "—",loss_pct])
	out.append("آخر مشكلة: %s"%(last_err if last_err!="" else "مفيش"))
	return out

# The host lobby shows this: a QR carrying the deep link for this room.
func qr_tex(text:String)->ImageTexture:
	var mm=load("res://qr.gd").new().encode(text)
	if mm.size()==0: return null
	var n:int=mm.size(); var s:=5; var qz:=3
	var img=Image.create((n+qz*2)*s,(n+qz*2)*s,false,Image.FORMAT_RGB8)
	img.fill(Color(1,1,1))
	for r in n:
		for c in n:
			if mm[r][c]==1: img.fill_rect(Rect2i((c+qz)*s,(r+qz)*s,s,s),Color(0,0,0))
	return ImageTexture.create_from_image(img)

func qr_link()->String: return "khayen://join?code="+my_code()

func ips()->Array: return Array(IP.get_local_addresses()).filter(func(a): return a.count(".")==3 and (a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172.")))

func stop_net():
	if udp: udp.close(); udp=null
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new(); found={}

func host():
	stop_net(); last_err=""; rl={}; drops={}; var e=ENetMultiplayerPeer.new()
	var er=e.create_server(D.PORT,14)
	if er!=OK:
		last_err="مقدرتش أفتح الغرفة (خطأ %d) — البورت %d مستخدم في تطبيق تاني؟"%[er,D.PORT]; toast(last_err); return
	multiplayer.multiplayer_peer=e; udp=PacketPeerUDP.new(); udp.set_broadcast_enabled(true); lob=[{"peer":1,"name":nm,"look":look}]; force_imp=-1; lobby(false)

func finder():
	stop_net(); last_err=""; mode="find"; udp=PacketPeerUDP.new()
	if udp.bind(D.PORT+1)!=OK:
		udp=null; last_err="مش قادر أسمع بث الغرف (بورت %d مشغول) — اكتب العنوان بإيدك"%[D.PORT+1]
	var r=screen(UI.root(.5)); var v=column(r,760); v.add_child(UI.lab("الغرف المفتوحة على نفس الشبكة",32,UI.BR)); var g=VBoxContainer.new(); g.name="g"; g.add_theme_constant_override("separation",8); g.custom_minimum_size.y=210; v.add_child(g); L.find=g; g.add_child(UI.lab("بدوّر...",24)); v.add_child(UI.lab("لو الغرفة مظهرتش، اكتب العنوان اللي مكتوب عند صاحب الغرفة:",21)); var h=HBoxContainer.new(); v.add_child(h); var e=UI.edit("192.168.1.5","",15); e.size_flags_horizontal=Control.SIZE_EXPAND_FILL; e.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL; h.add_child(e); h.add_child(UI.btn("ادخل",func(): join(e.text.strip_edges()),150,60)); var hc=HBoxContainer.new(); v.add_child(hc); var ce=UI.edit("كود الغرفة (٥ خانات)","",5); ce.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hc.add_child(ce); hc.add_child(UI.btn("ادخل بالكود",func(): join_code(ce.text),200,60)); v.add_child(UI.btn("رجوع",func(): menu(),0,60))

func join_code(c:String):
	var ip=ip_from_code(c)
	if ip=="":
		toast("الكود مش مظبوط — راجع الحروف والأرقام"); return
	join(ip)

func join(ip:String):
	if not ip.is_valid_ip_address():
		last_err="العنوان ده مش عنوان IP صحيح"; toast(last_err); return
	stop_net(); last_err=""; var e=ENetMultiplayerPeer.new()
	var er=e.create_client(ip,D.PORT)
	if er!=OK:
		last_err="مقدرتش أبدأ الاتصال بـ %s (خطأ %d)"%[ip,er]; toast(last_err); return
	multiplayer.multiplayer_peer=e; mode="join"; jt=8.0; jip=ip; var r=screen(UI.root(.5)); var v=column(r); v.add_child(UI.lab("بدخل الغرفة...",30)); v.add_child(UI.lab("لو مفيش رد في ٨ ثواني هنقولك السبب",19,Color(.75,.68,.55))); v.add_child(UI.btn("إلغاء",func(): menu()))

func net_tick(d):
	loss_t+=d
	if loss_t>=1.0:
		loss_t=0.0
		if not multiplayer.is_server() and udp_on():
			var got=snap_n-snap_last; snap_last=snap_n
			loss_pct=clampf(100.0*(1.0-float(got)/20.0),0.0,100.0)
	if mode=="join" and multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.multiplayer_peer.get_connection_status()==0:
		jt-=d
		if jt<=0:
			leave("مفيش رد من %s في ٨ ثواني — اتأكد إن الجهازين على نفس الواي فاي، وإن صاحب الغرفة فاتح اللعبة"%jip); return
	bt-=d
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer and udp_on() and not multiplayer.is_server():
		ping_t-=d
		if ping_t<=0.0: ping_t=1.0; ping.rpc_id(1,Time.get_ticks_msec())
	if not udp: return
	if mode=="lobby" and multiplayer.is_server() and bt<=0:
		bt=0.4; var msg=("KHAYEN|%s|%d|%s"%[nm,lob.size(),VER]).to_utf8_buffer(); var to=["255.255.255.255"]
		for a in ips(): to.append(a.substr(0,a.rfind("."))+".255")
		for a in to: udp.set_dest_address(a,D.PORT+1); udp.put_packet(msg)
	elif mode=="find":
		var ch=false
		while udp.get_available_packet_count()>0:
			var s=udp.get_packet().get_string_from_utf8().split("|"); var ip=udp.get_packet_ip()
			if s.size()==4 and s[0]=="KHAYEN" and (not found.has(ip) or found[ip][1]!=s[2] or found[ip][2]!=(s[3]==VER)): ch=true
			if s.size()==4 and s[0]=="KHAYEN": found[ip]=[clean_name(s[1]),s[2],s[3]==VER]
		if ch:
			for c in L.find.get_children(): c.queue_free()
		if ch:
			for ip in found:
				var b=UI.btn(("غرفة %s  (%s لاعب)"%[found[ip][0],found[ip][1]]) if found[ip][2] else ("غرفة %s — نسخة تانية من اللعبة"%found[ip][0]),func(): join(ip),0,64)
				b.disabled=not found[ip][2]; L.find.add_child(b)

func _joined(id): if multiplayer.is_server() and mode!="lobby": multiplayer.multiplayer_peer.disconnect_peer(id)

func _left(id):
	if not multiplayer.is_server(): return
	lob=lob.filter(func(q): return q.peer!=id)
	if mode=="lobby": push_lobby(); lobby(false)
	elif sim:
		for p in P:
			if p.peer==id: p.bot=true; p.peer=0; p.brain={}; cast("toast",{"t":"%s خرج، والكمبيوتر هيكمّل مكانه"%p.name})

@rpc("any_peer","call_remote","reliable") func hello(n:String,k:Array,ver:String=""):
	if not multiplayer.is_server(): return
	var id=multiplayer.get_remote_sender_id()
	if ver!=VER:
		refuse.rpc_id(id,"نسخة اللعبة مختلفة: عندك %s والغرفة %s — نزّل آخر نسخة من نفس اللينك وادخل تاني"%[ver if ver!="" else "قديمة",VER])
		drop_peer(id); return
	if mode!="lobby" or lob.size()>=15:
		refuse.rpc_id(id,"الغرفة كاملة (١٥ لاعب)" if lob.size()>=15 else "اللعبة بدأت خلاص — استنى الماتش يخلص")
		drop_peer(id); return
	n=clean_name(n)
	if k.size()!=3: k=[0,0,0]
	k=[clampi(int(k[0]),0,14),clampi(int(k[1]),0,4),clampi(int(k[2]),0,4)]; var usedc=lob.map(func(q): return q.look[0])
	while k[0] in usedc: k[0]=(k[0]+1)%15
	lob.append({"peer":id,"name":n,"look":k}); push_lobby(); lobby(false); play("done")

# Tell the peer why, then close the connection after the message had time to land.
func drop_peer(id:int):
	var t=get_tree().create_timer(1.2)
	t.timeout.connect(_drop_peer_now.bind(id))

func _drop_peer_now(id:int):
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer: multiplayer.multiplayer_peer.disconnect_peer(id)

@rpc("authority","call_remote","reliable") func refuse(msg:String):
	leave(msg)

func push_lobby(): if multiplayer.is_server() and udp: rooms.rpc(lob,cfg)

@rpc("authority","call_remote","reliable") func rooms(l,c):
	lob=l; cfg=c
	if mode in ["join","lobby"]: lobby(false,true)

@rpc("any_peer","call_remote","reliable") func req(w:String,a):
	if not sim: return
	var rid=multiplayer.get_remote_sender_id()
	if not allow(rid,"req",RATE_REQ): return
	var i=pidx(rid); if i>=0: sim.act(i,w,a)

@rpc("any_peer","call_remote","unreliable") func mv(p:Vector2,v:Vector2):
	if not sim: return
	var rid=multiplayer.get_remote_sender_id()
	if not allow(rid,"mv",RATE_MV): return
	var i=pidx(rid); if i<0 or sim.phase!="play" or P[i].vent>=0: return
	if P[i].pos.distance_to(p)<2.5 and p.is_finite(): P[i].pos=p.clamp(Vector2(-20,-8),Vector2(20,8)); P[i].vel=v.limit_length(9)


# ---------------------------------------------------------------- online (behind D.ONLINE)
# The relay is a dumb WebSocket forwarder in a Cloudflare Durable Object (see relay/worker.js).
# Nothing here runs while D.ONLINE is false, and no address is shipped in the build.
func online_ready()->bool: return D.ONLINE and D.RELAY!="" 

func online_menu():
	if not D.ONLINE: return
	var r=screen(UI.root(.5)); var v=column(r,760); v.add_child(UI.lab("لعب أونلاين (تجريبي)",32,UI.BR))
	if not online_ready():
		v.add_child(UI.lab("مفيش عنوان سيرفر مضبوط (D.RELAY فاضي) — اللعب الأونلاين مقفول.",22,Color(1,.6,.4)))
		v.add_child(UI.btn("رجوع",func(): menu(),0,60)); return
	v.add_child(UI.lab("افتح غرفة وهات كود، أو اكتب كود غرفة موجودة:",21))
	v.add_child(UI.btn("افتح غرفة أونلاين",func(): online_host(),0,64))
	var h=HBoxContainer.new(); v.add_child(h); var e=UI.edit("كود الغرفة","",5); e.size_flags_horizontal=Control.SIZE_EXPAND_FILL; h.add_child(e); h.add_child(UI.btn("ادخل",func(): online_join(e.text),160,60))
	v.add_child(UI.btn("رجوع",func(): menu(),0,60))

func online_host():
	last_err="الاتصال بسيرفر الأونلاين لسه مش متوصّل — راجع docs/online.md"
	toast(last_err)

func online_join(c:String):
	last_err="الدخول بكود أونلاين لسه مش متوصّل — راجع docs/online.md"
	toast(last_err)

func pidx(id)->int:
	for i in P.size():
		if P[i].peer==id: return i
	return -1

# One snapshot: 8 bytes per player (positions and speeds as int16) instead of 16.
func snap_send():
	var b=PackedByteArray(); b.resize(P.size()*8)
	for i in P.size():
		b.encode_s16(i*8,int(clampf(P[i].pos.x,-32.0,32.0)*1000.0))
		b.encode_s16(i*8+2,int(clampf(P[i].pos.y,-32.0,32.0)*1000.0))
		b.encode_s16(i*8+4,int(clampf(P[i].vel.x,-16.0,16.0)*500.0))
		b.encode_s16(i*8+6,int(clampf(P[i].vel.y,-16.0,16.0)*500.0))
	snap_bytes=b.size()
	snap.rpc(b)

@rpc("authority","call_remote","unreliable") func snap(b:PackedByteArray):
	if b.size()!=P.size()*8: return
	snap_n+=1
	for i in P.size():
		if i==me: continue
		P[i].net=Vector2(b.decode_s16(i*8)/1000.0,b.decode_s16(i*8+2)/1000.0)
		P[i].vel=Vector2(b.decode_s16(i*8+4)/500.0,b.decode_s16(i*8+6)/500.0)

func udp_on()->bool: return multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.multiplayer_peer.get_connection_status()==2
