extends Node
var m; var cap="/home/claude/work/shotsv2/"
func w(s):
	for i in ceili(s*(60 if m==null or m.tst!="ui" else 14)): await get_tree().process_frame
func shot(n): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(cap+n+".jpg",.9)
func run(k):
	DirAccess.make_dir_recursive_absolute(cap)
	if k=="new": fresh()
	if k=="hold": hold()
	if k=="perf": perf()
	if k=="u2": u2()
	if k=="smp": smp()
	if k=="sim": sims()
	elif k=="ui": ui()
	elif k=="host" or k=="join": lan(k)
	elif k=="ctl": ctl()
	elif k=="win": wins()
	elif k=="over": over()
	elif k=="code": codes()
	elif k=="joinui": joinui()
	elif k=="kb": kbtest()
	elif k=="k9": k9()
	elif k=="k10": k10()
class Fake:
	var cnt={}; var over=null; var force_imp=-1; var log=[]; var tells=[]
	func cast(n,d): cnt[n]=cnt.get(n,0)+1; log.append([n,d]); if n=="over": over=d
	func tell(i,w,d): tells.append([i,w,d])
var NS:=120
func sims():
	Ship.load_layout(); var tot={"imp":0,"crew":0}; var ev={}; var why={}; var by={}; var bad=0; var tm=[]; var us=0; var ticks=0
	for s in NS:
		var c=D.defaults(); c.count=[6,8,10,13,15][s%5]; c.imps=1 if c.count<9 else 2+int(c.count>12); c.mode=1 if s%8==7 else 0; var P=[]
		for i in c.count: var p=Pl.new(); p.name=str(i); p.color=i; P.append(p)
		var f=Fake.new(); var S=Sim.new(f,P,c,s+1); S.begin(); var d=1.0/30; var stuck=0
		while not S.over and S.t<1500:
			var a=Time.get_ticks_usec(); S.tick(d)
			if S.phase=="play" and not S.over:
				for b in P: if b.vent<0: b.vel=b.dir*S.speed(b); b.pos=Ship.move(b.pos,b.pos+b.vel*d) if b.alive else b.pos+b.vel*d
			us+=Time.get_ticks_usec()-a; ticks+=1
			if not is_finite(P[0].pos.x): bad+=1; break
		if not S.over: bad+=1; print("NOEND ",s," mode ",c.mode," t ",S.t," phase ",S.phase," done ",S.done,"/",S.total)
		else: tot["imp" if f.over.imp else "crew"]+=1; why[f.over.why]=why.get(f.over.why,0)+1; var kk="%d/%d/%d"%[c.mode,c.count,c.imps]; by[kk]=by.get(kk,[0,0]); by[kk][int(f.over.imp)]+=1; tm.append(int(S.t))
		for e in f.cnt: ev[e]=ev.get(e,0)+f.cnt[e]
	print("SIM wins ",tot," bad ",bad," why ",why); print("SIM by mode/count/imps [crew,imp] ",by); print("SIM events ",ev); print("SIM lengths ",tm); print("SIM us/tick ",us/maxi(1,ticks)); get_tree().quit()
func reach():
	for a in Ship.st:
		for q in Ship.st[a]: var p=Ship.path(Vector2(4.5,-5.2),q); if p.size()<2 or p[-1].distance_to(q)>.9: print("UNREACH ",a,q," ",p.size())
	for v in Ship.vents.size(): var p=Ship.path(Vector2(4.5,-5.2),Ship.vents[v]); if p.size()<2 or p[-1].distance_to(Ship.vents[v])>.9: print("UNREACH vent ",v)
