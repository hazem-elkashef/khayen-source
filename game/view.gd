class_name View
extends Node3D
var P:Array=[]; var cam:Camera3D; var mats=[]; var mm:MultiMeshInstance3D; var hats=[]; var pets=[]; var sack; var clue; var blob; var meta; var eye:=Vector4(0,0,99,0); var pbuf:PackedFloat32Array; var smat:ShaderMaterial; var pmat:ShaderMaterial; var water:ShaderMaterial; var sacks=[]; var vis:=PackedByteArray(); var vt:=0.0; var petpos=[]; var t:=0.0; var marks:=[]
static func sm(p)->ShaderMaterial: var m=ShaderMaterial.new(); m.shader=load(p); return m
func mesh(n)->ArrayMesh:
	var f=FileAccess.open("res://assets/%s.msh"%n,FileAccess.READ); var nv=f.get_32(); var ni=f.get_32(); var rd=func(c): return f.get_buffer(c*4).to_float32_array()
	var v=rd.call(nv*3); var nr=rd.call(nv*3); var c=rd.call(nv*4); var u=rd.call(nv*2); var idx=f.get_buffer(ni*4).to_int32_array()
	var V3=PackedVector3Array(); var N3=PackedVector3Array(); var U2=PackedVector2Array(); V3.resize(nv); N3.resize(nv); U2.resize(nv)
	for i in nv: V3[i]=Vector3(v[i*3],v[i*3+1],v[i*3+2]); N3[i]=Vector3(nr[i*3],nr[i*3+1],nr[i*3+2]); U2[i]=Vector2(u[i*2],u[i*2+1])
	var a=[]; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX]=V3; a[Mesh.ARRAY_NORMAL]=N3; a[Mesh.ARRAY_TEX_UV]=U2; a[Mesh.ARRAY_CUSTOM0]=c; a[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
# Big textures ship as raw .img files and are decoded here: the editor importer for
# large PNGs was too slow on the build machine, and this keeps the exact same pixels.
func tex(p:String)->ImageTexture:
	var b=FileAccess.get_file_as_bytes(p)
	var img=Image.new()
	var is_webp=b.size()>12 and b.slice(0,4).get_string_from_ascii()=="RIFF"
	var ok=img.load_webp_from_buffer(b) if is_webp else img.load_png_from_buffer(b)
	if ok!=OK:
		push_error("texture failed: "+p); return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func multi(n,cnt,mat,cust=true)->MultiMeshInstance3D:
	var q=MultiMesh.new(); q.transform_format=MultiMesh.TRANSFORM_3D; q.use_colors=true; q.use_custom_data=cust; q.mesh=n if n is Mesh else mesh(n); q.instance_count=cnt; q.visible_instance_count=0
	var i=MultiMeshInstance3D.new(); i.multimesh=q; i.material_override=mat; i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb=AABB(Vector3(-22,-2,-10),Vector3(44,6,20)); add_child(i); return i
func _ready():
	Ship.load_layout(); meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/walk.json"))
	for k in 5:
		var s=load("res://assets/ship%d.tscn"%k).instantiate(); add_child(s); var m=sm("res://room.gdshader") if k<4 else sm("res://night.gdshader")
		if k<4: m.set_shader_parameter("baked",tex("res://assets/map%d.img"%k)); mats.append(m)
		for q in s.find_children("*","MeshInstance3D",true,false): q.material_override=m; q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(70,40); w.mesh=pm; w.position.y=-1.35; water=sm("res://water.gdshader"); water.set_shader_parameter("n1",tex("res://assets/ripples.img")); w.material_override=water; add_child(w)
	var lb=FileAccess.get_file_as_bytes("res://assets/light.bin").to_float32_array(); var li=Image.create(168,72,false,Image.FORMAT_RGB8)
	for i in 168*72: li.set_pixel(i%168,i/168,Color(sqrt(lb[i*3]*.5),sqrt(lb[i*3+1]*.5),sqrt(lb[i*3+2]*.5)))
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
	var hl=multi(qm,Ship.lamps.size(),hm); hl.multimesh.visible_instance_count=Ship.lamps.size(); var tilt=Basis(Vector3.RIGHT,-atan2(6.0,7.1))
	for i in Ship.lamps.size(): var l=Ship.lamps[i]; hl.multimesh.set_instance_transform(i,Transform3D(tilt.scaled(Vector3.ONE*(1.0 if l[3]==1 else .62)),Vector3(l[0],l[2]+.10,-l[1]+.16))); hl.multimesh.set_instance_color(i,Color.WHITE)
	glow=hl
	var we=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.01,.02,.035); e.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED; we.environment=e; add_child(we)
	cam=Camera3D.new(); cam.fov=34; cam.near=.5; cam.far=40; cam.rotation.x=-atan2(6.0,7.1); add_child(cam); cam.current=true
