class_name Sim
extends RefCounted
# Runs only on the device that hosts the match. Everything it decides is sent out through m.cast / m.tell.
var m; var P:Array; var cfg:Dictionary; var t:=0.0; var bodies:=[]; var done:=0; var total:=1; var phase:="play"; var pt:=0.0; var votes:={}; var dbl:={}; var sab:=""; var sabt:=0.0; var sabcd:=15.0; var valve:={}; var bellcd:=0.0; var locks:={}; var doorlocks:={}; var doorcds:={}; var over:=false; var saidq:=[]; var hidet:=0.0; var barq:=0.0; var tick10:=0.0; var ctx:={}; var fogs:=[]; var bless:=[]; var nets:=[]; var watch:={}; var shift_ev:=[]
var rng:=RandomNumberGenerator.new()
func _init(main,players,c,seed_:=0): m=main; P=players; cfg=c; if seed_: rng.seed=seed_
func pick(a): return a[rng.randi()%a.size()]
func shuffle(a):
	for i in range(a.size()-1,0,-1): var j=rng.randi()%(i+1); var x=a[i]; a[i]=a[j]; a[j]=x
func hs()->bool: return cfg.mode==1
func alive(imp=null): return P.filter(func(p): return p.alive and (imp==null or p.imp==imp))
func begin():
	var n=P.size(); var k=mini(int(cfg.imps),maxi(1,(n-1)/2 if n>3 else 1)); if hs(): k=1
	k=mini(k,maxi(1,floori((n-1)/2.0))); var o=range(n); shuffle(o); if m.force_imp>=0: o.erase(m.force_imp); o.push_front(m.force_imp)
	if m.force_imp==-2: o.erase(0); o.push_back(0)
	for i in n: P[o[i]].imp=i<k; P[o[i]].role="imp" if i<k else "crew"
	if not hs():
		for set_ in [[D.TRAITOR,true],[D.CREW,false]]:
			var rs=set_[0].duplicate(); shuffle(rs); var pool=P.filter(func(p): return p.imp==set_[1]); shuffle(pool)
			for r in rs: if not pool.is_empty() and rng.randf()*100<cfg["r_"+r]: pool.pop_back().role=r
	var keys=D.TASK.keys(); total=0
	for p in P:
		var ks=keys.duplicate(); shuffle(ks); p.tasks=[]
		for i in int(cfg.tasks): p.tasks.append([ks[i],rng.randi()%Ship.st[ks[i]].size(),false])
		if not p.imp: total+=p.tasks.size()
		p.kcd=10.0 if not hs() else 8.0; p.acd=10.0; p.bells=int(cfg.meets); p.fake=false; p.disguise=-1; p.disguiset=0; p.invis=0; p.shield=0; p.track=-1; p.trackt=0; p.sus=[]; p.seen={}; p.sus.resize(n); p.sus.fill(0.0); p.brain={}; p.mem=0.0; p.stuck=0.0; p.vt=0.0; p.hidden=false
		if p.role=="sammam": p.brain["samm"]=int(cfg.get("samm_uses",2))
	var spots=ring(); for i in n: P[i].pos=spots[i]; P[i].alive=true; P[i].vent=-1
	hidet=cfg.hide; bellcd=cfg.mcd
	m.cast("start",{"n":n,"who":P.map(func(p): return [p.name,p.color,p.hat,p.pet]),"cfg":cfg,"pos":spots})
	for i in n:
		var p=P[i]; if p.bot: continue
		m.tell(i,"role",{"me":i,"role":p.role,"imp":p.imp,"mates":range(n).filter(func(j): return P[j].imp and p.imp and j!=i) if not hs() else range(n).filter(func(j): return P[j].imp and j!=i),"tasks":p.tasks,"kcd":p.kcd})
func ring()->Array:
	var a=[]
	for i in P.size(): var g=TAU*i/P.size(); var q=Vector2(4.2+cos(g)*2.0,-5.0+sin(g)*1.35); a.append(Ship.grid.get_point_position(Ship.free_cell(q)))
	return a
func vis(p)->float: return 5.2*(cfg.visI if p.imp else cfg.visC*(.38 if sab=="light" else 1.0))
func sees(a:Vector2,b:Vector2)->bool:
	for f in fogs:
		if (f[0].distance_to(b)<3.1 or f[0].distance_to(a)<3.1) and a.distance_to(b)>1.4: return false
	return Ship.sees(a,b)
