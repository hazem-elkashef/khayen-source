extends Node
var P:Array=[]; var me:=-1; var role:="crew"; var imp:=false; var mates:Array=[]; var tasks:Array=[]; var cfg:=D.defaults(); var sim:Sim; var view:View; var pad:Pad; var hud:Control; var scr:Control; var task:Task; var chart:Chart; var meeting; var mode:="menu"; var sab:=""; var sabt:=0.0; var kcd:=0.0; var acd:=0.0; var beam:=0.0; var wave:=0.0; var bar:=0.0; var clock:=0.0; var locks={}; var valves={}; var force_imp:=-1; var bells:=1; var bellcd:=0.0; var used2:=false
var save:=ConfigFile.new(); var nm:="بحّار"; var look:=[0,0,1]; var layer:CanvasLayer; var names:=[]; var L={}; var snd={}; var lob:Array=[]; var udp:PacketPeerUDP; var found={}; var bt:=0.0; var nett:=0.0; var fps:=[0.0,0,0.0,60]; var q3:=1.0; var gfx:=0; var stepd:=0.0; var msgs:Array=[]; var tst:=""; var simx:=1; var warm:=0.0; var rolev:Control; var cams:Cams; var stuck:=0.0; var census:Control; var web:WebShare; var camlab:Label; var net_host:=false; var snapbuf:Array=[]; var end_chars:Array=[]; var end_t:=0.0; var join_queue:Array=[]; var code_text:=""; var code_lab:Label; var scanning:=false; var fake_ips:Array=[]; var dlock:={}; var dcd:={}
func _ready():
	for a in OS.get_cmdline_user_args(): tst=a
	if save.load("user://player.cfg")==OK:
		nm=save.get_value("me","name",nm); look=save.get_value("me","look",look); gfx=save.get_value("me","gfx",0); var c=save.get_value("me","cfg",{})
		for k in c: if cfg.has(k): cfg[k]=c[k]
	view=View.new(); add_child(view); layer=CanvasLayer.new(); add_child(layer)
	for n in ["step","bell","done","sack","alarm","tap","hatch","win","lose","river"]:
		var s=AudioStreamPlayer.new(); s.stream=load("res://assets/%s.ogg"%n); add_child(s); snd[n]=s
	snd.river.finished.connect(func(): snd.river.play()); snd.river.play(); snd.step.volume_db=-9
	multiplayer.peer_connected.connect(_joined); multiplayer.peer_disconnected.connect(_left); multiplayer.server_disconnected.connect(func(): leave("صاحب الغرفة قفل اللعبة")); multiplayer.connected_to_server.connect(func(): hello.rpc_id(1,nm,look)); multiplayer.connection_failed.connect(_conn_failed)
	quality(); get_window().size_changed.connect(quality); menu()
	if tst!="": var T=load("res://test.gd").new(); T.m=self; add_child(T); T.run(tst)
func store(): save.set_value("me","name",nm); save.set_value("me","look",look); save.set_value("me","gfx",gfx); save.set_value("me","cfg",cfg); save.save("user://player.cfg")
func quality():
	var h=maxf(get_window().size.y,1); var want=[620.0,480.0,900.0][gfx]; q3=clampf(want/h,.35,1.0); get_viewport().scaling_3d_scale=q3; get_viewport().msaa_3d=Viewport.MSAA_2X if gfx==2 else Viewport.MSAA_DISABLED
func play(n): if snd.has(n): snd[n].play()
func toast(t:String,c:=UI.INK):
	var l=UI.lab(t,28,c); l.add_theme_stylebox_override("normal",UI.st(Color(UI.WOOD,.94))); l.theme=UI.theme(); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.grow_horizontal=Control.GROW_DIRECTION_BOTH; l.position.y=120; l.z_index=50; layer.add_child(l)
	for o in msgs: if is_instance_valid(o): o.position.y+=66
	msgs.append(l); var w=create_tween(); w.tween_interval(2.6); w.tween_property(l,"modulate:a",0.0,.4); w.tween_callback(func(): msgs.erase(l); l.queue_free())
func screen(c:Control)->Control:
	if scr and is_instance_valid(scr): scr.queue_free()
	scr=c
	if c: layer.add_child(c)
	return c
func _input(e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
		var f=get_viewport().gui_get_focus_owner()
		if KB.inst and KB.inst.visible and KB.inst.get_global_rect().has_point(e.position): return
		if f is LineEdit and not f.get_global_rect().has_point(e.position): KB.hide_kb()
func _notification(w):
	if w==NOTIFICATION_WM_GO_BACK_REQUEST and mode=="menu": store(); get_tree().quit()
# ------------------------------------------------------------ screens
func column(parent,w:=560,sep:=12)->VBoxContainer:
	var cc=UI.full(CenterContainer.new()); parent.add_child(cc); var pc=PanelContainer.new(); cc.add_child(pc); var v=VBoxContainer.new(); v.custom_minimum_size.x=w; v.add_theme_constant_override("separation",sep); pc.add_child(v); return v
func demo():
	P=[]; var i=0
	for q in [[4.5,-4.2,.3],[6.4,-4.8,-.6],[2.6,-4.8,.7]]: var p=Pl.new(); p.color=[look[0],3,4][i]; p.hat=[look[1],2,1][i]; p.pet=[look[2],0,2][i]; p.pos=Vector2(q[0],q[1]); p.face=q[2]; P.append(p); i+=1
func web_host()->String:
	# the page came from a friend's phone, so its address is the room
	if not OS.has_feature("web"): return ""
	if str(JavaScriptBridge.eval("location.port"))!=str(WebShare.PORT): return ""
	var h=str(JavaScriptBridge.eval("location.hostname")); return h if h.is_valid_ip_address() else ""
func menu():
	mode="menu"; me=-1; sim=null; end_chars=[]; stop_net(); view.unstage(); close_all()
	if hud: hud.queue_free(); hud=null
	if meeting and is_instance_valid(meeting): meeting.queue_free()
	if task and is_instance_valid(task): task.queue_free()
	demo(); view.setup(P); view.look(Vector2(4.5,-5.2)); view.set_hides_visible(false); var r=screen(UI.root()); var pc=PanelContainer.new(); pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); pc.anchor_left=0; pc.position=Vector2(50,0); pc.anchor_top=0; pc.anchor_bottom=1; pc.offset_left=46; pc.offset_right=560; pc.offset_top=26; pc.offset_bottom=-26; r.layout_direction=Control.LAYOUT_DIRECTION_LTR; r.add_child(pc)
	var v=VBoxContainer.new(); v.layout_direction=Control.LAYOUT_DIRECTION_RTL; v.alignment=BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation",11); pc.add_child(v); v.add_child(UI.lab("مين الخاين؟",56,UI.BR)); v.add_child(UI.lab("ليلة على النيل",24,Color(.8,.68,.48)))
	var hostip=web_host()
	if hostip!="": var jb=UI.btn("ادخل غرفة صاحبك",func(): join_queue=[]; join(hostip),0,84,31); jb.add_theme_stylebox_override("normal",UI.st(Color(.12,.30,.30))); v.add_child(jb)
	v.add_child(UI.btn("العب ضد الكمبيوتر",func(): lob=[]; lobby(true),0,72,28)); 
	if not OS.has_feature("web"): v.add_child(UI.btn("افتح غرفة على الواي فاي",func(): host(),0,66))
	v.add_child(UI.btn("ادخل غرفة",func(): finder(),0,66)); v.add_child(UI.btn("شكل البحّار",func(): wardrobe(),0,62))
	var h=HBoxContainer.new(); h.add_theme_constant_override("separation",11); v.add_child(h)
	for q in [["طريقة اللعب",func(): howto()],["الرسومات: "+["متوسطة","خفيفة","عالية"][gfx],func(): gfx=(gfx+1)%3; quality(); store(); menu()]]: var b=UI.btn(q[0],q[1],0,60,21); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; h.add_child(b)
