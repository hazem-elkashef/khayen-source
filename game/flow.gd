class_name Flow
extends Node
# flow: screens, lobby, navigation, match start and end
var m

var P:
	get: return m.P
	set(value): m.P = value
func ask(w,a=null):
	return m.ask(w, a)
var bellcd:
	get: return m.bellcd
	set(value): m.bellcd = value
var bells:
	get: return m.bells
	set(value): m.bells = value
var cfg:
	get: return m.cfg
	set(value): m.cfg = value
var chart:
	get: return m.chart
	set(value): m.chart = value
func finder():
	return m.finder()
var force_imp:
	get: return m.force_imp
	set(value): m.force_imp = value
var gfx:
	get: return m.gfx
	set(value): m.gfx = value
func host():
	return m.host()
var hudbox:
	get: return m.hudbox
	set(value): m.hudbox = value
var imp:
	get: return m.imp
	set(value): m.imp = value
func ips():
	return m.ips()
func join(ip:String):
	return m.join(ip)
var layer:
	get: return m.layer
	set(value): m.layer = value
var lob:
	get: return m.lob
	set(value): m.lob = value
var locks:
	get: return m.locks
	set(value): m.locks = value
var look:
	get: return m.look
	set(value): m.look = value
var mates:
	get: return m.mates
	set(value): m.mates = value
var me:
	get: return m.me
	set(value): m.me = value
var meeting:
	get: return m.meeting
	set(value): m.meeting = value
var mode:
	get: return m.mode
	set(value): m.mode = value
var nm:
	get: return m.nm
	set(value): m.nm = value
var pad:
	get: return m.pad
	set(value): m.pad = value
func play(n):
	return m.play(n)
func push_lobby():
	return m.push_lobby()
func quality():
	return m.quality()
var role:
	get: return m.role
	set(value): m.role = value
var rolev:
	get: return m.rolev
	set(value): m.rolev = value
var sab:
	get: return m.sab
	set(value): m.sab = value
func screen(c:Control):
	return m.screen(c)
var sim:
	get: return m.sim
	set(value): m.sim = value
func stop_net():
	return m.stop_net()
func store():
	return m.store()
var task:
	get: return m.task
	set(value): m.task = value
var tasks:
	get: return m.tasks
	set(value): m.tasks = value
func toast(t:String,c:=UI.INK):
	return m.toast(t, c)
var udp:
	get: return m.udp
	set(value): m.udp = value
var valves:
	get: return m.valves
	set(value): m.valves = value
var view:
	get: return m.view
	set(value): m.view = value

func column(parent,w:=560,sep:=12)->VBoxContainer:
	var cc=UI.full(CenterContainer.new()); parent.add_child(cc); var pc=PanelContainer.new(); cc.add_child(pc); var v=VBoxContainer.new(); v.custom_minimum_size.x=w; v.add_theme_constant_override("separation",sep); pc.add_child(v); return v

func demo():
	P=[]; var i=0
	for q in [[1.0,-5.6,.3],[2.9,-4.9,-.6],[-.9,-4.9,.7]]: var p=Pl.new(); p.color=[look[0],3,4][i]; p.hat=[look[1],2,1][i]; p.pet=[look[2],0,2][i]; p.pos=Vector2(q[0],-2.6 if i==0 else -2.9); p.face=q[2]; P.append(p); i+=1