func face(i)->int: return P[i].disguise if P[i].disguise>=0 else i
func speed(p)->float: return (.4 if p.stuck>0 else 1.0)*3.3*cfg.speed*(1.12 if hs() and p.imp else 1.0)*(.45 if t<ctx.get("wave",0.0) and not p.imp else 1.0)
func tick(d):
	if over: return
	t+=d
	if phase!="play": meet_tick(d); return
	check()
	if over: return
	bellcd=maxf(0,bellcd-d); sabcd=maxf(0,sabcd-d)
	for rm in doorlocks.keys():
		doorlocks[rm]-=d
		if doorlocks[rm]<=0:
			doorlocks.erase(rm); Ship.set_room_lock(rm,false); doorcds[rm]=float(cfg.get("door_cd",10.0))
			m.cast("doors",{"room":rm,"on":false})
	for rm in doorcds.keys():
		doorcds[rm]-=d
		if doorcds[rm]<=0: doorcds.erase(rm)
	for v in locks.keys(): locks[v]-=d; if locks[v]<=0: locks.erase(v); m.cast("lock",{"v":v,"on":false})
	for p in P: if p.alive and p.vent<0: p.kcd=maxf(0,p.kcd-d)
	for p in P:
		p.acd=maxf(0,p.acd-d); p.stuck=maxf(0,p.stuck-d)
		if p.disguiset>0: p.disguiset-=d; if p.disguiset<=0: p.disguise=-1; m.cast("disguise",{"i":P.find(p),"as":-1,"t":0})
		if p.vent>=0 and not p.imp:
			p.vt+=d
			if p.vt>20.0: act(P.find(p),"vent",-1); m.tell(P.find(p),"toast",{"t":"الهوا قلّ في الممر، طلعت"})
	for q in [fogs,bless]:
		for f in q.duplicate(): if t>f[1]: q.erase(f)
	if sab=="boil":
		sabt-=d; if sabt<=0: end(true,"الغلاية انفجرت"); return
	if hs():
		hidet-=d; if hidet<=0: end(false,"الوقت خلص والطاقم فضل مستخبي"); return
	tick10+=d
	var sense=tick10>=.2; if sense: tick10=0
	if sense and not nets.is_empty():
		for f in nets.duplicate():
			if t>f[1]: nets.erase(f); continue
			for i in P.size():
				if i!=f[2] and P[i].alive and P[i].vent<0 and P[i].pos.distance_to(f[0])<.75:
					nets.erase(f); P[i].stuck=2.5; m.tell(i,"stuck",{"t":2.5}); var c=D.COL[P[face(i)].color][1].linear_to_srgb(); m.tell(f[2],"net",{"p":null}); m.tell(f[2],"toast",{"t":"شبكتك في %s مسكت حد لونه %s"%[Ship.room_name(f[0]),"فاتح" if c.get_luminance()>.42 else "غامق"]}); break
	for bd in bodies.duplicate():
		if bd.has("decay") and t>=bd["decay"]:
			bodies.erase(bd); m.cast("decayed",{"who":bd.who}); m.tell(bd.who,"decayed",{"who":bd.who})
	for i in P.size():
		if P[i].bot: bot(i,d,sense)
		if over or phase!="play": return
