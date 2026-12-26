extends RefCounted
var id:int
var side:int
var squad_id
var class_id:String
var level:int
var x:float
var y:float
var hp:float
var body:Dictionary
var gun:Dictionary
var ammo:int
var target := -1
var ready := 0
var passengers_released := false

func _init(index, squad, offset, stats, weapon):
	id=index
	side=squad.side
	squad_id=squad.squad_id
	class_id=squad.class_id
	level=int(squad.level)
	x=squad.col+0.5+(offset[0] if offset is Array else offset)
	y=squad.row+0.5+(offset[1]*(1 if side==0 else -1) if offset is Array else 0.0)
	if class_id=="aircraft":
		# Dedicated reserve slot starts on own half in the automatic battle.
		x=2.5
		y=0.5 if side==0 else 7.5
	body=stats
	gun=weapon
	hp=body.hp
	ammo=gun.ammo

func distance(other) -> float:
	# Keep scalar coordinates in double precision for target ties.
	return sqrt((other.x-x)*(other.x-x)+(other.y-y)*(other.y-y))

func snapshot():
	return {"id":id,"side":side,"squad_id":squad_id,"hp":hp,"ammo":ammo,"x":x,"y":y}
