extends RefCounted
# Fictional camp resources, deliberately abstract. No permanent unit-level damage
# or paid consumables are simulated during the training campaign.
const MAX_READINESS=100
const MAX_OFFLINE_SECONDS=86400
const SUPPLY_INTERVAL=5
const SUPPLY_BATCH=[30,50]
const SUPPLY_CAPACITY=[240,320]
const HEAL_INTERVAL=[15,10,5]
var personnel=30 # Includes wounded personnel.
var wounded=0
var supplies=SUPPLY_CAPACITY[0]
# Anchor timestamps are integer seconds; zero means no outstanding recovery.
var medical_at=0
var supply_at=0
var recruit_at=0
var vehicle_readiness=100
var warehouse_level=1
var garage_level=1
const WAREHOUSE_WAVE=8
const GARAGE_WAVE=12

static func personnel_capacity(hq):
	return 30+10*maxi(0,int(hq)-1)

func supply_capacity():
	return SUPPLY_CAPACITY[warehouse_level-1]

static func clock():
	return int(Time.get_unix_time_from_system())

static func medical_interval(level):
	return HEAL_INTERVAL[clampi(int(level),0,2)]

func supply_batch():
	return SUPPLY_BATCH[warehouse_level-1]

# Periodic recovery while in camp, plus bounded elapsed time on reload.
# Explicit time input permits deterministic tests without artificial waiting.
static func recruitment_interval(hq):
	return maxi(4,10-2*(int(hq)-1))

func recover(medical_level,hq,now=-1):
	if now<0: now=clock()
	var old=snapshot()
	var camp_limit=personnel_capacity(hq)
	if personnel>=camp_limit:
		recruit_at=0
	else:
		if recruit_at<=0 or recruit_at>now: recruit_at=now
		var recruit_seconds=recruitment_interval(hq)
		var recruits=int(mini(now-recruit_at,MAX_OFFLINE_SECONDS)/recruit_seconds)
		personnel=mini(camp_limit,personnel+recruits)
		recruit_at=recruit_at+recruits*recruit_seconds if personnel<camp_limit else 0
	if wounded<=0:
		medical_at=0
	else:
		if medical_at<=0 or medical_at>now: medical_at=now
		var interval=medical_interval(medical_level)
		var healed=int(mini(now-medical_at,MAX_OFFLINE_SECONDS)/interval)
		wounded=maxi(0,wounded-healed)
		medical_at=medical_at+healed*interval if wounded>0 else 0
	if supplies>=supply_capacity():
		supply_at=0
	else:
		if supply_at<=0 or supply_at>now: supply_at=now
		var ticks=int(mini(now-supply_at,MAX_OFFLINE_SECONDS)/SUPPLY_INTERVAL)
		supplies=mini(supply_capacity(),supplies+ticks*supply_batch())
		supply_at=supply_at+ticks*SUPPLY_INTERVAL if supplies<supply_capacity() else 0
	return old!=snapshot()

func next_recruit_tick(hq,now=-1):
	if personnel>=personnel_capacity(hq): return 0
	if now<0: now=clock()
	return maxi(0,recruitment_interval(hq)-maxi(0,now-recruit_at)) if recruit_at>0 else recruitment_interval(hq)

func next_medical_tick(level,now=-1):
	if wounded<=0: return 0
	if now<0: now=clock()
	return maxi(0,medical_interval(level)-maxi(0,now-medical_at)) if medical_at>0 else medical_interval(level)

func next_supply_tick(now=-1):
	if supplies>=supply_capacity(): return 0
	if now<0: now=clock()
	return maxi(0,SUPPLY_INTERVAL-maxi(0,now-supply_at)) if supply_at>0 else SUPPLY_INTERVAL

# End every battle with a fresh recovery clock. Supplies are only replenished
# off the field; wounds and ammunition spent during a battle are durable.
func restart_recovery_clocks(now=-1,hq=1):
	if now<0: now=clock()
	recruit_at=now if personnel<personnel_capacity(hq) else 0
	medical_at=now if wounded>0 else 0
	supply_at=now if supplies<supply_capacity() else 0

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
	return {"personnel":personnel,"wounded":wounded,"supplies":supplies,"vehicle_readiness":vehicle_readiness,"warehouse_level":warehouse_level,"garage_level":garage_level,"medical_at":medical_at,"supply_at":supply_at,"recruit_at":recruit_at}

func restore(value,hq):
	if not value is Dictionary or value.size() not in [4,6,8,9] or not integer(value.get("personnel"),0,personnel_capacity(hq)):
		return false
	var wl=value.get("warehouse_level",1)
	var gl=value.get("garage_level",1)
	if value.size()>=6 and (not value.has("warehouse_level") or not value.has("garage_level")):
		return false
	if not integer(wl,1,2) or not integer(gl,1,2):
		return false
	if not integer(value.get("wounded"),0,value.personnel) or not integer(value.get("supplies"),0,SUPPLY_CAPACITY[int(wl)-1]) or not integer(value.get("vehicle_readiness"),0,MAX_READINESS):
		return false
	if value.size()>=8 and (not value.has("medical_at") or not value.has("supply_at")):
		return false
	if value.size()==9 and not value.has("recruit_at"):
		return false
	var ra=value.get("recruit_at",0)
	var ma=value.get("medical_at",0)
	var sa=value.get("supply_at",0)
	if not integer(ra,0,4102444800) or not integer(ma,0,4102444800) or not integer(sa,0,4102444800):
		return false
	personnel=int(value.personnel)
	wounded=int(value.wounded)
	supplies=int(value.supplies)
	vehicle_readiness=int(value.vehicle_readiness)
	warehouse_level=int(wl)
	garage_level=int(gl)
	recruit_at=int(ra)
	medical_at=int(ma)
	supply_at=int(sa)
	return true

func reset(hq):
	warehouse_level=1
	garage_level=1
	personnel=personnel_capacity(hq)
	wounded=0
	supplies=SUPPLY_CAPACITY[0]
	vehicle_readiness=MAX_READINESS
	medical_at=0
	supply_at=0
	recruit_at=0

func minimum_supply(team,r):
	return mini(supply_capacity(),maxi(5,5*squad_personnel(team,r)))

func can_deploy(team,r,hq):
	var n=squad_personnel(team,r)
	return n>0 and n<=personnel_capacity(hq) and n<=ready_personnel() and supplies>=minimum_supply(team,r) and (vehicle_count(team)==0 or vehicle_readiness>=20)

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
		"Headquarters": return {"amount":personnel_capacity(profile.hq)-personnel,"available":false}
		"Medical": return {"amount":wounded,"available":false}
		"Warehouse": return {"amount":supply_capacity()-supplies,"available":false}
		"Garage": return {"amount":MAX_READINESS-vehicle_readiness,"available":has_vehicles(profile)}
	return {"amount":0,"available":false}

func perform(profile,facility):
	var offer=quote(profile,facility)
	if not profile.writable or not offer.available or offer.amount<=0:
		return false
	var old=snapshot()
	match facility:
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
		supply_at=clock() if supplies<supply_capacity() else 0
	else:
		garage_level=2
	profile.coins-=offer.cost
	if not profile.save():
		restore(old,profile.hq)
		profile.coins=prior
		return false
	return true

# A legacy caller may ask for emergency preparation; this never creates
# free instant personnel, healing, or ammunition. Timed recovery applies
# only to available elapsed time.
func emergency_prepare(profile,team,r):
	profile.refresh_logistics()
	return can_deploy(team,r,profile.hq)