func howto():
	var r=screen(UI.root(.55)); var v=column(r,1150,8); v.add_child(UI.lab("طريقة اللعب",36,UI.BR))
	var t=UI.lab("في وسط طاقم المركب خاين أو أكتر. الطاقم يكسب لو خلّص المهام أو طرد كل الخاينين. الخاين يكسب لو عددهم بقى قد الطاقم، أو الغلاية انفجرت.\n\nالمهام: النقط الصفرا في الخريطة. قرّب من المكان ودوس «استخدم».\nالشوال: اللي يتكتّف بيتساب في شوال. لو لقيته دوس «بلّغ» عشان الكل يجتمع.\nالمنديل: ساعات بيتلقى جنب الشوال منديل بلونين، واحد منهم لون الخاين. بس المهرّب يقدر يزوّره.\nالجرس: على الصاري في صالة الشراع. لو شكّيت في حد دوس عليه. مش بيشتغل والتخريب شغال.\nالكاميرات: من المكتب اللي في الكباين تشوف كل الأوض. لمبة الكاميرا بتنوّر لما حد يتفرّج.\nالخاين: يكتّف، وينزل الممرات السرية، ويقطع النور، ويلخبط البوصلة، ويسخّن الغلاية، ويقفل أبواب أوضة 10 ثواني من الخريطة.\nلو خرجت من اللعب كمّل مهامك كشبح، لسه محسوبة للفريق.\n\nالاستغماية: الخاين معروف ومفيش اجتماعات. استخبى ورا البراميل والصناديق لحد ما الوقت يخلص، وكل مهمة بتقلل الوقت.",20,UI.INK,HORIZONTAL_ALIGNMENT_LEFT); t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size=Vector2(1090,0); var hs=ScrollContainer.new(); hs.custom_minimum_size=Vector2(1120,500); hs.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; hs.add_child(t); v.add_child(hs); var hb=HBoxContainer.new(); hb.add_theme_constant_override("separation",10); v.add_child(hb)
	for q in [["الأدوار",func(): roles()],["رجوع",func(): menu()]]: var b=UI.btn(q[0],q[1],0,58); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hb.add_child(b)
func roles():
	var r=screen(UI.root(.55)); var v=column(r,1200,8); v.add_child(UI.lab("الأدوار",36,UI.BR)); var sc=ScrollContainer.new(); sc.custom_minimum_size=Vector2(1180,470); sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(UI.lab("اللي في الغرفة: %d"%lob.size(),20,Color(.8,.7,.5))); v.add_child(sc); var g=VBoxContainer.new(); g.size_flags_horizontal=Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("separation",7); sc.add_child(g)
	for set_ in [["من الطاقم",D.CREW,Color(.5,.85,.95)],["من الخاينين",D.TRAITOR,Color(1,.45,.32)]]:
		g.add_child(UI.lab(set_[0],26,set_[2],HORIZONTAL_ALIGNMENT_LEFT))
		for k in set_[1]: var l=UI.lab("%s: %s"%[D.ROLE[k][0],D.ROLE[k][1]],21,UI.INK,HORIZONTAL_ALIGNMENT_LEFT); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; g.add_child(l)
	v.add_child(UI.btn("رجوع",func(): howto(),0,58))
func grid_pick(v,title,n,cols,make:Callable):
	v.add_child(UI.lab(title,23,UI.BR,HORIZONTAL_ALIGNMENT_LEFT)); var g=GridContainer.new(); g.columns=cols; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); v.add_child(g)
	for i in n: g.add_child(make.call(i))
func wardrobe():
	demo(); P=[P[0]]; P[0].pos=Vector2(4.5,-4.6); P[0].face=.25; view.setup(P); view.cam.fov=17; view.cam.position=Vector3(3.2,6.95,2.2)
	var r=screen(UI.root()); r.layout_direction=Control.LAYOUT_DIRECTION_LTR; var pc=PanelContainer.new(); pc.anchor_bottom=1; pc.offset_left=40; pc.offset_right=830; pc.offset_top=20; pc.offset_bottom=-20; r.add_child(pc); var v=VBoxContainer.new(); v.layout_direction=Control.LAYOUT_DIRECTION_RTL; v.add_theme_constant_override("separation",9); pc.add_child(v)
	var h=HBoxContainer.new(); h.add_theme_constant_override("separation",12); v.add_child(h); h.add_child(UI.lab("اسمك",26)); var e=UI.edit("اكتب اسمك",nm,14); e.size_flags_horizontal=Control.SIZE_EXPAND_FILL; e.text_changed.connect(func(x): nm=x.strip_edges() if x.strip_edges()!="" else "بحّار"); h.add_child(e)
	
	grid_pick(v,"اللون",15,8,func(i): return colour_btn(i))
	grid_pick(v,"الراس",5,5,func(i): return UI.btn(D.HAT[i],func(): look[1]=i; P[0].hat=i; play("tap"),142,64,19)); grid_pick(v,"الحيوان",5,5,func(i): return UI.btn(D.PET[i],func(): look[2]=i; P[0].pet=i; play("tap"),142,64,19))
	v.add_child(UI.btn("تمام",func(): store(); view.cam.fov=34; menu(),0,64))
func colour_btn(i)->Button:
	var b=UI.btn("",func(): look[0]=i; P[0].color=i; play("tap"),86,58)
	for k in ["normal","hover","pressed"]: b.add_theme_stylebox_override(k,UI.st(D.COL[i][1].linear_to_srgb(),UI.BR,3))
	return b
func val(s)->String: var x=cfg[s[0]]; return s[6][int(x)] if s[6] is Array else ("%s%s"%[str(x) if fmod(float(x),1.0)!=0 else str(int(x)),s[6]])
func set_mode(mv:int):
	cfg["mode"]=mv
	push_lobby()
	lobby(false)
func set_diff(level:int):
	cfg["d_lvl"]=level
	var p=D.diff_preset(level)
	for k in p: cfg[k]=p[k]
	push_lobby()
	lobby(true)
