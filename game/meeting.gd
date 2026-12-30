extends Control
var m; var d; var t:=0.0; var phase:="disc"; var sel:=-1; var cards={}; var chat:VBoxContainer; var sc:ScrollContainer; var clock:Label; var vb:Button; var sk:Button; var voted:=false; var hl:Label; var chatpanel:PanelContainer; var chatbtn:Button; var unread:=0; var badge:Label; var body_:Control; var dim_:Control
func _ready():
	UI.full(self); theme=UI.theme(); mouse_filter=MOUSE_FILTER_STOP; t=d.t; layout_direction=LAYOUT_DIRECTION_RTL
	var k=ColorRect.new(); k.color=Color(0,0,0,.72); add_child(UI.full(k)); dim_=k; var pc=UI.full(PanelContainer.new()); pc.offset_left=26; pc.offset_right=-26; pc.offset_top=14; pc.offset_bottom=-14; add_child(pc); body_=pc; var v=VBoxContainer.new(); v.add_theme_constant_override("separation",8); pc.add_child(v)
	var h=HBoxContainer.new(); v.add_child(h); hl=UI.lab(("%s دق الجرس"%m.P[d.by].name) if d.body<0 else "%s لقى %s متكتّف في %s"%[m.P[d.by].name,m.P[d.body].name,D.ROOM[d.room]],25,UI.BR,HORIZONTAL_ALIGNMENT_LEFT); hl.size_flags_horizontal=SIZE_EXPAND_FILL; h.add_child(hl); clock=UI.lab("",26,Color(1,.75,.4)); clock.custom_minimum_size.x=250; h.add_child(clock)
	if not d.clue.is_empty():
		var c=HBoxContainer.new(); c.add_theme_constant_override("separation",10); v.add_child(c); c.add_child(UI.lab("لقينا منديل بلونين:",22))
		for i in d.clue: var q=PanelContainer.new(); q.add_theme_stylebox_override("panel",UI.st(D.COL[m.P[i].color][1].linear_to_srgb(),UI.BR,2,8,12,2)); var l=UI.lab(m.P[i].name,20,Color.WHITE); l.add_theme_constant_override("outline_size",6); l.add_theme_color_override("font_outline_color",Color.BLACK); q.add_child(l); c.add_child(q)
	if d.get("ev",[]).size()>0:
		var ev=d.ev[d.ev.size()-1]
		var e1=UI.lab("لقينا أثر تنكّر في %s"%D.ROOM.get(ev[0],"الطرقة"),22,Color(1,.72,.45),HORIZONTAL_ALIGNMENT_LEFT); e1.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; v.add_child(e1)
	var b=VBoxContainer.new(); b.size_flags_vertical=SIZE_EXPAND_FILL; b.add_theme_constant_override("separation",10); v.add_child(b)
	var g=GridContainer.new(); g.columns=4 if m.P.size()<=12 else 5; g.size_flags_horizontal=SIZE_EXPAND_FILL; g.size_flags_vertical=SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",7); b.add_child(g)
	for i in m.P.size():
		var p=m.P[i]; var c=Button.new(); c.focus_mode=FOCUS_NONE; c.size_flags_horizontal=SIZE_EXPAND_FILL; c.size_flags_vertical=SIZE_EXPAND_FILL; c.custom_minimum_size.y=78; c.text=""+p.name+("  (إنت)" if i==m.me else "")+("" if p.alive else "  - خارج"); c.disabled=not p.alive; c.add_theme_font_size_override("font_size",22); c.pressed.connect(func(): pick(i)); cards[i]=c; g.add_child(c); style(i)
		c.add_child(portrait(p))
		if i in m.mates: c.add_theme_color_override("font_color",Color(1,.5,.4))
	chatpanel=PanelContainer.new(); chatpanel.set_anchors_preset(PRESET_CENTER_RIGHT); chatpanel.anchor_left=.52; chatpanel.anchor_right=.985; chatpanel.anchor_top=.08; chatpanel.anchor_bottom=.86; chatpanel.hide(); add_child(chatpanel)
	var r=VBoxContainer.new(); r.size_flags_horizontal=SIZE_EXPAND_FILL; chatpanel.add_child(r)
	var ch=HBoxContainer.new(); r.add_child(ch); var cht=UI.lab("الشات" if m.P[m.me].alive else "شات الموتى (الأحياء مش شايفينه)",24,UI.BR); cht.size_flags_horizontal=SIZE_EXPAND_FILL; ch.add_child(cht); ch.add_child(UI.btn("اقفل",func(): toggle_chat(),130,48,20))
	sc=ScrollContainer.new(); sc.size_flags_vertical=SIZE_EXPAND_FILL; sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; r.add_child(sc); chat=VBoxContainer.new(); chat.size_flags_horizontal=SIZE_EXPAND_FILL; sc.add_child(chat)
	var q=GridContainer.new(); q.columns=3; q.add_theme_constant_override("h_separation",6); q.add_theme_constant_override("v_separation",6); r.add_child(q)
	for x in [["أنا مش الخاين",""],["شفته عند الشراع",""],["كنت بعمل مهمة",""],["صوّتوا عليه","votehim"],["مش متأكد",""],["مين شاف حاجة؟",""],["شاكك فيه","sus"],["ده بريء","ok"],["شفته بعيني!","saw"]]: var bt=UI.btn(x[0],func(): speak(x),0,44,17); bt.size_flags_horizontal=SIZE_EXPAND_FILL; bt.clip_text=true; q.add_child(bt)
	var e=UI.edit("اكتب رسالة...","",80); e.custom_minimum_size.y=48; e.set_meta("kb_keep",true); e.set_meta("kb_shrink",chatpanel); e.set_meta("kb_hide_node",q); e.text_submitted.connect(func(s): typed(s,e)); r.add_child(e)
	var f=HBoxContainer.new(); f.add_theme_constant_override("separation",12); v.add_child(f); vb=UI.btn("اختار لاعب عشان تصوّت",func(): vote(sel),0,60); vb.size_flags_horizontal=SIZE_EXPAND_FILL; f.add_child(vb); sk=UI.btn("عدّي من غير تصويت",func(): vote(-1),330,60); f.add_child(sk)
	if m.role=="sheikh" and m.P[m.me].alive and not m.used2: var x3=UI.btn("أجّل الحكم",func(): m.used2=true; m.ask("delay"),190,60); x3.pressed.connect(func(): x3.disabled=true); f.add_child(x3)
	if m.role=="rayyes" and m.P[m.me].alive and not m.used2: var x2=UI.btn("صوتي باتنين",func(): m.used2=true; m.ask("double"),210,60); x2.pressed.connect(func(): x2.disabled=true); f.add_child(x2)
	chatbtn=UI.btn("الشات",func(): m.play("tap"); toggle_chat(),76,76,18)
	for kk in ["normal","hover","pressed"]: chatbtn.add_theme_stylebox_override(kk,UI.st(Color(.12,.27,.27) if kk!="pressed" else Color(.2,.42,.42),UI.BR,4,38,4,4))
	f.add_child(chatbtn); badge=UI.lab("",18,Color.WHITE); badge.add_theme_stylebox_override("normal",UI.st(Color(.80,.12,.07),Color(1,.9,.7),2,16,8,1)); badge.position=Vector2(-8,-12); badge.mouse_filter=MOUSE_FILTER_IGNORE; badge.hide(); chatbtn.add_child(badge); refresh()