func act(i:int,what:String,a=null):
	if over: return
	var p=P[i]
	match what:
		"task":
			if phase=="play" and not p.imp:
				for q in p.tasks: if q[0]==a and not q[2]: q[2]=true; done+=1; p.acd=0; if hs(): hidet-=2.0
				m.cast("bar",{"v":float(done)/total}); if hs(): m.cast("clock",{"t":hidet})
				if done>=total and not hs(): end(false,"الطاقم خلّص كل المهام")
		"kill":
			if phase!="play" or not p.imp or not p.alive or p.kcd>0 or p.vent>=0: return
			var j=target(i); if j<0: return
			if blessed(j): p.kcd=8.0; m.tell(i,"kcd",{"t":8.0,"p":p.pos}); m.tell(i,"toast",{"t":"فانوس البركة حماه!"}); return
			hit(i,j)
		"report":
			if phase!="play" or not p.alive or hs(): return
			for b in bodies: if b.pos.distance_to(p.pos)<2.6: meet(i,b); return
		"bell":
			if phase!="play" or not p.alive or hs() or p.bells<=0 or bellcd>0: return
			if sab!="":
				m.tell(i,"toast",{"t":"مينفعش اجتماع والتخريب شغال! صلّح التخريب الأول، أو بلّغ عن شوال لو لقيته"}); return
			if p.pos.distance_to(Ship.st["bell"][0])>2.2: return
			p.bells-=1; meet(i,null)
		"sab":
			if phase!="play" or not p.imp or hs(): return
			if a is Array and a[0]=="doors":
				door_sabotage(a[1])
			elif sab=="" and sabcd<=0: sabotage(a)
		"fix": fix(a)
		"vent":
			if phase!="play" or not (p.imp or p.role=="muhandis") or not p.alive or hs(): return
			if p.vent>=0:
				if a==-1:
					p.vent=-1; m.cast("vent",{"i":i,"v":-1,"p":p.pos})
					if p.role=="muhandis": p.acd=45; m.tell(i,"acd",{"t":45}); m.tell(i,"toast",{"t":"المهندس يرتاح 45 ثانية قبل ما ينزل تاني"})
					return
				if not a in Ship.net_of(p.vent): return
				if locks.has(a): m.tell(i,"toast",{"t":"الممر ده مقفول"}); return
				p.vent=a; p.pos=Ship.vents[a]; m.cast("vent",{"i":i,"v":a,"p":p.pos}); return
			if p.role=="muhandis" and p.acd>0: m.tell(i,"toast",{"t":"لسه بترتاح %d ثانية"%ceili(p.acd)}); return
			for v in Ship.vents.size():
				if Ship.vents[v].distance_to(p.pos)<1.3:
					if locks.has(v): m.tell(i,"toast",{"t":"الممر ده مقفول"}); return
					p.vent=v; p.vt=0.0; p.pos=Ship.vents[v]; m.cast("vent",{"i":i,"v":v,"p":p.pos}); var maybe=P.any(func(x): return x.role=="muhandis")
					for w in P: if w.bot and w.alive and not w.imp and w.pos.distance_to(p.pos)<vis(w)*.8 and sees(w.pos,p.pos): w.sus[face(i)]=minf(97,w.sus[face(i)]+(22 if maybe else 100)); if not maybe: w.brain["saw"]=[face(i),"vent"]
					return
		"hide":
			if phase=="play" and hs() and p.alive and not p.imp:
				if p.hidden: p.hidden=false; m.cast("hide",{"i":i,"on":false})
				else:
					for hpos in Ship.hides:
						if hpos.distance_to(p.pos)<1.2: p.hidden=true; p.pos=hpos; m.cast("hide",{"i":i,"on":true,"p":hpos}); break
		"power": power(i,a)
		"vote":
			if phase=="vote" and p.alive and not votes.has(i):
				votes[i]=a; m.cast("voted",{"i":i})
				if votes.size()>=alive().size(): pt=minf(pt,.8)
		"cams":
			if a==true and phase=="play" and Ship.st["cams"][0].distance_to(p.pos)<2.2: watch[i]=true
			else: watch.erase(i)
			m.cast("led",{"on":not watch.is_empty()})
		"delay":
			if p.role=="sheikh" and p.alive and phase in ["disc","vote"] and not p.brain.get("used",false): p.brain["used"]=true; ctx.delay=i; m.tell(i,"toast",{"t":"الحكم هيتأجّل المرة دي"})
		"double": if p.role=="rayyes" and p.alive and not p.brain.get("used",false): p.brain["used"]=true; dbl[i]=true; m.tell(i,"toast",{"t":"صوتك هيتحسب باتنين المرة دي"})
		"say": say(i,a)
