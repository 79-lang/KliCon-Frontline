extends RefCounted
const Progress=preload("progress.gd")
const HQ=preload("../data/headquarters.json")
const OFFERS=preload("../data/upgrades.json")
const Form=preload("formation.gd")
const Vehicles=preload("vehicle_rules.gd")

static func capacity(level):
	return int(HQ.data.capacity[level-1]) if level>=1 and level<=HQ.data.capacity.size() else 0

static func quote(profile,r,key):
	var level=profile.levels.get(key,0)
	var options=r.classes.get(key,{})
	var offer=OFFERS.data.get(key,{}).get(str(level+1),{})
	if (level<=0 and not Vehicles.eligible(profile,key)) or offer.is_empty() or not options.has(str(level+1)):
		return {}
	var cost=offer.get("cost")
	var rank_wave=int(offer.get("required_wave",0))
	return {"level":level+1,"cost":cost,"hq":offer.required_hq,"eligible":profile.hq>=offer.required_hq and profile.cleared>=rank_wave,
		"affordable":cost!=null and int(cost)>=0 and profile.coins>=int(cost),"rank_wave":Vehicles.unlock_after(key) if level==0 else rank_wave}

static func apply_debug(c,key,n):
	if not OS.is_debug_build() or OS.get_name()=="Android":
		return false
	return apply_change(c,key,n,0)

static func hq_unlock_wave(level):
	return int(HQ.data.get("after_waves",{}).get(str(level),0))

static func hq_quote(profile):
	var n=profile.hq+1
	var cost=HQ.data.get("offers",{}).get(str(n))
	var gate=hq_unlock_wave(n)
	if profile.cleared<gate or profile.experience()<gate*Progress.XP_PER_WAVE or capacity(n)==0 or cost==null or int(cost)<0:
		return {}
	return {"level":n,"cost":int(cost),"capacity":capacity(n),"affordable":profile.coins>=int(cost)}

static func medical_quote(profile):
	var n=profile.medical+1
	if not profile.medical_available() or n>2 or (n==2 and (profile.cleared<Progress.MEDICAL_UPGRADE or profile.hq<2)):
		return {}
	var cost=12 if n==1 else 18
	return {"level":n,"cost":cost,"interval":Progress.Logistics.medical_interval(n),"affordable":profile.coins>=cost}

static func purchase_medical(c):
	if c.screen not in ["base","development"] or c.modal!="" or not c.progress.writable:
		return false
	var p=c.progress
	var offer=medical_quote(p)
	if offer.is_empty() or not offer.affordable:
		return false
	var old=p.medical
	var old_time=p.logistics.medical_at
	var coins=p.coins
	p.medical=offer.level
	p.logistics.medical_at=p.logistics.clock() if p.logistics.wounded>0 else 0
	p.coins-=offer.cost
	if not p.save_team(c.team,c.r):
		p.medical=old
		p.logistics.medical_at=old_time
		p.coins=coins
		return false
	c.hint=""
	c.queue_redraw()
	return true

static func purchase_hq(c):
	if c.screen not in ["base","development"] or c.modal!="":
		return false
	var offer=hq_quote(c.progress)
	if offer.is_empty() or not offer.affordable:
		return false
	return apply_change(c,"hq",offer.level,offer.cost)

static func purchase(c,key):
	if c.screen!="upgrades" or c.modal!="":
		return false
	var offer=quote(c.progress,c.r,key)
	if offer.is_empty() or not offer.eligible or not offer.affordable:
		return false
	return apply_change(c,key,offer.level,int(offer.cost))

static func apply_change(c,key,n,cost):
	if c.screen not in ["base","deploy","upgrades","development"] or c.modal!="" or not c.progress.writable or cost<0 or c.progress.coins<cost:
		return false
	var next=c.team.duplicate(true)
	var p=c.progress
	var old_hq=p.hq
	var old_logistics=p.logistics.snapshot()
	var old_coins=p.coins
	var old_levels=p.levels.duplicate()
	if key=="hq":
		if capacity(n)==0 or next.size()>capacity(n):
			return false
		p.hq=n
		if n<old_hq:
			p.logistics.personnel=mini(p.logistics.personnel,p.logistics.personnel_capacity(n))
			p.logistics.wounded=mini(p.logistics.wounded,p.logistics.personnel)
		p.logistics.recruit_at=p.logistics.clock() if p.logistics.personnel<p.logistics.personnel_capacity(n) else 0
	else:
		if not c.r.classes.get(key,{}).has(str(n)):
			return false
		for s in next:
			if s.class_id==key:
				s.level=n
		p.levels[key]=n
	p.coins-=cost
	if not p.save_team(next,c.r):
		p.hq=old_hq
		p.logistics.restore(old_logistics,old_hq)
		p.coins=old_coins
		p.levels=old_levels
		return false
	c.cancel_drag()
	c.team=next
	c.hint=""
	c.queue_redraw()
	return true
