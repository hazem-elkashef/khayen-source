class_name Ship
# Khayen 10: a bigger boat in the Among Us map system (same system, different
# ship): rooms of different sizes/shapes, distributed, joined by corridors in
# loops. Collision/LOS/pathfinding run on wall segments; every room wall has
# a real door gap, and the impostor can lock a room's doors from the map.
const R:=.27
const SX:=1.0
const SZ:=1.0
const BX:=28.5
const BZ:=12.5
const HULL=[Vector2(-28,-6),Vector2(-22,-11.5),Vector2(-6,-12.5),Vector2(12,-12.5),Vector2(24,-9),Vector2(28.5,-3),Vector2(28.5,5),Vector2(23,10.5),Vector2(8,12.5),Vector2(-14,12.5),Vector2(-26,9),Vector2(-28.5,2)]
const ROOMDEF=[
["engine",[Vector2(-26,-8),Vector2(-19,-10.5),Vector2(-15,-7),Vector2(-16,-2.5),Vector2(-22,-1.5),Vector2(-26,-4)],Color(.42,.30,.22)],
["kitchen",[Vector2(-13,-10.5),Vector2(-5,-11),Vector2(-3.5,-7),Vector2(-6,-3),Vector2(-12,-3.5),Vector2(-14,-7)],Color(.45,.48,.30)],
["saloon",[Vector2(-2,-10.5),Vector2(8,-11),Vector2(11,-7),Vector2(9,-2.5),Vector2(0,-2),Vector2(-3,-6)],Color(.58,.42,.24)],
["captain",[Vector2(13,-10.5),Vector2(20,-9.5),Vector2(21,-5),Vector2(17,-2.5),Vector2(12.5,-4),Vector2(12,-8)],Color(.40,.34,.50)],
["deck",[Vector2(22,-6),Vector2(27,-4),Vector2(27,6),Vector2(22,9),Vector2(20.5,2),Vector2(21,-3)],Color(.48,.40,.26)],
["store",[Vector2(-26,2),Vector2(-19,1),Vector2(-16,5),Vector2(-18,10),Vector2(-25,10.5),Vector2(-27,6)],Color(.46,.36,.24)],
["workshop",[Vector2(-14,-1),Vector2(-9,-1.5),Vector2(-8,2),Vector2(-11,3.5),Vector2(-14.5,2)],Color(.50,.38,.26)],
["charts",[Vector2(0,0.5),Vector2(5,0),Vector2(6,3),Vector2(2,4.5),Vector2(-1,3)],Color(.36,.40,.52)],
["helmroom",[Vector2(14,-1),Vector2(19,-1.5),Vector2(20,1.5),Vector2(16,3),Vector2(13.5,1.5)],Color(.52,.36,.30)],
["cabins",[Vector2(-13,5),Vector2(-6,4.5),Vector2(-4,8),Vector2(-7,11),Vector2(-13,10.5),Vector2(-15,7.5)],Color(.34,.42,.52)],
["lamps",[Vector2(-2,5.5),Vector2(5,5),Vector2(7,9),Vector2(3,11.5),Vector2(-2,10.5),Vector2(-4,8)],Color(.56,.40,.24)],
["nets",[Vector2(9,5),Vector2(16,4.5),Vector2(18,8),Vector2(14,11),Vector2(9,10.5),Vector2(7.5,7.5)],Color(.32,.48,.44)]]
const DOORDEF=[
["engine",Vector2(-19,-2.0),Vector2(-6,1)],["engine",Vector2(-15.5,-4.75),Vector2(-1,4.5)],
["kitchen",Vector2(-9,-3.25),Vector2(6,-0.5)],["kitchen",Vector2(-13,-5.25),Vector2(-2,-3.5)],
["saloon",Vector2(4.5,-2.25),Vector2(9,-0.5)],["saloon",Vector2(-2.5,-8.25),Vector2(1,-4.5)],["saloon",Vector2(10,-4.75),Vector2(-2,4.5)],
["captain",Vector2(15,-3.2),Vector2(4.5,1.5)],["captain",Vector2(20.6,-7),Vector2(1,-4.5)],
["deck",Vector2(20.75,-0.5),Vector2(-0.5,5)],["deck",Vector2(21.2,5.5),Vector2(1.5,7)],
["store",Vector2(-22.5,1.5),Vector2(7,-1)],["store",Vector2(-17,7.5),Vector2(-2,5)],
["workshop",Vector2(-11.5,-1.25),Vector2(5,-0.5)],
["charts",Vector2(2.5,0.25),Vector2(5,-0.5)],
["helmroom",Vector2(16.5,-1.25),Vector2(5,-0.5)],
["cabins",Vector2(-9.5,4.75),Vector2(7,-0.5)],["cabins",Vector2(-5.5,9.5),Vector2(-3,3)],
["lamps",Vector2(1.5,5.25),Vector2(7,-0.5)],["lamps",Vector2(6,7),Vector2(2,4)],
["nets",Vector2(12.5,4.75),Vector2(7,-0.5)]]
const CORRIDORS=[Rect2(-21,-2.2,42,2.4),Rect2(-23.5,-2,3,4),Rect2(-10,-3.5,2.4,3.7),Rect2(14,-3.5,2.6,3.7),Rect2(-10.7,0,2.4,5),Rect2(0.3,0,2.4,5.5),Rect2(11.3,0,2.4,5),Rect2(-17.5,6.3,4,2.4),Rect2(-6.2,8.3,3.4,2.4),Rect2(5.6,6,3.4,2.4)]
const STPOS={
"bell":[Vector2(4.5,-6.2)],"boiler":[Vector2(-19.5,-5)],"oil":[Vector2(-18,-8.5)],"coal":[Vector2(-24,-3.5)],"valveA":[Vector2(-20,-9.3)],
"fish":[Vector2(-9,-8)],"bread":[Vector2(-6,-5)],"soup":[Vector2(-11,-5.5)],
"trays":[Vector2(8,-9.5)],"tea":[Vector2(0,-9.5)],"sweep":[Vector2(0.1,-3.0)],"chairs":[Vector2(8.5,-3.8)],
"helm":[Vector2(16.5,-8.3)],"locate":[Vector2(13.8,-5.5)],"logbook":[Vector2(18.4,-4.3)],"compass":[Vector2(18.5,-8)],
"pump":[Vector2(-22,8.5)],"barrels":[Vector2(-24,4)],"sacks":[Vector2(-19,3)],"rope":[Vector2(-18.5,8)],
"beds":[Vector2(-11,9.3)],"wash":[Vector2(-6,6.5)],"cams":[Vector2(-12.5,6)],
"lanterns":[Vector2(0,7),Vector2(4,10)],"lamp_oil":[Vector2(-2.5,8.3)],"wick":[Vector2(5,6.5)],"fuse":[Vector2(1.5,10.4)],
"knot":[Vector2(12,9.5)],"netfix":[Vector2(15.5,6.5)],"hooks":[Vector2(9.5,6.5)],
"sail":[Vector2(24.5,-2)],"crates":[Vector2(25,3.2)],"anchor":[Vector2(23.5,7)],"flag":[Vector2(26,-3.5)],"washdeck":[Vector2(22.5,0.5)],
"saw":[Vector2(-12.5,1)],"nails":[Vector2(-9.5,0.5)],"plane":[Vector2(-11,2.8)],"valveB":[Vector2(-13.5,0)],
"route":[Vector2(2.5,2)],"stars":[Vector2(4.5,1)],"ink":[Vector2(0.7,2.9)],
"wheel":[Vector2(16.5,0.8)],"lookout":[Vector2(18.5,-0.5)],"horn":[Vector2(14.9,1.4)]}
const VENTPOS=[Vector2(-24.4,-7.4),Vector2(-12.5,-9.5),Vector2(-1,-9.8),Vector2(19.4,-8.55),Vector2(26.3,5),Vector2(-24.7,9.4),Vector2(-13.3,1.7),Vector2(4.8,2.6),Vector2(18.8,1.0),Vector2(-12.5,9.7),Vector2(-1.4,9.7),Vector2(15.0,9.2)]
const HIDEPOS=[Vector2(-25.4,-5),Vector2(-6.5,-10),Vector2(9.5,-10),Vector2(20,-3.5),Vector2(23.0,3.6),Vector2(-25.8,6.6),Vector2(-8.5,2.9),Vector2(6.2,0.9),Vector2(14.6,-0.2),Vector2(-14.6,6),Vector2(-3.6,6.4),Vector2(8.7,8.3),Vector2(-19.6,9.5),Vector2(23.6,-4.5)]
# short bulkheads that close the useless gaps behind the tall aft walls
const SEAL=[[Vector2(-19,-10.5),Vector2(-19,-11.75)],[Vector2(-13,-10.5),Vector2(-13,-12.1)],[Vector2(-5,-11),Vector2(-5,-12.5)],[Vector2(-2,-10.5),Vector2(-2,-12.5)],[Vector2(8,-11),Vector2(8,-12.5)],[Vector2(13,-10.5),Vector2(13,-12.25)],[Vector2(20,-9.5),Vector2(20,-10.2)]]
static var rooms:Array=[]; static var st:Dictionary={}; static var vents:Array=[]; static var hides:Array=[]; static var lamps:Array=[]
static var walls:Array=[]; static var doors:Array=[]; static var grid:AStarGrid2D
static var boxes:Array=[]
static var locked_rooms:Dictionary={}
static var buckets:Dictionary={}
static var bbox:Dictionary={}; const EMPTY:Array=[]
static var wstamp:PackedInt32Array=[]; static var wgen:=0
static func bkey(p:Vector2)->Vector2i: return Vector2i(floori(p.x/4.0),floori(p.y/4.0))
const GW:=196; const GH:=88
static func load_layout():
	if not rooms.is_empty(): return
	for rd in ROOMDEF:
		var poly=PackedVector2Array(rd[1]); var bb=Rect2(poly[0],Vector2.ZERO)
		for p in poly: bb=bb.expand(p)
		var ctr=Vector2.ZERO
		for p in poly: ctr+=p
		ctr/=poly.size()
		rooms.append([rd[0],bb,poly,ctr,rd[2]])
		lamps.append([ctr.x,-ctr.y,2.1,1])
	var SJ=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship.json"))
	for c in SJ.cols: boxes.append(Rect2(c[0]-c[2]/2,-c[1]-c[3]/2,c[2],c[3]))
	for k in STPOS: st[k]=STPOS[k].duplicate()
	vents=VENTPOS.duplicate(); hides=HIDEPOS.duplicate()
	for dd in DOORDEF:
		var dir:Vector2=dd[2].normalized(); var pos:Vector2=dd[1]
		doors.append({"pos":pos,"dir":dir,"horiz":absf(dir.x)>absf(dir.y),"room":dd[0],"gap":1.7,
			"rect":Rect2(pos-Vector2(.95,.95),Vector2(1.9,1.9))})
	for rd in ROOMDEF:
		var poly:Array=rd[1]
		for i in poly.size():
			var a:Vector2=poly[i]; var b:Vector2=poly[(i+1)%poly.size()]
			var cuts=[[0.0,1.0]]
			for d in doors:
				if d.room!=rd[0]: continue
				var q=Geometry2D.get_closest_point_to_segment(d.pos,a,b)
				if q.distance_to(d.pos)<.35:
					var t0=a.distance_to(q)/maxf(a.distance_to(b),.001)
					var half=.95/maxf(a.distance_to(b),.001)
					var nc=[]
					for c in cuts:
						if c[0]<t0-half: nc.append([c[0],minf(c[1],t0-half)])
						if c[1]>t0+half: nc.append([maxf(c[0],t0+half),c[1]])
					cuts=nc
			for c in cuts:
				if c[1]-c[0]>.02: walls.append([a.lerp(b,c[0]),a.lerp(b,c[1])])
	for w in SEAL: walls.append(w)
	for i in HULL.size(): walls.append([HULL[i],HULL[(i+1)%HULL.size()]])
	for wi in walls.size():
		var w=walls[wi]; var bb=Rect2(w[0],Vector2.ZERO).expand(w[1]).grow(1.0)
		for by in range(floori(bb.position.y/4.0),floori(bb.end.y/4.0)+1):
			for bx in range(floori(bb.position.x/4.0),floori(bb.end.x/4.0)+1):
				var k=Vector2i(bx,by)
				if not buckets.has(k): buckets[k]=[]
				buckets[k].append(wi)
	for bi in boxes.size():
		var bb:Rect2=boxes[bi].grow(.6)
		for by in range(floori(bb.position.y/4.0),floori(bb.end.y/4.0)+1):
			for bx in range(floori(bb.position.x/4.0),floori(bb.end.x/4.0)+1):
				var k=Vector2i(bx,by)
				if not bbox.has(k): bbox[k]=[]
				bbox[k].append(bi)
	wstamp.resize(walls.size())
	grid=AStarGrid2D.new(); grid.region=Rect2i(0,0,GW,GH); grid.cell_size=Vector2(.3,.3)
	grid.offset=Vector2(-BX-.6,-BZ-.6); grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grid.update()
	for y in GH:
		for x in GW:
			var p=grid.get_point_position(Vector2i(x,y))
			if cell_solid(p): grid.set_point_solid(Vector2i(x,y),true)