func power(i,a):
	var p=P[i]; if p.acd>0 or phase!="play": return
	match p.role:
		"mawwag": if p.alive: p.acd=35; ctx.wave=t+6; m.cast("wave",{"t":6.0})
		"muharrib": if p.alive: p.fake=true; p.acd=30; m.tell(i,"toast",{"t":"المنديل الجاي هيتّهم ناس بريئة"})
		"kashaf": if p.alive: p.acd=30; m.tell(i,"beam",{"t":10.0})
		"marakbi":
			if not p.alive: return
			for v in Ship.vents.size():
				if Ship.vents[v].distance_to(p.pos)<1.6 and not locks.has(v): p.acd=25; locks[v]=30.0; m.cast("lock",{"v":v,"on":true}); m.tell(i,"toast",{"t":"قفلت الممر 30 ثانية"}); return
			m.tell(i,"toast",{"t":"قرّب من ممر سري الأول"}); return
		"munaggim":
			if not p.alive or a==null or a<0 or a>=P.size() or not P[a].alive: return
			var r=Ship.room(P[a].pos); var o=D.ROOM.keys().filter(func(x): return x!=r); var two=[D.ROOM[r],D.ROOM[pick(o)]]; shuffle(two); p.acd=35; m.tell(i,"toast",{"t":"الفنجان بيقول: %s في %s أو %s"%[P[a].name,two[0],two[1]]})
		"qassas": if p.alive: p.acd=30; m.tell(i,"trail",{"t":8.0})
		"sayyad": if p.alive: p.acd=35; nets=nets.filter(func(x): return x[2]!=i); nets.append([p.pos,t+60.0,i]); m.tell(i,"net",{"p":p.pos}); m.tell(i,"toast",{"t":"الشبكة مستنية"})
		"mesahharati":
			if not p.alive: return
			p.acd=60; var c={}
			for q in P: if q.alive and q.vent<0: var r=Ship.room(q.pos); c[r]=c.get(r,0)+1
			m.cast("census",{"c":c})
		"gidd":
			if p.alive: return
			p.acd=40; bless.append([p.pos,t+10.0]); m.cast("bless",{"p":p.pos,"t":10.0})
		"aragoz":
			var o=range(P.size()).filter(func(x): return P[x].alive and not P[x].imp and P[x].disguise<0); if not p.alive or o.size()<2: return
			shuffle(o); p.acd=35
			for x in [[o[0],o[1]],[o[1],o[0]]]: P[x[0]].disguise=x[1]; P[x[0]].disguiset=12.0; m.cast("disguise",{"i":x[0],"as":x[1],"t":12.0})
			m.tell(i,"toast",{"t":"%s و%s شكلهم اتبدّل"%[P[o[0]].name,P[o[1]].name]})
		"dabbab": if p.alive: p.acd=35; fogs.append([p.pos,t+9.0]); m.cast("fog",{"p":p.pos,"t":9.0})
		"naqqal":
			if not p.alive: return
			var b=null
			for x in bodies: if x.pos.distance_to(p.pos)<2.6: b=x
			if b==null: m.tell(i,"toast",{"t":"قرّب من شوال الأول"}); return
			var v=0
			for k in Ship.vents.size(): if Ship.vents[k].distance_to(b.pos)<Ship.vents[v].distance_to(b.pos): v=k
			var o=Ship.net_of(v).filter(func(k): return k!=v); b.pos=Ship.vents[pick(o)]+Vector2(.75,.35); p.acd=30; m.cast("moved",{"who":b.who,"p":b.pos})
		"mutnakker":
			if not p.alive: return
			if p.disguise>=0:
				p.disguise=-1; p.disguiset=0; p.acd=float(cfg.get("shp_cd",45))
				m.cast("disguise",{"i":i,"as":-1,"t":0}); m.tell(i,"toast",{"t":"رجعت لشكلك"}); m.tell(i,"acd",{"t":p.acd}); return
			if a==null or int(a)<0 or int(a)>=P.size() or int(a)==i or not P[int(a)].alive: return
			p.disguise=int(a); p.disguiset=float(cfg.get("shp_dur",12)); p.acd=p.disguiset+float(cfg.get("shp_cd",45))
			shift_ev.append([Ship.room(p.pos),t])
			m.cast("disguise",{"i":i,"as":int(a),"t":p.disguiset}); m.tell(i,"toast",{"t":"بقيت "+P[int(a)].name}); m.tell(i,"acd",{"t":p.acd})
		"sammam":
			if not p.alive: return
			if int(p.brain.get("samm",0))<=0: m.tell(i,"toast",{"t":"مفيش سم فاضل"}); return
			p.brain["armed"]=true; p.acd=2.0; m.tell(i,"toast",{"t":"الكتلة الجاية الشوال بيختفي"})
		"hakawati":
			if p.alive or a==null or not P[a[0]].alive: return
			p.acd=30; m.tell(i,"toast",{"t":"الكلمة وصلت"}); m.tell(a[0],"whisper",{"t":D.WORDS[a[1]]})
	m.tell(i,"acd",{"t":p.acd})
func blessed(j)->bool:
	for f in bless: if f[0].distance_to(P[j].pos)<2.6: return true
	return false
func reach()->float: return [1.1,1.5,2.0][int(cfg.kdist)]
func target(i)->int:
	var b=-1; var bd=reach()
	for j in P.size():
		var q=P[j]; if q.alive and not q.imp and q.vent<0 and not q.hidden:
			var e=q.pos.distance_to(P[i].pos); if e<bd and Ship.sees(P[i].pos,q.pos): bd=e; b=j
	return b
func hit(i,j):
	var p=P[i]; var q=P[j]
	q.alive=false; p.kcd=cfg.kcd if not hs() else 2.5; var clue=[]
	if not hs() and rng.randf()*100<cfg.clue:
		var o=range(P.size()).filter(func(k): return k!=i and k!=j and P[k].alive and not P[k].imp); shuffle(o)
		if p.fake and o.size()>1: clue=[o[0],o[1]]
		elif not o.is_empty(): clue=[i,o[0]]
		shuffle(clue)
	p.fake=false
	var b={"who":j,"pos":q.pos,"clue":clue,"t":t,"by":i}
	if not hs():
		bodies.append(b)
		if p.role=="sammam" and p.brain.get("armed",false) and int(p.brain.get("samm",0))>0:
			b["decay"]=t+float(cfg.get("samm_delay",5)); p.brain["armed"]=false
			p.brain["samm"]=int(p.brain["samm"])-1; p.acd=float(cfg.get("samm_gap",60))
			m.tell(i,"toast",{"t":"الشوال بيختفي بعد %d ثانية"%int(cfg.get("samm_delay",5))})
	p.pos=q.pos+(p.pos-q.pos)*.35; m.cast("out",{"i":j,"p":q.pos,"body":not hs()}); m.tell(j,"caught",{"by":i}); m.tell(i,"kcd",{"t":p.kcd,"p":p.pos})
	var blamed=p.disguise if p.disguise>=0 else i
	for w in P: if w.bot and w.alive and not w.imp and w.pos.distance_to(q.pos)<vis(w) and sees(w.pos,q.pos): w.sus[blamed]=100.0; w.brain["saw"]=[blamed,"kill"]
	check()