func lobby(solo:bool,guest:=false):
	mode="lobby"; view.cam.fov=34; var r=screen(UI.root(.45)); var narrow=get_viewport().get_visible_rect().size.x<1400; var h:BoxContainer=VBoxContainer.new() if narrow else HBoxContainer.new(); UI.full(h); h.offset_left=40; h.offset_right=-40; h.offset_top=22; h.offset_bottom=-22; h.add_theme_constant_override("separation",18); r.add_child(h)
	var a=PanelContainer.new(); a.custom_minimum_size.x=470
	if narrow:
		a.custom_minimum_size.x=0
		a.size_flags_vertical=Control.SIZE_EXPAND_FILL
	h.add_child(a); var v=VBoxContainer.new(); v.add_theme_constant_override("separation",9); a.add_child(v); v.add_child(UI.lab("لعبة ضد الكمبيوتر" if solo else "غرفة الواي فاي",32,UI.BR))
	if solo:
		v.add_child(UI.lab("اختار الإعدادات وابدأ.\nالكمبيوتر هيكمّل باقي الطاقم.",22)); var o=HBoxContainer.new(); o.add_theme_constant_override("separation",8); v.add_child(UI.lab("تحب تبقى إيه؟",22)); v.add_child(o)
		for q in [["بالحظ",-1],["خاين",0],["من الطاقم",-2]]:
			var b=UI.btn(q[0],func(): force_imp=q[1]; lobby(true),0,58,21); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if force_imp==q[1]: b.add_theme_stylebox_override("normal",UI.st(Color(.50,.30,.12)))
			o.add_child(b)
		v.add_child(UI.lab("مستوى الصعوبة",22)); var dl=HBoxContainer.new(); dl.add_theme_constant_override("separation",8); v.add_child(dl)
		for q in D.DIFFS:
			var db=UI.btn(q[0],func(): set_diff(q[1]),0,58,21); db.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if int(cfg.get("d_lvl",1))==q[1]: db.add_theme_stylebox_override("normal",UI.st(Color(.50,.30,.12)))
			dl.add_child(db)
	else:
		if not guest:
			var myips=ips(); var bip=""
			for ip0 in myips: if ip0.begins_with("192.168."): bip=ip0; break
			if bip=="" and not myips.is_empty(): bip=myips[0]
			if bip!="":
				var hq=HBoxContainer.new(); hq.alignment=BoxContainer.ALIGNMENT_CENTER; hq.add_theme_constant_override("separation",16); v.add_child(hq); var vq=VBoxContainer.new(); vq.alignment=BoxContainer.ALIGNMENT_CENTER; hq.add_child(vq)
				vq.add_child(UI.lab("كود الغرفة",22,Color(.8,.7,.5))); vq.add_child(UI.lab(D.code_for(bip),50,UI.BR))
				var qr=TextureRect.new(); qr.texture=QRGen.texture("http://%s:%d/"%[bip,WebShare.PORT] if web else "KHAYEN6:%s:%d"%[bip,D.PORT],7); qr.custom_minimum_size=Vector2(150,150); qr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; qr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; qr.size_flags_vertical=Control.SIZE_SHRINK_CENTER; hq.add_child(qr)
				v.add_child(UI.lab("اللي معاه اللعبة: يكتب الرقم في «ادخل غرفة».\nاللي مش معاه: يصوّر المربع بالكاميرا، أو يفتح في المتصفح\nhttp://%s:%d"%[bip,WebShare.PORT] if web else "اللي هيدخل يكتب الرقم ده في «ادخل غرفة»\nالعنوان: "+bip,17,Color(.8,.7,.5)))
			else:
				v.add_child(UI.lab("مش لاقي عنوان على الواي فاي، اتأكد إنك متصل بنفس الشبكة",20,Color(1,.6,.4)))
		if not guest:
			v.add_child(UI.lab("وضع اللعب",22)); var md=HBoxContainer.new(); md.add_theme_constant_override("separation",8); v.add_child(md)
			for q in [["عادي",0],["استغماية",1]]:
				var mb=UI.btn(q[0],func(): set_mode(q[1]),0,58,21); mb.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				if int(cfg.mode)==q[1]: mb.add_theme_stylebox_override("normal",UI.st(Color(.50,.30,.12)))
				md.add_child(mb)
		var sc=ScrollContainer.new(); sc.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(sc); var g=VBoxContainer.new(); g.size_flags_horizontal=Control.SIZE_EXPAND_FILL; sc.add_child(g)
		for q in lob: g.add_child(UI.lab(""+q.name,25,D.COL[q.look[0]][1].linear_to_srgb().lightened(.35),HORIZONTAL_ALIGNMENT_LEFT))
	var sp=Control.new()
	if solo: sp.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if guest: v.add_child(UI.lab("مستنيين صاحب الغرفة يبدأ...",24))
	else: v.add_child(UI.btn("ابدأ اللعب",func(): store(); start_match(),0,78,32))
	v.add_child(UI.btn("رجوع",func(): store(); menu(),0,58))
	var b2=PanelContainer.new(); b2.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if narrow:
		b2.size_flags_vertical=Control.SIZE_EXPAND_FILL
	h.add_child(b2); var w=VBoxContainer.new(); b2.add_child(w); w.add_child(UI.lab("إعدادات الماتش",28,UI.BR)); var s2=ScrollContainer.new(); s2.size_flags_vertical=Control.SIZE_EXPAND_FILL; w.add_child(s2); var g2=GridContainer.new(); g2.columns=1; g2.size_flags_horizontal=Control.SIZE_EXPAND_FILL; g2.add_theme_constant_override("v_separation",6); s2.add_child(g2)
	for s in D.SET:
		if s[0].begins_with("h:"):
			var hd=UI.lab(s[1],25,UI.BR,HORIZONTAL_ALIGNMENT_LEFT); hd.custom_minimum_size.y=44; g2.add_child(hd); continue
		if solo and s[0]=="bots": continue
		var q=HBoxContainer.new(); q.add_theme_constant_override("separation",8); var l=UI.lab(s[1],22,UI.INK,HORIZONTAL_ALIGNMENT_LEFT); l.size_flags_horizontal=Control.SIZE_EXPAND_FILL; q.add_child(l); var x=UI.lab(val(s),24,UI.BR); x.custom_minimum_size.x=130
		if not guest: q.add_child(UI.btn("+",func(): cfg[s[0]]=minf(s[3],cfg[s[0]]+s[4]); x.text=val(s); play("tap"); push_lobby(),66,52,30))
		q.add_child(x)
		if not guest: q.add_child(UI.btn("-",func(): cfg[s[0]]=maxf(s[2],cfg[s[0]]-s[4]); x.text=val(s); play("tap"); push_lobby(),66,52,30))
		g2.add_child(q)
	if not guest: w.add_child(UI.btn("رجّع الإعدادات الأصلية",func(): cfg=D.defaults(); push_lobby(); lobby(solo),0,50,20))
