extends RefCounted

static func choose(f, fighters, live, rules):
	if f.target>=0:
		var old=fighters[f.target]
		if old.hp>0 and f.distance(old)<=f.gun.range+rules.epsilon:
			return old
	var nearest=null
	var best=INF
	for other in live:
		if other.side==f.side:
			continue
		var key=roundi(f.distance(other)*rules.precision)
		if key<best or (key==best and other.id<nearest.id):
			nearest=other
			best=key
	return nearest

static func advance(f, enemy, d, dt):
	var ratio=minf(f.body.speed*dt,d-f.gun.range)/d
	return [f.x+(enemy.x-f.x)*ratio,f.y+(enemy.y-f.y)*ratio]

static func damage(gun,armor,u,v):
	if u>=gun.accuracy:
		return 0.0
	var card_bonus=gun.get("armored_card_bonus",1.0) if armor>0 else 1.0
	return gun.damage*(gun.low+gun.spread*v)*(gun.armor_scale/(gun.armor_scale+armor))*card_bonus
