extends Node
var m; var cap="/home/claude/work/shots/"
func w(s):
	for i in ceili(s*(60 if m==null or m.tst!="ui" else 14)): await get_tree().process_frame
func shot(n): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(cap+n+".jpg",.9)
func run(k):
	DirAccess.make_dir_recursive_absolute(cap)
	if k=="sim": sims()
	elif k=="ui": ui()
	elif k=="host" or k=="join": lan(k)
	elif k=="ctl": ctl()
class Fake:
	var cnt={}; var over=null; var force_imp=-1; var log=[]
	func cast(n,d): cnt[n]=cnt.get(n,0)+1; if n=="over": over=d
	func tell(_i,_w,_d): pass
func sims():
	Ship.load_layout(); var tot={"imp":0,"crew":0}; var ev={}; var why={}; var bad=0; var tm=[]; var us=0; var ticks=0
	for s in 40:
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
		else: tot["imp" if f.over.imp else "crew"]+=1; why[f.over.why]=why.get(f.over.why,0)+1; tm.append(int(S.t))
		for e in f.cnt: ev[e]=ev.get(e,0)+f.cnt[e]
	print("SIM wins ",tot," bad ",bad," why ",why); print("SIM events ",ev); print("SIM lengths ",tm); print("SIM us/tick ",us/maxi(1,ticks)); get_tree().quit()
func reach():
	for a in Ship.st:
		for q in Ship.st[a]: var p=Ship.path(Vector2(1,-2),q); if p.size()<2 or p[-1].distance_to(q)>.9: print("UNREACH ",a,q," ",p.size())
	for v in Ship.vents.size(): var p=Ship.path(Vector2(1,-2),Ship.vents[v]); if p.size()<2 or p[-1].distance_to(Ship.vents[v])>.9: print("UNREACH vent ",v)
func ui():
	reach(); await w(.5); await shot("01_menu"); m.wardrobe(); await w(.3); await shot("02_wardrobe"); m.lobby(true); await w(.3); await shot("03_lobby"); m.howto(); await w(.3); await shot("04_howto")
	m.cfg=D.defaults(); m.cfg.count=10; m.force_imp=0; m.lob=[]; m.start_match(); await w(1.0); await shot("05_role"); await w(2.8); m.kcd=0; m.P[0].kcd=0; m.P[1].pos=m.P[0].pos+Vector2(.7,.3); await w(.1); await shot("06_imp")
	for q in [["engine",Vector2(-16.4,-3.6)],["store",Vector2(-15.6,3.2)],["kitchen",Vector2(-8.2,-2.6)],["captain",Vector2(9.5,-3.4)],["cabins",Vector2(-7.5,4.2)],["lamps",Vector2(0,5.4)],["nets",Vector2(8.6,4.6)],["deck",Vector2(16.0,2.4)]]: m.P[0].pos=q[1]; await w(.25); await shot("07_"+q[0])
	m.chart.show(); await w(.2); await shot("08_map"); m.chart.hide()
	for k in ["fish"]: m.open_task(k); await w(.2); await shot("09_"+k)
	m.close_task(); m.sim.hit(0,1) if m.P[1].alive else null; m.P[0].pos=m.view.sacks[-1].pos+Vector2(.9,.3) if m.view.sacks.size() else m.P[0].pos; await w(.3); await shot("10_sack"); m.ask("report"); await w(.3); m.sim.pt=2.0; m.meeting.t=2; for z in 120: await get_tree().process_frame
	await shot("11_meeting"); m.meeting.pick(3); await shot("12_vote"); m.sim.pt=.1; await w(.6); await shot("13_tally"); m.sim.end(false,"الطاقم خلّص كل المهام"); await w(.5); await shot("14_over"); print("UI ok"); get_tree().quit()
func tap(p,on,i=0): var e=InputEventScreenTouch.new(); e.index=i; e.position=p; e.pressed=on; m.pad._input(e)
func dr(p,i=0): var e=InputEventScreenDrag.new(); e.index=i; e.position=p; m.pad._input(e)
func ctl():
	m.cfg=D.defaults(); m.force_imp=-2; m.lob=[]; m.start_match(); await w(3.6); var p=m.P[0]; var a=p.pos; tap(Vector2(200,520),true); dr(Vector2(300,520)); await get_tree().process_frame; await get_tree().process_frame; print("CTL first frames moved ",(p.pos-a).length()," speed ",p.vel.length()); await w(1); print("CTL walk ",a," -> ",p.pos); tap(Vector2(300,520),false); await get_tree().process_frame; await get_tree().process_frame; print("CTL stop ",p.vel.length())
	for t in m.tasks:
		if t[0] in ["boiler","knot","fish","sail","lanterns","helm","trays","pump"]: p.pos=Ship.st[t[0]][t[1]]; await w(.1); m.press("use"); print("CTL task ",t[0]," opened ",m.task!=null and m.task.kind==t[0]); m.task.win(); await w(.9); print("   done ",t[2]," bar ",m.bar)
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
