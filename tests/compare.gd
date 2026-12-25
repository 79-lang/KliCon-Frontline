extends SceneTree
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
var r=preload("../data/rules.json").data
var values
var idx
func sample():
	idx+=1
	return values[idx-1]
func _initialize():
	var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ)
	var n=0
	var errors=0
	while file.get_position()<file.get_length():
		var row=JSON.parse_string(file.get_line())
		idx=0
		values=row[4]
		var sim=Sim.new()
		var teams=[Form.line(r.formation,0),Form.line(r.waves[int(row[0])],1)]
		assert(sim.setup({"mode":"Defense","player_side":0,"seed":int(row[1]),"teams":teams},r,sample))
		while sim.result.is_empty():
			sim.step()
		var code={0:"W",1:"L",null:"D"}[sim.result.winner_side]
		n+=1
		if code!=row[2] or sim.tick!=row[3] or idx!=values.size():
			errors+=1
			print(row.slice(0,4))
	print("Cases ",n," differences ",errors)
	quit(int(errors>0))
