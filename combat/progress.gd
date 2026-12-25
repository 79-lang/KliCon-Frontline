extends RefCounted
const ARMY=preload("../data/army.json")
const HQ=preload("../data/headquarters.json")
var hq=1
var sandbox=false
var cleared=0
var coins=0
var reward=0
var path="user://frontline.json"
var levels={}
var writable=true

func restore(r):
	hq=int(HQ.data.default_level)
	coins=int(r.coins)
	cleared=0
	writable=true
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
	coins=int(d.coins)
	if d.schema>=2 and not d.get("levels") is Dictionary:
		writable=false
		return
	if d.schema==3:
		if typeof(d.get("hq")) not in [TYPE_FLOAT,TYPE_INT] or d.hq<1 or d.hq>HQ.data.capacity.size():
			writable=false
			return
		hq=int(d.hq)
	if d.get("levels") is Dictionary:
		for key in levels:
			if typeof(d.levels.get(key,levels[key])) not in [TYPE_INT,TYPE_FLOAT]:
				writable=false
				return
			var n=int(d.levels.get(key,levels[key]))
			if r.classes.get(key,{}).has(str(n)):
				levels[key]=n

	if d.schema<3:
		save()

func save():
	if sandbox:
		return true
	if not writable:
		return false
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify({"schema":3,"hq":hq,"cleared":cleared,"coins":coins,"levels":levels}))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

func accept(result,wave,side,r):
	reward=0
	if result.winner_side!=side:
		return
	reward=int(r.repeat_reward if wave<cleared else r.first_reward)
	coins+=reward
	cleared=maxi(cleared,wave+1)
	save()
