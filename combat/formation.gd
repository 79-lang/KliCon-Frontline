extends RefCounted

static func line(levels,side):
	var out=[]
	for col in levels.size():
		if levels[col]:
			out.append({"side":side,"class_id":"infantry","level":int(levels[col]),"col":col,"row":1+5*side,"squad_id":side*16+col})
	return out

static func cost(team,r):
	var total=0
	for s in team:
		total+=r.classes[s.class_id][str(s.level)].offsets.size()
	return total

static func valid(team,side,r):
	if team.is_empty() or team.size()>16:
		return false
	var cells=[]
	var ids=[]
	for s in team:
		if typeof(s.col)!=TYPE_INT or typeof(s.row)!=TYPE_INT or s.side!=side or s.col<0 or s.col>=4 or s.row<4*side or s.row>=4*side+4:
			return false
		if not r.classes.get(s.class_id,{}).has(str(s.level)):
			return false
		var cell=s.row*4+s.col
		if cell in cells or s.squad_id in ids:
			return false
		cells.append(cell)
		ids.append(s.squad_id)
	return true

static func player(team,side,r,limit,levels):
	if team.size()>limit or not valid(team,side,r):
		return false
	var expected=levels.duplicate()
	for s in team:
		if levels.is_empty() and not expected.has(s.class_id):
			expected[s.class_id]=s.level
		if expected.get(s.class_id,0)!=s.level:
			return false
	return true
