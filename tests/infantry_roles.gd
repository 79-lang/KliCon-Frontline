extends SceneTree
const App=preload("../Main.tscn")
const Sim=preload("../combat/simulation.gd")
const Tactics=preload("../combat/tactics.gd")
const Roles=preload("../ui/infantry_roles.gd")
func _initialize(): run.call_deferred()
func run():
	var ui=App.instantiate()
	ui.progress.sandbox=true
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.onboarding.auto_enabled=false
	ui.onboarding.active=false
	ui.progress.coins=1000
	ui.screen="upgrades"
	for level in [2,3]:
		ui.click(ui.Upgrades.row_action(0).get_center())
		assert(ui.modal=="purchase_infantry")
		ui.click(ui.Purchase.CONFIRM.get_center())
		assert(ui.progress.levels.infantry==level)
	assert(ui.r.classes.infantry["3"].members==["rifleman","rifleman","support"])
	assert(not ui.Service.quote(ui.progress,ui.r,"infantry").eligible)
	ui.progress.hq=2
	ui.progress.cleared=11
	assert(not ui.Service.quote(ui.progress,ui.r,"infantry").eligible)
	ui.progress.cleared=12
	ui.click(ui.Upgrades.row_action(0).get_center())
	assert(ui.modal=="purchase_infantry")
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==4)
	assert(not ui.Service.quote(ui.progress,ui.r,"infantry").eligible)
	ui.progress.hq=3
	ui.progress.cleared=20
	ui.click(ui.Upgrades.row_action(0).get_center())
	assert(ui.modal=="purchase_infantry")
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==5)
	assert(ui.Service.quote(ui.progress,ui.r,"infantry").is_empty())
	assert(Roles.composition(ui.r.classes.infantry["5"],"ru")=="3 стрелк. • 1 пулем. • 1 гранатом.")
	assert(Roles.composition(ui.r.classes.infantry["5"],"en")=="3 regular • 1 support • 1 specialist")
	ui.screen="upgrades"
	ui.click(ui.Upgrades.card(0).get_center())
	assert(ui.modal=="upgrade_info_infantry")
	await process_frame
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	ui.deploy(0)
	assert(ui.team.all(func(s): return s.level==5))
	ui.seed_rng.seed=123
	ui.begin()
	assert(ui.screen=="battle")
	var allies=ui.sim.fighters.filter(func(f): return f.side==0)
	assert(allies.size()==ui.team.size()*5)
	var counts={}
	for f in allies:
		var role=f.body.get("role","regular")
		counts[role]=counts.get(role,0)+1
		if role!="regular":
			assert(ui.view.actors[f.id].role==role)
	assert(counts.support==ui.team.size() and counts.specialist==ui.team.size() and counts.regular==ui.team.size()*3)
	assert(ui.r.weapons.tank_game.range<ui.r.weapons.rifle.range and ui.r.weapons.tank_game_ii.range<ui.r.weapons.rifle.range)
	assert(Tactics.damage(ui.r.weapons.support_game,0,0.1,0.5)/ui.r.weapons.support_game.period>Tactics.damage(ui.r.weapons.rifle,0,0.1,0.5)/ui.r.weapons.rifle.period)
	assert(Tactics.damage(ui.r.weapons.specialist_game,12,0.1,0.5)>Tactics.damage(ui.r.weapons.rifle,12,0.1,0.5))
	ui.sim.update(61)
	assert(ui.screen=="result" and ui.sim.result.winner_side==0)
	ui.free()
	print("PASS fictional infantry specialization III–V, gated purchases, roles displayed and participating in battle, tank tile-range adjustment")
	quit()