static func cell_solid(p:Vector2)->bool:
	if not Geometry2D.is_point_in_polygon(p,PackedVector2Array(HULL)): return true
	for w in walls:
		if Geometry2D.get_closest_point_to_segment(p,w[0],w[1]).distance_to(p)<.36: return true
	for b in boxes:
		if p.distance_to(p.clamp(b.position,b.end))<.30: return true
	return false
static func solid_rect(r:Rect2,on:bool):
	var a=((r.position-grid.offset)/.3).ceil(); var b=((r.end-grid.offset)/.3).floor()
	for y in range(maxi(0,int(a.y)),mini(GH-1,int(b.y))+1):
		for x in range(maxi(0,int(a.x)),mini(GW-1,int(b.x))+1):
			grid.set_point_solid(Vector2i(x,y),on or cell_solid(grid.get_point_position(Vector2i(x,y))))
static func set_room_lock(rm:String,on:bool):
	if on: locked_rooms[rm]=true
	else: locked_rooms.erase(rm)
	for d in doors:
		if d.room==rm: solid_rect(d.rect,on)
static func clear_locks():
	for rm in locked_rooms.keys(): set_room_lock(rm,false)
	locked_rooms={}
static func free_cell(p:Vector2)->Vector2i:
	var c=Vector2i(((p-grid.offset)/.3).round()).clamp(Vector2i.ZERO,Vector2i(GW-1,GH-1))
	if not grid.is_point_solid(c): return c
	for r in range(1,8):
		var best=null; var bd=1e9
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				var q=c+Vector2i(x,y)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
					var d=(grid.get_point_position(q)-p).length()
					if d<bd: bd=d; best=q
		if best!=null: return best
	return c