# ------------------------------------------------------------ Wi-Fi
func ips()->Array:
	if not fake_ips.is_empty(): return fake_ips
	return Array(IP.get_local_addresses()).filter(func(a): return a.count(".")==3 and (a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172.")))
func stop_net():
	net_host=false
	if web and is_instance_valid(web): web.stop(); web.queue_free(); web=null
	if udp: udp.close(); udp=null
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new(); found={}
func host():
	if OS.has_feature("web"): toast("نسخة الويب ما تقدرش تفتح غرفة، ادخل غرفة صاحبك من التطبيق"); return
	stop_net(); var e=WebSocketMultiplayerPeer.new()
	if e.create_server(D.PORT)!=OK: toast("معرفتش أفتح الغرفة"); return
	multiplayer.multiplayer_peer=e; net_host=true; udp=PacketPeerUDP.new(); udp.set_broadcast_enabled(true); lob=[{"peer":1,"name":nm,"look":look}]; force_imp=-1; web=WebShare.new(); add_child(web)
	if not web.start(): web.queue_free(); web=null
	lobby(false)
func finder():
	stop_net(); mode="find"; code_text=""
	if not OS.has_feature("web"):
		udp=PacketPeerUDP.new()
		if udp.bind(D.PORT+1)!=OK: udp=null
	var r=screen(UI.root(.5)); r.layout_direction=Control.LAYOUT_DIRECTION_LTR
	var h=UI.full(HBoxContainer.new()); h.offset_left=36; h.offset_right=-36; h.offset_top=20; h.offset_bottom=-20; h.add_theme_constant_override("separation",18); r.add_child(h)
	var a=PanelContainer.new(); a.size_flags_horizontal=Control.SIZE_EXPAND_FILL; h.add_child(a)
	var v=VBoxContainer.new(); v.layout_direction=Control.LAYOUT_DIRECTION_RTL; v.add_theme_constant_override("separation",7); a.add_child(v)
	v.add_child(UI.lab("ادخل غرفة صاحبك",30,UI.BR))
	v.add_child(UI.lab("اكتب كود الغرفة اللي ظاهر عند صاحب الغرفة:",22))
	code_lab=UI.lab("- - - - -",46,UI.BR); v.add_child(code_lab)
	v.add_child(UI.btn("ادخل بالكود",func(): join_code(),0,62,28))
	v.add_child(UI.btn("امسح الكود المربع بالكاميرا",func(): scan_qr(),0,54,22))
	var g=VBoxContainer.new(); g.name="g"; g.add_theme_constant_override("separation",8); g.custom_minimum_size.y=62; v.add_child(g); L.find=g; g.add_child(UI.lab("بدوّر على غرف مفتوحة على نفس الشبكة...",21))
	v.add_child(UI.lab("أو اكتب العنوان كامل يدوياً:",20))
	var hh=HBoxContainer.new(); hh.layout_direction=Control.LAYOUT_DIRECTION_LTR; v.add_child(hh); var e=UI.edit("192.168.1.5","",15); e.size_flags_horizontal=Control.SIZE_EXPAND_FILL; e.set_meta("kb_lang","en"); hh.add_child(e); hh.add_child(UI.btn("ادخل",func(): join(e.text.strip_edges()),140,58))
	v.add_child(UI.btn("رجوع",func(): menu(),0,58))
	var b2=PanelContainer.new(); h.add_child(b2)
	var kv=VBoxContainer.new(); kv.add_theme_constant_override("separation",10); b2.add_child(kv)
	kv.add_child(UI.lab("لوحة الأرقام",24,UI.BR))
	var grid=GridContainer.new(); grid.columns=3; grid.layout_direction=Control.LAYOUT_DIRECTION_LTR; grid.add_theme_constant_override("h_separation",10); grid.add_theme_constant_override("v_separation",10); kv.add_child(grid)
	for dgt in ["1","2","3","4","5","6","7","8","9"]:
		grid.add_child(UI.btn(dgt,func(): press_digit(dgt),104,84,36))
	grid.add_child(UI.btn("مسح",func(): code_text=""; show_code(),104,84,24))
	grid.add_child(UI.btn("0",func(): press_digit("0"),104,84,36))
	grid.add_child(UI.btn("حذف رقم",func(): code_text=code_text.left(maxi(0,code_text.length()-1)); show_code(),104,84,24))
func show_code():
	if code_lab and is_instance_valid(code_lab):
		var t=code_text
		while t.length()<5: t+="-"
		code_lab.text=" ".join(t.split(""))
func press_digit(dgt:String):
	if code_text.length()>=5: return
	code_text+=dgt; play("tap"); show_code()
	if code_text.length()==5: join_code()
func join_code():
	if code_text.length()!=5: toast("اكتب كود الغرفة الخمس أرقام"); return
	var cands=D.candidates(code_text,ips())
	if cands.is_empty(): toast("الكود مش مظبوط"); return
	join_queue=cands.slice(1)
	join(cands[0])
func _conn_failed():
	if not join_queue.is_empty() and mode=="join":
		var nxt=join_queue.pop_front()
		join(nxt)
	else:
		join_queue=[]; leave("معرفتش أدخل الغرفة، اتأكد من الكود وإنكم على نفس الواي فاي")
func scan_qr():
	if not OS.has_feature("web"):
		toast("مسح الكود المربع من نسخة الويب، هنا اكتب الكود"); return
	scanning=true
	JavaScriptBridge.eval("window.khayenQR='';window.khayenQRError='';if(window.khayenScanStart)window.khayenScanStart();else window.khayenQRError='المسح مش متاح هنا، اكتب الكود';")
func scan_tick():
	if not scanning: return
	var got=str(JavaScriptBridge.eval("window.khayenQR||''"))
	var err=str(JavaScriptBridge.eval("window.khayenQRError||''"))
	if got!="":
		scanning=false
		var p=got.split(":")
		if p.size()>=2 and p[0] in ["KHAYEN6","http"] and p[1].trim_prefix("//").is_valid_ip_address():
			join_queue=[]; join(p[1].trim_prefix("//"))
		else: toast("الكود المربع ده مش بتاع غرفة اللعبة")
	elif err!="":
		scanning=false; toast(err)
func join(ip:String):
	if not ip.is_valid_ip_address(): toast("العنوان مش مظبوط"); return
	stop_net(); var e=WebSocketMultiplayerPeer.new()
	if e.create_client("ws://%s:%d"%[ip,D.PORT])!=OK: toast("معرفتش أدخل"); return
	multiplayer.multiplayer_peer=e; mode="join"; var r=screen(UI.root(.5)); var v=column(r); v.add_child(UI.lab("بدخل الغرفة...",30)); v.add_child(UI.btn("إلغاء",func(): menu()))
func leave(t): menu(); toast(t,Color(1,.6,.4))
func net_tick(d):
	bt-=d
	if not udp: return
	if mode=="lobby" and multiplayer.is_server() and bt<=0:
		bt=1.0; var msg=("KHAYEN|%s|%d"%[nm,lob.size()]).to_utf8_buffer(); var to=["255.255.255.255"]
		for a in ips(): to.append(a.substr(0,a.rfind("."))+".255")
		for a in to: udp.set_dest_address(a,D.PORT+1); udp.put_packet(msg)
	elif mode=="find":
		var ch=false
		while udp.get_available_packet_count()>0:
			var s=udp.get_packet().get_string_from_utf8().split("|"); var ip=udp.get_packet_ip()
			if s.size()==3 and s[0]=="KHAYEN" and (not found.has(ip) or found[ip][1]!=s[2]): ch=true
			if s.size()==3 and s[0]=="KHAYEN": found[ip]=[s[1].substr(0,14),s[2]]
		if ch:
			for c in L.find.get_children(): c.queue_free()
		if ch:
			for ip in found: L.find.add_child(UI.btn("غرفة %s  (%s لاعب)"%[found[ip][0],found[ip][1]],func(): join(ip),0,64))
func _joined(id): if multiplayer.is_server() and mode!="lobby": multiplayer.multiplayer_peer.disconnect_peer(id)
func _left(id):
	if not multiplayer.is_server(): return
	lob=lob.filter(func(q): return q.peer!=id)
	if mode=="lobby": push_lobby(); lobby(false)
	elif sim:
		for p in P:
			if p.peer==id: p.bot=true; p.peer=0; p.brain={}; cast("toast",{"t":"%s خرج، والكمبيوتر هيكمّل مكانه"%p.name})
@rpc("any_peer","call_remote","reliable") func hello(n:String,k:Array):
	if not multiplayer.is_server() or mode!="lobby" or lob.size()>=15: return
	var id=multiplayer.get_remote_sender_id()
	if k.size()!=3: k=[0,0,0]
	k=[clampi(int(k[0]),0,14),clampi(int(k[1]),0,4),clampi(int(k[2]),0,4)]; var usedc=lob.map(func(q): return q.look[0])
	while k[0] in usedc: k[0]=(k[0]+1)%15
	lob.append({"peer":id,"name":n.strip_edges().substr(0,14),"look":k}); push_lobby(); lobby(false); play("done")
func push_lobby(): if multiplayer.is_server() and net_host: rooms.rpc(lob,cfg)
@rpc("authority","call_remote","reliable") func rooms(l,c):
	lob=l; cfg=c
	if mode in ["join","lobby"]: lobby(false,true)
@rpc("any_peer","call_remote","reliable") func req(w:String,a):
	if sim: var i=pidx(multiplayer.get_remote_sender_id()); if i>=0: sim.act(i,w,a)
@rpc("any_peer","call_remote","unreliable_ordered") func mv(p:Vector2,v:Vector2):
	if not sim: return
	var i=pidx(multiplayer.get_remote_sender_id()); if i<0 or sim.phase!="play" or P[i].vent>=0: return
	if p.is_finite() and P[i].pos.distance_to(p)<3.0:
		P[i].net=p.clamp(Vector2(-Ship.BX,-Ship.BZ),Vector2(Ship.BX,Ship.BZ)); P[i].vel=v.limit_length(9); P[i].nett=Time.get_ticks_msec()/1000.0
		if P[i].pos.distance_to(P[i].net)>2.5: P[i].pos=P[i].net
func pidx(id)->int:
	for i in P.size():
		if P[i].peer==id: return i
	return -1
@rpc("authority","call_remote","unreliable_ordered") func snap(a:PackedFloat32Array):
	if a.size()!=P.size()*4: return
	snapbuf.append([Time.get_ticks_msec()/1000.0,a.duplicate()])
	while snapbuf.size()>40: snapbuf.pop_front()
@rpc("authority","call_local","reliable") func ev(w:String,d:Dictionary): on(w,d)
func cast(w,d): ev.rpc(w,d)
func tell(i,w,d):
	if P[i].bot: return
	if P[i].peer==1: on(w,d)
	else: ev.rpc_id(P[i].peer,w,d)
func ask(w,a=null):
	if sim: sim.act(me,w,a)
	elif mode=="play": req.rpc_id(1,w,a)
func start_match():
	if lob.is_empty(): lob=[{"peer":1,"name":nm,"look":look}]
	P=[]; var usedc=[]
	for q in lob: var p=Pl.new(); p.name=q.name; p.color=q.look[0]; p.hat=q.look[1]; p.pet=q.look[2]; p.bot=false; p.peer=q.peer; P.append(p); usedc.append(p.color)
	var free=range(15).filter(func(c): return not c in usedc); free.shuffle(); var ns=D.NAMES.duplicate(); ns.shuffle()
	var solo=lob.size()==1 and not net_host
	while (solo or cfg.bots==1) and P.size()<int(cfg.count): var p=Pl.new(); p.name=ns.pop_back(); p.color=free.pop_back(); p.hat=randi()%5 if randf()<.6 else 0; p.pet=1+randi()%4 if randf()<.35 else 0; P.append(p)
	if P.size()<4: toast("محتاجين 4 لاعبين على الأقل، أو شغّل الكمبيوتر"); return
	sim=Sim.new(self,P,cfg.duplicate()); sim.begin()
# ------------------------------------------------------------ match events
func on(w:String,d:Dictionary):
	match w:
		"start":
			end_chars=[]
			mode="play"; view.unstage(); screen(null); view.cam.fov=34
			if not sim:
				P=[]; cfg=d.cfg
				for i in int(d.n): var p=Pl.new(); var q=d.who[i]; p.name=q[0]; p.color=q[1]; p.hat=q[2]; p.pet=q[3]; P.append(p)
			for i in P.size(): P[i].pos=d.pos[i]; P[i].net=d.pos[i]; P[i].alive=true; P[i].face=0.0; P[i].disguise=-1; P[i].hidden=false; P[i].vent=-1
			snapbuf=[]; view.setup(P); view.set_hides_visible(cfg.mode==1); build_hud(); sab=""; bar=0; kcd=0; acd=0; beam=0; wave=0; locks={}; valves={}; dlock={}; dcd={}; Ship.clear_locks(); clock=cfg.hide; bells=int(cfg.meets); bellcd=cfg.mcd; used2=false; tasks=[]
		"role": me=d.me; role=d.role; imp=d.imp; mates=d.mates; tasks=d.tasks.duplicate(true); kcd=d.kcd; acd=10; name_tags(); show_role()
		"out":
			P[d.i].alive=false
			if d.body: view.sacks.append({"who":d.i,"pos":d.p,"see":false}); view.vt=0
			if me>=0 and P[me].pos.distance_to(d.p)<6: play("sack")
		"caught": play("sack"); close_all(); caught(d.by)
		"kcd": kcd=d.t; P[me].pos=d.p; play("sack")
		"acd": acd=d.t
		"toast": toast(d.t)
		"whisper": toast("همسة من شبح: %s"%d.t,Color(.6,.9,1)); play("bell")
		"beam": beam=d.t; play("done")
		"trail": view.trailon=d.t; play("done")
		"net": view.mynet=d.p; play("sack")
		"stuck": stuck=d.t; toast("رجلك اتشبكت في شبكة!",Color(1,.7,.4)); play("sack")
		"fog": view.fogs.append([d.p,view.t+d.t]); view.vt=0; play("hatch")
		"bless": view.bless.append([d.p,view.t+d.t])
		"led": view.watched=d.on
		"decayed":
			view.sacks=view.sacks.filter(func(q): return q.who!=d.who); view.vt=0
			if int(d.who)==me: toast("الشوال اختفى",Color(1,.6,.4))
		"moved":
			for q in view.sacks: if q.who==d.who: q.pos=d.p; q.see=false
			view.vt=0
		"census": show_census(d.c)
		"wave": wave=d.t; toast("المركب بيتهز!",Color(.6,.85,1)); play("alarm")
		"bar": bar=d.v
		"clock": clock=d.t
		"lock": if d.on: locks[int(d.v)]=true
		"doors":
			Ship.set_room_lock(d.room,d.on)
			if d.on:
				dlock[d.room]=float(d.get("t",10.0)); dcd.erase(d.room); play("hatch"); toast("أبواب %s اتقفلت!"%D.ROOM[d.room],Color(1,.5,.3))
			else:
				dlock.erase(d.room); dcd[d.room]=10.0
		"disguise": P[d.i].disguise=d["as"]; P[d.i].disguiset=d.t
		"hide": P[d.i].hidden=d.on; if d.has("p"): P[d.i].pos=d.p; P[d.i].net=d.p
		"vent":
			P[d.i].vent=d.v; P[d.i].pos=d.p; P[d.i].net=d.p
			if d.i==me or view.vis[d.i]: play("hatch")
		"sab": sab=d.k; sabt=d.t; valves={}; play("alarm"); toast({"light":"النور اتقطع! الكل على أوضة الفوانيس","comp":"البوصلة اتلخبطت، روحوا كابينة الريّس","boil":"الغلاية هتنفجر! اقفلوا المحبسين"}[d.k],Color(1,.45,.3))
		"valve": valves[d.k]=true; toast("محبس اتقفل، فاضل واحد" if valves.size()<2 else "تمام")
		"fixed":
			sab=""
			if task and is_instance_valid(task) and not D.TASK.has(task.kind): close_task()
		"meet":
			# nobody can stay behind: whatever is open is shut and the player is pulled in
			close_all(); view.sacks=[]; view.fogs=[]; view.bless=[]; view.mynet=null; view.trail=[]; view.watched=false; stuck=0; KB.hide_kb()
			var fo=get_viewport().gui_get_focus_owner(); if fo: fo.release_focus()
			if scr and is_instance_valid(scr): scr.queue_free(); scr=null
			for p in P: p.vent=-1; p.vel=Vector2.ZERO; p.hidden=false; p.disguise=-1; p.disguiset=0
			play("bell"); bar=d.bar if cfg.bar<2 else bar; hud.hide()
			if d.by==me and d.body<0: bells-=1
			if rolev and is_instance_valid(rolev): rolev.queue_free()
			if meeting and is_instance_valid(meeting): meeting.queue_free()
			meeting=load("res://meeting.gd").new(); meeting.m=self; meeting.d=d; layer.add_child(meeting)
		"voting","voted","said","tally":
			if meeting and is_instance_valid(meeting): meeting.on(w,d)
			if w=="tally" and d.out>=0: P[d.out].alive=false
		"resume":
			if meeting and is_instance_valid(meeting): meeting.queue_free(); meeting=null
			snapbuf=[]
			for i in P.size(): P[i].pos=d.pos[i]; P[i].net=d.pos[i]
			kcd=d.kcd; bellcd=cfg.mcd; hud.show(); beam=0; acd=minf(acd,20.0); view.unstage()
		"over": finish(d)
	if w=="lock" and not d.on: locks.erase(int(d.v))
func show_role():
	var r=UI.root(.82); rolev=r; layer.add_child(r); var v=column(r,860,14); var R=D.ROLE[role]; v.add_child(UI.lab("إنت",26)); v.add_child(UI.lab(R[0],64,Color(1,.35,.22) if imp else Color(.5,.85,.95))); v.add_child(UI.lab(R[1],26))
	if imp and role!="imp": v.add_child(UI.lab("إنت خاين كمان: خلّص عليهم من غير ما حد يشوفك.",23))
	if not mates.is_empty(): v.add_child(UI.lab(("الخاين هو: " if not imp else "معاك: ")+"، ".join(mates.map(func(i): return P[i].name)),26,Color(1,.5,.35)))
	if cfg.mode==1: v.add_child(UI.lab("استخبى! الخاين هيبدأ يدوّر بعد 8 ثواني" if not imp else "عدّ لحد 8 وابدأ دوّر",24))
	var w=create_tween(); w.tween_interval(3.0); w.tween_property(r,"modulate:a",0.0,.35); w.tween_callback(r.queue_free)
func caught(by):
	var r=UI.root(.0); layer.add_child(r); var v=column(r,760); v.add_child(UI.lab("اتكتّفت في شوال!",44,Color(1,.45,.3))); v.add_child(UI.lab("اللي عملها: "+P[by].name,30)); v.add_child(UI.lab("إنت شبح دلوقتي. كمّل مهامك، لسه محسوبة." if cfg.mode==0 else "اتفرج على الباقي",24)); var w=create_tween(); w.tween_interval(3.2); w.tween_callback(r.queue_free)
func finish(d):
	mode="over"; end_chars=[]; end_t=0.0
	if meeting and is_instance_valid(meeting): meeting.queue_free()
	meeting=null; close_all(); view.unstage()
	if hud: hud.hide()
	var won=(d.imp==imp); play("win" if won else "lose") # zaghrouta win / wah-wah lose
	for i in P.size(): P[i].role=d.roles[i]; P[i].imp=i in d.imps
	# The final bow: everyone stands on the boat itself. Winners jump with their
	# arms up, the others bow their heads at the side.
	var r=screen(UI.root()); var sh=ColorRect.new(); sh.color=Color(0,0,0,.5); sh.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); sh.offset_bottom=170; sh.mouse_filter=Control.MOUSE_FILTER_IGNORE; r.add_child(sh)
	var top=VBoxContainer.new(); top.set_anchors_preset(Control.PRESET_CENTER_TOP); top.grow_horizontal=Control.GROW_DIRECTION_BOTH; top.position.y=12; top.z_index=5; top.add_theme_constant_override("separation",0); r.add_child(top)
	for q in [["الخاينين كسبوا" if d.imp else "الطاقم كسب",54,Color(1,.45,.3) if d.imp else Color(.55,.95,.5)],[d.why,25,Color(.95,.86,.66)],["كسبت!" if won else "خسرت المرة دي",25,Color(.6,.95,.5) if won else Color(1,.55,.4)]]:
		var l=UI.lab(q[0],q[1],q[2]); l.add_theme_constant_override("outline_size",9); l.add_theme_color_override("font_outline_color",Color(.05,.03,.02)); top.add_child(l)
	Ship.clear_locks(); var winners=[]; var losers=[]
	for i in P.size():
		if P[i].imp==d.imp: winners.append(i)
		else: losers.append(i)
	var wsp=minf(.98,8.2/maxf(1.0,winners.size())); var lsp=minf(.9,4.0/maxf(1.0,losers.size())); var ww=winners.size()*wsp; var lw=losers.size()*lsp; var total=ww+lw+.9
	view.stage("bow",total)
	for g in [[winners,true,4.5+total/2-ww/2,wsp],[losers,false,4.5-total/2+lw/2,lsp]]:
		for k in g[0].size():
			var who=view.actor(P[g[0][k]],1 if g[1] else 2); who.position=Vector3(g[2]+(k-(g[0].size()-1)/2.0)*g[3],0,-1.0 if g[1] else -1.25); end_chars.append({"n":who,"win":g[1],"ph":k*.7,"y":0.0})
	view.P=[]
	var srv=sim!=null; sim=null; var net=net_host
	var bar1=HBoxContainer.new(); bar1.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); bar1.grow_horizontal=Control.GROW_DIRECTION_BOTH; bar1.offset_top=-104; bar1.offset_bottom=-26; bar1.add_theme_constant_override("separation",14); bar1.z_index=5; r.add_child(bar1)
	if srv:
		var b1=UI.btn("ماتش تاني",func(): again(net),300,72,28); bar1.add_child(b1)
	elif multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		mode="join"; bar1.add_child(UI.lab("مستنيين صاحب الغرفة...",24))
	if srv and not net: bar1.add_child(UI.btn("الإعدادات",func(): lob=[]; lobby(true),240,72))
	bar1.add_child(UI.btn("القائمة الرئيسية",func(): menu(),300,72))
