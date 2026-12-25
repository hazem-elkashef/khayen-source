class_name Ship
# Static knowledge of the boat: collisions, line of sight, paths, rooms, stations.
const R:=.27
static var rects:Array=[]; static var walls:Array=[]; static var cells:Array=[]; static var rooms:Array=[]; static var st:Dictionary={}; static var vents:Array=[]; static var lamps:Array=[]; static var grid:AStarGrid2D
static func load_layout():
	if not rects.is_empty(): return
	var l=JSON.parse_string(FileAccess.get_file_as_string("res://assets/layout.json"))
	for w in l.walls: var r=Rect2(w[0]-w[2]/2,-w[1]-w[3]/2,w[2],w[3]); walls.append(r); rects.append(r)
	for c in l.cols: rects.append(Rect2(c[0]-c[2]/2,-c[1]-c[3]/2,c[2],c[3]))
	for r in l.rooms: rooms.append([r[0],Rect2(r[1],-r[4],r[3]-r[1],r[4]-r[2])])
	for k in l.stations: st[k]=l.stations[k].map(func(p): return Vector2(p[0],-p[1]))
	for v in l.vents: vents.append(Vector2(v[0],-v[1]))
	lamps=l.lamps
	for i in 22*10: cells.append([])
	for r in rects:
		var g=r.grow(.9)
		for y in range(maxi(0,int((g.position.y+10)/2)),mini(9,int((g.end.y+10)/2))+1):
			for x in range(maxi(0,int((g.position.x+22)/2)),mini(21,int((g.end.x+22)/2))+1): cells[y*22+x].append(r)
	grid=AStarGrid2D.new(); grid.region=Rect2i(0,0,134,54); grid.cell_size=Vector2(.3,.3); grid.offset=Vector2(-20.0,-8.0); grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grid.update()
	for r in rects:
		var g=r.grow(R+.07); var a=((g.position-grid.offset)/.3).ceil(); var b=((g.end-grid.offset)/.3).floor()
		for y in range(maxi(0,a.y),mini(53,b.y)+1):
			for x in range(maxi(0,a.x),mini(133,b.x)+1): grid.set_point_solid(Vector2i(x,y))
static func free_cell(p:Vector2)->Vector2i:
	var c=Vector2i(((p-grid.offset)/.3).round()).clamp(Vector2i.ZERO,Vector2i(133,53))
	if not grid.is_point_solid(c): return c
	for r in range(1,7):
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
static func move(a:Vector2,p:Vector2)->Vector2:
	# very fast walkers are advanced in short hops so nobody can pass through a wall
	var n=maxi(1,ceili((p-a).length()/.12)); var s=(p-a)/n
	for h in n:
		a+=s
		for k in 2:
			for r:Rect2 in cells[clampi(int((a.y+10)/2),0,9)*22+clampi(int((a.x+22)/2),0,21)]:
				var q=a.clamp(r.position,r.end); var e=a-q; var l=e.length()
				if l<R: a=q+e/l*R if l>.0001 else a-s*1.5
		a=a.clamp(Vector2(-19.6,-7.6),Vector2(19.6,7.6))
	return a
static func sees(a:Vector2,b:Vector2)->bool:
	var d=b-a
	for r:Rect2 in walls:
		var t0=0.0; var t1=1.0; var ok=true
		for i in 2:
			if absf(d[i])<1e-6:
				if a[i]<r.position[i] or a[i]>r.end[i]: ok=false; break
			else:
				var u=(r.position[i]-a[i])/d[i]; var v=(r.end[i]-a[i])/d[i]; t0=maxf(t0,minf(u,v)); t1=minf(t1,maxf(u,v))
				if t0>t1: ok=false; break
		if ok: return false
	return true
static func room(p:Vector2)->String:
	for r in rooms:
		if r[1].has_point(p): return r[0]
	return "hall"
static func room_name(p:Vector2)->String: return D.ROOM[room(p)]