func check():
	# Impostors win the moment living impostors >= living crew (1v1, 2v2, 3v3,
	# and 1v0 after killing the last crew). Dead players never count.
	# Called after every kill, every tick in play phase, and on resume after a
	# meeting tally, so no path that changes the counts can skip it.
	if over: return
	var a=alive(true).size(); var c=alive(false).size()
	if a==0: end(false,"مفيش خاين فاضل على المركب")
	elif hs():
		if c==0: end(true,"الخاين لقى الكل")
	elif a>=c: end(true,"مفيش حد من الطاقم فاضل" if c==0 else "الخاينين بقوا قد الطاقم")
func end(imp:bool,why:String):
	if over: return
	over=true; m.cast("over",{"imp":imp,"why":why,"imps":range(P.size()).filter(func(i): return P[i].imp),"roles":P.map(func(p): return p.role)})
func sabotage(k): sab=k; valve={}; sabt=float(cfg.get("boil",45)); m.cast("sab",{"k":k,"t":sabt})
func door_sabotage(rm):
	# Among Us rule: up to four doors at once, 10s each, no shared cooldown between
	# different doors, and the same door is lockable again 10s after it reopens.
	if doorlocks.size()>=int(cfg.get("door_n",4)) or doorlocks.has(rm) or doorcds.has(rm): return
	var dt:=float(cfg.get("door_t",10.0))
	doorlocks[rm]=dt; Ship.set_room_lock(rm,true)
	m.cast("doors",{"room":rm,"on":true,"t":dt})
func fix(k):
	if sab=="" or phase!="play": return
	if sab=="boil" and k in ["valveA","valveB"]:
		valve[k]=true; m.cast("valve",{"k":k}); if valve.size()<2: return
	elif sab=="light" and k!="fuse" or sab=="comp" and k!="compass" or sab=="boil": return
	sab=""; sabcd=float(cfg.get("sabc",28.0)); m.cast("fixed",{})
# ---------------- meeting
func meet(by,b):
	phase="disc"; pt=cfg.disc+3.0; votes={}; dbl={}; ctx.body=b; ctx.by=by; ctx.where=Ship.room(b.pos) if b!=null else ""
	if sab=="boil": sab=""; sabcd=20.0; m.cast("fixed",{})
	for p in P: p.vent=-1; p.disguise=-1; p.disguiset=0; p.hidden=false; p.stuck=0.0
	fogs=[]; bless=[]; nets=[]; watch={}; ctx.erase("delay"); m.cast("led",{"on":false})
	for rm in doorlocks.keys(): Ship.set_room_lock(rm,false); m.cast("doors",{"room":rm,"on":false})
	doorlocks={}; doorcds={}
	if b!=null and not b.clue.is_empty():
		for w in P: if w.bot and not w.imp: for c in b.clue: w.sus[c]=minf(95,w.sus[c]+12)
	for bd in bodies:
		if bd.has("decay"): var kk=P[bd.by]; kk.brain["samm"]=int(kk.brain.get("samm",0))+1
	m.cast("meet",{"by":by,"body":b.who if b!=null else -1,"room":ctx.where,"clue":b.clue if b!=null else [],"ev":shift_ev,"t":pt,"alive":P.map(func(p): return p.alive),"bar":float(done)/total})
	shift_ev=[]; bodies=[]; saidq=[]
	for i in P.size(): if P[i].bot and P[i].alive: saidq.append([rng.randf_range(3.5,maxf(6,cfg.disc+4)),i]); if rng.randf()<.3: saidq.append([rng.randf_range(cfg.disc+2,cfg.disc+10),i])
	saidq.sort_custom(func(a,c): return a[0]<c[0]); ctx.mt=0.0; ctx.vat={}
	for i in P.size(): ctx.vat[i]=rng.randf_range(4,minf(cfg.vote-3,20))
func meet_tick(d):
	pt-=d; ctx.mt+=d
	if phase in ["disc","vote"]:
		while not saidq.is_empty() and saidq[0][0]<=ctx.mt: bot_say(saidq.pop_front()[1])
	if phase=="disc" and pt<=0: phase="vote"; pt=cfg.vote; ctx.vt=0.0; m.cast("voting",{"t":pt})
	elif phase=="vote":
		ctx.vt+=d
		for i in P.size(): if P[i].bot and P[i].alive and not votes.has(i) and ctx.vt>ctx.vat[i]: act(i,"vote",bot_vote(i))
		if pt<=0: tally()
	elif phase=="show" and pt<=0:
		phase="play"; var s=ring(); bellcd=cfg.mcd
		for i in P.size(): P[i].pos=s[i]; P[i].kcd=maxf(cfg.kcd*.6,10); P[i].acd=maxf(P[i].acd,8); P[i].brain={"used":P[i].brain.get("used",false)}
		m.cast("resume",{"pos":s,"kcd":maxf(cfg.kcd*.6,10)}); check()
