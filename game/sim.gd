class_name Sim
extends RefCounted
# Runs only on the device that hosts the match. Everything it decides is sent out through m.cast / m.tell.
var m; var P:Array; var cfg:Dictionary; var t:=0.0; var bodies:=[]; var done:=0; var total:=1; var phase:="play"; var pt:=0.0; var votes:={}; var dbl:={}; var sab:=""; var sabt:=0.0; var sabcd:=15.0; var valve:={}; var bellcd:=0.0; var locks:={}; var over:=false; var saidq:=[]; var hidet:=0.0; var barq:=0.0; var tick10:=0.0; var ctx:={}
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
		for set_ in [[["muharrib","mawwag"],true],[["rayyes","kashaf","marakbi","hakawati"],false]]:
			var rs=set_[0].duplicate(); shuffle(rs); var pool=P.filter(func(p): return p.imp==set_[1]); shuffle(pool)
			for r in rs: if not pool.is_empty() and rng.randf()*100<cfg["r_"+r]: pool.pop_back().role=r
	var keys=D.TASK.keys(); total=0
	for p in P:
		var ks=keys.duplicate(); shuffle(ks); p.tasks=[]
		for i in int(cfg.tasks): p.tasks.append([ks[i],rng.randi()%Ship.st[ks[i]].size(),false])
		if not p.imp: total+=p.tasks.size()
		p.kcd=10.0 if not hs() else 8.0; p.acd=10.0; p.bells=int(cfg.meets); p.fake=false; p.sus=[]; p.seen={}; p.sus.resize(n); p.sus.fill(0.0); p.brain={}; p.mem=0.0
	var spots=ring(); for i in n: P[i].pos=spots[i]; P[i].alive=true; P[i].vent=-1
	hidet=cfg.hide; bellcd=cfg.mcd
	m.cast("start",{"n":n,"who":P.map(func(p): return [p.name,p.color,p.hat,p.pet]),"cfg":cfg,"pos":spots})
	for i in n:
		var p=P[i]; if p.bot: continue
		m.tell(i,"role",{"me":i,"role":p.role,"imp":p.imp,"mates":range(n).filter(func(j): return P[j].imp and p.imp and j!=i) if not hs() else range(n).filter(func(j): return P[j].imp and j!=i),"tasks":p.tasks,"kcd":p.kcd})
func ring()->Array:
	var a=[]
	for i in P.size(): var g=TAU*i/P.size(); var q=Vector2(1.0+cos(g)*3.0,-3.9+sin(g)*1.75); a.append(Ship.grid.get_point_position(Ship.free_cell(q)))
	return a
func vis(p)->float: return 5.2*(cfg.visI if p.imp else cfg.visC*(.38 if sab=="light" else 1.0))
func speed(p)->float: return 3.3*cfg.speed*(1.12 if hs() and p.imp else 1.0)*(.45 if t<ctx.get("wave",0.0) and not p.imp else 1.0)
func tick(d):
	if over: return
	t+=d
	if phase!="play": meet_tick(d); return
	bellcd=maxf(0,bellcd-d); sabcd=maxf(0,sabcd-d)
	for v in locks.keys(): locks[v]-=d; if locks[v]<=0: locks.erase(v); m.cast("lock",{"v":v,"on":false})
	for p in P: if p.alive and p.vent<0: p.kcd=maxf(0,p.kcd-d)
	for p in P: p.acd=maxf(0,p.acd-d)
	if sab=="boil":
		sabt-=d; if sabt<=0: end(true,"الغلاية انفجرت"); return
	if hs():
		hidet-=d; if hidet<=0: end(false,"الوقت خلص والطاقم فضل مستخبي"); return
	tick10+=d
	var sense=tick10>=.2; if sense: tick10=0
	for i in P.size():
		if P[i].bot: bot(i,d,sense)
		if over or phase!="play": return
