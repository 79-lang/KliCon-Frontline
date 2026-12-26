extends RefCounted
const DATA=preload("../data/vehicles.json")

static func merge(base):
	var result=base.duplicate(true)
	for group in ["classes","bodies","weapons"]:
		result[group].merge(DATA.data[group].duplicate(true))
	return result

static func unlock_after(key):
	return int(DATA.data.unlock_after.get(key,0))

static func unlock(profile,r):
	for key in DATA.data.unlock_after:
		if profile.cleared>=unlock_after(key) and r.classes.get(key,{}).has("1"):
			profile.levels[key]=maxi(1,profile.levels.get(key,0))