func tally():
	var c={}; for i in votes: c[votes[i]]=c.get(votes[i],0)+(2 if dbl.has(i) else 1)
	var out=-1; var best=0; var tie=false
	for k in c: if c[k]>best: best=c[k]; out=k; tie=false
	var tops=c.keys().filter(func(k): return c[k]==best); tie=tops.size()>1
	if tie or best==0: out=-1
	var kept=out>=0 and ctx.has("delay"); if kept: out=-1
	if out>=0:
		P[out].alive=false
		for w in P: if w.bot: for v in votes: if votes[v]==out and not P[out].imp and cfg.confirm==1: w.sus[v]=minf(90,w.sus[v]+6)
	phase="show"; pt=7.0
	m.cast("tally",{"votes":votes if cfg.anon==0 else {},"count":c,"out":out,"tie":tie,"kept":kept,"imp":P[out].imp if out>=0 and cfg.confirm==1 else null,"left":alive(true).size() if cfg.confirm==1 else -1})
	# If this ejection decided the
	# match, shorten the ejection show; check() on resume ends it right after.
	if alive(true).size()==0 or (not hs() and alive(true).size()>=alive(false).size()): pt=minf(pt,3.4)
func say(i,a):
	# a = {"k":kind,"j":about,"t":free text}
	if not phase in ["disc","vote","show"]: return
	var tx=str(a.get("t","")).substr(0,90); var j=int(a.get("j",-1)); var n=P[j].name if j>=0 else ""
	match a.get("k",""):
		"sus": tx="أنا شاكك في %s"%n
		"ok": tx="%s بريء، أنا متأكد"%n
	if not P[i].alive:
		for w in P.size():
			if not P[w].bot and not P[w].alive: m.tell(w,"said",{"i":i,"t":tx,"ghost":true})
		return
	m.cast("said",{"i":i,"t":tx,"ghost":false})
	if j<0: return
	for w in P:
		if not w.bot or not w.alive or w==P[i]: continue
		var trust=clampf(1.0-w.sus[i]/90.0,.1,1.0)
		if a.k=="sus": w.sus[j]=minf(96,w.sus[j]+rng.randf_range(8,18)*trust)
		if a.k=="saw": w.sus[j]=minf(97,w.sus[j]+rng.randf_range(24,46)*trust)
		if a.k=="ok" and w.sus[j]<95: w.sus[j]=maxf(0,w.sus[j]-14*trust)
func bot_say(i):
	var p=P[i]; if not p.alive: return
	var others=range(P.size()).filter(func(j): return j!=i and P[j].alive); var crew=others.filter(func(j): return not P[j].imp)
	if p.brain.has("saw") and P[p.brain.saw[0]].alive: var j=p.brain.saw[0]; say(i,{"k":"saw","j":j,"t":("شفت %s بعيني بيكتّف حد!" if p.brain.saw[1]=="kill" else "شفت %s نازل في ممر سري!")%P[j].name}); return
	if i==ctx.by and ctx.body!=null and not ctx.has("told%d"%i): ctx["told%d"%i]=1; say(i,{"k":"","t":"لقيت %s متكتّف في %s"%[P[ctx.body.who].name,D.ROOM[ctx.where]]}); return
	if p.imp:
		if rng.randf()<float(cfg.get("ai_lie",.45)) and not crew.is_empty(): var j=pick(crew); say(i,{"k":"sus","j":j}); return
		say(i,{"k":"","t":pick(["أنا كنت في %s ومشفتش حاجة"%D.ROOM[pick(D.ROOM.keys())],"مين كان قريب من هناك؟","أنا كنت بخلّص مهامي","محدش يستعجل في التصويت"])}); return
	if ctx.body!=null:
		for j in others:
			var s=p.seen.get(j); if s!=null and s[0]==ctx.where and t-s[1]<40 and j!=ctx.by and rng.randf()<.8: p.sus[j]+=16; say(i,{"k":"sus","j":j}); m.cast("said",{"i":i,"t":"%s كان في %s من شوية"%[P[j].name,D.ROOM[s[0]]],"ghost":false}); return
	var top=-1; for j in others: if top<0 or p.sus[j]>p.sus[top]: top=j
	if top>=0 and p.sus[top]>float(cfg.get("ai_thr",42)) and rng.randf()<float(cfg.get("ai_acc",.7)): say(i,{"k":"sus","j":top}); return
	for j in others:
		var s=p.seen.get(j); if s!=null and t-s[1]<14 and rng.randf()<.35: say(i,{"k":"ok" if s[2]>4.0 else "","j":j,"t":"كنت مع %s في %s"%[P[j].name,D.ROOM[s[0]]]}); return
	say(i,{"k":"","t":pick(["كنت في %s لوحدي"%Ship.room_name(p.pos),"مشفتش حد","مش متأكد، ممكن نعدّي","حد شاف حاجة؟","أنا كنت بعمل مهمة"])})
