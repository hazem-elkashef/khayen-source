class_name Chart
extends Control
var m
func _ready(): UI.full(self); mouse_filter=MOUSE_FILTER_STOP
func _gui_input(e): if e is InputEventMouseButton and not e.pressed: hide()
func _process(_d): if visible: queue_redraw()
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.6)); var k=minf((size.x-120)/42.0,(size.y-150)/18.0); var o=size/2+Vector2(0,10); var f=UI.theme().default_font
	draw_style_box(UI.st(Color(.80,.70,.50),UI.BR,5),Rect2(o-Vector2(21.5,9.2)*k,Vector2(43,18.4)*k))
	for r in Ship.rooms: var q=Rect2(o+r[1].position*k,r[1].size*k); draw_rect(q,Color(.66,.52,.33) if r[0]!="hall" else Color(.73,.60,.40)); draw_rect(q,Color(.27,.16,.08),false,4); if r[0]!="hall": draw_string(f,q.position+Vector2(0,30),D.ROOM[r[0]],HORIZONTAL_ALIGNMENT_CENTER,q.size.x,19,Color(.2,.11,.05))
	for w in Ship.walls: draw_rect(Rect2(o+w.position*k,w.size*k).grow(1),Color(.27,.16,.08))
	if m.sab!="comp":
		for t in m.tasks:
			if not t[2]: var p=o+Ship.st[t[0]][t[1]]*k; draw_circle(p,11,Color(.85,.55,.05)); draw_string(f,p+Vector2(-20,8),"!",HORIZONTAL_ALIGNMENT_CENTER,40,20,Color.WHITE)
	if m.sab!="":
		for s in {"light":["fuse"],"comp":["compass"],"boil":["valveA","valveB"]}[m.sab]: draw_circle(o+Ship.st[s][0]*k,13+3*sin(Time.get_ticks_msec()*.012),Color(.85,.08,.04))
	if m.me>=0: draw_circle(o+m.P[m.me].pos*k,10,D.COL[m.P[m.me].color][1].linear_to_srgb()); draw_arc(o+m.P[m.me].pos*k,12,0,TAU,24,Color.WHITE,3)
	draw_string(f,Vector2(0,size.y-18),"دوس في أي مكان عشان تقفل الخريطة",HORIZONTAL_ALIGNMENT_CENTER,size.x,21,UI.INK)
