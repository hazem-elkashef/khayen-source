class_name Task
extends Control
# Original touch mini-games. Board is 900x520, centred. Emits done / closed.
signal done
signal closed
const BR=Color(.86,.60,.28); const INK=Color(.96,.88,.70); const GOOD=Color(.45,.80,.42); const BAD=Color(.86,.30,.20)
var kind:=""; var mech:=""; var t:=0.0; var v:={}; var o:=Vector2.ZERO; var hold:=false; var mp:=Vector2.ZERO; var fin:=-1.0; var f:Font; var hint:=""
var rng:=RandomNumberGenerator.new()
var _rt:=0.0
func open(k:String,font:Font):
	kind=k; mech={"barrels":"pump","tea":"lanterns","crates":"trays","anchor":"boiler","oil":"valveA","coal":"pump","bread":"lanterns","soup":"helm","sweep":"sail","chairs":"trays","locate":"compass","logbook":"trays","sacks":"fish","rope":"knot","beds":"trays","wash":"pump","lamp_oil":"pump","wick":"sail","netfix":"knot","hooks":"trays","flag":"boiler","washdeck":"pump","saw":"sail","nails":"boiler","plane":"helm","route":"sail","stars":"compass","ink":"lanterns","wheel":"helm","lookout":"compass","horn":"boiler"}.get(k,k); f=font; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter=MOUSE_FILTER_STOP; rng.randomize()
	match mech:
		"boiler": v={"p":.1,"lo":.55,"n":0,"dir":1.0}; hint="دوس مطوّل، وسيب إيدك لما العقرب يدخل المنطقة الخضرا"
		"knot":
			var a=[]
			for i in 6: a.append(Vector2(450,260)+Vector2.from_angle(TAU*i/6+.3)*Vector2(330,185))
			v={"a":a,"e":[[0,2],[2,4],[4,1],[1,5],[5,3],[3,0]],"g":-1}; hint="اسحب العقد لحد ما مفيش حبل يعدّي فوق حبل"
			for i in 40:
				if crossings()>=3: break
				v.a.shuffle()
		"fish": 
			v={"q":[],"n":0,"x":0.0,"go":0}
			for i in 8: v.q.append(rng.randi()%2)
		"sail": 
			v={"k":0,"p":[]}
			for i in 9: v.p.append(Vector2(120+i*82,260+(-1 if i%2 else 1)*(55+rng.randf()*50)))
		"lanterns": v={"l":[0.0,0.0,0.0],"m":[rng.randf_range(.6,.85),rng.randf_range(.6,.85),rng.randf_range(.6,.85)],"g":-1}
		"helm": v={"a":0.0,"tg":rng.randf_range(1.2,2.4)*(1 if rng.randf()<.5 else -1),"n":0,"in":0.0,"la":null}
		"trays":
			v={"w":[],"h":[],"show":2.6}
			while v.w.size()<5: var c=rng.randi()%12; if not c in v.w: v.w.append(c)
		"pump": v={"w":1.0,"y":0.0,"ly":null}
		"valveA","valveB": v={"a":0.0,"la":null}
		"fuse": 
			v={"s":[]}
			for i in 6: v.s.append(rng.randf()<.4)
		"compass": v={"a":rng.randf_range(1.5,4.5),"in":0.0,"la":null}
	hint={"barrels":"اسحب يد الطلمبة لفوق وتحت لحد ما البراميل تتملى","tea":"دوس مطوّل على كل براد، وسيبه عند الخط الأحمر","crates":"احفظ أماكن الصناديق، وبعدين رتّبها مكانها","anchor":"دوس مطوّل، وسيب إيدك لما العقرب يدخل المنطقة الخضرا","fish":"دوس شمال للسمك الأزرق، ويمين للسمك البني","sail":"مرّر صباعك على الغرز بالترتيب من الشمال","lanterns":"دوس مطوّل على كل فانوس، وسيبه عند الخط الأحمر","helm":"لفّ الدفة لحد ما السهم ييجي على العلامة، وثبّته","trays":"احفظ أماكن الكوبايات، وبعدين حطها مكانها","pump":"اسحب يد الطلمبة لفوق وتحت لحد ما المية تخلص","valveA":"لفّ المحبس في اتجاه الساعة لحد ما يقفل","valveB":"لفّ المحبس في اتجاه الساعة لحد ما يقفل","fuse":"ارفع كل المفاتيح عشان النور يرجع","compass":"لفّ البوصلة لحد ما الإبرة تبقى على الشمال، وثبّتها","oil":"لفّ المحبس في اتجاه الساعة لحد ما يقفل","coal":"اسحب يد الطلمبة لفوق وتحت لحد ما الفحم يتعبّى","bread":"دوس مطوّل على كل صاج، وسيبه عند الخط الأحمر","soup":"لفّ المعلقة لحد ما العلامة توصل، وثبّتها","sweep":"مرّر صباعك على الغرز بالترتيب من الشمال","chairs":"احفظ أماكن الكراسي، وبعدين حطها مكانها","locate":"لفّ البوصلة لحد ما الإبرة تبقى على الشمال، وثبّتها","logbook":"احفظ أماكن الصفحات، وبعدين رتّبها مكانها","sacks":"دوس شمال للشوال الأزرق، ويمين للشوال البني","rope":"اسحب العقد لحد ما مفيش حبل يعدّي فوق حبل","beds":"احفظ أماكن المخدات، وبعدين حطها مكانها","wash":"اسحب يد الطلمبة لفوق وتحت لحد ما الهدوم تتغسل","lamp_oil":"اسحب يد الطلمبة لفوق وتحت لحد ما الزيت يتملى","wick":"مرّر صباعك على الفتايل بالترتيب من الشمال","netfix":"اسحب العقد لحد ما مفيش حبل يعدّي فوق حبل","hooks":"احفظ أماكن السنارات، وبعدين حطها مكانها","flag":"دوس مطوّل، وسيب إيدك لما العقرب يدخل المنطقة الخضرا","washdeck":"اسحب يد الطلمبة لفوق وتحت لحد ما السطح يتغسل","saw":"مرّر صباعك على خط النشر بالترتيب من الشمال","nails":"دوس مطوّل، وسيب إيدك لما العقرب يدخل المنطقة الخضرا","plane":"لفّ الفارة لحد ما العلامة توصل، وثبّتها","route":"مرّر صباعك على الطريق بالترتيب من الشمال","stars":"لفّ المنظار لحد ما النجمة تبقى في النص، وثبّته","ink":"دوس مطوّل على كل دواية، وسيبها عند الخط الأحمر","wheel":"لفّ الدفة لحد ما السهم ييجي على العلامة، وثبّته","lookout":"لفّ المنظار لحد ما العلامة تبقى في النص، وثبّته","horn":"دوس مطوّل، وسيب إيدك لما العقرب يدخل المنطقة الخضرا"}.get(k,hint)
	if k=="fuse" and not false in v.s: v.s[2]=false
