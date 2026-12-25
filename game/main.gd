# Entry point: shared state, match loop, RPC glue.
# net.gd = networking, flow.gd = screens and navigation, hud.gd = top bar.
extends Node
var P:Array=[]; var me:=-1; var role:="crew"; var imp:=false; var mates:Array=[]; var tasks:Array=[]; var cfg:=D.defaults(); var sim:Sim; var view:View; var pad:Pad; var hudbox:Control; var scr:Control; var task:Task; var chart:Chart; var meeting; var mode:="menu"; var sab:=""; var sabt:=0.0; var kcd:=0.0; var acd:=0.0; var beam:=0.0; var wave:=0.0; var bar:=0.0; var clock:=0.0; var locks={}; var valves={}; var force_imp:=-1; var bells:=1; var bellcd:=0.0; var used2:=false
var save:=ConfigFile.new(); var nm:="بحّار"; var look:=[0,0,1]; var layer:CanvasLayer; var names:=[]; var L={}; var snd={}; var lob:Array=[]; var udp:PacketPeerUDP; var found={}; var bt:=0.0; var nett:=0.0; var fps:=[0.0,0,0.0,60]; var q3:=1.0; var gfx:=0; var stepd:=0.0; var msgs:Array=[]; var tst:=""; var simx:=1; var warm:=0.0; var rolev:Control
# ------------------------------------------------------------ screens
# ------------------------------------------------------------ Wi-Fi
# ------------------------------------------------------------ match events
# ------------------------------------------------------------ in-game display
var net: Net
var flow: Flow
var hud: Hud

func _ready():
	net=Net.new(); net.name="Net"; net.m=self; add_child(net)
	flow=Flow.new(); flow.name="Flow"; flow.m=self; add_child(flow)
	hud=Hud.new(); hud.name="Hud"; hud.m=self; add_child(hud)
	for a in OS.get_cmdline_user_args(): tst=a
	if save.load("user://player.cfg")==OK:
		nm=save.get_value("me","name",nm); look=save.get_value("me","look",look); gfx=save.get_value("me","gfx",0); var c=save.get_value("me","cfg",{})
		for k in c: if cfg.has(k): cfg[k]=c[k]
	view=View.new(); add_child(view); layer=CanvasLayer.new(); add_child(layer)
	for n in ["step","bell","done","sack","alarm","tap","hatch","win","lose","river"]:
		var s=AudioStreamPlayer.new(); s.stream=load("res://assets/%s.ogg"%n); add_child(s); snd[n]=s
	snd.river.finished.connect(func(): snd.river.play()); snd.river.play(); snd.step.volume_db=-9
	multiplayer.peer_connected.connect(_joined); multiplayer.peer_disconnected.connect(_left); multiplayer.server_disconnected.connect(func(): leave("صاحب الغرفة قفل اللعبة")); multiplayer.connected_to_server.connect(func(): net.hello.rpc_id(1,nm,look,net.VER)); multiplayer.connection_failed.connect(func(): leave("معرفتش أدخل الغرفة"))
	quality(); get_window().size_changed.connect(quality); menu()
	if tst!="": var T=load("res://test.gd").new(); T.m=self; add_child(T); T.run(tst)

func store(): save.set_value("me","name",nm); save.set_value("me","look",look); save.set_value("me","gfx",gfx); save.set_value("me","cfg",cfg); save.save("user://player.cfg")

func quality():
	var h=maxf(get_window().size.y,1); var want=[620.0,480.0,900.0][gfx]; q3=clampf(want/h,.35,1.0); get_viewport().scaling_3d_scale=q3; get_viewport().msaa_3d=Viewport.MSAA_2X if gfx==2 else Viewport.MSAA_DISABLED

func play(n): if snd.has(n): snd[n].play()

func screen(c:Control)->Control:
	if scr and is_instance_valid(scr): scr.queue_free()
	scr=c
	if c: layer.add_child(c)
	return c

