extends SceneTree
func _initialize():
	Ship.load_layout(); var v=func(p): return [p.x,-p.y]
	var o={"rooms":[],"walls":[],"doors":[],"hull":Array(Ship.HULL).map(v),"st":{},"vents":Ship.vents.map(v),"hides":Ship.hides.map(v),"cor":[],"seal":Ship.SEAL.map(func(w): return [v.call(w[0]),v.call(w[1])])}
	for r in Ship.rooms: o.rooms.append([r[0],Array(r[2]).map(v)])
	for w in Ship.walls.slice(0,Ship.walls.size()-Ship.HULL.size()-Ship.SEAL.size()): o.walls.append([v.call(w[0]),v.call(w[1])])
	for d in Ship.doors: o.doors.append([d.room,v.call(d.pos),[d.dir.x,-d.dir.y],d.gap])
	for k in Ship.st: o.st[k]=Ship.st[k].map(v)
	for r in Ship.CORRIDORS: o.cor.append([r.position.x,-r.end.y,r.end.x,-r.position.y])
	FileAccess.open("res://../work/map.json",FileAccess.WRITE).store_string(JSON.stringify(o)); quit()
