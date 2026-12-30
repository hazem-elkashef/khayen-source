class_name View
extends Node3D
var P:Array=[]; var cam:Camera3D; var mats=[]; var mm:MultiMeshInstance3D; var hats=[]; var pets=[]; var sack; var clue; var blob; var meta; var eye:=Vector4(0,0,99,0); var pbuf:PackedFloat32Array; var smat:ShaderMaterial; var pmat:ShaderMaterial; var water:ShaderMaterial; var sacks=[]; var vis:=PackedByteArray(); var vt:=0.0; var petpos=[]; var t:=0.0; var marks:=[]; var cam_mode:=false; var fogs=[]; var trail=[]; var trailon:=0.0; var tq:=0.0; var steps; var fogm; var bless=[]; var halo2; var mynet=null; var watched:=false; var staged:=false; var extras=[]; var hides_on:=false
static func sm(p)->ShaderMaterial: var m=ShaderMaterial.new(); m.shader=load(p); return m
var meshcache={}
func mesh(n)->ArrayMesh:
	if meshcache.has(n): return meshcache[n]
	var f=FileAccess.open("res://assets/%s.msh"%n,FileAccess.READ); var nv=f.get_32(); var ni=f.get_32(); var rd=func(c): return f.get_buffer(c*4).to_float32_array()
	var v=rd.call(nv*3); var nr=rd.call(nv*3); var c=rd.call(nv*4); var u=rd.call(nv*2); var idx=f.get_buffer(ni*4).to_int32_array()
	var V3=PackedVector3Array(); var N3=PackedVector3Array(); var U2=PackedVector2Array(); V3.resize(nv); N3.resize(nv); U2.resize(nv)
	for i in nv: V3[i]=Vector3(v[i*3],v[i*3+1],v[i*3+2]); N3[i]=Vector3(nr[i*3],nr[i*3+1],nr[i*3+2]); U2[i]=Vector2(u[i*2],u[i*2+1])
	var a=[]; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX]=V3; a[Mesh.ARRAY_NORMAL]=N3; a[Mesh.ARRAY_TEX_UV]=U2; a[Mesh.ARRAY_CUSTOM0]=c; a[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); meshcache[n]=m; return m
# One real sailor (same mesh, outfit colour, hat and pet as in the game) as a
# standalone Node3D, for meeting portraits and the ejection animation.
func make_character(p,with_pet:=true,pose:=0,portrait_light:=false)->Node3D:
	var root=Node3D.new(); var col=D.COL[p.color][1]
	if not p.alive: col=col.lerp(Color(.6,.75,.9),.55)
	var one=func(n,mat,tr,c,cu):
		var q=MultiMesh.new(); q.transform_format=MultiMesh.TRANSFORM_3D; q.use_colors=true; q.use_custom_data=true; q.mesh=mesh(n); q.instance_count=1
		q.set_instance_transform(0,tr); q.set_instance_color(0,c); q.set_instance_custom_data(0,cu)
		var i=MultiMeshInstance3D.new(); i.multimesh=q; i.material_override=mat; i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb=AABB(Vector3(-3,-1,-3),Vector3(6,5,6)); root.add_child(i); return i
	var mat=smat; var pm2=pmat
	if pose!=0: mat=smat.duplicate(); mat.set_shader_parameter("pose",float(pose))
	if portrait_light: mat=mat.duplicate(); mat.set_shader_parameter("flood",Vector3(.62,.52,.42)); pm2=pmat.duplicate(); pm2.set_shader_parameter("flood",Vector3(.62,.52,.42))
	one.call("sailor",mat,Transform3D(),col,Color(0,0,1.0 if p.hat>0 else 0.0,.5))
	if p.hat>0:
		var I=meta.head[16]; var q=Quaternion(I[0],I[1],I[2],I[3]); var o=Vector3(I[4],I[5],I[6])
		var ht=Transform3D(Basis(q),o)
		if pose==2:
			# bow the hat with the head (same pivot/angle as the shader)
			var piv=Vector3(0,1.02,0)
			ht=Transform3D(Basis(Vector3.RIGHT,.5),piv-Basis(Vector3.RIGHT,.5)*piv)*ht
		one.call("hat%d"%p.hat,pm2,ht,col,Color(0,0,0,0))
	if with_pet and p.pet>0:
		one.call("pet%d"%p.pet,pm2,Transform3D(Basis(Vector3.UP,.5),Vector3(.62,0,.18)),col,Color(0,0,0,0))
	return root