# ------------------------------------------------------------ in-game display
func build_hud():
	if hud: hud.queue_free()
	hud=UI.root(); hud.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.layout_direction=Control.LAYOUT_DIRECTION_LTR; layer.add_child(hud); layer.move_child(hud,0); names=[]
	L.names=UI.full(Control.new()); L.names.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(L.names)
	L.arr=UI.full(Control.new()); L.arr.mouse_filter=Control.MOUSE_FILTER_IGNORE; L.arr.z_index=4; hud.add_child(L.arr); L.arr.draw.connect(draw_arrows); pad=Pad.new(); hud.add_child(pad); pad.act.connect(press); chart=Chart.new(); chart.m=self; chart.z_index=5; chart.hide(); hud.add_child(chart)
	L.bar=ProgressBar.new(); L.bar.show_percentage=false; L.bar.position=Vector2(40,20); L.bar.size=Vector2(420,24); L.bar.custom_minimum_size=Vector2(420,24); L.bar.add_theme_stylebox_override("background",UI.st(Color(.06,.04,.03,.8),UI.BR,3,10,0,0)); L.bar.add_theme_stylebox_override("fill",UI.st(Color(.38,.68,.30),UI.BR,2,10,0,0)); L.bar.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(L.bar)
	L.list=UI.lab("",20,UI.INK,HORIZONTAL_ALIGNMENT_RIGHT); L.list.position=Vector2(40,54); L.list.custom_minimum_size=Vector2(330,0); L.list.add_theme_stylebox_override("normal",UI.st(Color(.05,.03,.02,.55),Color(0,0,0,0),0,12,12,6)); L.list.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(L.list)
	L.alert=UI.lab("",30,Color(1,.42,.28)); L.alert.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); L.alert.grow_horizontal=Control.GROW_DIRECTION_BOTH; L.alert.position.y=66; L.alert.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(L.alert)
	L.room=UI.lab("",24); L.room.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); L.room.grow_horizontal=Control.GROW_DIRECTION_BOTH; L.room.position.y=18; L.room.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(L.room)
	L.fps=UI.lab("",18,Color(1,.9,.7,.6)); L.fps.anchor_left=1; L.fps.anchor_right=1; L.fps.offset_left=-150; L.fps.offset_right=-20; L.fps.offset_top=6; L.fps.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_child(L.fps)
