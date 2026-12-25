extends Control
var m; var d; var t:=0.0; var phase:="disc"; var sel:=-1; var cards={}; var chat:VBoxContainer; var sc:ScrollContainer; var clock:Label; var vb:Button; var sk:Button; var voted:=false; var hl:Label
func _ready():
	UI.full(self); theme=UI.theme(); mouse_filter=MOUSE_FILTER_STOP; t=d.t; layout_direction=LAYOUT_DIRECTION_RTL
	var k=ColorRect.new(); k.color=Color(0,0,0,.72); add_child(UI.full(k)); var pc=UI.full(PanelContainer.new()); pc.offset_left=26; pc.offset_right=-26; pc.offset_top=14; pc.offset_bottom=-14; add_child(pc); var v=VBoxContainer.new(); v.add_theme_constant_override("separation",8); pc.add_child(v)
	var h=HBoxContainer.new(); v.add_child(h); hl=UI.lab(("%s دق الجرس"%m.P[d.by].name) if d.body<0 else "%s لقى %s متكتّف في %s"%[m.P[d.by].name,m.P[d.body].name,D.ROOM[d.room]],25,UI.BR,HORIZONTAL_ALIGNMENT_LEFT); hl.size_flags_horizontal=SIZE_EXPAND_FILL; h.add_child(hl); clock=UI.lab("",26,Color(1,.75,.4)); clock.custom_minimum_size.x=250; h.add_child(clock)
	if not d.clue.is_empty():
		var c=HBoxContainer.new(); c.add_theme_constant_override("separation",10); v.add_child(c); c.add_child(UI.lab("لقينا منديل بلونين:",22))
		for i in d.clue: var q=PanelContainer.new(); q.add_theme_stylebox_override("panel",UI.st(D.COL[m.P[i].color][1].linear_to_srgb(),UI.BR,2,8,12,2)); var l=UI.lab(m.P[i].name,20,Color.WHITE); l.add_theme_constant_override("outline_size",6); l.add_theme_color_override("font_outline_color",Color.BLACK); q.add_child(l); c.add_child(q)
	var b=HBoxContainer.new(); b.size_flags_vertical=SIZE_EXPAND_FILL; b.add_theme_constant_override("separation",14); v.add_child(b)
	var g=GridContainer.new(); g.columns=2 if m.P.size()<=10 else 3; g.size_flags_horizontal=SIZE_EXPAND_FILL; g.size_flags_stretch_ratio=1.25; g.add_theme_constant_override("h_separation",8); g.add_theme_constant_override("v_separation",7); b.add_child(g)
	for i in m.P.size():
		var p=m.P[i]; var c=Button.new(); c.focus_mode=FOCUS_NONE; c.size_flags_horizontal=SIZE_EXPAND_FILL; c.size_flags_vertical=SIZE_EXPAND_FILL; c.custom_minimum_size.y=52; c.text=("♦ " if false else "")+p.name+("  (إنت)" if i==m.me else "")+("" if p.alive else "  - خارج"); c.disabled=not p.alive; c.add_theme_font_size_override("font_size",22); c.pressed.connect(func(): pick(i)); cards[i]=c; g.add_child(c); style(i)
		if i in m.mates: c.add_theme_color_override("font_color",Color(1,.5,.4))
	var r=VBoxContainer.new(); r.size_flags_horizontal=SIZE_EXPAND_FILL; b.add_child(r); sc=ScrollContainer.new(); sc.size_flags_vertical=SIZE_EXPAND_FILL; sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; r.add_child(sc); chat=VBoxContainer.new(); chat.size_flags_horizontal=SIZE_EXPAND_FILL; sc.add_child(chat)
	var q=GridContainer.new(); q.columns=3; q.add_theme_constant_override("h_separation",6); q.add_theme_constant_override("v_separation",6); r.add_child(q)
	for x in [["شاكك فيه","sus"],["ده بريء","ok"],["شفته بعيني!","saw"],["مشفتش حاجة",""],["كنت في "+Ship.room_name(m.P[m.me].pos),""],["نعدّي المرة دي",""]]: var bt=UI.btn(x[0],func(): speak(x),0,46,18); bt.size_flags_horizontal=SIZE_EXPAND_FILL; bt.clip_text=true; q.add_child(bt)
	var e=UI.edit("اكتب رسالة...","",80); e.custom_minimum_size.y=48; e.text_submitted.connect(func(s): typed(s,e)); r.add_child(e)
	var f=HBoxContainer.new(); f.add_theme_constant_override("separation",12); v.add_child(f); vb=UI.btn("اختار لاعب عشان تصوّت",func(): vote(sel),0,60); vb.size_flags_horizontal=SIZE_EXPAND_FILL; f.add_child(vb); sk=UI.btn("عدّي من غير تصويت",func(): vote(-1),330,60); f.add_child(sk)
	if m.role=="rayyes" and m.P[m.me].alive and not m.used2: var x2=UI.btn("صوتي باتنين",func(): m.used2=true; m.ask("double"),210,60); x2.pressed.connect(func(): x2.disabled=true); f.add_child(x2)
	refresh()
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
	if x[1]=="saw": send({"k":"saw","j":sel,"t":"شفت %s بعيني!"%m.P[sel].name})
	elif x[1]!="": send({"k":x[1],"j":sel})
	else: send({"k":"","t":x[0]})
func typed(s,e):
	if s.strip_edges()!="": send({"k":"","t":s})
	e.text=""
func send(a): m.ask("say",a)
func line(tx,c):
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
			if x.out>=0: s="%s نزل من المركب"%m.P[x.out].name
			if x.out>=0 and x.imp!=null: s+=" - "+("كان خاين!" if x.imp else "مكانش خاين")
			hl.text=s; hl.add_theme_font_size_override("font_size",32); hl.add_theme_color_override("font_color",Color(1,.6,.35))
			if x.left>=0 and x.out>=0: line("فاضل %d خاين"%x.left,Color(1,.6,.4))
func _process(dt): t=maxf(0,t-dt); clock.text={"disc":"النقاش: %d","vote":"التصويت: %d","show":"راجعين: %d"}[phase]%ceili(t)
