extends SceneTree
func _initialize():
	Ship.load_layout(); var bad=0; var o=Vector2(4.5,-4.2); var all=[]
	for a in Ship.st:
		for q in Ship.st[a]: all.append([a,q,.75])
	for i in Ship.vents.size(): all.append(["V%d"%i,Ship.vents[i],.6])
	for i in Ship.hides.size(): all.append(["H%d"%i,Ship.hides[i],.8])
	for r in Ship.rooms: all.append([r[0],r[3],1.6])
	for x in all:
		var p=Ship.path(o,x[1]); var e=p[-1].distance_to(x[1]) if p.size() else 99.0
		if p.size()<2 or e>x[2]: bad+=1; print("BAD ",x[0],x[1]," ",e)
	var s=0; var tot=0; var g=Ship.free_cell(o)
	for y in Ship.GH:
		for xx in Ship.GW:
			if not Ship.grid.is_point_solid(Vector2i(xx,y)): tot+=1
	print("REACH ",all.size()," bad ",bad," free cells ",tot); quit()
