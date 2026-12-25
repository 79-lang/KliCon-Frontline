extends "res://ui/main.gd"
const Lab=preload("lab_data.gd")
func _ready():
	if not OS.is_debug_build():
		queue_free()
		return
	r=Lab.rules(r)
	progress.sandbox=true
	progress.path="user://lab-memory-only.json"
	super()
	progress.hq=10
	progress.cleared=3
	deploy(2)
	set_level("infantry",3)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_3,KEY_4,KEY_6]:
		set_level("infantry",e.keycode-KEY_0)
		return
	super(e)

func _draw():
	super()
	if screen=="deploy":
		label(0,200,183,"LAB • 3/4/6",26,GOLD)
