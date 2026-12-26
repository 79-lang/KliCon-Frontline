extends RefCounted
# Fictional camp resources, deliberately abstract. No permanent unit-level damage
# or paid consumables are simulated during the training campaign.
const MAX_READINESS=100
var personnel=30 # Includes wounded personnel.
var wounded=0
var supplies=100
var vehicle_readiness=100
var warehouse_level=1
var garage_level=1
const WAREHOUSE_WAVE=8
const GARAGE_WAVE=12

static func personnel_capacity(hq):
	return 30+10*maxi(0,int(hq)-1)

func supply_capacity():
	return MAX_READINESS+25*(warehouse_level-1)

func ready_personnel():
	return personnel-wounded

static func squad_personnel(team,r):
	var n=0
	for s in team:
		var spec=r.classes.get(s.class_id,{}).get(str(s.level),{})
		n+=spec.get("offsets",[]).size()
		if s.class_id=="apc":
			n+=clampi(int(s.level),1,2)
	return n

static func vehicle_count(team):
	var n=0
	for s in team:
		if s.class_id!="infantry": n+=1
	return n

static func has_vehicles(profile):
	for key in profile.levels:
		if key!="infantry" and profile.levels[key]>0:
			return true
	return false

static func integer(n,lo,hi):
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and n==floorf(float(n)) and n>=lo and n<=hi

func snapshot():
	return {"personnel":personnel,"wounded":wounded,"supplies":supplies,"vehicle_readiness":vehicle_readiness,"warehouse_level":warehouse_level,"garage_level":garage_level}

func restore(value,hq):
	if not value is Dictionary or value.size() not in [4,6] or not integer(value.get("personnel"),0,personnel_capacity(hq)):
		return false
	var wl=value.get("warehouse_level",1)
	var gl=value.get("garage_level",1)
	if value.size()==6 and (not value.has("warehouse_level") or not value.has("garage_level")):
		return false
	if not integer(wl,1,2) or not integer(gl,1,2):
		return false
	if not integer(value.get("wounded"),0,value.personnel) or not integer(value.get("supplies"),0,MAX_READINESS+25*(int(wl)-1)) or not integer(value.get("vehicle_readiness"),0,MAX_READINESS):
		return false
	personnel=int(value.personnel)
	wounded=int(value.wounded)
	supplies=int(value.supplies)
	vehicle_readiness=int(value.vehicle_readiness)
	warehouse_level=int(wl)
	garage_level=int(gl)
	return true

func reset(hq):
	warehouse_level=1
	garage_level=1
	personnel=personnel_capacity(hq)
	wounded=0
	supplies=MAX_READINESS
	vehicle_readiness=MAX_READINESS

func can_deploy(team,r,hq):
	var n=squad_personnel(team,r)
	return n>0 and n<=personnel_capacity(hq) and n<=ready_personnel() and supplies>=mini(MAX_READINESS,5*n) and (vehicle_count(team)==0 or vehicle_readiness>=20)

# Battle actors are counted once; passengers were already reserved in their APC.
# A defeated actor may return as wounded; living severely depleted actors also
# require care. One vacancy per three defeated actors is restored by recruitment.
func apply_battle(sim,team,r,side):
	if sim==null: return
	var reserved=squad_personnel(team,r)
	var defeated=0
	var injuries=0
	var vehicles=0
	var damage=0.0
	for actor in sim.fighters:
		if actor.side!=side: continue
		var fraction=clampf(actor.hp/maxf(1.0,float(actor.body.hp)),0,1)
		if fraction==0: defeated+=1
		elif fraction<0.5: injuries+=1
		if actor.class_id!="infantry":
			vehicles+=1
			damage+=1-fraction
	var affected=mini(reserved,mini(ready_personnel(),defeated+injuries))
	var vacancies=mini(affected,defeated/3)
	personnel-=vacancies
	wounded=clampi(wounded+affected-vacancies,0,personnel)
	var used=int(sim.shared_spent) if sim.shared_supply>=0 else mini(25,3+ceili(float(sim.spent[side])*0.5))
	supplies=maxi(0,supplies-used)
	if vehicles>0:
		vehicle_readiness=maxi(0,vehicle_readiness-ceili((40.0 if garage_level==1 else 30.0)*damage/vehicles))

# Service actions are always free. Paid HQ/medical upgrades are separate;
# players never pay mandatory resources to replay or to escape a depleted camp.
func quote(profile,facility):
	match facility:
		"Headquarters": return {"amount":personnel_capacity(profile.hq)-personnel,"available":true}
		"Medical": return {"amount":wounded,"available":true}
		"Warehouse": return {"amount":supply_capacity()-supplies,"available":true}
		"Garage": return {"amount":MAX_READINESS-vehicle_readiness,"available":has_vehicles(profile)}
	return {"amount":0,"available":false}

func perform(profile,facility):
	var offer=quote(profile,facility)
	if not profile.writable or not offer.available or offer.amount<=0:
		return false
	var old=snapshot()
	match facility:
		"Headquarters": personnel=personnel_capacity(profile.hq)
		"Medical": wounded=0
		"Warehouse": supplies=supply_capacity()
		"Garage": vehicle_readiness=MAX_READINESS
	if not profile.save():
		restore(old,profile.hq)
		return false
	return true

func valid_upgrades(profile):
	return (warehouse_level==1 or (profile.hq>=2 and profile.cleared>=WAREHOUSE_WAVE)) and (garage_level==1 or (profile.hq>=2 and profile.cleared>=GARAGE_WAVE and has_vehicles(profile)))

func upgrade_quote(profile,key):
	var warehouse=key=="warehouse"
	if key not in ["warehouse","garage"]:
		return {}
	var old=warehouse_level if warehouse else garage_level
	if old>=2:
		return {}
	var after=WAREHOUSE_WAVE if warehouse else GARAGE_WAVE
	var cost=25 if warehouse else 35
	return {"level":2,"cost":cost,"wave":after,"hq":2,
		"eligible":profile.hq>=2 and profile.cleared>=after and (warehouse or has_vehicles(profile)),
		"affordable":profile.coins>=cost}

func purchase_upgrade(profile,key):
	var offer=upgrade_quote(profile,key)
	if not profile.writable or offer.is_empty() or not offer.eligible or not offer.affordable:
		return false
	var old=snapshot()
	var prior=profile.coins
	if key=="warehouse":
		warehouse_level=2
	else:
		garage_level=2
	profile.coins-=offer.cost
	if not profile.save():
		restore(old,profile.hq)
		profile.coins=prior
		return false
	return true

# Last-resort in training/replays: free readiness preparation for a valid
# roster only, never a coin grant nor a deployment capacity increase.
func emergency_prepare(profile,team,r):
	if can_deploy(team,r,profile.hq): return true
	if squad_personnel(team,r)>personnel_capacity(profile.hq) or team.is_empty() or not profile.writable:
		return false
	var old=snapshot()
	var need=squad_personnel(team,r)
	personnel=maxi(personnel,need)
	wounded=mini(wounded,personnel-need)
	supplies=maxi(supplies,mini(MAX_READINESS,need*5))
	if vehicle_count(team)>0:
		vehicle_readiness=maxi(vehicle_readiness,20)
	if not profile.save():
		restore(old,profile.hq)
		return false
	return true