func act(i:int,what:String,a=null):
	if over: return
	var p=P[i]
	match what:
		"task":
			if phase=="play" and not p.imp:
				for q in p.tasks: if q[0]==a and not q[2]: q[2]=true; done+=1; if hs(): hidet-=2.0
				m.cast("bar",{"v":float(done)/total}); if hs(): m.cast("clock",{"t":hidet})
				if done>=total and not hs(): end(false,"الطاقم خلّص كل المهام")
		"kill":
			if phase!="play" or not p.imp or not p.alive or p.kcd>0 or p.vent>=0: return
			var j=target(i); if j<0: return
			hit(i,j)
		"report":
			if phase!="play" or not p.alive or hs(): return
			for b in bodies: if b.pos.distance_to(p.pos)<2.6: meet(i,b); return
		"bell":
			if phase!="play" or not p.alive or hs() or p.bells<=0 or bellcd>0 or sab=="boil": return
			if p.pos.distance_to(Ship.st["bell"][0])>2.2: return
			p.bells-=1; meet(i,null)
		"sab": if phase=="play" and p.imp and not hs() and sab=="" and sabcd<=0: sabotage(a)
		"fix": fix(a)
		"vent":
			if phase!="play" or not p.imp or not p.alive or hs(): return
			if p.vent>=0:
				if a==-1: p.vent=-1; m.cast("vent",{"i":i,"v":-1,"p":p.pos}); return
				if locks.has(a): m.tell(i,"toast",{"t":"الممر ده مقفول"}); return
				p.vent=a; p.pos=Ship.vents[a]; m.cast("vent",{"i":i,"v":a,"p":p.pos}); return
			for v in Ship.vents.size():
				if Ship.vents[v].distance_to(p.pos)<1.3:
					if locks.has(v): m.tell(i,"toast",{"t":"الممر ده مقفول"}); return
					p.vent=v; p.pos=Ship.vents[v]; m.cast("vent",{"i":i,"v":v,"p":p.pos})
					for w in P: if w.bot and w.alive and not w.imp and w.pos.distance_to(p.pos)<vis(w)*.8 and Ship.sees(w.pos,p.pos): w.sus[i]=100.0; w.brain["saw"]=[i,"vent"]
					return
		"power": power(i,a)
		"vote":
			if phase=="vote" and p.alive and not votes.has(i):
				votes[i]=a; m.cast("voted",{"i":i})
				if votes.size()>=alive().size(): pt=minf(pt,.8)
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
		"hakawati":
			if p.alive or a==null or not P[a[0]].alive: return
			p.acd=30; m.tell(i,"toast",{"t":"الكلمة وصلت"}); m.tell(a[0],"whisper",{"t":D.WORDS[a[1]]})
	m.tell(i,"acd",{"t":p.acd})
func reach()->float: return [1.1,1.5,2.0][int(cfg.kdist)]
func target(i)->int:
	var b=-1; var bd=reach()
	for j in P.size():
		var q=P[j]; if q.alive and not q.imp and q.vent<0:
			var e=q.pos.distance_to(P[i].pos); if e<bd and Ship.sees(P[i].pos,q.pos): bd=e; b=j
	return b
func hit(i,j):
	var p=P[i]; var q=P[j]; q.alive=false; p.kcd=cfg.kcd if not hs() else 2.5; var clue=[]
	if not hs() and rng.randf()*100<cfg.clue:
		var o=range(P.size()).filter(func(k): return k!=i and k!=j and P[k].alive and not P[k].imp); shuffle(o)
		if p.fake and o.size()>1: clue=[o[0],o[1]]
		elif not o.is_empty(): clue=[i,o[0]]
		shuffle(clue)
	p.fake=false
	var b={"who":j,"pos":q.pos,"clue":clue,"t":t}
	if not hs(): bodies.append(b)
	p.pos=q.pos+(p.pos-q.pos)*.35; m.cast("out",{"i":j,"p":q.pos,"body":not hs()}); m.tell(j,"caught",{"by":i}); m.tell(i,"kcd",{"t":p.kcd,"p":p.pos})
	for w in P: if w.bot and w.alive and not w.imp and w.pos.distance_to(q.pos)<vis(w) and Ship.sees(w.pos,q.pos): w.sus[i]=100.0; w.brain["saw"]=[i,"kill"]
	check()
func check():
	if over: return
	var a=alive(true).size(); var c=alive(false).size()
	if a==0: end(false,"مفيش خاين فاضل على المركب")
	elif hs(): if c==0: end(true,"الخاين لقى الكل")
	elif a>=c: end(true,"الخاينين بقوا قد الطاقم")
