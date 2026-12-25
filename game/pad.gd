class_name Pad
extends Control
# Joystick and action buttons read raw touches, so walking and pressing work together with two fingers.
signal act(k)
var v:=Vector2.ZERO; var id:=-1; var c:=Vector2.ZERO; var B={}; var held={}; var f:Font; const R:=108.0
func _ready(): UI.full(self); mouse_filter=MOUSE_FILTER_IGNORE; f=load("res://assets/font.ttf"); resized.connect(queue_redraw)
func home()->Vector2: return Vector2(200,size.y-185)
func pos(k)->Vector2: return size-{"use":Vector2(120,125),"kill":Vector2(290,110),"report":Vector2(125,300),"power":Vector2(290,275),"sab":Vector2(450,100),"vent":Vector2(440,250),"map":Vector2(70,size.y-140)}[k]
func rad(k)->float: return 78.0 if k=="use" else (44.0 if k=="map" else 66.0)
func put(k,label,on:=true,cd:=0.0):
	var n=[label,on,ceili(cd)]
	if B.get(k)!=n: B[k]=n; queue_redraw()
func drop(k): if B.has(k): B.erase(k); queue_redraw()
func clear(): id=-1; v=Vector2.ZERO; queue_redraw()
func _notification(w): if w==NOTIFICATION_VISIBILITY_CHANGED: clear()
func _input(e):
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in B:
				if pos(k).distance_to(e.position)<rad(k)+10:
					if B[k][1]: act.emit(k)
					return
			if id==-1 and e.position.x<size.x*.5 and e.position.y>size.y*.22: id=e.index; c=e.position; v=Vector2.ZERO; queue_redraw()
		else:
			if e.index==id: id=-1; v=Vector2.ZERO
			queue_redraw()
	elif e is InputEventScreenDrag and e.index==id:
		var q=(e.position-c)/(R*.72)
		if q.length()>1.35: c+=q.normalized()*(q.length()-1.35)*R*.72
		v=q.limit_length(1.0) if q.length()>.12 else Vector2.ZERO; queue_redraw()
func _draw():
	var o=c if id!=-1 else home(); draw_circle(o,R,Color(.05,.035,.02,.38)); draw_arc(o,R,0,TAU,48,Color(UI.BR,.7),5); draw_circle(o+v*R*.62,44,Color(.24,.13,.065,.92)); draw_arc(o+v*R*.62,44,0,TAU,32,UI.BR,4)
	for k in B:
		var b=B[k]; var p=pos(k); var r=rad(k); var red=k in ["kill","sab"]; var base=Color(.42,.08,.045,.92) if red else (Color(.12,.27,.27,.92) if k in ["power","vent"] else Color(.27,.15,.07,.92))
		if not b[1]: base=Color(.12,.10,.09,.72)
		draw_circle(p,r,base); draw_arc(p,r,0,TAU,40,UI.BR if b[1] else Color(.42,.34,.24),5); var tx=b[0].split("\n"); var z=23 if k!="map" else 19
		if b[2]>0: draw_string(f,p+Vector2(-r,15),str(b[2]),HORIZONTAL_ALIGNMENT_CENTER,r*2,40,UI.INK)
		else:
			for i in tx.size(): draw_string(f,p+Vector2(-r,8+(i-(tx.size()-1)*.5)*28),tx[i],HORIZONTAL_ALIGNMENT_CENTER,r*2,z,UI.INK if b[1] else Color(.6,.52,.42))
