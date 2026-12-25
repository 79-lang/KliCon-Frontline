extends Node2D
const CFG=preload("../data/presentation.json")
var bursts=[]
var intensity=clampf(CFG.data.effects,0,1)

func shot(start,end,damage,id):
	if intensity<=0:
		return
	var d=(end-start).normalized()
	var normal=Vector2(-d.y,d.x)*(1 if id%2 else -1)
	if damage<=0:
		end+=normal*28+d*11
	bursts.append([start,end,damage>0,normal,0.0])

func _process(delta):
	if bursts.is_empty():
		return
	for b in bursts:
		b[4]+=delta
	bursts=bursts.filter(func(b):return b[4]<CFG.data.impact_seconds)
	queue_redraw()

func pixel(p,size,color,opacity):
	color.a*=opacity*intensity
	draw_rect(Rect2(p.round(),Vector2.ONE*size),color)

func _draw():
	for b in bursts:
		var d=(b[1]-b[0]).normalized()
		var t=b[4]/CFG.data.trace_seconds
		if t<1:
			var pos=b[0].lerp(b[1],t)
			var length=minf(38,b[0].distance_to(pos))
			draw_line(pos-d*length,pos,Color(1,0.8,0.36,intensity*(1-t)),3)
			pixel(b[0]-Vector2(4,4),9,Color.ORANGE,1-t)
			pixel(b[0]+d*5,5,Color.LIGHT_YELLOW,1-t)
		var u=b[4]/CFG.data.impact_seconds
		for j in 3:
			var p=b[1]+b[3]*(j-1)*u*17+Vector2(0,-u*(9+j*5))
			pixel(p,4 if b[2] else 6,Color("ffc564") if b[2] else Color("c9ad88"),(1-u)*(1 if b[2] else 0.7))
