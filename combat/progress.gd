extends RefCounted
const Logistics=preload("logistics.gd")
var logistics=Logistics.new()
var logistics_dirty=false
const ARMY=preload("../data/army.json")
const HQ=preload("../data/headquarters.json")
const Form=preload("formation.gd")
const Vehicles=preload("vehicle_rules.gd")
# Experience is derived from cleared unique waves, the durable source of first wins.
# Replays grant only coins; old saves retain their rank via proportionally scaled XP.
const XP_PER_WAVE=150
const FIRST_WIN_BONUS=6
const REPEAT_BASE=6
const RANKS=[
	{"id":"recruit","ru":"Новобранец","en":"Recruit","xp":0},
	{"id":"corporal","ru":"Ефрейтор","en":"Corporal","xp":750},
	{"id":"sergeant","ru":"Сержант","en":"Sergeant","xp":1200},
	{"id":"lieutenant","ru":"Лейтенант","en":"Lieutenant","xp":1800},
	{"id":"captain","ru":"Капитан","en":"Captain","xp":2400},
	{"id":"major","ru":"Майор","en":"Major","xp":3000}
]
const MEDICAL_UNLOCK=6
const MEDICAL_UPGRADE=10
var medical=0
var hq=1
var sandbox=false
var cleared=0
var coins=0
var reward=0
var first_victory=false
var path="user://frontline.json"
var levels={}
var writable=true
# null = an old profile with no recorded formation; [] = an intentionally empty army.
var deployment=null
var recovered_deployment=false

func medical_available():
	return cleared>=MEDICAL_UNLOCK

func medical_bonus():
	return 0 # Legacy API; medical care no longer grants currency.

func refresh_logistics(now=-1):
	if not writable: return false
	var old=logistics.snapshot()
	if not logistics.recover(medical,hq,now): return false
	if not save():
		logistics.restore(old,hq)
		return false
	return true

func experience():
	return maxi(0,cleared)*XP_PER_WAVE

func rank_index():
	var index=0
	for i in RANKS.size():
		if experience()>=RANKS[i].xp:
			index=i
	return index

func rank():
	return RANKS[rank_index()].id

func rank_name(language="ru"):
	return RANKS[rank_index()].get(language,RANKS[rank_index()].ru)

func next_rank_xp():
	var index=rank_index()+1
	return RANKS[index].xp if index<RANKS.size() else 0

func restore(r):
	hq=int(HQ.data.default_level)
	logistics.reset(hq)
	logistics_dirty=false
	medical=0
	coins=int(r.coins)
	cleared=0
	reward=0
	first_victory=false
	writable=true
	deployment=null
	recovered_deployment=false
	levels.clear()
	for key in ARMY.data.order:
		levels[key]=int(ARMY.data.defaults[key])
	if sandbox or not FileAccess.file_exists(path):
		return
	var d=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or typeof(d.get("schema")) not in [TYPE_INT,TYPE_FLOAT] or d.schema not in [1.0,2.0,3.0] or not d.has("cleared") or not d.has("coins"):
		writable=false
		return
	if typeof(d.coins) not in [TYPE_FLOAT,TYPE_INT] or typeof(d.cleared) not in [TYPE_FLOAT,TYPE_INT]:
		writable=false
		return
	cleared=clampi(int(d.cleared),0,r.waves.size())
	coins=maxi(0,int(d.coins))
	if d.schema>=2 and not d.get("levels") is Dictionary:
		writable=false
		return
	if d.schema==3:
		if typeof(d.get("hq")) not in [TYPE_FLOAT,TYPE_INT] or d.hq<1 or d.hq>HQ.data.capacity.size():
			writable=false
			return
		hq=int(d.hq)
	logistics.reset(hq)
	if d.has("logistics") and not logistics.restore(d.logistics,hq):
		writable=false
		return
	if d.has("medical"):
		var m=d.medical
		if typeof(m) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(m)) or m!=floorf(float(m)) or m<0 or m>2 or (m>0 and not medical_available()) or (m==2 and cleared<MEDICAL_UPGRADE):
			writable=false
			return
		medical=int(m)
	# Schema 1 and partially populated old profiles began with infantry II.
	if d.schema==1:
		levels["infantry"]=2
	if d.get("levels") is Dictionary:
		for key in levels:
			var fallback=2 if key=="infantry" else levels[key]
			if typeof(d.levels.get(key,fallback)) not in [TYPE_INT,TYPE_FLOAT]:
				writable=false
				return
			var n=int(d.levels.get(key,fallback))
			if r.classes.get(key,{}).has(str(n)):
				# Keep old v0.3 purchases, but new classes cannot appear early.
				if key not in ["artillery","helicopters","aircraft"] or cleared>=Vehicles.unlock_after(key):
					levels[key]=n

	if not logistics.valid_upgrades(self):
		writable=false
		return
	if d.has("deployment"):
		var restored=decode_deployment(d.deployment,r)
		if restored==null:
			recovered_deployment=true
		else:
			deployment=encode_deployment(restored)
	if d.schema<3:
		save()
	refresh_logistics()