static func path(a:Vector2,b:Vector2)->PackedVector2Array: return grid.get_point_path(free_cell(a),free_cell(b))
static func push_seg(a:Vector2,s:Vector2,e:Vector2,rad:float)->Vector2:
	var q=Geometry2D.get_closest_point_to_segment(a,s,e); var d=a-q; var l=d.length()
	if l<rad:
		if l>.0001: return q+d/l*rad
		var n=(e-s).orthogonal().normalized(); return q+n*rad
	return a
static func move(a:Vector2,p:Vector2)->Vector2:
	var n=maxi(1,ceili((p-a).length()/.12)); var s=(p-a)/n
	for h in n:
		a+=s
		for k in 2:
			var bk=bkey(a)
			for dy in range(-1,2):
				for dx in range(-1,2):
					var key=bk+Vector2i(dx,dy)
					if buckets.has(key):
						for wi in buckets[key]:
							var w=walls[wi]; a=push_seg(a,w[0],w[1],R+.05)
			for bi in bbox.get(bk,EMPTY):
				var b:Rect2=boxes[bi]; var q=a.clamp(b.position,b.end); var dv=a-q; var l=dv.length()
				if l>=R: continue
				if l>.0001: a=q+dv/l*R
				else:
					var c=b.get_center(); var hf=b.size/2; var o=a-c
					if hf.x-absf(o.x)<hf.y-absf(o.y): a.x=c.x+signf(o.x)*(hf.x+R)
					else: a.y=c.y+signf(o.y)*(hf.y+R)
			for d in doors:
				if locked_rooms.has(d.room):
					a=push_seg(a,d.pos-d.dir*d.gap/2,d.pos+d.dir*d.gap/2,R+.05)
		if not Geometry2D.is_point_in_polygon(a,PackedVector2Array(HULL)):
			a=a.lerp(Vector2(4,-5),.25)
	return a