func name_tags():
	for i in P.size(): var l=UI.lab(P[i].name,19,Color(1,.42,.32) if (i in mates) else Color(1,.96,.86)); l.add_theme_constant_override("outline_size",7); l.add_theme_color_override("font_outline_color",Color(.05,.03,.02)); l.custom_minimum_size=Vector2(160,0); l.size=Vector2(160,30); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; l.hide(); L.names.add_child(l); names.append(l)
func close_task():
	if task and is_instance_valid(task): task.queue_free()
	task=null
	if pad and is_instance_valid(pad): pad.show()
func again(net):
	if net: lobby(false); push_lobby()
	else: lob=[]; start_match()
func finished(k):
	play("done")
	if D.TASK.has(k):
		ask("task",k)
		for t in tasks:
			if t[0]==k: t[2]=true
	else: ask("fix",k)
	close_task()
func open_task(k):
	close_task(); pad.hide(); task=Task.new(); layer.add_child(task); task.open(k,UI.theme().default_font); task.closed.connect(close_task)
	task.done.connect(func(): finished(k))
func near()->Array:
	var p=P[me]
	if p.vent>=0: return ["out",null]
	if sab!="" and p.alive:
		for k in {"light":["fuse"],"comp":["compass"],"boil":["valveA","valveB"]}[sab]: if not valves.has(k) and Ship.st[k][0].distance_to(p.pos)<1.35: return ["fix",k]
	if not imp:
		for t in tasks: if not t[2] and Ship.st[t[0]][t[1]].distance_to(p.pos)<1.3: return ["task",t[0]]
	if p.alive and cfg.mode==0 and Ship.st.has("cams") and Ship.st["cams"][0].distance_to(p.pos)<1.7: return ["cams",null]
	if p.alive and cfg.mode==0 and Ship.st["bell"][0].distance_to(p.pos)<1.7: return ["bell",null]
	if p.alive and cfg.mode==1 and not imp:
		if p.hidden: return ["unhide",null]
		for hpos in Ship.hides:
			if hpos.distance_to(p.pos)<1.2: return ["hide",null]
	return []
func press(k):
	if mode!="play" or me<0: return
	var n=near(); play("tap")
	match k:
		"use":
			if n.is_empty(): return
			if n[0] in ["fix","task"]: open_task(n[1])
			elif n[0]=="cams":
				if sab=="comp": toast("الكاميرات مشوّشة لحد ما البوصلة تتصلّح")
				else: open_cams()
			elif n[0] in ["hide","unhide"]: ask("hide")
			elif n[0]=="bell":
				if bells<=0: toast("خلّصت مرات الجرس بتاعتك")
				elif sab!="": toast("مينفعش اجتماع والتخريب شغال! صلّح التخريب الأول، أو بلّغ عن شوال لو لقيته")
				elif bellcd>0: toast("الجرس لسه محتاج %d ثانية"%ceili(bellcd))
				else: ask("bell")
		"kill": ask("kill")
		"report": ask("report")
		"map": chart.visible=not chart.visible; chart.queue_redraw()
		"vent":
			if P[me].vent>=0: vent_menu()
			else: ask("vent",0)
		"sab": sab_menu()
		"power":
			if role=="hakawati": whisper_menu()
			elif role=="munaggim": cup_menu()
			elif role=="mutnakker": shift_menu()
			else: ask("power")
func open_cams():
	if cams and is_instance_valid(cams): close_cams(); return
	close_task(); pad.hide(); chart.hide(); view.cam_mode=true; view.cx=999.0; view.cull(); cams=Cams.new(); cams.z_index=6; layer.add_child(cams); cams.open(self); cams.closed.connect(close_cams); L.names.hide(); get_viewport().disable_3d=true; ask("cams",true)
func close_cams():
	if not cams or not is_instance_valid(cams): cams=null; return
	cams.queue_free(); cams=null; get_viewport().disable_3d=false; view.cam_mode=false; view.cx=999.0; L.names.show(); pad_back(); ask("cams",false)
func close_all():
	close_task(); close_cams()
	for n in get_tree().get_nodes_in_group("popup"): n.queue_free()
	if chart and is_instance_valid(chart): chart.hide()
	if census and is_instance_valid(census): census.queue_free()
func show_census(c):
	if census and is_instance_valid(census): census.queue_free()
	play("bell"); var a=[]
	for r in Ship.rooms: if c.get(r[0],0)>0: a.append("%s: %d"%[D.ROOM[r[0]],c[r[0]]])
	var l=UI.lab("طبلة المسحّراتي:   "+"   |   ".join(a),20,Color(1,.9,.6)); l.theme=UI.theme(); l.add_theme_stylebox_override("normal",UI.st(Color(UI.WOOD,.92))); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size=Vector2(760,0); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.grow_horizontal=Control.GROW_DIRECTION_BOTH; l.position.y=62; l.mouse_filter=Control.MOUSE_FILTER_IGNORE; layer.add_child(l); census=l
	var w=l.create_tween(); w.tween_interval(7.0); w.tween_callback(l.queue_free)