func total_sus(j)->float:
	var s=0.0
	for w in P:
		if w.bot and w.alive: s+=w.sus[j]
	return s
func bot_vote(i)->int:
	var p=P[i]; var best=-1; var bs=0.0
	for j in P.size():
		if j==i or not P[j].alive or (p.imp and P[j].imp): continue
		var s=(p.sus[j] if not p.imp else total_sus(j)/maxf(1,alive().size())*1.4)+rng.randf_range(0,14)
		if s>bs: bs=s; best=j
	if p.role=="rayyes" and bs>80: act(i,"double")
	if p.role=="sheikh" and bs<20 and votes.size()>2 and rng.randf()<.12: act(i,"delay")
	return best if bs>(float(cfg.get("ai_vote",56)) if not p.imp else 26) else -1
# ---------------- computer players
func go(b,to): b.path=Ship.path(ctx_p.pos,to); b.k=1; b.to=to
var ctx_p
func bot(i,d,sense):
	var p=P[i]; var b=p.brain; ctx_p=p; p.dir=Vector2.ZERO
	if p.vent>=0:
		b.vt=b.get("vt",2.0)-d
		if b.vt<=0:
			b.erase("vt"); var net=D.NET.filter(func(n): return p.vent in n)[0]; var o=net.filter(func(v): return v!=p.vent and not locks.has(v)); if not o.is_empty() and rng.randf()<.8: act(i,"vent",pick(o))
			act(i,"vent",-1); b.erase("path")
		return
	if sense and p.alive: look(i)
	if phase!="play" or over: return
	if hs() and p.imp and t<8.0: return
	if p.alive and p.imp: imp_think(i,b,sense)
	if hs() and p.alive and not p.imp and sense:
		for q in P: if q.imp and q.pos.distance_to(p.pos)<4.5 and sees(p.pos,q.pos):
			if p.hidden: act(i,"hide")
			b.erase("job"); b.wait=0.0; go(b,flee(p.pos,q.pos)); b.run=true
	if b.get("wait",0.0)>0:
		b.wait-=d; if b.wait<=0: finish(i,b)
		return
	if not b.has("path") or b.k>=b.path.size():
		if b.has("job") and p.pos.distance_to(b.to)<1.2:
			if b.job[0]=="hide" and not p.hidden: act(i,"hide")
			b.wait=b.job[2]; return
		choose(i,b)
		if not b.has("path") or b.path.size()<2: b.wait=.6; return
	var tg=b.path[mini(b.k,b.path.size()-1)]; var v=tg-p.pos
	if v.length()<.22: b.k+=1; b.stuck=0.0
	p.dir=v.normalized() if v.length()>.01 else Vector2.ZERO
	b.stuck=b.get("stuck",0.0)+d; if b.stuck>2.5: b.erase("path"); b.stuck=0.0
func flee(a,f)->Vector2:
	var best=a; var bd=-1.0
	for v in Ship.st: var q=Ship.st[v][0]; var s=q.distance_to(f)-q.distance_to(a)*.55; if s>bd: bd=s; best=q
	return best
func finish(i,b):
	var j=b.get("job"); b.erase("job"); b.erase("path"); if j==null: return
	if j[0]=="task" and not P[i].imp: act(i,"task",j[1])
	elif j[0]=="fix": fix(j[1])
	elif j[0]=="hide" and P[i].alive and not P[i].imp and P[i].hidden: act(i,"hide")
func choose(i,b):
	var p=P[i]; b.erase("job"); b.run=false
	if sab!="" and p.alive and (not p.imp or rng.randf()<.3) and (sab=="boil" or i%3==int(t/9)%3):
		var k={"light":"fuse","comp":"compass","boil":"valveA" if i%2==0 else "valveB"}[sab]; if sab=="boil" and valve.has(k): k="valveB" if k=="valveA" else "valveA"
		b.job=["fix",k,2.6]; go(b,Ship.st[k][0]); b.fixing=sab; return
	b.erase("fixing"); var left=p.tasks.filter(func(q): return not q[2]) if not p.imp else p.tasks
	if left.is_empty() or (p.alive and rng.randf()<.30): var r=pick(Ship.rooms); go(b,r[3]+Vector2(rng.randf_range(-1.6,1.6),rng.randf_range(-1.2,1.2))); b.job=["idle","",rng.randf_range(1.0,4.0)]; return
	if hs() and p.alive and not p.imp and rng.randf()<.55:
		var hp=pick(Ship.hides); b.job=["hide","",rng.randf_range(4.0,9.0)]; go(b,hp); return
	left=left.duplicate(); left.sort_custom(func(x,y): return Ship.st[x[0]][x[1]].distance_to(p.pos)<Ship.st[y[0]][y[1]].distance_to(p.pos)); var q=left[0] if rng.randf()<.6 else pick(left)
	b.job=["task",q[0],rng.randf_range(11,19)]; go(b,Ship.st[q[0]][q[1]]+Vector2(rng.randf_range(-.25,.25),0))