func multi(n,cnt,mat,cust=true)->MultiMeshInstance3D:
	var q=MultiMesh.new(); q.transform_format=MultiMesh.TRANSFORM_3D; q.use_colors=true; q.use_custom_data=cust; q.mesh=n if n is Mesh else mesh(n); q.instance_count=cnt; q.visible_instance_count=0
	var i=MultiMeshInstance3D.new(); i.multimesh=q; i.material_override=mat; i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb=AABB(Vector3(-30,-2,-14),Vector3(60,6,28)); add_child(i); return i
func _ready():
	Ship.load_layout(); meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/walk.json"))
	build_ship()
	var w=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(100,56); w.mesh=pm; w.position.y=-1.35; water=sm("res://water.gdshader"); water.set_shader_parameter("n1",load("res://assets/ripples.png")); w.material_override=water; add_child(w)
	var lb=FileAccess.get_file_as_bytes("res://assets/light.bin").to_float32_array(); var li=Image.create(232,104,false,Image.FORMAT_RGB8)
	for i in 232*104: li.set_pixel(i%232,i/232,Color(sqrt(lb[i*3]*.5),sqrt(lb[i*3+1]*.5),sqrt(lb[i*3+2]*.5)))
	var g=ImageTexture.create_from_image(li); var h=18*int(meta.rows); var FR=[]
	FR=[Image.create_from_data(512,h,false,Image.FORMAT_RGBAF,FileAccess.get_file_as_bytes("res://assets/walk_p.bin")),Image.create_from_data(512,h,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes("res://assets/walk_n.bin"))]
	smat=sm("res://sailor.gdshader"); smat.set_shader_parameter("wp",ImageTexture.create_from_image(FR[0])); smat.set_shader_parameter("wn",ImageTexture.create_from_image(FR[1])); smat.set_shader_parameter("rows",int(meta.rows)); smat.set_shader_parameter("grid",g)
	pmat=sm("res://sailor.gdshader"); pmat.set_shader_parameter("walk",false); pmat.set_shader_parameter("grid",g)
	mm=multi("sailor",16,smat)
	for i in range(1,5): hats.append(multi("hat%d"%i,16,pmat)); pets.append(multi("pet%d"%i,16,pmat))
	sack=multi("sack",16,pmat); clue=multi("clue",16,pmat)
	var im=Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48: im.set_pixel(x,y,Color(0,0,0,.66*smoothstep(1.0,.1,Vector2(x-23.5,y-23.5).length()/23.5)))
	var bm=StandardMaterial3D.new(); bm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; bm.albedo_texture=ImageTexture.create_from_image(im); var bp=PlaneMesh.new(); bp.size=Vector2(1,1); blob=multi(bp,48,bm)
	im=Image.create(48,48,false,Image.FORMAT_RGB8)
	for y in 48:
		for x in 48: var r=clampf(1.0-Vector2(x-23.5,y-23.5).length()/23.5,0,1); im.set_pixel(x,y,Color(1,.62,.28)*(r*r*r*.6))
	var hm=StandardMaterial3D.new(); hm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; hm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; hm.blend_mode=BaseMaterial3D.BLEND_MODE_ADD; hm.albedo_texture=ImageTexture.create_from_image(im); var qm=QuadMesh.new(); qm.size=Vector2(1.3,1.3)
	var LP=SJ.lamps; var hl=multi(qm,LP.size(),hm); hl.multimesh.visible_instance_count=LP.size()
	for i in LP.size(): var l=LP[i]; hl.multimesh.set_instance_transform(i,Transform3D(tilt.scaled(Vector3.ONE*(1.0 if l[3]==1 else .62)),Vector3(l[0],l[2]+.10,-l[1]+.16))); hl.multimesh.set_instance_color(i,Color.WHITE)
	glow=hl; halo2=multi(qm,4,hm); steps=multi(bp,160,bm)
	im=Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48: im.set_pixel(x,y,Color(.62,.70,.74,.60*smoothstep(1.0,.25,Vector2(x-23.5,y-23.5).length()/23.5)))
	var fm=StandardMaterial3D.new(); fm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; fm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; fm.vertex_color_use_as_albedo=true; fm.albedo_texture=ImageTexture.create_from_image(im); fm.render_priority=2; fogm=multi(qm,24,fm)
	var sm2=bm.duplicate(); sm2.vertex_color_use_as_albedo=true; sm2.albedo_texture=fm.albedo_texture; steps.material_override=sm2
	build_doors_hides(qm,hm)
	var we=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.01,.02,.035); e.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED; we.environment=e; add_child(we)
	cam=Camera3D.new(); cam.fov=34; cam.near=.5; cam.far=26; cam.rotation.x=-atan2(6.0,7.1); add_child(cam); cam.current=true