func menu():
	mode="menu"; me=-1; sim=null; stop_net()
	# A QR scan launches the app with khayen://join?code=XXXXX (needs the Deeplink plugin).
	var dl_code = load("res://deeplink.gd").launch_code()
	if dl_code != "":
		load("res://deeplink.gd").clear()
		m.net.join_code(dl_code)
		return
	if hudbox: hudbox.queue_free(); hudbox=null
	if meeting and is_instance_valid(meeting): meeting.queue_free()
	if task and is_instance_valid(task): task.queue_free()
	demo(); view.setup(P); view.look(Vector2(-1.6,-2.4)); var r=screen(UI.root()); var pc=PanelContainer.new(); pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); pc.anchor_left=0; pc.position=Vector2(50,0); pc.anchor_top=0; pc.anchor_bottom=1; pc.offset_left=46; pc.offset_right=560; pc.offset_top=26; pc.offset_bottom=-26; r.layout_direction=Control.LAYOUT_DIRECTION_LTR; r.add_child(pc)
	var v=VBoxContainer.new(); v.layout_direction=Control.LAYOUT_DIRECTION_RTL; v.alignment=BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation",11); pc.add_child(v); v.add_child(UI.lab("مين الخاين؟",56,UI.BR)); v.add_child(UI.lab("ليلة على النيل",24,Color(.8,.68,.48)))
	v.add_child(UI.btn("العب ضد الكمبيوتر",func(): lob=[]; lobby(true),0,72,28)); v.add_child(UI.btn("افتح غرفة على الواي فاي",func(): host(),0,66)); v.add_child(UI.btn("ادخل غرفة",func(): finder(),0,66))
	if D.ONLINE: v.add_child(UI.btn("لعب أونلاين (تجريبي)",func(): m.net.online_menu(),0,60,21)); v.add_child(UI.btn("شكل البحّار",func(): wardrobe(),0,62))
	var h=HBoxContainer.new(); h.add_theme_constant_override("separation",11); v.add_child(h)
	for q in [["طريقة اللعب",func(): howto()],["الرسومات: "+["متوسطة","خفيفة","عالية"][gfx],func(): gfx=(gfx+1)%3; quality(); store(); menu()]]: var b=UI.btn(q[0],q[1],0,60,21); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; h.add_child(b)

func howto():
	var r=screen(UI.root(.55)); var v=column(r,1150,8); v.add_child(UI.lab("طريقة اللعب",36,UI.BR))
	var t=UI.lab("في وسط طاقم المركب خاين أو أكتر. الطاقم يكسب لو خلّص المهام أو طرد كل الخاينين. الخاين يكسب لو عددهم بقى قد الطاقم، أو الغلاية انفجرت.\n\nالمهام: النقط الصفرا في الخريطة. قرّب من المكان ودوس «استخدم».\nالشوال: اللي يتكتّف بيتساب في شوال. لو لقيت شوال دوس «بلّغ» عشان الكل يجتمع.\nالمنديل: ساعات بيتلقى جنب الشوال منديل بلونين، واحد منهم لون الخاين. بس المهرّب يقدر يزوّره.\nالجرس: على ترابيزة الصالون، تجمع بيه الكل مرة.\nالخاين: يكتّف، وينزل في الممرات السرية، ويقطع النور، ويلخبط البوصلة، ويسخّن الغلاية.\nلو خرجت من اللعب كمّل مهامك كشبح، لسه محسوبة للفريق.\n\nالاستغماية: الخاين معروف للكل، ومفيش اجتماعات. استخبى لحد ما الوقت يخلص، وكل مهمة بتقلل الوقت.",20,UI.INK,HORIZONTAL_ALIGNMENT_LEFT); t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size=Vector2(1100,0); v.add_child(t); v.add_child(UI.btn("رجوع",func(): menu(),0,60))

func grid_pick(v,title,n,cols,make:Callable):
	v.add_child(UI.lab(title,23,UI.BR,HORIZONTAL_ALIGNMENT_LEFT)); var g=GridContainer.new(); g.columns=cols; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",8); v.add_child(g)
	for i in n: g.add_child(make.call(i))

func wardrobe():
	demo(); P=[P[0]]; P[0].pos=Vector2(-.4,-2.75); P[0].face=.25; view.setup(P); view.cam.fov=17; view.cam.position=Vector3(-1.75,6.95,4.35)
	var r=screen(UI.root()); r.layout_direction=Control.LAYOUT_DIRECTION_LTR; var pc=PanelContainer.new(); pc.anchor_bottom=1; pc.offset_left=40; pc.offset_right=830; pc.offset_top=20; pc.offset_bottom=-20; r.add_child(pc); var v=VBoxContainer.new(); v.layout_direction=Control.LAYOUT_DIRECTION_RTL; v.add_theme_constant_override("separation",9); pc.add_child(v)
	var h=HBoxContainer.new(); h.add_theme_constant_override("separation",12); v.add_child(h); h.add_child(UI.lab("اسمك",26)); var e=UI.edit("اكتب اسمك",nm,14); e.size_flags_horizontal=Control.SIZE_EXPAND_FILL; e.text_changed.connect(func(x): nm=m.net.clean_name(x)); h.add_child(e)
	
	grid_pick(v,"اللون",15,8,func(i): return colour_btn(i))
	grid_pick(v,"الراس",5,5,func(i): return UI.btn(D.HAT[i],func(): look[1]=i; P[0].hat=i; play("tap"),142,64,19)); grid_pick(v,"الحيوان",5,5,func(i): return UI.btn(D.PET[i],func(): look[2]=i; P[0].pet=i; play("tap"),142,64,19))
	v.add_child(UI.btn("تمام",func(): store(); view.cam.fov=34; menu(),0,64))

