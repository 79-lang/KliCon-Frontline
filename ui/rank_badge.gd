extends RefCounted
# Abstract game rank glyph. Keep identical up-facing chevrons everywhere.
# Extra tiers use dots above the chevrons, so no badge needs to be rotated.
static func chevrons(rank_index):
	var n=mini(maxi(rank_index,0),3)
	var lines=[]
	for j in n:
		var y=0.48+float(j-(n-1)*0.5)*0.20
		lines.append(PackedVector2Array([Vector2(0.21,y+0.10),Vector2(0.5,y-0.10),Vector2(0.79,y+0.10)]))
	return lines

static func draw(c,box,rank_index,tint):
	var center=box.get_center()
	var size=minf(box.size.x,box.size.y)
	c.draw_circle(center,size*0.46,Color("0b172a"))
	c.draw_arc(center,size*0.46,0,TAU,40,tint,maxf(1.8,size*0.045),true)
	var lines=chevrons(rank_index)
	if lines.is_empty():
		var dot=PackedVector2Array([center+Vector2(0,-size*0.20),center+Vector2(size*0.20,0),center+Vector2(0,size*0.20),center+Vector2(-size*0.20,0)])
		c.draw_colored_polygon(dot,tint)
	else:
		for line in lines:
			var pts=PackedVector2Array()
			for v in line:
				pts.append(center+(v-Vector2.ONE*0.5)*size*0.82)
			c.draw_polyline(pts,tint,maxf(2,size*0.065),true)
		for j in mini(maxi(rank_index-3,0),5):
			c.draw_circle(center+Vector2((j-(mini(rank_index-3,5)-1)*0.5)*size*0.11,-size*0.32),size*0.035,tint)