func popup(title)->VBoxContainer:
	pad.hide(); var r=UI.root(.45); r.add_to_group("popup"); layer.add_child(r); var v=column(r,620,9); v.add_child(UI.lab(title,28,UI.BR)); v.set_meta("r",r); r.tree_exited.connect(pad_back); return v
func pad_back():
	if pad and is_instance_valid(pad) and not cams and not (task and is_instance_valid(task)): pad.show()
func opt(v,t,f): v.add_child(UI.btn(t,func(): v.get_meta("r").queue_free(); f.call(),0,62,24))
func sab_menu():
	var v=popup("تخرّب إيه؟")
	for q in [["اقطع النور","light"],["لخبط البوصلة (يخفي المهام)","comp"],["سخّن الغلاية (%d ثانية)"%int(cfg.get("boil",45)),"boil"]]: opt(v,q[0],func(): ask("sab",q[1]))
	opt(v,"اقفل أبواب أوضة 10 ثواني",func(): door_menu())
	opt(v,"إلغاء",func(): pass)
func door_menu():
	var v=popup("تقفل أبواب أنهي أوضة؟")
	v.add_child(UI.lab("مقفول دلوقتي: %d من 4"%dlock.size(),20,Color(.86,.76,.56)))
	var g=GridContainer.new(); g.columns=2; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); v.add_child(g)
	var full=dlock.size()>=4
	for rm in D.ROOM:
		if rm=="hall": continue
		var b=UI.btn(D.ROOM[rm],func(): v.get_meta("r").queue_free(); ask("sab",["doors",rm]),270,56,21)
		if dlock.has(rm):
			b.text="%s  مقفول (%d)"%[D.ROOM[rm],ceili(dlock[rm])]; b.disabled=true
		elif dcd.has(rm):
			b.text="%s  استنى %d" %[D.ROOM[rm],ceili(dcd[rm])]; b.disabled=true
		elif full:
			b.text="%s  مش متاح"%D.ROOM[rm]; b.disabled=true
		g.add_child(b)
	if full: v.add_child(UI.lab("فيه 4 أبواب مقفولة، استنى واحد يفتح",20,Color(1,.62,.42)))
	opt(v,"إلغاء",func(): pass)
func vent_menu():
	var v=popup("تروح فين؟")
	for n in D.NET:
		if P[me].vent in n:
			for x in n:
				if x!=P[me].vent: opt(v,Ship.room_name(Ship.vents[x])+(" (مقفول)" if locks.has(x) else ""),func(): ask("vent",x))
	opt(v,"اطلع من هنا",func(): ask("vent",-1))
func whisper_menu():
	var v=popup("تهمس لمين؟"); var g=GridContainer.new(); g.columns=3; v.add_child(g)
	for i in P.size():
		if P[i].alive: g.add_child(UI.btn(P[i].name,func(): v.get_meta("r").queue_free(); whisper2(i),200,58,21))
	opt(v,"إلغاء",func(): pass)
func cup_menu():
	var v=popup("تقرا فنجان مين؟"); var g=GridContainer.new(); g.columns=3; v.add_child(g)
	for i in P.size():
		if P[i].alive and i!=me: g.add_child(UI.btn(P[i].name,func(): v.get_meta("r").queue_free(); ask("power",i),200,58,21))
	opt(v,"إلغاء",func(): pass)
func shift_menu():
	if P[me].disguise>=0: ask("power"); return
	var v=popup("تتنكّر في مين؟"); var g=GridContainer.new(); g.columns=3; v.add_child(g)
	for i in P.size():
		if i!=me and P[i].alive: g.add_child(UI.btn(P[i].name,func(): v.get_meta("r").queue_free(); ask("power",i),200,58,21))
	opt(v,"إلغاء",func(): pass)

func whisper2(i):
	var v=popup("تقول إيه لـ %s؟"%P[i].name); var g=GridContainer.new(); g.columns=3; v.add_child(g)
	for k in D.WORDS.size(): g.add_child(UI.btn(D.WORDS[k],func(): v.get_meta("r").queue_free(); ask("power",[i,k]),200,58,20))
func hud_tick(d):
	kcd=maxf(0,kcd-d) if P[me].vent<0 else kcd; acd=maxf(0,acd-d); for q in P: q.disguiset=maxf(0,q.disguiset-d); if q.disguiset<=0: q.disguise=-1
	stuck=maxf(0,stuck-d); beam=maxf(0,beam-d); wave=maxf(0,wave-d); bellcd=maxf(0,bellcd-d)
	for rm in dlock.keys():
		dlock[rm]-=d
		if dlock[rm]<=0: dlock.erase(rm)
	for rm in dcd.keys():
		dcd[rm]-=d
		if dcd[rm]<=0: dcd.erase(rm)
	if sab=="boil": sabt-=d
	if cfg.mode==1: clock=maxf(0,clock-d)
	var p=P[me]; var n=near(); var hs=cfg.mode==1
	pad.put("use",{"out":"","fix":"صلّح","task":"استخدم","bell":"جرس\nالاجتماع","cams":"الكاميرات","hide":"استخبى","unhide":"اطلع"}.get(n[0],"استخدم") if not n.is_empty() else "استخدم",not n.is_empty() and n[0]!="out"); pad.put("map","خريطة")
	if p.alive and not hs:
		var b=false
		for s in view.sacks: if s.pos.distance_to(p.pos)<2.5: b=true
		pad.put("report","بلّغ",b)
	else: pad.drop("report")
	if imp and p.alive:
		var tg=false
		for i in P.size(): if P[i].alive and i!=me and not i in mates and P[i].vent<0 and view.vis[i] and P[i].pos.distance_to(p.pos)<[1.1,1.5,2.0][int(cfg.kdist)]+.1: tg=true
		pad.put("kill","كتّف",tg and kcd<=0 and p.vent<0,kcd)
		if not hs:
			pad.put("sab","خرّب",sab==""); var vv=p.vent>=0
			for x in Ship.vents: if x.distance_to(p.pos)<1.25: vv=true
			if vv: pad.put("vent","الممر\nالسري")
			else: pad.drop("vent")
	else:
		for k in ["kill","sab"]: pad.drop(k)
		if role!="muhandis" or not p.alive: pad.drop("vent")
	if role=="muhandis" and p.alive and not hs:
		var vv=p.vent>=0
		for x in Ship.vents: if x.distance_to(p.pos)<1.25: vv=true
		if vv or acd>0: pad.put("vent","الممر\nالسري",vv and (p.vent>=0 or acd<=0),acd if p.vent<0 else 0)
		else: pad.drop("vent")
	var pw=D.ROLE[role][2]
	if pw!="" and p.alive!=(role in D.GHOST): pad.put("power",pw.replace(" ","\n"),acd<=0,acd)
	else: pad.drop("power")
	stepd-=d
	if stepd<=0:
		stepd=.2; L.bar.value=bar*100; L.bar.visible=cfg.bar!=2 and not hs; L.room.text=Ship.room_name(p.pos); var tx="" if not imp else "مهام للتمثيل بس:\n"
		if sab=="comp" and not imp: tx="البوصلة ملخبطة، المهام مخفية"
		else:
			for t in tasks: tx+=("" if false else "")+("(تم) " if t[2] else "")+D.TASK[t[0]][0]+" - "+D.ROOM[Ship.room(Ship.st[t[0]][t[1]])]+"\n"
		if L.list.text!=tx.strip_edges(): L.list.text=tx.strip_edges(); L.list.size=Vector2.ZERO
		var al=""
		if sab=="boil": al="الغلاية هتنفجر: %d  (%d من 2)"%[maxi(0,ceili(sabt)),valves.size()]
		elif sab=="light": al="النور مقطوع"
		if hs: al="%d:%02d"%[int(clock)/60,int(clock)%60]
		if hs and not imp and not mates.is_empty(): var e=P[mates[0]].pos.distance_to(p.pos); al+="   "+("الخاين جنبك!" if e<4 else ("قريب..." if e<8 else "بعيد"))
		L.alert.text=al