func title()->String: return D.TASK[kind][0] if D.TASK.has(kind) else {"valveA":"اقفل محبس الأمان الأول","valveB":"اقفل محبس الأمان التاني","fuse":"رجّع النور","compass":"صلّح البوصلة"}[kind]
func win(): if fin<0: fin=.55
func crossings()->int:
	var n=0
	for i in v.e.size():
		for j in range(i+1,v.e.size()):
			var a=v.e[i]; var b=v.e[j]; if a[0] in b or a[1] in b: continue
			if Geometry2D.segment_intersects_segment(v.a[a[0]],v.a[a[1]],v.a[b[0]],v.a[b[1]])!=null: n+=1
	return n
func ang(p,c): return (p-c).angle()
func turn(c)->float:
	if not hold: v.la=null; return 0.0
	var a=ang(mp,c); var d=0.0 if v.la==null else wrapf(a-v.la,-PI,PI); v.la=a; return d
func _process(d):
	t+=d; o=(size-Vector2(900,520))/2+Vector2(0,14)
	if fin>=0:
		fin-=d; queue_redraw()
		if fin<0: set_process(false); done.emit()
		return
	match mech:
		"boiler": 
			v.p=clampf(v.p+(d*.62 if hold else -d*.5),0,1)
			if v.p>=1.0: v.p=0.0; hold=false
		"lanterns":
			if hold and v.g>=0:
				v.l[v.g]=minf(1.0,v.l[v.g]+d*.42)
				if v.l[v.g]>=.999: v.l[v.g]=0.0; v.g=-1
		"helm":
			v.a+=turn(Vector2(450,290))
			if absf(v.a-v.tg)<.16: v.in+=d
			else: v.in=0.0
			if v.in>.45: v.n+=1; v.in=0.0; v.tg=v.a+rng.randf_range(1.2,2.6)*(1 if rng.randf()<.5 else -1)
			if v.n>=3: win()
		"compass":
			v.a+=turn(Vector2(450,270))
			if absf(wrapf(v.a,-PI,PI))<.13: v.in+=d
			else: v.in=0.0
			if v.in>.6: win()
		"valveA","valveB":
			v.a+=maxf(0,turn(Vector2(450,270)))
			if v.a>TAU*2.0: win()
		"trays": v.show-=d
	if kind=="fish" and v.go!=0: 
		v.x+=d*4.5
		if v.x>=1.0: v.x=0.0; v.go=0; v.n+=1
		if v.n>=v.q.size(): win()
	_rt-=d
	if _rt<=0.0: _rt=0.05; queue_redraw()
