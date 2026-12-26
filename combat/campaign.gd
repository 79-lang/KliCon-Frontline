extends RefCounted
const Form=preload("formation.gd")
const CampaignData=preload("../data/campaign_layouts.json")

# Authored mobile-game grid patterns. The former line composition remains the
# source of squad levels, so existing saved wave indexes/rewards keep meaning.
static func enemies(r,i):
	var entries=CampaignData.data.waves
	if i>=entries.size():
		return Form.line(r.waves[i],1)
	var entry=entries[i]
	if entry.has("units"):
		var result=[]
		for u in entry.units:
			var col=int(u.col)
			var row=int(u.row)
			var squad={"side":1,"class_id":u.class_id,"level":int(u.level),"col":col,"row":row,"squad_id":Form.cell_id(col,row)}
			if u.class_id=="infantry":
				squad.upgrades={"body":{"hp":health(i)}}
			result.append(squad)
		return result
	var team=Form.line(r.waves[i],1)
	for j in team.size():
		if j<entry.cells.size():
			var p=entry.cells[j]
			team[j].col=int(p[0])
			team[j].row=int(p[1])
		team[j].upgrades={"body":{"hp":health(i)}}
	return team

static func health(i):
	var entries=CampaignData.data.waves
	if i<0 or i>=entries.size():
		return 100
	return int(CampaignData.data.tiers[entries[i].tier])

# Vehicle HP follows each vehicle's game body rather than infantry tier.
static func enemy_header(r,i):
	var team=enemies(r,i)
	var classes={}
	for squad in team:
		var body=r.bodies[r.classes[squad.class_id][str(squad.level)].body]
		classes[squad.class_id]=int(squad.get("upgrades",{}).get("body",{}).get("hp",body.hp))
	if classes.has("tanks") and classes.has("apc"):
		return "ПЕХ. %d HP/боец • ТАНК %d HP/ед. • БТР %d HP/ед."%[classes.infantry,classes.tanks,classes.apc]
	if classes.has("tanks"):
		return "ПЕХ. %d HP/боец • ТАНК %d HP/ед."%[classes.infantry,classes.tanks]
	if classes.has("apc"):
		return "ПЕХ. %d HP/боец • БТР %d HP/ед."%[classes.infantry,classes.apc]
	return "ПРОТИВНИК • %d HP/боец"%health(i)

static func chapter_message(i):
	if i==11:
		return "ГЛАВА II • Конвой Союза у границы"
	if i==15:
		return "КОНВОЙ СПАСЁН • Глава III: Долина света"
	if i==19:
		return "РЕЛЕЙНАЯ СТАНЦИЯ ВОССТАНОВЛЕНА"
	if i==23:
		return "ДОЛИНА СВЕТА • Связь восстановлена"
	if i==27:
		return "ГЛАВА IV • Северный рубеж"
	if i==31:
		return "СЕВЕРНЫЙ РУБЕЖ • Путь открыт"
	return ""