func _process(d):
	fps[0]+=d; fps[1]+=1; fps[2]=maxf(fps[2],d)
	if fps[0]>=1.0:
		fps[3]=fps[1]/fps[0]
		if hud and L.has("fps"): L.fps.text="%d  |  %dms"%[roundi(fps[3]),roundi(fps[2]*1000)]
		warm+=1
		if tst=="" and warm>3 and gfx!=2 and fps[3]<50 and q3>.36: q3*=.86; get_viewport().scaling_3d_scale=q3
		fps=[0.0,0,0.0,fps[3]]
	d=minf(d,.1); net_tick(d); scan_tick()
	if mode=="play" and me>=0 and not P.is_empty():
		var frozen=meeting!=null and is_instance_valid(meeting); var p=P[me]
		if not frozen:
			var k=Input.get_vector("ui_left","ui_right","ui_up","ui_down"); var v=pad.v if pad.is_visible_in_tree() else Vector2.ZERO
			if k.length()>.1: v=k
			if p.vent>=0 or (cfg.mode==1 and imp and clock>cfg.hide-8.0): v=Vector2.ZERO
			if p.hidden and v.length()>.3: ask("hide"); v=Vector2.ZERO
			if tst!="bots" or not p.bot:
				var sp=3.3*cfg.speed*(1.12 if cfg.mode==1 and imp else 1.0)*(.45 if wave>0 and not imp else 1.0)*(.4 if stuck>0 else 1.0)*(1.25 if not p.alive else 1.0); p.vel=v*sp
				var a=p.pos; p.pos=Ship.move(p.pos,p.pos+p.vel*d) if p.alive else (p.pos+p.vel*d).clamp(Vector2(-Ship.BX+.4,-Ship.BZ+.4),Vector2(Ship.BX-.4,Ship.BZ-.4))
				if v!=Vector2.ZERO: p.vel=(p.pos-a)/maxf(d,.0001) if (p.pos-a).length()>.001 else v*.3
		if sim:
			for x in simx:
				if not sim or sim.over: break
				sim.tick(d)
				if not sim or sim.over: break
				if sim.phase=="play":
					for i in P.size():
						var b=P[i]
						if b.bot: b.vel=b.dir*sim.speed(b)*(1.0 if not b.brain.get("run",false) else 1.0); b.pos=(Ship.move(b.pos,b.pos+b.vel*d) if b.alive else b.pos+b.vel*d) if b.vent<0 else b.pos
						elif b.peer>1 and b.vent<0:
							var age=minf(Time.get_ticks_msec()/1000.0-b.nett,.15) if b.nett>0 else 0.0
							var tgt=b.net+b.vel*age; var e=tgt-b.pos
							b.pos+=e*(1.0-exp(-18.0*d)) if e.length()<2.5 else e
				else:
					for b in P: b.vel=Vector2.ZERO
		else:
			# render remote players 120ms in the past, interpolating between snapshots:
			# guest movement crosses the network twice, so raw 20Hz steps looked laggy
			var rt=Time.get_ticks_msec()/1000.0-.12
			while snapbuf.size()>2 and snapbuf[1][0]<=rt: snapbuf.pop_front()
			for i in P.size():
				if i==me: continue
				if snapbuf.is_empty(): P[i].pos+=P[i].vel*d; continue
				var s0=snapbuf[0]; var s1=snapbuf[mini(1,snapbuf.size()-1)]
				var p0=Vector2(s0[1][i*4],s0[1][i*4+1]); var p1=Vector2(s1[1][i*4],s1[1][i*4+1])
				P[i].vel=Vector2(s1[1][i*4+2],s1[1][i*4+3])
				if s1[0]>s0[0] and rt>=s0[0]: P[i].pos=p0.lerp(p1,clampf((rt-s0[0])/(s1[0]-s0[0]),0.0,1.0))
				elif rt<s0[0]: P[i].pos=p0
				else: P[i].pos=p1+P[i].vel*minf(rt-s1[0],.15)
		nett-=d
		if nett<=0 and udp_on():
			nett=.033
			if sim:
				var a=PackedFloat32Array()
				for b in P: a.append_array([b.pos.x,b.pos.y,b.vel.x,b.vel.y])
				snap.rpc(a)
			else: mv.rpc_id(1,p.pos,p.vel)
		if mode!="play" or me<0: return
		var ghost=not p.alive; var rad=99.0 if ghost else 5.2*((cfg.visI if imp else cfg.visC*(.38 if sab=="light" else 1.0)) if beam<=0 else maxf(2.0,cfg.visC*1.9))
		if view.staged or (cams and is_instance_valid(cams)): view.draw(d,-1,99.0,false)
		else: view.look(p.pos); view.draw(d,me,rad,ghost)
		if not frozen: hud_tick(d)
		if L.has("arr") and is_instance_valid(L.arr): L.arr.queue_redraw()
		if p.vel.length()>1:
			snd.step.pitch_scale=.92+randf()*.16
			if fmod(p.ph*2,1.0)<p.vel.length()*d*1.24: snd.step.play()
		var C=view.cam
		for i in names.size(): var q=P[i]; var on=view.vis[i] and q.vent<0 and (q.alive or ghost) and i!=me and not frozen; names[i].visible=on; names[i].text=P[q.disguise].name if q.disguise>=0 else q.name; if on: names[i].position=C.unproject_position(Vector3(q.pos.x,2.05,q.pos.y))-Vector2(80,30)
	else:
		view.draw(d,-1,99.0,false)
		if mode=="over" and not end_chars.is_empty():
			end_t+=d
			for c in end_chars:
				if not is_instance_valid(c.n): continue
				if c.win:
					c.n.position.y=c.y+absf(sin(end_t*4.6+c.ph))*.38
					c.n.rotation.y=.12+sin(end_t*4.6+c.ph)*.14
				else:
					c.n.position.y=c.y
					c.n.rotation.x=.05+.02*sin(end_t*1.6+c.ph)
func udp_on()->bool: return multiplayer.multiplayer_peer is WebSocketMultiplayerPeer and multiplayer.multiplayer_peer.get_connection_status()==2

# ---- on-screen arrows: your own tasks, and the repair spot when something is sabotaged
func draw_arrows():
	if mode!="play" or me<0 or P.is_empty(): return
	if task and is_instance_valid(task): return
	if meeting and is_instance_valid(meeting): return
	if cams and is_instance_valid(cams): return
	if chart and chart.visible: return
	var p=P[me]; var ps=view.cam.unproject_position(Vector3(p.pos.x,1.1,p.pos.y))
	if sab=="light":
		_arrow(ps,Ship.st["fuse"][0],Color(1,.34,.22),true); return
	if sab=="boil":
		var tgt=null; var bd=0.0
		for k in ["valveA","valveB"]:
			if valves.has(k): continue
			var q=Ship.st[k][0]; var dd=q.distance_to(p.pos)
			if tgt==null or dd<bd: bd=dd; tgt=q
		if tgt!=null: _arrow(ps,tgt,Color(1,.34,.22),true)
		return
	if imp: return
	var best=null; var bd2=0.0
	for t in tasks:
		if t[2]: continue
		var q2=Ship.st[t[0]][t[1]]; var d2=q2.distance_to(p.pos)
		if best==null or d2<bd2: bd2=d2; best=q2
	if best!=null: _arrow(ps,best,Color(1,.86,.38),false)

func _arrow(ps:Vector2,world:Vector2,col:Color,sab:bool):
	var a=L.arr
	var sp=view.cam.unproject_position(Vector3(world.x,.4,world.y))
	var d=sp-ps
	if d.length()<46.0: return
	var dir=d.normalized(); var ang=dir.angle(); var at=ps+dir*104.0; var s=17.0 if not sab else 21.0
	var p1=at+Vector2.from_angle(ang)*s*1.3
	var p2=at+Vector2.from_angle(ang+2.45)*s*.9
	var p3=at+Vector2.from_angle(ang-2.45)*s*.9
	a.draw_colored_polygon(PackedVector2Array([p1,p2,p3]),col)
	a.draw_polyline(PackedVector2Array([p1,p2,p3,p1]),Color(0,0,0,.5),2.0,true)
	var dist=int(world.distance_to(P[me].pos))
	a.draw_string(UI.theme().default_font,at+Vector2(-50,42),"%d م"%dist,HORIZONTAL_ALIGNMENT_CENTER,100,18,Color(1,.96,.84,.92))
