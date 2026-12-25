extends RefCounted
const SETTINGS=preload("../data/visuals.json")

static func factor():
	return SETTINGS.data.infantry_visual_scale*SETTINGS.data.battle_unit_scale

static func layout(n,vertical=false):
	var cfg=SETTINGS.data
	var lines={1:[1],2:[2],3:[3],4:[2,2],5:[3,2],7:[2,3,2],9:[3,3,3],6:[2,2,2] if vertical else [3,3],8:[3,2,3]}.get(n,[])
	var left=n
	if lines.is_empty():
		while left>0:
			var take=mini(left,int(cfg.columns))
			lines.append(take)
			left-=take
	var width=100*cfg.infantry_visual_scale*cfg.unit_preview_scale
	var step=cfg.formation_spacing
	var fit=minf(1,162.0/(width+step*(maxi(lines.max(),lines.size())-1)))
	var boxes=[]
	for row in lines.size():
		for col in lines[row]:
			var offset=Vector2(col-(lines[row]-1)*0.5,row-(lines.size()-1)*0.5)*step*fit
			var size=Vector2.ONE*width*fit
			boxes.append(Rect2(offset-size/2,size))
	return boxes
