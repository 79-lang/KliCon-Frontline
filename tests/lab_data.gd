extends RefCounted
static func rules(base,stress=false):
	var r=base.duplicate(true)
	var shapes={3:[3],4:[2,2],6:[3,3]}
	if stress:
		shapes[8]=[4,4]
	for n in shapes:
		var offsets=[]
		var rows=shapes[n]
		for i in rows.size():
			var width=rows[i]
			for j in width:
				offsets.append([(j-(width-1)*0.5)*minf(0.3,0.88/(width-1)),(i-(rows.size()-1)*0.5)*0.3])
		r.classes.infantry[str(n)]={"body":"rifleman","offsets":offsets}
	return r

static func line(side,n,count):
	var a=[]
	for i in count:
		a.append({"side":side,"class_id":"infantry","level":n,"col":i%4,"row":floori(i/4.0)+4*side,"squad_id":side*16+i})
	return a