func ui():
	reach(); await w(.5); await shot("01_menu"); m.wardrobe(); await w(.3); await shot("02_wardrobe"); m.lobby(true); await w(.3); await shot("03_lobby"); m.howto(); await w(.3); await shot("04_howto")
	m.cfg=D.defaults(); m.cfg.count=10; m.force_imp=0; m.lob=[]; m.start_match(); await w(1.0); await shot("05_role"); await w(2.8); m.kcd=0; m.P[0].kcd=0; m.P[1].pos=m.P[0].pos+Vector2(.7,.3); await w(.1); await shot("06_imp")
	m.sim.act(0,"sab",["doors","kitchen"])
	for q in [["saloon",Vector2(4.5,-4.6)],["engine",Vector2(-20,-5)],["kitchen",Vector2(-9,-6.5)],["captain",Vector2(16,-6)],["deck",Vector2(24,2)],["store",Vector2(-21,5)],["workshop",Vector2(-11,0.8)],["charts",Vector2(2.5,1.8)],["helmroom",Vector2(16.5,0.6)],["cabins",Vector2(-9.5,7)],["lamps",Vector2(1.5,7.5)],["nets",Vector2(12.5,7.5)],["door_saloon",Vector2(4.5,-0.6)],["door_locked",Vector2(-9,-1.6)]]:
		m.P[0].pos=q[1]; await w(.3); await shot("07_"+q[0])
	m.open_cams(); await w(.6); await shot("08b_cams_p1"); print("CAMS page1 cells ",m.cams.find_child("camsgrid",true,false).get_child_count()," info ",m.cams.find_child("camsinfo",true,false).text); m.cams_page=1; m.build_cams(); await w(.6); await shot("08c_cams_p2"); print("CAMS page2 cells ",m.cams.find_child("camsgrid",true,false).get_child_count()," info ",m.cams.find_child("camsinfo",true,false).text); m.cams_page=2; m.build_cams(); await w(.6); await shot("08d_cams_p3"); print("CAMS page3 cells ",m.cams.find_child("camsgrid",true,false).get_child_count()," info ",m.cams.find_child("camsinfo",true,false).text); m.close_cams(); m.chart.show(); await w(.2); await shot("08_map"); m.chart.hide()
	for k in ["fish"]: m.open_task(k); await w(.2); await shot("09_"+k)
	m.close_task(); m.sim.hit(0,1) if m.P[1].alive else null; m.P[0].pos=m.view.sacks[-1].pos+Vector2(.9,.3) if m.view.sacks.size() else m.P[0].pos; await w(.3); await shot("10_sack"); m.ask("report"); await w(.3); m.sim.pt=2.0; m.meeting.t=2; for z in 120: await get_tree().process_frame
	await shot("11_meeting"); m.meeting.pick(3); await shot("12_vote"); m.sim.pt=.1; await w(.6); await shot("13_tally"); await w(.9); await shot("13b_eject"); await w(1.2); await shot("13c_eject_splash"); print("EJECT out check done"); m.sim.end(false,"الطاقم خلّص كل المهام"); await w(.8); await shot("14_over_crew"); m.finish({"imp":true,"why":"الخاينين بقوا قد الطاقم","imps":[0],"roles":m.P.map(func(q): return q.role)}); await w(.8); await shot("15_over_imp"); print("UI ok"); get_tree().quit()