func end(imp:bool,why:String): over=true; m.cast("over",{"imp":imp,"why":why,"imps":range(P.size()).filter(func(i): return P[i].imp),"roles":P.map(func(p): return p.role)})
func sabotage(k): sab=k; valve={}; sabt=45.0; m.cast("sab",{"k":k,"t":sabt})
func fix(k):
	if sab=="" or phase!="play": return
	if sab=="boil" and k in ["valveA","valveB"]:
		valve[k]=true; m.cast("valve",{"k":k}); if valve.size()<2: return
	elif sab=="light" and k!="fuse" or sab=="comp" and k!="compass" or sab=="boil": return
	sab=""; sabcd=28.0; m.cast("fixed",{})
# ---------------- meeting
func meet(by,b):
	phase="disc"; pt=cfg.disc+3.0; votes={}; dbl={}; ctx.body=b; ctx.by=by; ctx.where=Ship.room(b.pos) if b!=null else ""
	if sab=="boil": sab=""; sabcd=20.0; m.cast("fixed",{})
	for p in P: p.vent=-1
	if b!=null and not b.clue.is_empty():
		for w in P: if w.bot and not w.imp: for c in b.clue: w.sus[c]=minf(95,w.sus[c]+12)
	m.cast("meet",{"by":by,"body":b.who if b!=null else -1,"room":ctx.where,"clue":b.clue if b!=null else [],"t":pt,"alive":P.map(func(p): return p.alive),"bar":float(done)/total})
	bodies=[]; saidq=[]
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
	if out>=0:
		P[out].alive=false
		for w in P: if w.bot: for v in votes: if votes[v]==out and not P[out].imp and cfg.confirm==1: w.sus[v]=minf(90,w.sus[v]+6)
	phase="show"; pt=7.0
	m.cast("tally",{"votes":votes if cfg.anon==0 else {},"count":c,"out":out,"tie":tie,"imp":P[out].imp if out>=0 and cfg.confirm==1 else null,"left":alive(true).size() if cfg.confirm==1 else -1})
func say(i,a):
	# a = {"k":kind,"j":about,"t":free text}
	if not phase in ["disc","vote","show"]: return
	var tx=str(a.get("t","")).substr(0,90); var j=int(a.get("j",-1)); var n=P[j].name if j>=0 else ""
	match a.get("k",""):
		"sus": tx="أنا شاكك في %s"%n
		"ok": tx="%s بريء، أنا متأكد"%n
	m.cast("said",{"i":i,"t":tx,"ghost":not P[i].alive})
	if not P[i].alive or j<0: return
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
		if rng.randf()<.45 and not crew.is_empty(): var j=pick(crew); say(i,{"k":"sus","j":j}); return
		say(i,{"k":"","t":pick(["أنا كنت في %s ومشفتش حاجة"%D.ROOM[pick(D.ROOM.keys())],"مين كان قريب من هناك؟","أنا كنت بخلّص مهامي","محدش يستعجل في التصويت"])}); return
	if ctx.body!=null:
		for j in others:
			var s=p.seen.get(j); if s!=null and s[0]==ctx.where and t-s[1]<40 and j!=ctx.by and rng.randf()<.8: p.sus[j]+=16; say(i,{"k":"sus","j":j}); m.cast("said",{"i":i,"t":"%s كان في %s من شوية"%[P[j].name,D.ROOM[s[0]]],"ghost":false}); return
	var top=-1; for j in others: if top<0 or p.sus[j]>p.sus[top]: top=j
	if top>=0 and p.sus[top]>42 and rng.randf()<.7: say(i,{"k":"sus","j":top}); return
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
	return best if bs>(56 if not p.imp else 26) else -1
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
		for q in P: if q.imp and q.pos.distance_to(p.pos)<4.5 and Ship.sees(p.pos,q.pos): b.erase("job"); b.wait=0.0; go(b,flee(p.pos,q.pos)); b.run=true
	if b.get("wait",0.0)>0:
		b.wait-=d; if b.wait<=0: finish(i,b)
		return
	if not b.has("path") or b.k>=b.path.size():
		if b.has("job") and p.pos.distance_to(b.to)<1.2: b.wait=b.job[2]; return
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
func choose(i,b):
	var p=P[i]; b.erase("job"); b.run=false
	if sab!="" and p.alive and (not p.imp or rng.randf()<.3) and (sab=="boil" or i%3==int(t/9)%3):
		var k={"light":"fuse","comp":"compass","boil":"valveA" if i%2==0 else "valveB"}[sab]; if sab=="boil" and valve.has(k): k="valveB" if k=="valveA" else "valveA"
		b.job=["fix",k,2.6]; go(b,Ship.st[k][0]); b.fixing=sab; return
	b.erase("fixing"); var left=p.tasks.filter(func(q): return not q[2]) if not p.imp else p.tasks
	if left.is_empty() or (p.alive and rng.randf()<.30): var r=pick(Ship.rooms)[1]; go(b,r.position+r.size*Vector2(rng.randf_range(.2,.8),rng.randf_range(.25,.75))); b.job=["idle","",rng.randf_range(1.0,4.0)]; return
	left=left.duplicate(); left.sort_custom(func(x,y): return Ship.st[x[0]][x[1]].distance_to(p.pos)<Ship.st[y[0]][y[1]].distance_to(p.pos)); var q=left[0] if rng.randf()<.6 else pick(left)
	b.job=["task",q[0],rng.randf_range(12,23)]; go(b,Ship.st[q[0]][q[1]]+Vector2(rng.randf_range(-.25,.25),0))