var glow
var parts=[]
var door_open=[]
func setup(players):
	P=players; petpos=[]
	for p in P: petpos.append(p.pos+Vector2(-.6,.2))
	sacks=[]; fogs=[]; bless=[]; trail=[]; trailon=0.0; mynet=null; watched=false; unstage(); vis.resize(P.size()); vis.fill(1)
func look(p:Vector2,_k=1.0):
	if staged: return
	cam.position=Vector3(clampf(p.x,-Ship.BX+2.8,Ship.BX-2.8),6.55,clampf(p.y,-Ship.BZ+2.2,Ship.BZ-2.0)+7.1); cull()
func setm(q,i,tr,c,cu=Color(0,0,0,0)): q.multimesh.set_instance_transform(i,tr); q.multimesh.set_instance_color(i,c); q.multimesh.set_instance_custom_data(i,cu)
func draw(d:float,me:int,rad:float,ghost:bool):
	t+=d; anim_doors(d,me); var c=P[me].pos if me>=0 else Vector2.ZERO; var e=Vector4(c.x,c.y,rad,0)
	if (e-eye).length()>.01:
		eye=e
		for m in mats: m.set_shader_parameter("eye",e)
	vt-=d
	if vt<=0:
		vt=.1
		for i in P.size(): var p=P[i]; vis[i]=1 if cam_mode or i==me or me<0 or ghost or (not p.hidden and p.pos.distance_to(c)<rad*.98 and not fogged(p.pos,c) and Ship.sees(c,p.pos)) else 0
		for s in sacks: s.see=cam_mode or ghost or me<0 or (s.pos.distance_to(c)<rad*.98 and Ship.sees(c,s.pos))
	var n=0; var hc=[0,0,0,0]; var pc=[0,0,0,0]; var bn=0; var H=meta.head
	for i in P.size():
		var p=P[i]; var sp=p.vel.length(); if sp>.25: p.face=lerp_angle(p.face,atan2(p.vel.x,p.vel.y),1.0-exp(-18.0*d))
		p.amt=lerpf(p.amt,clampf(sp/2.2,0,1),1.0-exp(-16.0*d)); p.ph+=sp*d*.62
		if not vis[i] or p.vent>=0 or p.gone or (not p.alive and not ghost): continue
		var y=0.0; var b=Basis(Vector3.UP,p.face); if not p.alive: y=.18+.05*sin(t*2+i); b=b.scaled(Vector3.ONE*.8)
		var tr=Transform3D(b,Vector3(p.pos.x,y,p.pos.y)); var lookp=P[p.disguise] if p.disguise>=0 else p; var col=D.COL[lookp.color][1]; if not p.alive: col=col.lerp(Color(.6,.75,.9),.55)
		setm(mm,n,tr,col,Color(p.ph,p.amt,1.0 if lookp.hat>0 else 0.0,.5+.5*sin(t*1.7+i))); n+=1
		if lookp.hat>0:
			var f=fposmod(p.ph,1.0)*16; var A=H[int(f)%16]; var B=H[(int(f)+1)%16]; var I=H[16]; var u=fposmod(f,1.0)
			var q=Quaternion(A[0],A[1],A[2],A[3]).slerp(Quaternion(B[0],B[1],B[2],B[3]),u); var o=Vector3(A[4],A[5],A[6]).lerp(Vector3(B[4],B[5],B[6]),u)
			q=Quaternion(I[0],I[1],I[2],I[3]).slerp(q,p.amt); o=Vector3(I[4],I[5],I[6]).lerp(o,p.amt); var h=lookp.hat-1; setm(hats[h],hc[h],tr*Transform3D(Basis(q),o),col); hc[h]+=1
		if p.alive: blob.multimesh.set_instance_transform(bn,Transform3D(Basis(),Vector3(p.pos.x,.045,p.pos.y))); blob.multimesh.set_instance_color(bn,Color.WHITE); bn+=1
		if lookp.pet>0 and p.alive:
			var w=p.pos-Vector2(sin(p.face),cos(p.face))*.55+Vector2(cos(p.face),-sin(p.face))*.32; var v=w-petpos[i]; petpos[i]+=v*(1.0-exp(-7.0*d)) if v.length()<4 else v; var k=lookp.pet-1; var hop=absf(sin(t*9+i))*.07*clampf(v.length()*3,0,1)
			setm(pets[k],pc[k],Transform3D(Basis(Vector3.UP,p.face),Vector3(petpos[i].x,hop+(.02),petpos[i].y)),col); pc[k]+=1; blob.multimesh.set_instance_transform(bn,Transform3D(Basis().scaled(Vector3.ONE*.45),Vector3(petpos[i].x,.045,petpos[i].y))); blob.multimesh.set_instance_color(bn,Color.WHITE); bn+=1
	mm.multimesh.visible_instance_count=n; blob.multimesh.visible_instance_count=bn
	for h in 4: hats[h].multimesh.visible_instance_count=hc[h]; hats[h].visible=hc[h]>0; pets[h].multimesh.visible_instance_count=pc[h]; pets[h].visible=pc[h]>0
	n=0
	for s in sacks:
		if s.see: setm(sack,n,Transform3D(Basis(Vector3.UP,.4+s.who),Vector3(s.pos.x,0,s.pos.y)),D.COL[P[s.who].color][1]); n+=1
	sack.multimesh.visible_instance_count=n; sack.visible=n>0; clue.visible=mynet!=null
	if mynet!=null: clue.multimesh.visible_instance_count=1; setm(clue,0,Transform3D(Basis().scaled(Vector3(3.2,.6,3.2)),Vector3(mynet.x,.03,mynet.y)),Color(.45,.38,.22))
	effects(d)