func tap(p,on,i=0): var e=InputEventScreenTouch.new(); e.index=i; e.position=p; e.pressed=on; m.pad._input(e)
func dr(p,i=0): var e=InputEventScreenDrag.new(); e.index=i; e.position=p; m.pad._input(e)
func ctl():
	m.cfg=D.defaults(); m.force_imp=-2; m.lob=[]; m.start_match(); await w(3.6); var p=m.P[0]; var a=p.pos; tap(Vector2(200,520),true); dr(Vector2(300,520)); await get_tree().process_frame; await get_tree().process_frame; print("CTL first frames moved ",(p.pos-a).length()," speed ",p.vel.length()); await w(1); print("CTL walk ",a," -> ",p.pos); tap(Vector2(300,520),false); await get_tree().process_frame; await get_tree().process_frame; print("CTL stop ",p.vel.length())
	for t in m.tasks:
		if t[0] in D.TASK: p.pos=Ship.st[t[0]][t[1]]; await w(.1); m.press("use"); print("CTL task ",t[0]," opened ",m.task!=null and m.task.kind==t[0]); m.task.win(); await w(.9); print("   done ",t[2]," bar ",m.bar)
	print("CTL draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); get_tree().quit()
func lan(k):
	m.nm="صاحب الغرفة" if k=="host" else "ضيف"; m.cfg=D.defaults(); m.cfg.count=6
	if k=="host":
		m.host()
		for i in 60:
			await w(.25)
			if m.lob.size()>1: break
		print("HOST lobby ",m.lob.size()); await w(.6); m.start_match(); await w(6); print("HOST pos guest ",m.P[1].pos," peer ",m.P[1].peer); m.sim.act(0,"bell"); m.P[0].pos=Ship.st["bell"][0]; m.sim.bellcd=0; m.ask("bell"); await w(3); print("HOST phase ",m.sim.phase); await w(5); print("HOST votes "); m.sim.pt=.05; await w(1.5); print("HOST voting votes ",m.sim.votes," phase ",m.sim.phase); await w(6); get_tree().quit()
	else:
		m.finder()
		for i in 40:
			await w(.25)
			if not m.found.is_empty(): break
		print("JOIN found ",m.found); m.join(m.found.keys()[0] if not m.found.is_empty() else "127.0.0.1")
		for i in 80:
			await w(.25)
			if m.mode=="play": break
		await w(3.2); print("JOIN players ",m.P.size()," me ",m.me," role ",m.role," tasks ",m.tasks.size()); var a=m.P[m.me].pos; tap(Vector2(200,520),true); dr(Vector2(200,420)); await w(1); tap(Vector2(200,420),false); print("JOIN moved ",a," -> ",m.P[m.me].pos," host at ",m.P[0].pos)
		for i in 60:
			await w(.2)
			if m.meeting!=null: break
		print("JOIN meeting ",m.meeting!=null); m.ask("say",{"k":"","t":"أهلا"})
		for i in 60:
			await w(.2)
			if m.meeting and m.meeting.phase=="vote": break
		m.meeting.vote(-1); print("JOIN phase ",m.meeting.phase," lines ",m.meeting.chat.get_child_count()); await w(2); get_tree().quit()

func wins():
	Ship.load_layout()
	var cases=[[1,1,true],[2,2,true],[3,3,true],[1,0,true],[1,2,false],[2,3,false],[0,3,false]]
	for cs in cases:
		var c=D.defaults(); c.mode=0; var P=[]
		for i in cs[0]+cs[1]:
			var p=Pl.new(); p.name=str(i); p.color=i%15; p.imp=i<cs[0]; p.alive=true; p.role="imp" if p.imp else "crew"; P.append(p)
		# a dead crew and a dead impostor must not count
		var dc=Pl.new(); dc.name="deadcrew"; dc.imp=false; dc.alive=false; P.append(dc)
		var di=Pl.new(); di.name="deadimp"; di.imp=true; di.alive=false; P.append(di)
		var f=Fake.new(); var S=Sim.new(f,P,c,7); S.check()
		var got=S.over and f.over!=null and f.over.imp
		print("WIN case ",cs[0],"v",cs[1]," over=",S.over," imp_won=",got," expect_imp=",cs[2]," ",("OK" if got==cs[2] and (S.over==cs[2] or cs[0]==0) else "FAIL"))
	# Hazem's case: 1 impostor vs 1 crew, impostor kills the last crew -> wins
	var c2=D.defaults(); c2.mode=0; var P2=[]
	for i in 2:
		var p=Pl.new(); p.name=str(i); p.color=i; p.imp=i==0; p.alive=true; p.role="imp" if i==0 else "crew"; p.pos=Vector2(i,0); P2.append(p)
	var f2=Fake.new(); var S2=Sim.new(f2,P2,c2,3); S2.hit(0,1)
	print("WIN kill-last 1v1->1v0 over=",S2.over," imp_won=",f2.over.imp if f2.over else null," why=",f2.over.why if f2.over else "")
	# tick safety net: parity appearing by any path ends on next tick
	var c3=D.defaults(); c3.mode=0; var P3=[]
	for i in 4:
		var p=Pl.new(); p.name=str(i); p.color=i; p.imp=i<2; p.alive=true; p.role="imp" if i<2 else "crew"; p.pos=Vector2(i,0); p.bot=true; P3.append(p)
	var f3=Fake.new(); var S3=Sim.new(f3,P3,c3,5); S3.total=99; S3.tick(.033)
	print("WIN tick 2v2 over=",S3.over," imp_won=",f3.over.imp if f3.over else null)
	get_tree().quit()

func over():
	m.cfg=D.defaults(); m.cfg.count=10; m.force_imp=0; m.lob=[]; m.start_match(); await w(1.2)
	m.sim.end(false,"الطاقم خلّص كل المهام"); print("SOUND imm lose-outcome win=",m.snd.win.playing," lose=",m.snd.lose.playing); await w(.9); await shot("14_over_crew")
	print("SOUND lose-outcome win_playing=",m.snd.win.playing," lose_playing=",m.snd.lose.playing," lose_len=",m.snd.lose.stream.get_length())
	m.snd.lose.stop()
	m.finish({"imp":true,"why":"الخاينين بقوا قد الطاقم","imps":[0],"roles":m.P.map(func(q): return q.role)}); print("SOUND imm win-outcome win=",m.snd.win.playing," lose=",m.snd.lose.playing); await w(.9); await shot("15_over_imp")
	print("SOUND win-outcome win_playing=",m.snd.win.playing," lose_playing=",m.snd.lose.playing," win_len=",m.snd.win.stream.get_length())
	print("OVER ok"); get_tree().quit()

func codes():
	var cases=[["192.168.1.37","192.168.1.50"],["192.168.0.200","192.168.0.3"],["192.168.100.254","192.168.100.9"],["10.0.0.5","10.0.0.9"],["10.1.2.3","10.1.9.9"],["172.16.5.9","172.16.5.20"],["172.20.10.3","172.20.10.1"],["172.31.255.2","172.31.0.7"]]
	var bad=0
	for cs in cases:
		var code=D.code_for(cs[0])
		var cands=D.candidates(code,[cs[1]])
		var ok=code.length()==5 and cands.size()>0 and cands[0]==cs[0]
		if not ok: bad+=1
		print("CODE ",cs[0]," -> ",code," own ",cs[1]," first ",cands[0] if cands.size() else "NONE"," ",("OK" if ok else "FAIL"))
	# joiner with no own address still gets common prefixes incl 192.168
	var c2=D.candidates(D.code_for("192.168.1.37"),[])
	print("CODE no-own candidates ",c2," ",("OK" if "192.168.1.37" in c2 else "FAIL"))
	if not ("192.168.1.37" in c2): bad+=1
	# invalid codes rejected
	for bad_code in ["1234","123456","abcde","00000","00255","65535"]:
		var cc=D.candidates(bad_code,["192.168.1.50"])
		print("CODE invalid ",bad_code," -> ",cc)
	print("CODE bad=",bad)
	get_tree().quit()
func joinui():
	await w(.5)
	m.finder(); await w(.4); await shot("20_finder")
	for dgt in ["0","1","2","9","9"]: m.press_digit(dgt)
	# last digit would auto-join; remove and screenshot keypad state instead
	m.code_text="0129"; m.show_code(); await w(.3); await shot("21_keypad")
	print("JOINUI code_text=",m.code_text," label=",m.code_lab.text)
	m.fake_ips=["192.168.1.37"]; m.host(); await w(.6); await shot("22_host_lobby")
	print("JOINUI host ips=",m.ips()," code=",D.code_for(m.ips()[0]) if m.ips().size() else "none")
	m.cfg=D.defaults(); m.cfg.count=10; m.force_imp=0; m.lob=[]; m.start_match(); await w(1.0)
	m.sim.end(false,"الطاقم خلّص كل المهام"); print("SOUND imm lose-outcome win=",m.snd.win.playing," lose=",m.snd.lose.playing); await w(.9); await shot("23_over_crew")
	m.finish({"imp":true,"why":"الخاينين بقوا قد الطاقم","imps":[0],"roles":m.P.map(func(q): return q.role)}); await w(.9); await shot("24_over_imp")
	# single impostor loses, many winners: loser must be visible on the left
	m.finish({"imp":false,"why":"طردتوا الخاين","imps":[0],"roles":m.P.map(func(q): return q.role)}); await w(.9); await shot("25_over_lone_loser")
	print("JOINUI ok"); get_tree().quit()

func find_edit(n)->LineEdit:
	if n is LineEdit: return n
	for c in n.get_children():
		var r=find_edit(c)
		if r: return r
	return null
func kbtest():
	await w(.5)
	m.wardrobe(); await w(.3)
	var e=find_edit(m.scr); e.text=""; e.caret_column=0; e.grab_focus(); await w(.3)
	for ch in "حازم": KB.inst.insert(ch)
	KB.inst.insert(" ")
	KB.inst.lang="en"; KB.inst.rebuild(); await w(.2)
	for ch in "Hazem7": KB.inst.insert(ch)
	KB.inst.backspace(); KB.inst.insert("7")
	print("KB name text=",e.text," nm=",m.nm," kb_visible=",KB.inst.visible)
	await shot("30_kb_name_en")
	KB.inst.lang="ar"; KB.inst.rebuild(); await w(.2); await shot("31_kb_name_ar")
	KB.inst.enter(); await w(.2); print("KB after enter visible=",KB.inst.visible," nm=",m.nm)
	m.finder(); await w(.3)
	var ip=find_edit(m.scr); ip.grab_focus(); await w(.3)
	for ch in "192.168.1.5": KB.inst.insert(ch)
	print("KB ip text=",ip.text," lang=",KB.inst.lang)
	await shot("32_kb_finder_ip")
	KB.hide_kb(); await w(.2)
	m.cfg=D.defaults(); m.cfg.count=10; m.force_imp=0; m.lob=[]; m.start_match(); await w(1.0)
	m.kcd=0; m.P[0].kcd=0; m.P[1].pos=m.P[0].pos+Vector2(.7,.3); await w(.1)
	m.close_task(); m.sim.hit(0,1) if m.P[1].alive else null; m.P[0].pos=m.view.sacks[-1].pos+Vector2(.9,.3) if m.view.sacks.size() else m.P[0].pos; await w(.3); m.ask("report"); await w(.5)
	print("KB meeting=",m.meeting!=null)
	m.meeting.chatpanel.show(); await w(.3); await shot("33_meeting_quick")
	var ce=find_edit(m.meeting.chatpanel); ce.grab_focus(); await w(.3)
	for ch in "أنا كنت عند الشراع": KB.inst.insert(ch)
	print("KB chat text=",ce.text," panel_bottom=",m.meeting.chatpanel.anchor_bottom)
	await shot("34_kb_chat_ar")
	KB.inst.lang="en"; KB.inst.caps=true; KB.inst.rebuild(); await w(.2)
	KB.inst.insert(" OK!")
	print("KB chat mixed=",ce.text)
	await shot("35_kb_chat_en")
	var before=m.meeting.chat.get_child_count()
	KB.inst.enter(); await w(.4)
	print("KB chat after send text='",ce.text,"' kb_visible=",KB.inst.visible," lines ",before,"->",m.meeting.chat.get_child_count())
	KB.hide_kb(); await w(.3)
	print("KB panel restored bottom=",m.meeting.chatpanel.anchor_bottom)
	await shot("36_meeting_restored")
	print("KB ok"); get_tree().quit()

func k9():
	Ship.load_layout()
	print("K9 doors=",Ship.doors.size()," vents=",Ship.vents.size()," hides=",Ship.hides.size()," rooms=",Ship.rooms.size())
	for d in Ship.doors: print("K9 door ",d.room," ",d.pos," horiz=",d.horiz)
	# keyboard rows exactly iPad order
	print("K9 kb ar=",KB.AR_ROWS)
	print("K9 kb en=",KB.EN_ROWS)
	# reachability: every station spot, vent, hide from hall centre
	var bad=0
	for a in Ship.st:
		for q in Ship.st[a]:
			var pp=Ship.path(Vector2(0,0),q)
			if pp.size()<2 or pp[-1].distance_to(q)>.9: bad+=1; print("K9 UNREACH station ",a,q)
	for v in Ship.vents.size():
		var pp=Ship.path(Vector2(0,0),Ship.vents[v])
		if pp.size()<2 or pp[-1].distance_to(Ship.vents[v])>.9: bad+=1; print("K9 UNREACH vent ",v)
	for hpos in Ship.hides:
		var pp=Ship.path(Vector2(0,0),hpos)
		if pp.size()<2 or pp[-1].distance_to(hpos)>1.3: bad+=1; print("K9 UNREACH hide ",hpos)
	print("K9 reach bad=",bad)
	# logic: viper dissolve only killer, bell rule, door lock, vent travel, hide
	var c=D.defaults(); c.count=8; c.imps=1; c.mode=0
	var P=[]
	for i in 8: var p=Pl.new(); p.name=str(i); p.color=i; P.append(p)
	var f=Fake.new(); var S=Sim.new(f,P,c,11); S.begin()
	var imp_i=-1; for i in 8: if P[i].imp: imp_i=i
	P[imp_i].role="naqqal"
	var crew=range(8).filter(func(i): return not P[i].imp)
	P[imp_i].pos=P[crew[0]].pos+Vector2(.5,0); P[imp_i].kcd=0; S.hit(imp_i,crew[0])
	print("K9 viper bodies=",S.bodies.size()," decay=",S.bodies[0].decay if S.bodies.size() else -1)
	f.log.clear(); f.tells.clear(); S.t+=6.0; S.tick(.033)
	var diss=f.log.filter(func(e): return e[0]=="dissolve")
	var toasts=f.tells.filter(func(e): return e[1]=="toast")
	print("K9 dissolve events=",diss," toasts_to=",toasts.map(func(e): return e[0])," imp=",imp_i," bodies_left=",S.bodies.size())
	# bell blocked during sabotage, allowed after fix, report works during sabotage
	var b=crew[1]; P[b].pos=Ship.st["bell"][0]; S.bellcd=0; P[b].bells=2
	S.sabotage("light"); S.act(b,"bell")
	print("K9 bell during sab phase=",S.phase," bells_left=",P[b].bells)
	S.fix("fuse"); S.act(b,"bell")
	print("K9 bell after fix phase=",S.phase)
	S.phase="play"; S.sabotage("comp")
	P[crew[2]].pos=P[crew[3]].pos+Vector2(.5,0); P[imp_i].pos=P[crew[3]].pos+Vector2(.4,0); P[imp_i].kcd=0; S.hit(imp_i,crew[3])
	S.act(crew[2],"report")
	print("K9 report during sab phase=",S.phase)
	S.phase="play"; S.sab=""
	# door sabotage locks collision + path, then expires
	var rm="kitchen"; S.act(imp_i,"sab",["doors",rm])
	print("K9 doorlock=",S.doorlock," locked_rooms=",Ship.locked_rooms.keys())
	var kd=Ship.doors.filter(func(d): return d.room==rm)
	print("K9 kitchen doors=",kd.size())
	if kd.size():
		var d0=kd[0]; var perp=Vector2(0,1) if d0.horiz else Vector2(1,0)
		var after=Ship.move(d0.pos-perp*1.2,d0.pos+perp*1.2)
		print("K9 locked door blocks crossing=",after.distance_to(d0.pos+perp*1.2)>1.0," after=",after)
	S.doorlockt=.01; S.tick(.05)
	print("K9 doorlock expired=",S.doorlock," locked=",Ship.locked_rooms.size())
	# vent travel within network
	P[imp_i].pos=Ship.vents[0]; S.act(imp_i,"vent",0)
	var v_before=P[imp_i].vent; S.act(imp_i,"vent",10)
	print("K9 vent travel ",v_before," -> ",P[imp_i].vent," pos_ok=",P[imp_i].pos==Ship.vents[10])
	S.act(imp_i,"vent",-1)
	# hide n seek hiding
	var c2=D.defaults(); c2.count=6; c2.mode=1
	var P2=[]
	for i in 6: var p=Pl.new(); p.name=str(i); p.color=i; P2.append(p)
	var f2=Fake.new(); var S2=Sim.new(f2,P2,c2,4); S2.begin()
	var hunter=-1; for i in 6: if P2[i].imp: hunter=i
	var prey=range(6).filter(func(i): return not P2[i].imp)[0]
	P2[prey].pos=Ship.hides[0]+Vector2(.5,0); S2.act(prey,"hide")
	P2[hunter].pos=P2[prey].pos+Vector2(.5,0); P2[hunter].kcd=0
	print("K9 hide on=",P2[prey].hidden," hunter_target=",S2.target(hunter))
	S2.act(prey,"hide")
	print("K9 hide off=",P2[prey].hidden," hunter_target_now=",S2.target(hunter))
	print("K9 ok"); get_tree().quit()

func k10():
	Ship.load_layout()
	print("K10 rooms=",Ship.rooms.size()," doors=",Ship.doors.size()," vents=",Ship.vents.size()," hides=",Ship.hides.size()," tasks_pool=",D.TASK.size()," walls=",Ship.walls.size())
	for rm in Ship.rooms:
		var nd=Ship.doors.filter(func(d): return d.room==rm[0]).size()
		print("K10 room ",rm[0]," doors=",nd," centre_room=",Ship.room(rm[3]))
	# reachability from saloon spawn: stations, vents, hides, room centres
	var bad=0
	for a in Ship.st:
		for q in Ship.st[a]:
			var pp=Ship.path(Vector2(4.5,-5.2),q)
			if pp.size()<2 or pp[-1].distance_to(q)>.9: bad+=1; print("K10 UNREACH station ",a,q)
	for v in Ship.vents.size():
		var pp=Ship.path(Vector2(4.5,-5.2),Ship.vents[v])
		if pp.size()<2 or pp[-1].distance_to(Ship.vents[v])>.9: bad+=1; print("K10 UNREACH vent ",v)
	for hpos in Ship.hides:
		var pp=Ship.path(Vector2(4.5,-5.2),hpos)
		if pp.size()<2 or pp[-1].distance_to(hpos)>1.3: bad+=1; print("K10 UNREACH hide ",hpos)
	for rm in Ship.rooms:
		var pp=Ship.path(Vector2(4.5,-5.2),rm[3])
		if pp.size()<2: bad+=1; print("K10 UNREACH room ",rm[0])
	print("K10 reach bad=",bad)
	# every task has a station + mechanic
	for k in D.TASK:
		if not Ship.st.has(k): print("K10 task without station ",k)
	# door lock from map path (sim sab doors) blocks + state, expires
	var c=D.defaults(); c.count=8; c.imps=1; c.mode=0
	var P=[]
	for i in 8: var p=Pl.new(); p.name=str(i); p.color=i; P.append(p)
	var f=Fake.new(); var S=Sim.new(f,P,c,11); S.begin()
	var imp_i=-1; for i in 8: if P[i].imp: imp_i=i
	var crew=range(8).filter(func(i): return not P[i].imp)
	S.act(imp_i,"sab",["doors","kitchen"])
	print("K10 doorlock=",S.doorlock," locked=",Ship.locked_rooms.keys())
	var kd=Ship.doors.filter(func(d): return d.room=="kitchen")
	var d0=kd[0]; var perp=Vector2(-d0.dir.y,d0.dir.x)
	var after=Ship.move(d0.pos-perp*1.4,d0.pos+perp*1.4)
	print("K10 locked door blocks=",after.distance_to(d0.pos+perp*1.4)>1.0)
	print("K10 sees through locked door=",Ship.sees(d0.pos-perp*2,d0.pos+perp*2))
	S.doorlockt=.01; S.tick(.05)
	print("K10 doorlock expired=",S.doorlock," locked=",Ship.locked_rooms.size()," sees open door=",Ship.sees(d0.pos-perp*2,d0.pos+perp*2))
	# hiding only in hide n seek: sim rejects in normal mode
	P[crew[0]].pos=Ship.hides[0]+Vector2(.4,0); S.act(crew[0],"hide")
	print("K10 hide in normal mode hidden=",P[crew[0]].hidden)
	var c2=D.defaults(); c2.count=6; c2.mode=1
	var P2=[]
	for i in 6: var p=Pl.new(); p.name=str(i); p.color=i; P2.append(p)
	var f2=Fake.new(); var S2=Sim.new(f2,P2,c2,4); S2.begin()
	var prey=range(6).filter(func(i): return not P2[i].imp)[0]
	P2[prey].pos=Ship.hides[0]+Vector2(.4,0); S2.act(prey,"hide")
	print("K10 hide in HnS hidden=",P2[prey].hidden)
	# viper + bell rules still hold
	P[imp_i].role="naqqal"; P[imp_i].pos=P[crew[0]].pos+Vector2(.5,0); P[imp_i].kcd=0; S.hit(imp_i,crew[0])
	f.log.clear(); f.tells.clear(); S.t+=6.0; S.tick(.033)
	print("K10 viper toasts_to=",f.tells.filter(func(e): return e[1]=="toast").map(func(e): return e[0])," imp=",imp_i)
	var b=crew[1]; P[b].pos=Ship.st["bell"][0]; S.bellcd=0; P[b].bells=2
	S.sabotage("light"); S.act(b,"bell")
	print("K10 bell during sab phase=",S.phase)
	S.fix("fuse"); S.act(b,"bell")
	print("K10 bell after fix phase=",S.phase)
	print("K10 ok"); get_tree().quit()

func smp():
	m.cfg=D.defaults(); m.cfg.count=8; m.force_imp=-2; m.lob=[]; m.start_match(); m.sim.over=true; var P=m.P; for p in P: p.bot=false
	await w(3.8)
	for p in P: p.bot=false; p.vel=Vector2.ZERO; p.pos=Vector2(60,60)
	for q in [["kitchen",Vector2(-8.6,-6.4),[Vector2(-10.2,-6.2),Vector2(-6.6,-5.2),Vector2(-9.6,-7.9)]],["saloon",Vector2(3.4,-5.6),[Vector2(5.6,-6.9),Vector2(1.6,-7.6),Vector2(6.6,-3.9),Vector2(.3,-6.4)]],["door",Vector2(4.5,-3.1),[Vector2(2.6,-4.6),Vector2(6.8,-.8)]],["hall",Vector2(-6.2,-1.4),[Vector2(-8.6,-.9),Vector2(-3.6,-1.2),Vector2(-9.0,-4.4)]]]:
		P[0].pos=q[1]
		for i in range(1,P.size()): P[i].pos=q[2][i-1] if i<=q[2].size() else Vector2(60,60); P[i].face=[.6,-.8,2.4,-.2][(i-1)%4]
		await w(.6); await shot(q[0])
	Ship.set_room_lock("saloon",true); P[0].pos=Vector2(4.2,-.6); clr(P)
	await w(.9); await shot("locked"); print("SMP draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," k ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000); get_tree().quit()
func clr(P):
	for i in range(1,P.size()): P[i].pos=Vector2(60,60)

func fresh():
	m.cfg=D.defaults(); m.cfg.count=8; m.force_imp=-2; m.lob=[]; m.start_match(); m.sim.sabcd=999; m.sim.doorcd=999; await w(3.6); var S=m.sim; var p=m.P[0]; for b in m.P: b.bot=false
	S.sabcd=999; p.role="muhandis"; m.role="muhandis"; p.pos=Ship.vents[0]; await w(.1); m.ask("vent",0); print("NEW engineer in ",p.vent>=0); m.ask("vent",3); print("NEW other network refused ",p.vent==0); m.ask("vent",1); print("NEW moved ",p.vent); m.ask("vent",-1); await w(.1); print("NEW out ",p.vent," cooldown ",snappedf(p.acd,1)," client ",snappedf(m.acd,1)); m.ask("vent",0); print("NEW blocked while waiting ",p.vent<0)
	for r in ["munaggim","qassas","sayyad","mesahharati","gidd"]:
		p.role=r; m.role=r; p.acd=0; p.alive=r!="gidd"; m.ask("power",3 if r=="munaggim" else null); print("NEW ",r," used ",p.acd>0); await w(.1)
	p.alive=true; p.imp=true
	for r in ["aragoz","dabbab"]: p.role=r; m.role=r; p.acd=0; m.ask("power"); print("NEW ",r," used ",p.acd>0)
	print("NEW masks ",m.P.filter(func(x): return x.disguise>=0).size()); var j=1; while m.P[j].imp: j+=1
	S.bless=[]; S.bodies.append({"who":j,"pos":p.pos+Vector2(.5,0),"clue":[],"t":S.t}); m.P[j].alive=false; m.view.sacks.append({"who":j,"pos":p.pos,"see":false}); p.role="naqqal"; m.role=p.role; p.acd=0; var a=S.bodies[-1].pos; m.ask("power"); print("NEW sack moved ",snappedf(a.distance_to(S.bodies[-1].pos),.1)); p.imp=false; p.role="sheikh"; m.role="sheikh"
	for k in ["task","chart","popup","cams"]:
		S.phase="play"; if m.meeting and is_instance_valid(m.meeting): m.meeting.queue_free(); m.meeting=null; await w(.1)
		if k=="task": m.open_task("knot")
		elif k=="chart": m.chart.show()
		elif k=="popup": m.cup_menu()
		else: p.pos=Ship.st["cams"][0]; m.open_cams(); await w(.3); print("NEW led ",m.view.watched)
		S.meet(1,null); await w(.1); print("NEW meeting over ",k,": task ",m.task==null," chart ",not m.chart.visible," pops ",get_tree().get_nodes_in_group("popup").is_empty()," cams ",m.cams==null," 3d ",not get_viewport().disable_3d," meeting ",m.meeting!=null)
	m.ask("delay"); S.phase="vote"; for b in m.P: if b.alive: S.votes[m.P.find(b)]=2
	S.tally(); await w(.1); print("NEW delay kept ",m.P[2].alive," text ",m.meeting.hl.text," unread ",m.meeting.unread); S.pt=0; await w(.3); p.pos=Ship.st["bell"][0]; S.bellcd=0; m.bellcd=0; p.bells=1; m.bells=1; await w(.1); m.press("use"); await w(.2); print("NEW bell ",S.phase); get_tree().quit()

func u2():
	await w(.5); await shot("01_menu"); m.wardrobe(); await w(.3); await shot("02_wardrobe"); m.lobby(true); await w(.2); await shot("03_lobby"); m.howto(); await w(.2); await shot("04_howto"); m.roles(); await w(.2); await shot("04_roles")
	m.cfg=D.defaults(); m.cfg.count=10; m.force_imp=0; m.lob=[]; m.start_match(); m.sim.sabcd=999; m.sim.doorcd=999; await w(3.8)
	for q in [["saloon",Vector2(4.5,-4.6)],["engine",Vector2(-20,-4)],["kitchen",Vector2(-8.6,-6.3)],["captain",Vector2(16.3,-5.6)],["deck",Vector2(24,-1.2)],["deck2",Vector2(24,3.6)],["store",Vector2(-21.5,5.4)],["workshop",Vector2(-11.3,1.0)],["charts",Vector2(2.4,1.7)],["helmroom",Vector2(16.8,1.0)],["cabins",Vector2(-10.6,7)],["desk",Vector2(-12.4,6.1)],["lamps",Vector2(1.6,7.0)],["nets",Vector2(12.6,7.2)],["halldown",Vector2(-6.5,1.5)],["south",Vector2(1,11.8)]]:
		m.P[0].pos=q[1]; m.kcd=5; await w(.35); await shot("07_"+q[0])
	m.P[0].pos=Vector2(-12.4,6.1); m.open_cams(); await w(2.0); await shot("08_cams"); m.cams.zoom(1); await w(.4); await shot("08_camzoom"); m.cams.zoom(-1); m.close_cams(); m.chart.show(); await w(.2); await shot("08_map"); m.chart.hide()
	m.sim.act(0,"sab",["doors","saloon"]); m.sim.doorcd=0; m.sim.act(0,"sab",["doors","saloon"]); m.P[0].pos=Vector2(4.2,-1.0); await w(.8); await shot("09_locked"); m.sim.doorlockt=0; await w(.1)
	var j=1; m.sim.hit(0,j); await w(.3); await shot("10_sack"); m.sim.meet(0,m.sim.bodies[0]); await w(.6); await shot("11_meeting"); await w(2.2); m.meeting.toggle_chat(); await w(.2); await shot("11_chat"); m.meeting.toggle_chat(); m.sim.phase="vote"
	for i in m.P.size(): if m.P[i].alive: m.sim.votes[i]=3
	m.sim.tally()
	for k in 5: await get_tree().create_timer(.55).timeout; await shot("13_e%d"%k)
	await get_tree().create_timer(2.0).timeout; await shot("13_back")
	m.sim.end(false,"الطاقم خلّص كل المهام"); await w(.8); await shot("14_crew"); m.force_imp=-2; m.start_match(); await w(2); m.sim.end(true,"الخاينين بقوا قد الطاقم"); await w(.8); await shot("15_imp"); m.menu(); await w(.3); await shot("16_menu"); print("U2 ok"); get_tree().quit()
func perf():
	m.cfg=D.defaults(); m.force_imp=-2; m.lob=[]; m.start_match(); m.sim.over=true; await w(3.6); var o=[]
	for q in [Vector2(-20,-4),Vector2(-9,-6),Vector2(4.5,-5),Vector2(24,0),Vector2(-10,7),Vector2(2,8)]:
		m.P[0].pos=q
		for i in range(1,m.P.size()): m.P[i].hat=1; m.P[i].pet=0; m.P[i].pos=Vector2(-2+i*.5,-1)
		await w(.3); o.append([int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000)])
	print("PERF draws/k-prims ",o," texmem MB ",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0); get_tree().quit()
func hold():
	m.fake_ips=["192.0.2.2"]; m.nm="تليفون حازم"; m.cfg=D.defaults(); m.cfg.count=8; m.host(); print("HOLD web ",m.web!=null," ips ",m.ips()); await w(.3); await shot("20_hostlobby")
	while m.lob.size()<2: await w(.25)
	print("HOLD guest joined ",m.lob[1]); await get_tree().create_timer(3).timeout; m.start_match(); m.sim.sabcd=999
	for b in m.P: b.kcd=999
	await get_tree().create_timer(9).timeout; print("HOLD guest pos a ",m.P[1].pos); await get_tree().create_timer(9).timeout; print("HOLD guest pos b ",m.P[1].pos); m.sim.meet(0,null); await get_tree().create_timer(8).timeout; print("HOLD done alive peers ",multiplayer.get_peers()); await get_tree().create_timer(12).timeout; get_tree().quit()