func colour_btn(i)->Button:
	var b=UI.btn("",func(): look[0]=i; P[0].color=i; play("tap"),86,58)
	for k in ["normal","hover","pressed"]: b.add_theme_stylebox_override(k,UI.st(D.COL[i][1].linear_to_srgb(),UI.BR,3))
	return b

func val(s)->String: var x=cfg[s[0]]; return s[6][int(x)] if s[6] is Array else ("%s%s"%[str(x) if fmod(float(x),1.0)!=0 else str(int(x)),s[6]])

func lobby(solo:bool,guest:=false):
	mode="lobby"; view.cam.fov=34; var r=screen(UI.root(.45)); var h=UI.full(HBoxContainer.new()); h.offset_left=40; h.offset_right=-40; h.offset_top=22; h.offset_bottom=-22; h.add_theme_constant_override("separation",18); r.add_child(h)
	var a=PanelContainer.new(); a.custom_minimum_size.x=470; h.add_child(a); var v=VBoxContainer.new(); v.add_theme_constant_override("separation",9); a.add_child(v); v.add_child(UI.lab("لعبة ضد الكمبيوتر" if solo else "غرفة الواي فاي",32,UI.BR))
	if solo:
		v.add_child(UI.lab("اختار الإعدادات وابدأ.\nالكمبيوتر هيكمّل باقي الطاقم.",22)); var o=HBoxContainer.new(); o.add_theme_constant_override("separation",8); v.add_child(UI.lab("تحب تبقى إيه؟",22)); v.add_child(o)
		for q in [["بالحظ",-1],["خاين",0],["من الطاقم",-2]]:
			var b=UI.btn(q[0],func(): force_imp=q[1]; lobby(true),0,58,21); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if force_imp==q[1]: b.add_theme_stylebox_override("normal",UI.st(Color(.50,.30,.12)))
			o.add_child(b)
	else:
		if not guest:
			var cd=m.net.my_code()
			if cd!="":
				v.add_child(UI.lab("كود الغرفة:  %s"%cd,40,UI.BR))
				# The QR only appears when the deep-link plugin is actually in the build, so a guest
				# never scans a code that opens the app but cannot join. Short code works regardless.
				var qr=null if not Engine.has_singleton("Deeplink") else m.net.qr_tex(m.net.qr_link())
				if qr!=null:
					var tr=TextureRect.new(); tr.texture=qr; tr.custom_minimum_size=Vector2(186,186); tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
					v.add_child(tr)
					v.add_child(UI.lab("امسح الكود بكاميرا الموبايل — بيفتح اللعبة ويدخل الغرفة على نفس الواي فاي",16,Color(.78,.70,.58)))
			var dg=UI.lab("\n".join(m.net.diag()),18,Color(.78,.70,.58),HORIZONTAL_ALIGNMENT_LEFT); dg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; v.add_child(dg)
		elif m.net.last_err!="": v.add_child(UI.lab("آخر مشكلة: "+m.net.last_err,18,Color(1,.6,.4),HORIZONTAL_ALIGNMENT_LEFT))
		var sc=ScrollContainer.new(); sc.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(sc); var g=VBoxContainer.new(); g.size_flags_horizontal=Control.SIZE_EXPAND_FILL; sc.add_child(g)
		for q in lob: g.add_child(UI.lab("● "+q.name,25,D.COL[q.look[0]][1].linear_to_srgb().lightened(.35),HORIZONTAL_ALIGNMENT_LEFT))
	var sp=Control.new()
	if solo: sp.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if guest: v.add_child(UI.lab("مستنيين صاحب الغرفة يبدأ...",24))
	else: v.add_child(UI.btn("ابدأ اللعب",func(): store(); start_match(),0,78,32))
	v.add_child(UI.btn("رجوع",func(): store(); menu(),0,58))
	var b2=PanelContainer.new(); b2.size_flags_horizontal=Control.SIZE_EXPAND_FILL; h.add_child(b2); var w=VBoxContainer.new(); b2.add_child(w); w.add_child(UI.lab("إعدادات الماتش",28,UI.BR)); var s2=ScrollContainer.new(); s2.size_flags_vertical=Control.SIZE_EXPAND_FILL; w.add_child(s2); var g2=GridContainer.new(); g2.columns=1; g2.size_flags_horizontal=Control.SIZE_EXPAND_FILL; g2.add_theme_constant_override("v_separation",6); s2.add_child(g2)
	for s in D.SET:
		if solo and s[0]=="bots": continue
		var q=HBoxContainer.new(); q.add_theme_constant_override("separation",8); var l=UI.lab(s[1],22,UI.INK,HORIZONTAL_ALIGNMENT_LEFT); l.size_flags_horizontal=Control.SIZE_EXPAND_FILL; q.add_child(l); var x=UI.lab(val(s),24,UI.BR); x.custom_minimum_size.x=130
		if not guest: q.add_child(UI.btn("+",func(): cfg[s[0]]=minf(s[3],cfg[s[0]]+s[4]); x.text=val(s); play("tap"); push_lobby(),66,52,30))
		q.add_child(x)
		if not guest: q.add_child(UI.btn("−",func(): cfg[s[0]]=maxf(s[2],cfg[s[0]]-s[4]); x.text=val(s); play("tap"); push_lobby(),66,52,30))
		g2.add_child(q)
	if not guest: w.add_child(UI.btn("رجّع الإعدادات الأصلية",func(): cfg=D.defaults(); push_lobby(); lobby(solo),0,50,20))