func _gui_input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		mp=e.position-o; hold=e.pressed; accept_event()
		if e.pressed and Rect2(836,-46,72,72).has_point(mp): closed.emit(); return
		if fin<0: press() if e.pressed else release()
	elif e is InputEventMouseMotion:
		mp=e.position-o
		if hold and fin<0: drag()
func press():
	match mech:
		"knot": for i in 6: if v.a[i].distance_to(mp)<58: v.g=i
		"fish":
			if v.go==0 and v.n<v.q.size():
				var side=0 if mp.x<450 else 1
				if side==v.q[v.n]: v.go=-1 if side==0 else 1
				else: v.n=maxi(0,v.n-1); v.bad=t
		"lanterns":
			for i in 3:
				if absf(mp.x-(200+i*250))<100 and not ok_l(i):
					v.g=i
					if v.l[i]>v.m[i]+.07: v.l[i]=0.0
		"trays":
			if v.show>0: return
			var c=cell(mp); if c<0: return
			if c in v.w:
				if not c in v.h: v.h.append(c)
				if v.h.size()==v.w.size(): win()
			else: v.h=[]; v.show=1.6; v.bad=t
		"fuse":
			for i in 6: if Rect2(110+i*118,130,96,250).has_point(mp): v.s[i]=not v.s[i]
			if not false in v.s: win()
		"pump": v.ly=mp.y
		"sail": drag()
func ok_l(i)->bool: return absf(v.l[i]-v.m[i])<=.07
func release():
	match mech:
		"boiler":
			if v.p>=v.lo and v.p<=v.lo+.17: v.n+=1; v.lo=rng.randf_range(.35,.75); v.p=.05
			if v.n>=3: win()
		"knot":
			v.g=-1
			if crossings()==0: win()
		"lanterns":
			v.g=-1
			if ok_l(0) and ok_l(1) and ok_l(2): win()
		"sail": if v.k<v.p.size(): v.k=maxi(0,v.k-1)
func drag():
	match mech:
		"knot": if v.g>=0: v.a[v.g]=mp.clamp(Vector2(50,60),Vector2(850,470))
		"sail":
			if v.k<v.p.size() and mp.distance_to(v.p[v.k])<46: v.k+=1
			if v.k>=v.p.size(): win()
		"pump":
			if v.ly!=null:
				var dy=mp.y-v.ly; v.ly=mp.y; v.y=clampf(v.y+dy/190.0,-1,1); v.w=maxf(0,v.w-absf(dy)/2300.0)
				if v.w<=0: win()
func cell(p)->int:
	for i in 12: if Rect2(190+(i%4)*132,96+(i/4)*122,124,114).has_point(p): return i
	return -1
func tx(p,s,z,c=INK,w=900.0): draw_string(f,p,s,HORIZONTAL_ALIGNMENT_CENTER,w,z,c)
func disc(p,r,c,ring=null,w=5.0):
	draw_circle(p,r,c,true,-1,true)
	if ring!=null: draw_arc(p,r,0,TAU,48,ring,w,true)
func wheel(c,r,a,col):
	draw_arc(c,r,0,TAU,64,col,20,true); draw_arc(c,r-10,0,TAU,64,col.darkened(.35),3,true)
	for i in 8: var q=Vector2.from_angle(a+i*TAU/8); draw_line(c+q*22,c+q*(r+34),col.lightened(.1) if i else Color(.95,.80,.35),13,true)
	disc(c,28,BR,BR.darkened(.4))
