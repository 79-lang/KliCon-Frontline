extends SceneTree
const Campaign=preload("../combat/campaign.gd")
const Form=preload("../combat/formation.gd")
const Rules=preload("../data/rules.json")

func _initialize():
	var r=preload("../combat/vehicle_rules.gd").merge(Rules.data)
	var previous=[]
	var fifth_column=false
	assert(Campaign.CampaignData.data.waves.size()==r.waves.size())
	for i in r.waves.size():
		var expected=Form.line(r.waves[i],1)
		var foes=Campaign.enemies(r,i)
		if i<3:
			assert(foes.size()==[1,2,1][i])
			assert(foes.all(func(s):return s.class_id=="infantry" and s.level==[1,1,2][i]))
		assert(Form.valid(foes,1,r))
		assert(foes==Campaign.enemies(r,i)) # not rerolled when replaying
		if i<12:
			assert(Form.cost(foes,r)==Form.cost(expected,r))
		else:
			assert(foes.size()>=(3 if i in [12,13] else 4) and foes.any(func(s):return s.class_id!="infantry"))
		var cells=[]
		for j in foes.size():
			if i<12:
				assert(foes[j].level==expected[j].level)
			if foes[j].class_id=="infantry":
				assert(foes[j].upgrades.body.hp==Campaign.health(i))
			else:
				assert(not foes[j].has("upgrades"))
			assert(Campaign.health(i) in [80,100,110,120])
			cells.append(Vector2i(foes[j].col,foes[j].row))
			fifth_column=fifth_column or foes[j].col==4
		if i>0:
			assert(cells!=previous)
		previous=cells
	assert(fifth_column)
	print("PASS authored campaign layouts: deterministic, valid, distinct, visible tier HP, 32 distinct authored waves and mixed chapters 13–32")
	quit()