func fogged(p:Vector2,c:Vector2)->bool:
	for f in fogs:
		if (f[0].distance_to(p)<3.1 or f[0].distance_to(c)<3.1) and p.distance_to(c)>1.4: return true
	return false
func effects(d):
	tq-=d; trailon=maxf(0,trailon-d)
	if tq<=0:
		tq=.3
		for p in P: if p.alive and p.vent<0 and p.vel.length()>1.0: trail.append([p.pos,t,p.face])
		while trail.size()>160 or (not trail.is_empty() and t-trail[0][1]>11.0): trail.pop_front()
	steps.visible=trailon>0
	if trailon>0:
		var n=0
		for s in trail: steps.multimesh.set_instance_transform(n,Transform3D(Basis(Vector3.UP,s[2]).scaled(Vector3(.30,1,.46)),Vector3(s[0].x,.05,s[0].y))); steps.multimesh.set_instance_color(n,Color(1.5,1.15,.55,clampf(1.3-(t-s[1])/9.0,0,1))); n+=1
		steps.multimesh.visible_instance_count=n
	fogs=fogs.filter(func(f): return t<f[1]); bless=bless.filter(func(f): return t<f[1]); var n=0; var tl=Basis(Vector3.RIGHT,-atan2(6.0,7.1)); fogm.visible=not fogs.is_empty()
	for f in fogs:
		for k in 10:
			if n>=24: break
			var a=k*.628+t*.12; var r=0.0 if k==0 else (1.3 if k%2 else 2.3); fogm.multimesh.set_instance_transform(n,Transform3D(tl.scaled(Vector3.ONE*2.6),Vector3(f[0].x+cos(a)*r,1.0,f[0].y+sin(a)*r))); fogm.multimesh.set_instance_color(n,Color(1,1,1,clampf((f[1]-t)*.8,0,1))); n+=1
	fogm.multimesh.visible_instance_count=n; n=0; halo2.visible=not bless.is_empty()
	for f in bless: if n<4: halo2.multimesh.set_instance_transform(n,Transform3D(tl.scaled(Vector3.ONE*3.6),Vector3(f[0].x,.8,f[0].y))); halo2.multimesh.set_instance_color(n,Color(.6,1.3,.8)); n+=1
	halo2.multimesh.visible_instance_count=n; led.visible=watched and fmod(t,1.0)<.6
