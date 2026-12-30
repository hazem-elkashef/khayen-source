class_name Chart
extends Control
# Map: click/tap the map button to open, click it again (or the close button)
# to close. Clicking on the map itself never closes it, so the impostor can
# lock doors and travel through secret doors from here.
var m
var _rt:=0.0
var vent_btns:Array=[]
func _ready(): UI.full(self); mouse_filter=MOUSE_FILTER_STOP
func geom()->Array:
	var k=minf((size.x-120)/(Ship.BX*2+2.0),(size.y-150)/(Ship.BZ*2+2.0))
	return [k,size/2+Vector2(0,10)]
func _gui_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var g=geom(); var k=g[0]; var o=g[1]
		if Rect2(size.x-92,14,78,58).has_point(e.position): hide(); accept_event(); return
		# impostor: click an open door to lock that room's doors from the map
		if m and m.me>=0 and m.imp and m.P[m.me].vent<0:
			for d in Ship.doors:
				if (o+d.pos*k).distance_to(e.position)<30:
					if Ship.locked_rooms.has(d.room):
						m.toast("أبواب %s مقفولة أصلاً"%D.ROOM[d.room])
					else:
						m.ask("sab",["doors",d.room])
					accept_event(); return
		accept_event()
func _process(d):
	if not visible: return
	_rt-=d
	if _rt<=0.0: _rt=0.1; queue_redraw(); refresh_vents()
func refresh_vents():
	for b in vent_btns: if is_instance_valid(b): b.queue_free()
	vent_btns=[]
	if not m or m.me<0: return
	if not (m.imp or m.role=="muhandis"): return
	var g=geom(); var k=g[0]; var o=g[1]
	var cur=m.P[m.me].vent
	for vi in Ship.vents.size():
		var p=o+Ship.vents[vi]*k
		var reachable=cur>=0 and vi!=cur and D.NET.any(func(n): return cur in n and vi in n)
		if reachable:
			var b=UI.btn(Ship.room_name(Ship.vents[vi]),func(): m.ask("vent",vi); hide(),150,48,19)
			b.position=p-Vector2(75,24); b.z_index=10
			if m.locks.has(vi): b.disabled=true; b.text+=" (مقفول)"
			add_child(b); vent_btns.append(b)
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.6)); var g=geom(); var k=g[0]; var o=g[1]; var f=UI.theme().default_font
	var hull=PackedVector2Array()
	for p in Ship.HULL: hull.append(o+p*k)
	draw_colored_polygon(hull,Color(.36,.27,.17))
	draw_polyline(hull+PackedVector2Array([hull[0]]),UI.BR,5)
	for r in Ship.CORRIDORS: draw_rect(Rect2(o+r.position*k,r.size*k),Color(.73,.60,.40))
	for rm in Ship.rooms:
		var poly=PackedVector2Array()
		for p in rm[2]: poly.append(o+p*k)
		draw_colored_polygon(poly,rm[4].lightened(.25))
		draw_polyline(poly+PackedVector2Array([poly[0]]),Color(.27,.16,.08),4)
		var ctr=o+rm[3]*k
		draw_string(f,ctr+Vector2(-110,-6),D.ROOM[rm[0]],HORIZONTAL_ALIGNMENT_CENTER,220,20,Color(.16,.09,.04))
	# doors with open/closed state
	for d in Ship.doors:
		var locked=Ship.locked_rooms.has(d.room)
		var p=o+d.pos*k; var dir=d.dir
		var a=p-dir*13; var b=p+dir*13
		draw_line(a,b,Color(.85,.12,.06) if locked else Color(.20,.62,.25),9)
		draw_circle(p,7,Color(.85,.12,.06) if locked else Color(.20,.62,.25))
		draw_arc(p,7,0,TAU,16,Color.WHITE,2)
		if locked:
			draw_string(f,p+Vector2(-40,26),"مقفول",HORIZONTAL_ALIGNMENT_CENTER,80,16,Color(.9,.25,.15))
	if m and m.cfg.mode==1:
		for hpos in Ship.hides: draw_circle(o+hpos*k,7,Color(.30,.45,.30)); draw_arc(o+hpos*k,7,0,TAU,16,Color(.15,.25,.15),2)
	if m and m.me>=0 and (m.imp or m.role=="muhandis"):
		for vi in Ship.vents.size():
			var p=o+Ship.vents[vi]*k
			draw_circle(p,12,Color(.55,.10,.08) if m.locks.has(vi) else Color(.16,.30,.30))
			draw_arc(p,12,0,TAU,20,UI.BR,3)
			draw_string(f,p+Vector2(-30,7),"سري",HORIZONTAL_ALIGNMENT_CENTER,60,17,Color.WHITE)
	if m and m.sab!="comp":
		for t in m.tasks:
			if not t[2]: var p=o+Ship.st[t[0]][t[1]]*k; draw_circle(p,11,Color(.85,.55,.05)); draw_string(f,p+Vector2(-20,8),"!",HORIZONTAL_ALIGNMENT_CENTER,40,20,Color.WHITE)
	if m and m.sab!="":
		for s in {"light":["fuse"],"comp":["compass"],"boil":["valveA","valveB"]}[m.sab]: draw_circle(o+Ship.st[s][0]*k,13+3*sin(Time.get_ticks_msec()*.012),Color(.85,.08,.04))
	if m and m.me>=0: draw_circle(o+m.P[m.me].pos*k,10,D.COL[m.P[m.me].color][1].linear_to_srgb()); draw_arc(o+m.P[m.me].pos*k,12,0,TAU,24,Color.WHITE,3)
	# close button
	var cb=Rect2(size.x-92,14,78,58)
	draw_style_box(UI.st(Color(.42,.10,.06),UI.BR,3),cb)
	draw_string(f,cb.position+Vector2(0,40),"اقفل",HORIZONTAL_ALIGNMENT_CENTER,78,24,UI.INK)
	var hint="الخريطة بتفضل مفتوحة، دوس زرار الخريطة تاني أو اقفل عشان تقفلها"
	if m and m.me>=0 and m.imp and m.P[m.me].vent<0: hint="دوس على باب أخضر مفتوح عشان تقفل أبواب أوضته، والدوسة على الخريطة ما بتقفلهاش"
	if m and m.me>=0 and m.P[m.me].vent>=0 and (m.imp or m.role=="muhandis"): hint="دوس على باب سري عشان تروح له"
	draw_string(f,Vector2(0,size.y-18),hint,HORIZONTAL_ALIGNMENT_CENTER,size.x,21,UI.INK)
