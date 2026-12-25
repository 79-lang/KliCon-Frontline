extends Node2D
const Layout=preload("formation_view.gd")
const CELL=preload("../art/living/deployment/CellOccupied.png")
const UNIT=preload("../art/living/rifle/frames/Idle_NE_00.png")
const CASES=[1,2,3,4,5,6,7,8,9]

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _draw():
	draw_rect(Rect2(0,0,1080,1920),Color("081629"))
	var font=ThemeDB.fallback_font
	draw_string(font,Vector2(0,145),"INFANTRY   /   174 × 174",HORIZONTAL_ALIGNMENT_CENTER,1080,53,Color("ffcb63"))
	for i in CASES.size():
		var center=Vector2(204+336*(i%3),456+floori(i/3.0)*520)
		draw_texture_rect(CELL,Rect2(center-Vector2(87,87),Vector2(174,174)),false)
		for rect in Layout.layout(CASES[i]):
			draw_texture_rect(UNIT,Rect2(center+rect.position,rect.size),false)
		var title=["1","2","3","2+2","3+2","3+3","2+3+2","3+2+3","3+3+3"][i]
		draw_string(font,center+Vector2(-220,158),title,HORIZONTAL_ALIGNMENT_CENTER,440,40,Color.WHITE)