# Real 3D portrait of this exact player: same sailor, outfit colour, hat, pet.
func portrait(p)->Control:
	var cont=SubViewportContainer.new(); cont.mouse_filter=MOUSE_FILTER_IGNORE; cont.stretch=true
	cont.anchor_left=1; cont.anchor_right=1; cont.anchor_top=.5; cont.anchor_bottom=.5; cont.offset_left=-128; cont.offset_right=-6; cont.offset_top=-66; cont.offset_bottom=66
	if not p.alive: cont.modulate=Color(1,1,1,.55)
	var sv=SubViewport.new(); sv.size=Vector2i(200,176); sv.transparent_bg=true; sv.own_world_3d=true
	sv.render_target_update_mode=SubViewport.UPDATE_ONCE; cont.add_child(sv)
	sv.add_child(m.view.make_character(p,false,0,true))
	var cam=Camera3D.new(); cam.fov=22; cam.near=.1; cam.far=20; sv.add_child(cam)
	cam.look_at_from_position(Vector3(.35,1.55,2.65),Vector3(0,1.40,0),Vector3.UP); cam.current=true
	return cont
func toggle_chat():
	chatpanel.visible=not chatpanel.visible
	if not chatpanel.visible: KB.hide_kb()
	unread=0; badge.hide(); chatbtn.text="اقفل" if chatpanel.visible else "الشات"
func style(i):
	var c=D.COL[m.P[i].color][1].linear_to_srgb()
	for k in ["normal","hover","pressed","disabled"]: var s=UI.st(Color(.20,.115,.06) if k!="disabled" else Color(.10,.085,.075),Color(1,.85,.4) if sel==i else c,6 if sel==i else 4,12); s.border_width_right=26; s.border_color=c if sel!=i else Color(1,.85,.4); cards[i].add_theme_stylebox_override(k,s)
func pick(i):
	var o=sel; sel=i if sel!=i else -1
	if o>=0: style(o)
	style(i); refresh()
func refresh():
	var ok=phase=="vote" and not voted and m.P[m.me].alive; vb.disabled=not ok or sel<0; sk.disabled=not ok; vb.text="صوّت ضد "+m.P[sel].name if sel>=0 else "اختار لاعب عشان تصوّت"
	if voted: vb.text="صوّتك اتسجّل"
	if not m.P[m.me].alive: vb.text="الأشباح مبتصوّتش"