func look(i):
	var p=P[i]; var r=vis(p); var b=p.brain
	if sab!="" and b.get("fixing","")!=sab and (sab=="boil" or rng.randf()<.03) and not b.has("run2"): if sab=="boil" and not p.imp: b.wait=0.0; b.erase("path"); choose(i,b)
	for j in P.size():
		var q=P[j]; if j==i or not q.alive or q.vent>=0 or absf(q.pos.x-p.pos.x)>r or q.pos.distance_to(p.pos)>r or not Ship.sees(p.pos,q.pos): continue
		var s=p.seen.get(j); p.seen[j]=[Ship.room(q.pos),t,(s[2]+.2 if s!=null and t-s[1]<1.0 else 0.0)]
	if hs(): return
	for bd in bodies:
		if t-bd.t>.7 and bd.pos.distance_to(p.pos)<minf(r,5.0) and Ship.sees(p.pos,bd.pos):
			if p.imp and rng.randf()>.03: continue
			for j in p.seen: if t-p.seen[j][1]<3.0 and P[j].alive and P[j].pos.distance_to(bd.pos)<3.5: p.sus[j]=minf(95,p.sus[j]+26)
			if bd.pos.distance_to(p.pos)<2.4: meet(i,bd); return
			b.wait=0.0; b.erase("job"); go(b,bd.pos); return
	if p.role=="rayyes" or p.role=="crew": pass
	elif p.role=="mawwag" and p.acd<=0 and rng.randf()<.01: power(i,null)
	elif p.role=="muharrib" and p.acd<=0 and not p.fake: power(i,null)
	elif p.role=="marakbi" and p.acd<=0: for v in Ship.vents: if v.distance_to(p.pos)<1.5: power(i,null); break
	if p.bells>0 and bellcd<=0 and b.has("saw") and P[b.saw[0]].alive and sab!="boil":
		if p.pos.distance_to(Ship.st["bell"][0])<1.8: act(i,"bell"); return
		if not b.has("tobell"): b.tobell=true; b.wait=0.0; b.erase("job"); go(b,Ship.st["bell"][0])
func imp_think(i,b,sense):
	var p=P[i]; if not sense: return
	if not hs() and sab=="" and sabcd<=0 and rng.randf()<.02: act(i,"sab",pick(["light","light","comp","boil"]))
	if p.kcd>0: return
	var best=-1; var bd=14.0 if not hs() else 30.0
	for j in P.size():
		var q=P[j]; if q.imp or not q.alive or q.vent>=0: continue
		var e=q.pos.distance_to(p.pos); if e>=bd: continue
		if not hs():
			if e>vis(p)*1.15: continue
			var w=0; for k in P.size(): var o=P[k]; if k!=j and not o.imp and o.alive and o.pos.distance_to(q.pos)<vis(o)*.85 and Ship.sees(o.pos,q.pos): w+=1
			if w>0 and not (w==1 and rng.randf()<.10): continue
		bd=e; best=j
	if best<0: b.erase("hunt"); return
	b.hunt=best; b.wait=0.0
	if target(i)>=0 and (hs() or target(i)==best):
		hit(i,target(i)); b.erase("path"); b.erase("job"); if over or hs(): return
		for v in Ship.vents.size(): if Ship.vents[v].distance_to(p.pos)<1.3 and rng.randf()<.8: act(i,"vent",v); return
		ctx_p=p; choose(i,b); return
	b.erase("job"); go(b,P[best].pos)
