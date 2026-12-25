class_name Hud
extends Node
# top bar: in-game HUD, name tags, toasts
var m

var L:
	get: return m.L
	set(value): m.L = value
var P:
	get: return m.P
	set(value): m.P = value
var acd:
	get: return m.acd
	set(value): m.acd = value
var bar:
	get: return m.bar
	set(value): m.bar = value
var beam:
	get: return m.beam
	set(value): m.beam = value
var bellcd:
	get: return m.bellcd
	set(value): m.bellcd = value
var cfg:
	get: return m.cfg
	set(value): m.cfg = value
var chart:
	get: return m.chart
	set(value): m.chart = value
var clock:
	get: return m.clock
	set(value): m.clock = value
var hudbox:
	get: return m.hudbox
	set(value): m.hudbox = value
var imp:
	get: return m.imp
	set(value): m.imp = value
var kcd:
	get: return m.kcd
	set(value): m.kcd = value
var layer:
	get: return m.layer
	set(value): m.layer = value
var mates:
	get: return m.mates
	set(value): m.mates = value
var me:
	get: return m.me
	set(value): m.me = value
var msgs:
	get: return m.msgs
	set(value): m.msgs = value
var names:
	get: return m.names
	set(value): m.names = value
func near():
	return m.near()
var pad:
	get: return m.pad
	set(value): m.pad = value
func press(k):
	return m.press(k)
var role:
	get: return m.role
	set(value): m.role = value
var sab:
	get: return m.sab
	set(value): m.sab = value
var sabt:
	get: return m.sabt
	set(value): m.sabt = value
var stepd:
	get: return m.stepd
	set(value): m.stepd = value
var task:
	get: return m.task
	set(value): m.task = value
var tasks:
	get: return m.tasks
	set(value): m.tasks = value
var valves:
	get: return m.valves
	set(value): m.valves = value
var view:
	get: return m.view
	set(value): m.view = value
var wave:
	get: return m.wave
	set(value): m.wave = value

func toast(t:String,c:=UI.INK):
	var l=UI.lab(t,28,c); l.add_theme_stylebox_override("normal",UI.st(Color(UI.WOOD,.94))); l.theme=UI.theme(); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.grow_horizontal=Control.GROW_DIRECTION_BOTH; l.position.y=120; l.z_index=50; layer.add_child(l)
	for o in msgs: if is_instance_valid(o): o.position.y+=66
	msgs.append(l); var w=create_tween(); w.tween_interval(2.6); w.tween_property(l,"modulate:a",0.0,.4); w.tween_callback(func(): msgs.erase(l); l.queue_free())

func build_hud():
	if hudbox: hudbox.queue_free()
	hudbox=UI.root(); hudbox.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.layout_direction=Control.LAYOUT_DIRECTION_LTR; layer.add_child(hudbox); layer.move_child(hudbox,0); names=[]
	L.names=UI.full(Control.new()); L.names.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.add_child(L.names); pad=Pad.new(); hudbox.add_child(pad); pad.act.connect(press); chart=Chart.new(); chart.m=m; chart.z_index=5; chart.hide(); hudbox.add_child(chart)
	L.bar=ProgressBar.new(); L.bar.show_percentage=false; L.bar.position=Vector2(40,20); L.bar.size=Vector2(420,24); L.bar.custom_minimum_size=Vector2(420,24); L.bar.add_theme_stylebox_override("background",UI.st(Color(.06,.04,.03,.8),UI.BR,3,10,0,0)); L.bar.add_theme_stylebox_override("fill",UI.st(Color(.38,.68,.30),UI.BR,2,10,0,0)); L.bar.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.add_child(L.bar)
	L.list=UI.lab("",20,UI.INK,HORIZONTAL_ALIGNMENT_RIGHT); L.list.position=Vector2(40,54); L.list.custom_minimum_size=Vector2(330,0); L.list.add_theme_stylebox_override("normal",UI.st(Color(.05,.03,.02,.55),Color(0,0,0,0),0,12,12,6)); L.list.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.add_child(L.list)
	L.alert=UI.lab("",30,Color(1,.42,.28)); L.alert.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); L.alert.grow_horizontal=Control.GROW_DIRECTION_BOTH; L.alert.position.y=66; L.alert.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.add_child(L.alert)
	L.room=UI.lab("",24); L.room.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); L.room.grow_horizontal=Control.GROW_DIRECTION_BOTH; L.room.position.y=18; L.room.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.add_child(L.room)
	L.fps=UI.lab("",18,Color(1,.9,.7,.6)); L.fps.anchor_left=1; L.fps.anchor_right=1; L.fps.offset_left=-150; L.fps.offset_right=-20; L.fps.offset_top=6; L.fps.mouse_filter=Control.MOUSE_FILTER_IGNORE; hudbox.add_child(L.fps)

func name_tags():
	for i in P.size(): var l=UI.lab(P[i].name,19,Color(1,.42,.32) if (i in mates) else Color(1,.96,.86)); l.add_theme_constant_override("outline_size",7); l.add_theme_color_override("font_outline_color",Color(.05,.03,.02)); l.custom_minimum_size=Vector2(160,0); l.size=Vector2(160,30); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; l.hide(); L.names.add_child(l); names.append(l)

func hud_tick(d):
	kcd=maxf(0,kcd-d) if P[me].vent<0 else kcd; acd=maxf(0,acd-d); beam=maxf(0,beam-d); wave=maxf(0,wave-d); bellcd=maxf(0,bellcd-d)
	if sab=="boil": sabt-=d
	if cfg.mode==1: clock=maxf(0,clock-d)
	var p=P[me]; var n=near(); var hs=cfg.mode==1
	pad.put("use",{"out":"","fix":"صلّح","task":"استخدم","bell":"الجرس"}.get(n[0],"استخدم") if not n.is_empty() else "استخدم",not n.is_empty() and n[0]!="out"); pad.put("map","خريطة")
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
		for k in ["kill","sab","vent"]: pad.drop(k)
	var pw=D.ROLE[role][2]
	if pw!="" and ((p.alive and role!="hakawati") or (not p.alive and role=="hakawati")): pad.put("power",pw.replace(" ","\n"),acd<=0,acd)
	else: pad.drop("power")
	stepd-=d
	if stepd<=0:
		stepd=.2; L.bar.value=bar*100; L.bar.visible=cfg.bar!=2 and not hs; L.room.text=Ship.room_name(p.pos); var tx="" if not imp else "مهام للتمثيل بس:\n"
		if sab=="comp" and not imp: tx="البوصلة ملخبطة، المهام مخفية"
		else:
			for t in tasks: tx+=("✔ " if false else "")+("(تم) " if t[2] else "")+D.TASK[t[0]][0]+" - "+D.ROOM[Ship.room(Ship.st[t[0]][t[1]])]+"\n"
		if L.list.text!=tx.strip_edges(): L.list.text=tx.strip_edges(); L.list.size=Vector2.ZERO
		var al=""
		if sab=="boil": al="الغلاية هتنفجر: %d  (%d من 2)"%[maxi(0,ceili(sabt)),valves.size()]
		elif sab=="light": al="النور مقطوع"
		if hs: al="%d:%02d"%[int(clock)/60,int(clock)%60]
		if hs and not imp and not mates.is_empty(): var e=P[mates[0]].pos.distance_to(p.pos); al+="   "+("الخاين جنبك!" if e<4 else ("قريب..." if e<8 else "بعيد"))
		L.alert.text=al