# ---- the same boat used as a stage: man overboard, and the final bow
func stage(kind:String,wide:=0.0):
	unstage(); staged=true; hide_nodes[0].visible=false; hide_nodes[1].visible=false; cam_mode=true; cx=999.0; cull(); cam.far=60
	if kind=="over": cam.look_at_from_position(Vector3(5.5,2.7,22.5),Vector3(4.2,.55,12.0)); cam.fov=36
	else:
		for q in parts: if q[3]>=4: q[0].visible=false
		wcam.visible=false; glow.visible=false; barm.visible=false
		for i in Ship.doors.size(): door_open[i]=-1.0; var dr=Ship.doors[i]; var sc=.0001 if dr.pos.y>-1.6 else 1.0; setm(doorm,i,Transform3D(Basis(Vector3.UP,-atan2(dr.dir.y,dr.dir.x)).scaled(Vector3.ONE*sc),Vector3(dr.pos.x,0,dr.pos.y)),Color.WHITE)
		var dist=maxf(5.4,2.4+wide*.56); cam.look_at_from_position(Vector3(4.5,2.2,dist-.6),Vector3(4.5,1.35,-1.4)); cam.fov=36; cam.near=dist-.6+.36 # cuts away the rooms in front, so the boat becomes a stage
func unstage():
	if not staged: return
	staged=false; cam_mode=false; cam.rotation=Vector3(-atan2(6.0,7.1),0,0); cam.fov=34; cam.far=26; cam.near=.5
	for n in extras: if is_instance_valid(n): n.queue_free()
	extras=[]; wcam.visible=true; glow.visible=true; cx=999.0; set_hides_visible(hides_on)
func actor(p,pose:=0)->Node3D:
	var was=p.alive; p.alive=true; var n=make_character(p,pose!=0,pose); p.alive=was; add_child(n); extras.append(n); return n


var hide_nodes=[]
func set_hides_visible(on:bool):
	hides_on=on
	for n in hide_nodes: n.visible=on
# ---- the wooden boat: baked pieces, sliding doors and hiding places
var doorm; var barm; var hbar; var hcrate; var wcam; var led; var SJ:Dictionary; var tilt:=Basis(Vector3.RIGHT,-atan2(6.0,7.1)); var cx:=999.0
func map_tex(k:int)->Texture2D:
	# computers cannot read the phone texture format, so the web file carries plain copies for them
	if OS.has_feature("web") and str(JavaScriptBridge.eval("(function(){try{var g=document.createElement('canvas').getContext('webgl2');return g&&g.getExtension('WEBGL_compressed_texture_etc')?'1':'0'}catch(e){return '1'}})()"))=="0":
		var im=Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://webmaps/map%d.bin"%k)); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
	return load("res://assets/map%d.png"%k)