static func sees(a:Vector2,b:Vector2)->bool:
	wgen+=1; var steps=maxi(1,ceili(a.distance_to(b)/2.0))
	for i in steps+1:
		var bk=bkey(a.lerp(b,float(i)/steps))
		for dy in range(-1,2):
			for dx in range(-1,2):
				var key=bk+Vector2i(dx,dy)
				if not buckets.has(key): continue
				for wi in buckets[key]:
					if wstamp[wi]==wgen: continue
					wstamp[wi]=wgen
					var w=walls[wi]
					var hit=Geometry2D.segment_intersects_segment(a,b,w[0],w[1])
					if hit!=null and hit.distance_to(a)>.06 and hit.distance_to(b)>.06: return false
	for d in doors:
		if locked_rooms.has(d.room):
			var hit=Geometry2D.segment_intersects_segment(a,b,d.pos-d.dir*d.gap/2,d.pos+d.dir*d.gap/2)
			if hit!=null and hit.distance_to(a)>.06 and hit.distance_to(b)>.06: return false
	return true
static func room(p:Vector2)->String:
	for r in rooms:
		if Geometry2D.is_point_in_polygon(p,r[2]): return r[0]
	return "hall"
static func room_name(p:Vector2)->String: return D.ROOM[room(p)]
static func room_center(key:String)->Vector2:
	for r in rooms:
		if r[0]==key: return r[3]
	return Vector2(4,-5)

static func net_of(v:int)->Array:
	for n in D.NET:
		if v in n: return n
	return [v]
