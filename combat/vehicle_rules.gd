extends RefCounted
const DATA=preload("../data/vehicles.json")

static func merge(base):
	var result=base.duplicate(true)
	for group in ["classes","bodies","weapons"]:
		result[group].merge(DATA.data[group].duplicate(true))
	return result

static func unlock_after(key):
	return int(DATA.data.unlock_after.get(key,0))

# Rank eligibility is separate from ownership. Buy level I to deploy it.
static func eligible(profile,key):
	var wave=unlock_after(key)
	return wave>0 and profile.cleared>=wave and profile.experience()>=wave*profile.XP_PER_WAVE

# Earlier v0.3 profiles could already own tanks/APCs at waves 4/6. Accept
# those legitimate owned classes without granting anything new on restore.
static func legacy_owned_after(key):
	return int(DATA.data.legacy_owned_after.get(key,0))