func vote(j): voted=true; m.play("tap"); m.ask("vote",j); refresh()
func speak(x):
	if x[1]!="" and (sel<0 or sel==m.me): m.toast("اختار لاعب من القايمة الأول"); return
	if x[1]=="votehim": send({"k":"","t":"صوّتوا على %s"%m.P[sel].name})
	elif x[1]=="saw": send({"k":"saw","j":sel,"t":"شفت %s بعيني!"%m.P[sel].name})
	elif x[1]!="": send({"k":x[1],"j":sel})
	else: send({"k":"","t":x[0]})
func typed(s,e):
	if s.strip_edges()!="": send({"k":"","t":s})
	e.text=""
func send(a): m.ask("say",a)
func line(tx,c):
	if chatpanel and not chatpanel.visible: unread+=1; badge.text=str(unread); badge.show()
	var l=UI.lab(tx,20,c,HORIZONTAL_ALIGNMENT_LEFT); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal=SIZE_EXPAND_FILL; chat.add_child(l); await get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_vertical=99999
func on(w,x):
	match w:
		"voting": phase="vote"; t=x.t; refresh(); m.play("tap")
		"voted": if cards.has(x.i): cards[x.i].text=m.P[x.i].name+"  (صوّت)"
		"said": if not x.ghost or not m.P[m.me].alive: line(m.P[x.i].name+": "+x.t,D.COL[m.P[x.i].color][1].linear_to_srgb().lightened(.45))
		"tally":
			phase="show"; t=7.0; refresh()
			for i in cards: var n=x["count"].get(i,0); cards[i].text=m.P[i].name+("   %d صوت"%n if n>0 else "")
			for a in x.votes: line("%s صوّت %s"%[m.P[a].name,"ضد "+m.P[x.votes[a]].name if x.votes[a]>=0 else "إنه يعدّي"],Color(.75,.66,.5))
			var s="محدش هيخرج"+(" (تعادل)" if x.tie else "")
			if x.kept: s="شيخ البلد أجّل الحكم، محدش هيخرج"
			if x.out>=0: s="%s نزل من المركب"%m.P[x.out].name
			if x.out>=0 and x.imp!=null: s+=" - "+("كان خاين!" if x.imp else "مكانش خاين")
			hl.text=s; hl.add_theme_font_size_override("font_size",32); hl.add_theme_color_override("font_color",Color(1,.6,.35))
			if x.left>=0 and x.out>=0: line("فاضل %d خاين"%x.left,Color(1,.6,.4))
			show_eject(x)
func _process(dt): t=maxf(0,t-dt); clock.text={"disc":"النقاش: %d","vote":"التصويت: %d","show":"راجعين: %d"}[phase]%ceili(t)

func show_eject(x):
	# The camera goes outside the boat at night and the player goes over the rail.
	if x.out<0: return
	KB.hide_kb(); body_.hide(); dim_.hide(); chatpanel.hide(); m.view.stage("over"); var p=m.P[x.out]; var who=m.view.actor(p); who.position=Vector3(4.2,.95,12.15); who.rotation.y=0.0
	var msg=UI.lab("%s نزل من المركب"%p.name+((" - "+("كان خاين!" if x.imp else "مكانش خاين")) if x.imp!=null else ""),44,Color(1,.86,.55)); UI.full(msg); msg.anchor_bottom=0; msg.offset_top=50; msg.offset_bottom=120; msg.add_theme_constant_override("outline_size",12); msg.add_theme_color_override("font_outline_color",Color(.04,.03,.02)); add_child(msg)
	var rg=MeshInstance3D.new(); var tor=TorusMesh.new(); tor.inner_radius=.62; tor.outer_radius=.72; tor.rings=24; tor.ring_segments=6; rg.mesh=tor; var mt=StandardMaterial3D.new(); mt.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color=Color(.55,.72,.80,.8); mt.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; rg.material_override=mt; rg.position=Vector3(4.9,-1.30,14.6); rg.hide(); m.view.add_child(rg); m.view.extras.append(rg)
	var tw=create_tween(); tw.tween_interval(.7)
	tw.tween_method(func(k): if is_instance_valid(who): who.position=Vector3(4.2+.7*k,.95+1.9*k-5.3*k*k,12.15+2.45*k); who.rotation=Vector3(k*2.6,k*1.2,k*.5),0.0,1.0,1.15)
	tw.tween_callback(func(): if is_instance_valid(rg): who.hide(); rg.show(); m.play("sack"))
	tw.tween_method(func(k): if is_instance_valid(rg): rg.scale=Vector3(1.0+2.6*k,.4,1.0+2.6*k); mt.albedo_color.a=.8*(1.0-k),0.0,1.0,1.1)
	tw.tween_interval(.5); tw.tween_callback(func(): m.view.unstage(); msg.queue_free(); body_.show(); dim_.show())