var glow
func setup(players):
	P=players; petpos=[]
	for p in P: petpos.append(p.pos+Vector2(-.6,.2))
	sacks=[]; vis.resize(P.size()); vis.fill(1)
func look(p:Vector2,_k=1.0): cam.position=Vector3(clampf(p.x,-17.2,17.2),6.55,clampf(p.y,-6.2,6.4)+7.1)
func setm(q,i,tr,c,cu=Color(0,0,0,0)): q.multimesh.set_instance_transform(i,tr); q.multimesh.set_instance_color(i,c); q.multimesh.set_instance_custom_data(i,cu)
func draw(d:float,me:int,rad:float,ghost:bool):
	t+=d; var c=P[me].pos if me>=0 else Vector2.ZERO; var e=Vector4(c.x,c.y,rad,0)
	if (e-eye).length()>.01:
		eye=e
		for m in mats: m.set_shader_parameter("eye",e)
	vt-=d
	if vt<=0:
		vt=.1
		for i in P.size(): var p=P[i]; vis[i]=1 if i==me or me<0 or ghost or (p.pos.distance_to(c)<rad*.98 and Ship.sees(c,p.pos)) else 0
		for s in sacks: s.see=ghost or me<0 or (s.pos.distance_to(c)<rad*.98 and Ship.sees(c,s.pos))
	var n=0; var hc=[0,0,0,0]; var pc=[0,0,0,0]; var bn=0; var H=meta.head
	for i in P.size():
		var p=P[i]; var sp=p.vel.length(); if sp>.25: p.face=lerp_angle(p.face,atan2(p.vel.x,p.vel.y),1.0-exp(-18.0*d))
		p.amt=lerpf(p.amt,clampf(sp/2.2,0,1),1.0-exp(-16.0*d)); p.ph+=sp*d*.62
		if not vis[i] or p.vent>=0 or p.gone or (not p.alive and not ghost): continue
		var y=0.0; var b=Basis(Vector3.UP,p.face); if not p.alive: y=.18+.05*sin(t*2+i); b=b.scaled(Vector3.ONE*.8)
		var tr=Transform3D(b,Vector3(p.pos.x,y,p.pos.y)); var col=D.COL[p.color][1]; if not p.alive: col=col.lerp(Color(.6,.75,.9),.55)
		setm(mm,n,tr,col,Color(p.ph,p.amt,1.0 if p.hat>0 else 0.0,.5+.5*sin(t*1.7+i))); n+=1
		if p.hat>0:
			var f=fposmod(p.ph,1.0)*16; var A=H[int(f)%16]; var B=H[(int(f)+1)%16]; var I=H[16]; var u=fposmod(f,1.0)
			var q=Quaternion(A[0],A[1],A[2],A[3]).slerp(Quaternion(B[0],B[1],B[2],B[3]),u); var o=Vector3(A[4],A[5],A[6]).lerp(Vector3(B[4],B[5],B[6]),u)
			q=Quaternion(I[0],I[1],I[2],I[3]).slerp(q,p.amt); o=Vector3(I[4],I[5],I[6]).lerp(o,p.amt); var h=p.hat-1; setm(hats[h],hc[h],tr*Transform3D(Basis(q),o),col); hc[h]+=1
		if p.alive: blob.multimesh.set_instance_transform(bn,Transform3D(Basis(),Vector3(p.pos.x,.045,p.pos.y))); blob.multimesh.set_instance_color(bn,Color.WHITE); bn+=1
		if p.pet>0 and p.alive:
			var w=p.pos-Vector2(sin(p.face),cos(p.face))*.55+Vector2(cos(p.face),-sin(p.face))*.32; var v=w-petpos[i]; petpos[i]+=v*(1.0-exp(-7.0*d)) if v.length()<4 else v; var k=p.pet-1; var hop=absf(sin(t*9+i))*.07*clampf(v.length()*3,0,1)
			setm(pets[k],pc[k],Transform3D(Basis(Vector3.UP,p.face),Vector3(petpos[i].x,hop+(.02),petpos[i].y)),col); pc[k]+=1; blob.multimesh.set_instance_transform(bn,Transform3D(Basis().scaled(Vector3.ONE*.45),Vector3(petpos[i].x,.045,petpos[i].y))); blob.multimesh.set_instance_color(bn,Color.WHITE); bn+=1
	mm.multimesh.visible_instance_count=n; blob.multimesh.visible_instance_count=bn
	for h in 4: hats[h].multimesh.visible_instance_count=hc[h]; hats[h].visible=hc[h]>0; pets[h].multimesh.visible_instance_count=pc[h]; pets[h].visible=pc[h]>0
	n=0
	for s in sacks:
		if s.see: setm(sack,n,Transform3D(Basis(Vector3.UP,.4+s.who),Vector3(s.pos.x,0,s.pos.y)),D.COL[P[s.who].color][1]); n+=1
	sack.multimesh.visible_instance_count=n; sack.visible=n>0; clue.visible=false
