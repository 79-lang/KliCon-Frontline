extends SceneTree
const Lab=preload("lab_data.gd")
const Sim=preload("../combat/simulation.gd")
func _initialize():
	var r=Lab.rules(preload("../data/rules.json").data,true)
	for n in [2,6,8]:
		var sim=Sim.new()
		assert(sim.setup({"player_side":0,"mode":"Defense","seed":150,"capacity":16,"teams":[Lab.line(0,n,16),Lab.line(1,n,16)]},r))
		var start=Time.get_ticks_usec()
		var worst=0
		var steps=0
		while sim.result.is_empty():
			var t=Time.get_ticks_usec()
			sim.step()
			worst=maxi(worst,Time.get_ticks_usec()-t)
			steps+=1
		var ms=(Time.get_ticks_usec()-start)/1000.0
		print("N=%d steps=%d total_ms=%.2f avg_ms=%.3f max_ms=%.3f shots=%d"%[sim.fighters.size(),steps,ms,ms/steps,worst/1000.0,sim.log_entries.size()])
	quit()
