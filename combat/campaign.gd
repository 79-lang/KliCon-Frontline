extends RefCounted
const Form=preload("formation.gd")
const CampaignData=preload("../data/campaign_layouts.json")

# Authored mobile-game grid patterns. The former line composition remains the
# source of squad levels, so existing saved wave indexes/rewards keep meaning.
static func enemies(r,i):
	var team=Form.line(r.waves[i],1)
	var entries=CampaignData.data.waves
	if i>=entries.size():
		return team
	var entry=entries[i]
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