func leave(t): menu(); toast(t,Color(1,.6,.4))

func start_match():
	if lob.is_empty(): lob=[{"peer":1,"name":nm,"look":look}]
	P=[]; var usedc=[]
	for q in lob: var p=Pl.new(); p.name=q.name; p.color=q.look[0]; p.hat=q.look[1]; p.pet=q.look[2]; p.bot=false; p.peer=q.peer; P.append(p); usedc.append(p.color)
	var free=range(15).filter(func(c): return not c in usedc); free.shuffle(); var ns=D.NAMES.duplicate(); ns.shuffle()
	var solo=lob.size()==1 and not udp
	while (solo or cfg.bots==1) and P.size()<int(cfg.count): var p=Pl.new(); p.name=ns.pop_back(); p.color=free.pop_back(); p.hat=randi()%5 if randf()<.6 else 0; p.pet=1+randi()%4 if randf()<.35 else 0; P.append(p)
	if P.size()<4: toast("محتاجين 4 لاعبين على الأقل، أو شغّل الكمبيوتر"); return
	sim=Sim.new(m,P,cfg.duplicate()); sim.begin()

func show_role():
	var r=UI.root(.82); rolev=r; layer.add_child(r); var v=column(r,860,14); var R=D.ROLE[role]; v.add_child(UI.lab("إنت",26)); v.add_child(UI.lab(R[0],64,Color(1,.35,.22) if imp else Color(.5,.85,.95))); v.add_child(UI.lab(R[1],26))
	if imp and role!="imp": v.add_child(UI.lab("إنت خاين كمان: خلّص عليهم من غير ما حد يشوفك.",23))
	if not mates.is_empty(): v.add_child(UI.lab(("الخاين هو: " if not imp else "معاك: ")+"، ".join(mates.map(func(i): return P[i].name)),26,Color(1,.5,.35)))
	if cfg.mode==1: v.add_child(UI.lab("استخبى! الخاين هيبدأ يدوّر بعد 8 ثواني" if not imp else "عدّ لحد 8 وابدأ دوّر",24))
	var w=create_tween(); w.tween_interval(3.0); w.tween_property(r,"modulate:a",0.0,.35); w.tween_callback(r.queue_free)