func encode_deployment(team):
	var placements=[]
	for s in team:
		placements.append({"class_id":s.class_id,"col":s.col,"row":s.row})
	return placements

func decode_deployment(value,r):
	if not value is Array or value.size()>int(HQ.data.capacity[hq-1]):
		return null
	var team=[]
	for item in value:
		if not item is Dictionary or not item.get("class_id") is String:
			return null
		var x=item.get("col")
		var y=item.get("row")
		if typeof(x) not in [TYPE_INT,TYPE_FLOAT] or typeof(y) not in [TYPE_INT,TYPE_FLOAT]:
			return null
		if float(x)!=floorf(float(x)) or float(y)!=floorf(float(y)):
			return null
		var key=item.class_id
		if key=="aircraft":
			if not Form.is_air_cell(int(x),int(y),0):
				return null
		elif x<0 or x>=Form.COLS or y<0 or y>=Form.ROWS:
			return null
		var level=levels.get(key,0)
		if level<=0 or not r.classes.get(key,{}).has(str(level)):
			return null
		team.append({"side":0,"class_id":key,"level":level,"col":int(x),"row":int(y),"squad_id":Form.cell_id(int(x),int(y))})
	if not team.is_empty() and not Form.player(team,0,r,int(HQ.data.capacity[hq-1]),levels):
		return null
	return team

func restored_team(r):
	return decode_deployment(deployment,r) if deployment!=null else null

func save_team(team,r):
	if not writable or (not team.is_empty() and not Form.player(team,0,r,int(HQ.data.capacity[hq-1]),levels)):
		return false
	var old=deployment
	deployment=encode_deployment(team)
	if not save():
		deployment=old
		return false
	recovered_deployment=false
	return true

func save():
	if sandbox:
		return true
	if not writable:
		return false
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:
		return false
	var payload={"schema":3,"hq":hq,"medical":medical,"logistics":logistics.snapshot(),"cleared":cleared,"coins":coins,"levels":levels}
	if deployment!=null:
		payload["deployment"]=deployment
	f.store_string(JSON.stringify(payload))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

static func first_win_reward(r,wave):
	return maxi(1,int(r.first_reward+(wave+1)*r.get("reward_wave_step",0))+FIRST_WIN_BONUS)

static func repeat_win_reward(wave):
	return REPEAT_BASE+floori(maxi(0,wave)/4.0)

func accept_logistics(result,wave,side,r,sim,team):
	if wave<0 or wave>=r.waves.size() or wave>cleared or not writable:
		return false
	var before=logistics.snapshot()
	logistics.apply_battle(sim,team,r,side)
	logistics.restart_recovery_clocks(-1,hq)
	logistics_dirty=before!=logistics.snapshot()
	var ok=accept(result,wave,side,r)
	if not ok: logistics.restore(before,hq)
	logistics_dirty=false
	return ok

func accept(result,wave,side,r):
	reward=0
	first_victory=false
	if wave<0 or wave>=r.waves.size() or wave>cleared:
		return false
	if result.winner_side!=side:
		return save() if logistics_dirty else true
	var old_coins=coins
	var old_cleared=cleared
	var first=wave==cleared
	reward=first_win_reward(r,wave) if first else repeat_win_reward(wave)
	coins+=reward
	cleared=maxi(cleared,wave+1)
	if (coins!=old_coins or cleared!=old_cleared or logistics_dirty) and not save():
		coins=old_coins
		cleared=old_cleared
		reward=0
		return false
	first_victory=first
	return true