func box(r,c,b=BR,w=3.0):
	var s=StyleBoxFlat.new(); s.bg_color=c; s.border_color=b; s.set_border_width_all(int(w)); s.set_corner_radius_all(16); draw_style_box(s,r)
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.55)); draw_set_transform(o); box(Rect2(-8,-54,916,586),Color(.105,.062,.036),BR,5)
	tx(Vector2(0,2),title(),30,BR); box(Rect2(836,-46,60,60),Color(.35,.10,.06)); draw_line(Vector2(853,-29),Vector2(879,-3),INK,6,true); draw_line(Vector2(879,-29),Vector2(853,-3),INK,6,true)
	match mech:
		"boiler":
			var c=Vector2(450,290); disc(c,185,Color(.90,.86,.74),BR,16); var a0=PI*.8; var sp=PI*1.4
			draw_arc(c,150,a0,a0+sp,64,Color(.35,.30,.26),12,true); draw_arc(c,150,a0+sp*v.lo,a0+sp*(v.lo+.17),24,GOOD,26,true); draw_arc(c,150,a0+sp*.94,a0+sp,12,BAD,26,true)
			var q=Vector2.from_angle(a0+sp*v.p); draw_line(c-q*26,c+q*138,Color(.55,.08,.05),9,true); disc(c,20,Color(.2,.15,.1))
			for i in 3: disc(Vector2(400+i*50,436),14,GOOD if i<v.n else Color(.55,.48,.38),Color(.3,.22,.15),3)
		"knot":
			var cr=crossings()
			for e in v.e: draw_line(v.a[e[0]],v.a[e[1]],Color(.30,.20,.10),17,true); draw_line(v.a[e[0]],v.a[e[1]],Color(.78,.60,.36) if cr else GOOD,11,true)
			for i in 6: disc(v.a[i],30,Color(.62,.44,.22) if i!=v.g else Color(.92,.72,.36),Color(.30,.18,.08),6); disc(v.a[i],11,Color(.40,.26,.12))
		"fish":
			for s in 2: var x=130.0 if s==0 else 770.0; box(Rect2(x-100,210,200,200),Color(.36,.23,.11),Color(.62,.42,.20),6); fish(Vector2(x,300),.55,s); 
			for i in range(mini(v.q.size()-1,v.n+2),v.n-1,-1):
				var k=i-v.n; var p=Vector2(450+(k-1)*110-55,120); if k==0: p=Vector2(450,300).lerp(Vector2(130 if v.go<0 else 770,300),v.x)
				fish(p,1.15-.55*v.x if k==0 else .38,v.q[i])
			tx(Vector2(0,455),"%d / %d"%[v.n,v.q.size()],28,BAD if t-v.get("bad",-9.0)<.4 else INK)
		"sail":
			box(Rect2(50,90,800,350),Color(.86,.82,.70),Color(.55,.48,.36))
			for i in 9: draw_line(Vector2(80+i*92,96),Vector2(80+i*92,434),Color(.74,.69,.56),2)
			var z=PackedVector2Array()
			for i in 9: z.append(Vector2(120+i*82,262+(6 if i%2 else -6)))
			draw_polyline(z,Color(.22,.14,.08),14,true)
			for i in v.k-1: draw_line(v.p[i],v.p[i+1],Color(.60,.12,.07),7,true)
			for i in 9: disc(v.p[i],20,Color(.60,.12,.07) if i<v.k else (Color(.95,.72,.25) if i==v.k else Color(.45,.38,.28)),Color(.2,.12,.06),3)
		"lanterns":
			for i in 3:
				var x=200.0+i*250; draw_rect(Rect2(x-62,110,124,300),Color(.10,.07,.05)); draw_rect(Rect2(x-62,410-300*v.l[i],124,300*v.l[i]),Color(.98,.66,.18) if ok_l(i) else Color(.72,.42,.10)); draw_rect(Rect2(x-62,110,124,300),BR,false,7)
				draw_colored_polygon(PackedVector2Array([Vector2(x-80,110),Vector2(x+80,110),Vector2(x+28,62),Vector2(x-28,62)]),BR); draw_rect(Rect2(x-80,410,160,22),BR); draw_line(Vector2(x-84,410-300*v.m[i]),Vector2(x+84,410-300*v.m[i]),BAD,7,true)
		"helm":
			var c=Vector2(450,290); draw_arc(c,212,0,TAU,72,Color(.3,.2,.12),10,true); var q=Vector2.from_angle(v.tg-PI/2); draw_arc(c,212,v.tg-PI/2-.17,v.tg-PI/2+.17,12,GOOD,26,true); wheel(c,140,v.a-PI/2,Color(.62,.36,.16)); q=Vector2.from_angle(v.a-PI/2); draw_line(c+q*176,c+q*204,Color(.95,.80,.35),12,true)
			for i in 3: disc(Vector2(90,200+i*60),17,GOOD if i<v.n else Color(.3,.22,.15),BR,3)
		"trays":
			disc(Vector2(450,275),235,Color(.66,.46,.18),BR,8)
			for i in 12:
				var r=Rect2(190+(i%4)*132,96+(i/4)*122,124,114); var on=(i in v.w) if v.show>0 else (i in v.h); box(r,Color(.52,.35,.13) if not on else Color(.60,.42,.17),Color(.80,.58,.26),2)
				if on: var c=r.get_center(); draw_colored_polygon(PackedVector2Array([c+Vector2(-26,-34),c+Vector2(26,-34),c+Vector2(18,34),c+Vector2(-18,34)]),Color(.62,.12,.04) if v.show<=0 or true else INK); draw_line(c+Vector2(-26,-34),c+Vector2(26,-34),Color(1,.8,.6),4,true)
			tx(Vector2(0,482),"احفظ المكان..." if v.show>0 else "%d / %d"%[v.h.size(),v.w.size()],26,BAD if t-v.get("bad",-9.0)<.5 else INK)
		"pump":
			draw_rect(Rect2(90,110,330,330),Color(.09,.07,.06)); var h=330*v.w; draw_rect(Rect2(90,440-h,330,h),Color(.08,.34,.44))
			var w2=PackedVector2Array()
			for i in 23: w2.append(Vector2(90+i*15,440-h+sin(t*4+i*.7)*5))
			if v.w>.02: draw_polyline(w2,Color(.5,.8,.88),5,true)
			draw_rect(Rect2(90,110,330,330),BR,false,7); draw_rect(Rect2(620,200,80,240),Color(.55,.10,.06)); draw_rect(Rect2(600,430,120,20),Color(.35,.06,.04)); var y=250+v.y*95; draw_line(Vector2(660,210),Vector2(800,y),Color(.25,.22,.2),18,true); disc(Vector2(800,y),36,BR if not hold else Color(1,.8,.45),Color(.4,.25,.1),6); draw_line(Vector2(620,290),Vector2(560,330),Color(.55,.10,.06),26,true)
		"valveA","valveB": var c=Vector2(450,270); draw_rect(Rect2(60,240,780,60),Color(.52,.28,.16)); disc(c,92,Color(.42,.22,.13)); wheel(c,128,v.a,Color(.70,.12,.07)); draw_arc(c,196,-PI/2,-PI/2+TAU*clampf(v.a/(TAU*2),0,1),64,GOOD,12,true)
		"fuse":
			for i in 6: var x=110.0+i*118; box(Rect2(x,130,96,250),Color(.16,.13,.11),BR,3); var up=v.s[i]; box(Rect2(x+22,150 if up else 262,52,98),GOOD if up else BAD,Color(.1,.08,.06),3); disc(Vector2(x+48,415),15,Color(1,.78,.3) if up else Color(.2,.15,.1),BR,3)
		"compass":
			var c=Vector2(450,270); disc(c,190,Color(.12,.15,.20),BR,16)
			for i in 16: var q=Vector2.from_angle(i*TAU/16-PI/2); draw_line(c+q*(150 if i%4 else 134),c+q*172,INK,4 if i%4 else 8,true)
			draw_string(f,c+Vector2(-60,-104),"شمال",HORIZONTAL_ALIGNMENT_CENTER,120,26,GOOD); var n=Vector2.from_angle(v.a-PI/2); var s=n.orthogonal()*17; draw_colored_polygon(PackedVector2Array([c+n*122,c+s,c-s]),BAD); draw_colored_polygon(PackedVector2Array([c-n*122,c+s,c-s]),Color(.8,.8,.78)); disc(c,13,BR)
	tx(Vector2(0,518),hint,21,Color(.86,.76,.58))
	if fin>=0: draw_rect(Rect2(-4,190,908,130),Color(.05,.10,.05,.93)); tx(Vector2(0,274),"تمام!",46,GOOD)
	draw_set_transform(Vector2.ZERO)
func fish(p,s,k):
	var c=Color(.20,.42,.58) if k==0 else Color(.62,.36,.16); var a=PackedVector2Array()
	for i in 24: var g=TAU*i/24; a.append(p+Vector2(cos(g)*92,sin(g)*40*(1.0-.25*cos(g)))*s)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-80,0)*s,p+Vector2(-138,-42)*s,p+Vector2(-120,0)*s,p+Vector2(-138,42)*s]),c.darkened(.15)); draw_colored_polygon(a,c); draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-36)*s,p+Vector2(26,-37)*s,p+Vector2(-14,-62)*s]),c.darkened(.2))
	for i in 3: draw_arc(p+Vector2(-34+i*26,0)*s,20*s,-.9,.9,8,c.lightened(.25),3*s,true)
	disc(p+Vector2(62,-9)*s,9*s,Color.WHITE); disc(p+Vector2(64,-9)*s,5*s,Color.BLACK)
