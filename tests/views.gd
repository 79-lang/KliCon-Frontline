extends SceneTree
const Sim=preload("../combat/simulation.gd")
const View=preload("../ui/battle_view.gd")
const Form=preload("../combat/formation.gd")
var r=preload("../data/rules.json").data
func _initialize():
	run.call_deferred()
func run():
	var cfg={"teams":[Form.line(r.formation,0),Form.line(r.waves[2],1)],"player_side":0,"mode":"Defense","seed":175}
	var baseline=Sim.new()
	assert(baseline.setup(cfg,r))
	baseline.update(61)
	for fps in [30,60,120]:
		var s=Sim.new()
		assert(s.setup(cfg,r))
		var v=View.new()
		root.add_child(v)
		v.setup(s,func(x,y):return Vector2(x,y))
		assert(v.squads.size()==cfg.teams[0].size()+cfg.teams[1].size())
		for a in v.actors:
			for state in ["Idle","Walk","Aim","Shoot","Reload","Hit","Death","Victory"]:
				assert(a.sprite_frames.has_animation(state))
				a.enter(state)
				a.render(0.5,0.02)
			a.enter("Idle")
		var seen=false
		while s.result.is_empty():
			var n=s.tick
			s.update(1.0/fps)
			if n!=s.tick or not s.result.is_empty():
				v.capture(s)
				if n==0:
					var a=v.actors[0]
					a.render(0.5,0.01)
					assert(a.position!=a.current and a.position!=a.previous)
					seen=true
			v._process(1.0/fps)
		assert(seen and s.result==baseline.result and s.log_entries==baseline.log_entries)
		var alive=0
		for g in v.squads.values():
			alive+=g.count
		assert(alive==s.fighters.size()-s.fallen.size())
		v.free()
	print("PASS 8 animations, interpolation, squad counts, full log and result at 30/60/120 fps")
	quit()
