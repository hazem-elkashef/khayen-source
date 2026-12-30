class_name Cams
extends Control
# Ten tiny live pictures. Only two are redrawn per frame, and the big 3D view sleeps while this is open.
signal closed
var m; var vps=[]; var tiles=[]; var k:=0; var big:=-1; var bigr:TextureRect; var info:Label; var grid:GridContainer; var dot:=0.0
func open(main):
	m=main; UI.full(self); theme=UI.theme(); mouse_filter=MOUSE_FILTER_STOP; layout_direction=LAYOUT_DIRECTION_RTL
	var bg=ColorRect.new(); bg.color=Color(.02,.03,.035); add_child(UI.full(bg)); var v=UI.full(VBoxContainer.new()); v.offset_left=30; v.offset_right=-30; v.offset_top=14; v.offset_bottom=-14; v.add_theme_constant_override("separation",8); add_child(v)
	var h=HBoxContainer.new(); v.add_child(h); info=UI.lab("كاميرات المركب",28,UI.BR,HORIZONTAL_ALIGNMENT_LEFT); info.size_flags_horizontal=SIZE_EXPAND_FILL; h.add_child(info); h.add_child(UI.btn("اقفل",func(): back(),170,58))
	grid=GridContainer.new(); grid.columns=5; grid.size_flags_vertical=SIZE_EXPAND_FILL; grid.add_theme_constant_override("h_separation",8); grid.add_theme_constant_override("v_separation",8); v.add_child(grid)
	bigr=TextureRect.new(); bigr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bigr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; bigr.size_flags_vertical=SIZE_EXPAND_FILL; bigr.hide(); v.add_child(bigr); bigr.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: zoom(-1)); bigr.mouse_filter=MOUSE_FILTER_STOP
	for i in Ship.rooms.size():
		var r=Ship.rooms[i]; var c=r[1].get_center(); var s=SubViewport.new(); s.size=Vector2i(288,162); s.world_3d=m.view.get_world_3d(); s.own_world_3d=false; s.render_target_update_mode=SubViewport.UPDATE_DISABLED; s.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS; add_child(s)
		var q=Camera3D.new(); q.fov=34; q.near=1.0; q.far=60; q.rotation.x=-atan2(6.0,7.1); var dist=maxf(r[1].size.x/1.09,(r[1].size.y*.68+1.0)/.61)+1.2; q.position=Vector3(c.x,.5,c.y)+Vector3(0,6.0,7.1).normalized()*dist; s.add_child(q); q.current=true; vps.append(s)
		var t=TextureRect.new(); t.texture=s.get_texture(); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.size_flags_horizontal=SIZE_EXPAND_FILL; t.size_flags_vertical=SIZE_EXPAND_FILL; t.clip_contents=true; t.mouse_filter=MOUSE_FILTER_STOP; t.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: zoom(i)); grid.add_child(t); tiles.append(t)
		var l=UI.lab(D.ROOM[r[0]],18); l.add_theme_stylebox_override("normal",UI.st(Color(0,0,0,.65),Color(0,0,0,0),0,6,8,1)); l.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); l.grow_vertical=GROW_DIRECTION_BEGIN; l.position.y-=4; l.mouse_filter=MOUSE_FILTER_IGNORE; t.add_child(l)
		var g=UI.lab("● LIVE",15,Color(1,.25,.18)); g.position=Vector2(8,4); g.layout_direction=LAYOUT_DIRECTION_LTR; g.mouse_filter=MOUSE_FILTER_IGNORE; t.add_child(g)
func zoom(i):
	big=i; grid.visible=i<0; bigr.visible=i>=0; m.play("tap")
	if i>=0: bigr.texture=vps[i].get_texture(); info.text=D.ROOM[Ship.rooms[i][0]]+"  -  دوس على الصورة عشان ترجع"
	else: info.text="كاميرات المركب"
	for j in vps.size(): vps[j].size=Vector2i(640,360) if j==i else Vector2i(288,162)
func back():
	if big>=0: zoom(-1)
	else: closed.emit()
func _process(_d):
	if big>=0: vps[big].render_target_update_mode=SubViewport.UPDATE_ONCE; return
	for n in 2: vps[k].render_target_update_mode=SubViewport.UPDATE_ONCE; k=(k+1)%vps.size()