func caught(by):
	var r=UI.root(.0); layer.add_child(r); var v=column(r,760); v.add_child(UI.lab("اتكتّفت في شوال!",44,Color(1,.45,.3))); v.add_child(UI.lab("اللي عملها: "+P[by].name,30)); v.add_child(UI.lab("إنت شبح دلوقتي. كمّل مهامك، لسه محسوبة." if cfg.mode==0 else "اتفرج على الباقي",24)); var w=create_tween(); w.tween_interval(3.2); w.tween_callback(r.queue_free)

func finish(d):
	mode="over"
	if meeting and is_instance_valid(meeting): meeting.queue_free()
	meeting=null; close_task()
	if hudbox: hudbox.hide()
	var won=(d.imp==imp); play("win" if won else "lose")
	for i in P.size(): P[i].role=d.roles[i]; P[i].imp=i in d.imps
	var r=screen(UI.root(.78)); var v=column(r,960,12); v.add_child(UI.lab("كسبت!" if won else "خسرت المرة دي",60,Color(.6,.95,.5) if won else Color(1,.45,.3))); v.add_child(UI.lab(d.why,28)); v.add_child(UI.lab("الخاين كان: " if d.imps.size()==1 else "الخاينين كانوا: ",24,UI.BR))
	v.add_child(UI.lab("  و  ".join(d.imps.map(func(i): return "%s (%s)"%[P[i].name,D.ROLE[P[i].role][0]])),34)); var g=GridContainer.new(); g.columns=4; g.add_theme_constant_override("h_separation",22); v.add_child(g)
	for p in P: g.add_child(UI.lab("%s: %s"%[p.name,D.ROLE[p.role][0]],20,Color(1,.5,.4) if p.imp else Color(.8,.72,.55)))
	var srv=sim!=null; sim=null; var net=udp!=null
	if srv: v.add_child(UI.btn("ماتش تاني",func(): again(net),0,70,28))
	elif multiplayer.multiplayer_peer is ENetMultiplayerPeer: mode="join"; v.add_child(UI.lab("مستنيين صاحب الغرفة...",24))
	if srv and not net: v.add_child(UI.btn("الإعدادات",func(): lob=[]; lobby(true),0,60))
	v.add_child(UI.btn("القائمة الرئيسية",func(): menu(),0,60))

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
	if p.alive and cfg.mode==0 and Ship.st["bell"][0].distance_to(p.pos)<1.7: return ["bell",null]
	return []

func press(k):
	if mode!="play" or me<0: return
	var n=near(); play("tap")
	match k:
		"use":
			if n.is_empty(): return
			if n[0] in ["fix","task"]: open_task(n[1])
			elif n[0]=="bell":
				if bells<=0: toast("خلّصت مرات الجرس بتاعتك")
				elif sab=="boil": toast("مينفعش والغلاية هتنفجر!")
				elif bellcd>0: toast("الجرس لسه محتاج %d ثانية"%ceili(bellcd))
				else: ask("bell")
		"kill": ask("kill")
		"report": ask("report")
		"map": chart.visible=not chart.visible
		"vent":
			if P[me].vent>=0: vent_menu()
			else: ask("vent",0)
		"sab": sab_menu()
		"power":
			if role=="hakawati": whisper_menu()
			else: ask("power")

func popup(title)->VBoxContainer:
	pad.hide(); var r=UI.root(.45); layer.add_child(r); var v=column(r,620,9); v.add_child(UI.lab(title,28,UI.BR)); v.set_meta("r",r); r.tree_exited.connect(pad_back); return v

func pad_back():
	if pad and is_instance_valid(pad): pad.show()

func opt(v,t,f): v.add_child(UI.btn(t,func(): v.get_meta("r").queue_free(); f.call(),0,62,24))

func sab_menu():
	var v=popup("تخرّب إيه؟")
	for q in [["اقطع النور","light"],["لخبط البوصلة (يخفي المهام)","comp"],["سخّن الغلاية (45 ثانية)","boil"]]: opt(v,q[0],func(): ask("sab",q[1]))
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

func whisper2(i):
	var v=popup("تقول إيه لـ %s؟"%P[i].name); var g=GridContainer.new(); g.columns=3; v.add_child(g)
	for k in D.WORDS.size(): g.add_child(UI.btn(D.WORDS[k],func(): v.get_meta("r").queue_free(); ask("power",[i,k]),200,58,20))
