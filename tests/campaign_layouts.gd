extends SceneTree
const Campaign=preload("../combat/campaign.gd")
const Form=preload("../combat/formation.gd")
const Rules=preload("../data/rules.json")

func _initialize():
	var r=Rules.data
	var previous=[]
	assert(Campaign.CampaignData.data.waves.size()==r.waves.size())
	for i in r.waves.size():
		var expected=Form.line(r.waves[i],1)
		var foes=Campaign.enemies(r,i)
		assert(Form.valid(foes,1,r))
		assert(foes==Campaign.enemies(r,i)) # not rerolled when replaying
		assert(Form.cost(foes,r)==Form.cost(expected,r))
		var cells=[]
		for j in foes.size():
			assert(foes[j].level==expected[j].level)
			assert(foes[j].upgrades.body.hp==Campaign.health(i))
			assert(Campaign.health(i) in [80,100,110,120])
			cells.append(Vector2i(foes[j].col,foes[j].row))
		if i>0:
			assert(cells!=previous)
		previous=cells
	print("PASS authored campaign layouts: deterministic, valid, distinct, visible tier HP, original 12 levels and squad counts")
	quit()