func build_ship():
	SJ=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship.json"))
	for k in 9:
		var s=load("res://assets/ship%d.glb"%k).instantiate(); add_child(s); var m=sm("res://room.gdshader") if k<8 else sm("res://night.gdshader")
		if k<8:
			m.set_shader_parameter("baked",map_tex(k))
			mats.append(m)
		for q in s.find_children("*","MeshInstance3D",true,false):
			q.material_override=m; q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var bb=q.get_aabb(); parts.append([q,bb.position.x,bb.end.x,k])
func build_doors_hides(qm,hm):
	var n=Ship.doors.size(); doorm=multi("door",n,pmat); doorm.multimesh.visible_instance_count=n; barm=multi("bar",n,pmat)
	for i in n: door_open.append(-1.0)
	var hh=[[],[]]
	for i in Ship.hides.size(): hh[i%2].append(Ship.hides[i])
	hbar=multi("hbarrel",hh[0].size(),pmat); hcrate=multi("hcrate",hh[1].size(),pmat); hide_nodes=[hbar,hcrate]
	for k in 2:
		var q=hide_nodes[k]; q.multimesh.visible_instance_count=hh[k].size(); q.visible=false
		for i in hh[k].size(): setm(q,i,Transform3D(Basis(Vector3.UP,.4*i),Vector3(hh[k][i].x,0,hh[k][i].y)),Color.WHITE)
	var r=Ship.rooms.size(); wcam=multi("wcam",r,pmat); wcam.multimesh.visible_instance_count=r; led=multi(qm,r,hm); led.multimesh.visible_instance_count=r; led.visible=false
	for i in r:
		var b=Ship.rooms[i][2][0]
		for p in Ship.rooms[i][2]: if p.y<b.y-.01 or (absf(p.y-b.y)<.6 and p.x>b.x): b=p
		b=b.lerp(Ship.rooms[i][3],.12); setm(wcam,i,Transform3D(Basis(Vector3.UP,atan2(Ship.rooms[i][3].x-b.x,Ship.rooms[i][3].y-b.y)),Vector3(b.x,0,b.y)),Color.WHITE); led.multimesh.set_instance_transform(i,Transform3D(tilt.scaled(Vector3.ONE*.34),Vector3(b.x,2.10,b.y+.30))); led.multimesh.set_instance_color(i,Color(1.6,.18,.10))
func anim_doors(d:float,_me:int):
	if staged: return
	var nb=0
	for i in Ship.doors.size():
		var dr=Ship.doors[i]; var locked=Ship.locked_rooms.has(dr.room); var near=false
		if not locked:
			for q in P:
				if q.alive and q.vent<0 and q.pos.distance_squared_to(dr.pos)<2.9: near=true; break
		var o=door_open[i]; var w=0.0 if o<0 else move_toward(o,1.0 if near else 0.0,d*4.0); var b=Basis(Vector3.UP,-atan2(dr.dir.y,dr.dir.x))
		if w!=o: door_open[i]=w; var e=w*w*(3.0-2.0*w); setm(doorm,i,Transform3D(b,Vector3(dr.pos.x,0,dr.pos.y)+b*Vector3(e*1.62,0,-.15*minf(1.0,e*3.0))),Color.WHITE)
		if locked: setm(barm,nb,Transform3D(b,Vector3(dr.pos.x,0,dr.pos.y)+b*Vector3(0,0,.10)),Color.WHITE); nb+=1
	barm.multimesh.visible_instance_count=nb; barm.visible=nb>0; led.visible=watched and fmod(t,1.0)<.6
func band()->float:
	var s=get_viewport().get_visible_rect().size; return 15.9*tan(deg_to_rad(17.0))*s.x/s.y+.9
func cull():
	var x=cam.position.x
	if absf(x-cx)<.4: return
	cx=x; var w=band()
	for q in parts: q[0].visible=cam_mode or (q[2]>x-w and q[1]<x+w)