func _input(e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
		var f=get_viewport().gui_get_focus_owner(); if f is LineEdit and not f.get_global_rect().has_point(e.position): f.release_focus(); DisplayServer.virtual_keyboard_hide()

func _notification(w):
	if w==NOTIFICATION_WM_GO_BACK_REQUEST and mode=="menu": store(); get_tree().quit()

@rpc("authority","call_local","reliable") func ev(w:String,d:Dictionary): on(w,d)

func cast(w,d): ev.rpc(w,d)

func tell(i,w,d):
	if P[i].bot: return
	if P[i].peer==1: on(w,d)
	else: ev.rpc_id(P[i].peer,w,d)

func ask(w,a=null):
	if sim: sim.act(me,w,a)
	elif mode=="play": net.req.rpc_id(1,w,a)

func on(w:String,d:Dictionary):
	match w:
		"start":
			mode="play"; screen(null); view.cam.fov=34
			if not sim:
				P=[]; cfg=d.cfg
				for i in int(d.n): var p=Pl.new(); var q=d.who[i]; p.name=q[0]; p.color=q[1]; p.hat=q[2]; p.pet=q[3]; P.append(p)
			for i in P.size(): P[i].pos=d.pos[i]; P[i].net=d.pos[i]; P[i].alive=true; P[i].face=0.0
			view.setup(P); build_hud(); sab=""; bar=0; kcd=0; acd=0; beam=0; wave=0; locks={}; valves={}; clock=cfg.hide; bells=int(cfg.meets); bellcd=cfg.mcd; used2=false; tasks=[]
		"role": me=d.me; role=d.role; imp=d.imp; mates=d.mates; tasks=d.tasks.duplicate(true); kcd=d.kcd; acd=10; name_tags(); show_role()
		"out":
			P[d.i].alive=false
			if d.body: view.sacks.append({"who":d.i,"pos":d.p,"see":false}); view.vt=0
			if me>=0 and P[me].pos.distance_to(d.p)<6: play("sack")
		"caught": play("sack"); close_task(); caught(d.by)
		"kcd": kcd=d.t; P[me].pos=d.p; play("sack")
		"acd": acd=d.t
		"toast": toast(d.t)
		"whisper": toast("همسة من شبح: «%s»"%d.t,Color(.6,.9,1)); play("bell")
		"beam": beam=d.t; play("done")
		"wave": wave=d.t; toast("المركب بيتهز!",Color(.6,.85,1)); play("alarm")
		"bar": bar=d.v
		"clock": clock=d.t
		"lock": if d.on: locks[int(d.v)]=true
		"vent":
			P[d.i].vent=d.v; P[d.i].pos=d.p; P[d.i].net=d.p
			if d.i==me or view.vis[d.i]: play("hatch")
		"sab": sab=d.k; sabt=d.t; valves={}; play("alarm"); toast({"light":"النور اتقطع! الكل على أوضة الفوانيس","comp":"البوصلة اتلخبطت، روحوا كابينة الريّس","boil":"الغلاية هتنفجر! اقفلوا المحبسين"}[d.k],Color(1,.45,.3))
		"valve": valves[d.k]=true; toast("محبس اتقفل، فاضل واحد" if valves.size()<2 else "تمام")
		"fixed":
			sab=""
			if task and is_instance_valid(task) and not D.TASK.has(task.kind): close_task()
		"meet":
			close_task(); chart.hide(); view.sacks=[]
			for p in P: p.vent=-1; p.vel=Vector2.ZERO
			play("bell"); bar=d.bar if cfg.bar<2 else bar; hudbox.hide()
			if d.by==me and d.body<0: bells-=1
			if rolev and is_instance_valid(rolev): rolev.queue_free()
			if meeting and is_instance_valid(meeting): meeting.queue_free()
			meeting=load("res://meeting.gd").new(); meeting.m=self; meeting.d=d; layer.add_child(meeting)
		"voting","voted","said","tally":
			if meeting and is_instance_valid(meeting): meeting.on(w,d)
			if w=="tally" and d.out>=0: P[d.out].alive=false
		"resume":
			if meeting and is_instance_valid(meeting): meeting.queue_free(); meeting=null
			for i in P.size(): P[i].pos=d.pos[i]; P[i].net=d.pos[i]
			kcd=d.kcd; bellcd=cfg.mcd; hudbox.show(); beam=0
		"over": finish(d)
	if w=="lock" and not d.on: locks.erase(int(d.v))

func _process(d):
	fps[0]+=d; fps[1]+=1; fps[2]=maxf(fps[2],d)
	if fps[0]>=1.0:
		fps[3]=fps[1]/fps[0]
		if hudbox and L.has("fps"): L.fps.text="%d  |  %dms"%[roundi(fps[3]),roundi(fps[2]*1000)]
		warm+=1
		if tst=="" and warm>3 and gfx!=2 and fps[3]<50 and q3>.36: q3*=.86; get_viewport().scaling_3d_scale=q3
		fps=[0.0,0,0.0,fps[3]]
	d=minf(d,.1); net_tick(d)
	if mode=="play" and me>=0 and not P.is_empty():
		var frozen=meeting!=null and is_instance_valid(meeting); var p=P[me]
		if not frozen:
			var k=Input.get_vector("ui_left","ui_right","ui_up","ui_down"); var v=pad.v if pad.is_visible_in_tree() else Vector2.ZERO
			if k.length()>.1: v=k
			if p.vent>=0 or (cfg.mode==1 and imp and clock>cfg.hide-8.0): v=Vector2.ZERO
			if tst!="bots" or not p.bot:
				var sp=3.3*cfg.speed*(1.12 if cfg.mode==1 and imp else 1.0)*(.45 if wave>0 and not imp else 1.0)*(1.25 if not p.alive else 1.0); p.vel=v*sp
				var a=p.pos; p.pos=Ship.move(p.pos,p.pos+p.vel*d) if p.alive else (p.pos+p.vel*d).clamp(Vector2(-19.6,-7.6),Vector2(19.6,7.6))
				if v!=Vector2.ZERO: p.vel=(p.pos-a)/maxf(d,.0001) if (p.pos-a).length()>.001 else v*.3
		if sim:
			for x in simx:
				if not sim or sim.over: break
				sim.tick(d)
				if not sim or sim.over: break
				if sim.phase=="play":
					for i in P.size(): var b=P[i]; if b.bot: b.vel=b.dir*sim.speed(b)*(1.0 if not b.brain.get("run",false) else 1.0); b.pos=(Ship.move(b.pos,b.pos+b.vel*d) if b.alive else b.pos+b.vel*d) if b.vent<0 else b.pos
				else:
					for b in P: b.vel=Vector2.ZERO
		else:
			for i in P.size():
				if i!=me: P[i].net+=P[i].vel*d; var e=P[i].net-P[i].pos; P[i].pos+=e*(1.0-exp(-16.0*d)) if e.length()<3 else e
		nett-=d
		if nett<=0 and udp_on():
			nett=.05
			if sim:
				net.snap_send()
			else: net.mv_n+=1; net.mv.rpc_id(1,p.pos,p.vel)
		if mode!="play" or me<0: return
		var ghost=not p.alive; var rad=99.0 if ghost else 5.2*((cfg.visI if imp else cfg.visC*(.38 if sab=="light" else 1.0)) if beam<=0 else maxf(2.0,cfg.visC*1.9))
		view.look(p.pos); view.draw(d,me,rad,ghost)
		if not frozen: hud_tick(d)
		if p.vel.length()>1:
			snd.step.pitch_scale=.92+randf()*.16
			if fmod(p.ph*2,1.0)<p.vel.length()*d*1.24: snd.step.play()
		var C=view.cam
		for i in names.size(): var q=P[i]; var on=view.vis[i] and q.vent<0 and (q.alive or ghost) and i!=me and not frozen; names[i].visible=on; if on: names[i].position=C.unproject_position(Vector3(q.pos.x,2.05,q.pos.y))-Vector2(80,30)
	else:
		view.draw(d,-1,99.0,false)

# ------------------------------------------------------------ module wrappers
func toast(t:String,c:=UI.INK): hud.toast(t, c)
func column(parent,w:=560,sep:=12) -> VBoxContainer: return flow.column(parent, w, sep)
func demo(): flow.demo()
func menu(): flow.menu()
func howto(): flow.howto()
func grid_pick(v,title,n,cols,make:Callable): flow.grid_pick(v, title, n, cols, make)
func wardrobe(): flow.wardrobe()
func colour_btn(i) -> Button: return flow.colour_btn(i)
func val(s) -> String: return flow.val(s)
func lobby(solo:bool,guest:=false): flow.lobby(solo, guest)
func ips() -> Array: return net.ips()
func stop_net(): net.stop_net()
func host(): net.host()
func finder(): net.finder()
func join(ip:String): net.join(ip)
func join_code(c:String): net.join_code(c)
func leave(t): flow.leave(t)
func net_tick(d): net.net_tick(d)
func _joined(id): net._joined(id)
func _left(id): net._left(id)
func hello(n:String,k:Array): net.hello(n, k)
func push_lobby(): net.push_lobby()
func rooms(l,c): net.rooms(l, c)
func req(w:String,a): net.req(w, a)
func mv(p:Vector2,v:Vector2): net.mv(p, v)
func pidx(id) -> int: return net.pidx(id)
func start_match(): flow.start_match()
func show_role(): flow.show_role()
func caught(by): flow.caught(by)
func finish(d): flow.finish(d)
func build_hud(): hud.build_hud()
func name_tags(): hud.name_tags()
func close_task(): flow.close_task()
func again(net): flow.again(net)
func finished(k): flow.finished(k)
func open_task(k): flow.open_task(k)
func near() -> Array: return flow.near()
func press(k): flow.press(k)
func popup(title) -> VBoxContainer: return flow.popup(title)
func pad_back(): flow.pad_back()
func opt(v,t,f): flow.opt(v, t, f)
func sab_menu(): flow.sab_menu()
func vent_menu(): flow.vent_menu()
func whisper_menu(): flow.whisper_menu()
func whisper2(i): flow.whisper2(i)
func hud_tick(d): hud.hud_tick(d)
func udp_on() -> bool: return net.udp_on()