func look(i):
	var p=P[i]; var r=vis(p); var b=p.brain
	if sab!="" and b.get("fixing","")!=sab and (sab=="boil" or rng.randf()<.03) and not b.has("run2"): if sab=="boil" and not p.imp: b.wait=0.0; b.erase("path"); choose(i,b)
	for j in P.size():
		var q=P[j]; if j==i or not q.alive or q.vent>=0 or absf(q.pos.x-p.pos.x)>r or q.pos.distance_to(p.pos)>r or not sees(p.pos,q.pos): continue
		var s=p.seen.get(j); p.seen[j]=[Ship.room(q.pos),t,(s[2]+.2 if s!=null and t-s[1]<1.0 else 0.0)]
	if hs(): return
	for bd in bodies:
		if t-bd.t>.7 and bd.pos.distance_to(p.pos)<minf(r,5.0) and sees(p.pos,bd.pos):
			if p.imp and rng.randf()>.03: continue
			for j in p.seen: if t-p.seen[j][1]<3.0 and P[j].alive and P[j].pos.distance_to(bd.pos)<3.5: p.sus[j]=minf(95,p.sus[j]+26)
			if bd.pos.distance_to(p.pos)<2.4: meet(i,bd); return
			b.wait=0.0; b.erase("job"); go(b,bd.pos); return
	if p.role=="rayyes" or p.role=="crew": pass
	elif p.role=="mawwag" and p.acd<=0 and rng.randf()<.01: power(i,null)
	elif p.role=="muharrib" and p.acd<=0 and not p.fake: power(i,null)
	elif p.role=="marakbi" and p.acd<=0: for vv in Ship.vents: if vv.distance_to(p.pos)<1.5: power(i,null); break
	elif p.role=="muhandis" and p.acd<=0 and rng.randf()<.02:
		for ww in Ship.vents: if ww.distance_to(p.pos)<1.3: act(i,"vent",0); return
	elif p.role in ["sayyad","mesahharati","aragoz"] and p.acd<=0 and rng.randf()<.01: power(i,null)
	elif p.role=="munaggim" and p.acd<=0 and rng.randf()<.02:
		p.acd=35
		for bd in bodies:
			for j in P.size(): if j!=i and P[j].alive and P[j].pos.distance_to(bd.pos)<4.0: p.sus[j]=minf(60,p.sus[j]+8)
	if p.bells>0 and bellcd<=0 and b.has("saw") and P[b.saw[0]].alive and sab=="":
		if p.pos.distance_to(Ship.st["bell"][0])<1.8: act(i,"bell"); return
		if not b.has("tobell"): b.tobell=true; b.wait=0.0; b.erase("job"); go(b,Ship.st["bell"][0])
func imp_think(i,b,sense):
	var p=P[i]; if not sense: return
	if not hs() and sab=="" and sabcd<=0 and rng.randf()<.02*float(cfg.get("ai_sab",1.0)): act(i,"sab",pick(["light","light","comp","boil"]))
	if not hs() and doorlocks.size()<int(cfg.get("door_n",4)) and rng.randf()<.008*float(cfg.get("ai_sab",1.0)):
		var prey=alive(false)
		if not prey.is_empty(): act(i,"sab",["doors",Ship.room(pick(prey).pos)])
	if p.kcd>0: return
	var best=-1; var bd=14.0 if not hs() else 8.5
	for j in P.size():
		var q=P[j]; if q.imp or not q.alive or q.vent>=0 or q.hidden: continue
		var e=q.pos.distance_to(p.pos); if e>=bd: continue
		if not hs():
			if e>vis(p)*1.15: continue
			var w=0; for k in P.size(): var o=P[k]; if k!=j and not o.imp and o.alive and o.pos.distance_to(q.pos)<vis(o)*.85 and sees(o.pos,q.pos): w+=1
			if w>0 and not (w==1 and rng.randf()<.10): continue
		bd=e; best=j
	if best<0: b.erase("hunt"); return
	if not hs() and not b.has("hunt"): # think before following someone, like a person would
		b.nerve=b.get("nerve",rng.randf_range(0.0,8.0))-.2*float(cfg.get("ai_kill",1.0))
		if b.nerve>0: return
		b.erase("nerve")
	b.hunt=best; b.wait=0.0
	if target(i)>=0 and (hs() or target(i)==best):
		if blessed(target(i)): p.kcd=8.0; b.erase("hunt"); return
		hit(i,target(i)); b.erase("path"); b.erase("job"); if over or hs(): return
		if p.acd<=0 and p.role in ["dabbab","naqqal"]: power(i,null)
		for v in Ship.vents.size(): if Ship.vents[v].distance_to(p.pos)<1.3 and rng.randf()<.8: act(i,"vent",v); return
		ctx_p=p; choose(i,b); return
	b.erase("job"); go(b,P[best].pos)
