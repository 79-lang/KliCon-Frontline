extends RefCounted
const Service=preload("../combat/upgrades.gd")
const TITLES={"hq":"ШТАБ","infantry":"ПЕХОТА","tanks":"ТАНКИ","apc":"БТР","artillery":"АРТИЛЛЕРИЯ","helicopters":"ВЕРТОЛЁТЫ","aircraft":"САМОЛЁТЫ","medical":"МЕДПУНКТ","warehouse":"СКЛАД","garage":"ГАРАЖ"}
const CONFIRM=Rect2(130,1100,820,125)
const CANCEL=Rect2(130,1250,820,125)

static func active(c):
	return c.modal.begins_with("purchase_") and TITLES.has(c.modal.trim_prefix("purchase_"))

static func quote(c,key):
	if key in ["warehouse","garage"]:
		return c.progress.logistics.upgrade_quote(c.progress,key)
	return Service.medical_quote(c.progress) if key=="medical" else (Service.hq_quote(c.progress) if key=="hq" else Service.quote(c.progress,c.r,key))

static func request(c,key):
	var offer=quote(c,key)
	if offer.is_empty():
		c.hint="Улучшение недоступно"
	elif not offer.get("eligible",true):
		c.hint="Требуется более высокий уровень штаба"
	elif not offer.affordable:
		c.hint="Недостаточно монет"
	else:
		c.modal="purchase_"+key
		c.hint=""
	c.queue_redraw()

static func click(c,p):
	if CANCEL.has_point(p):
		c.modal=""
	elif CONFIRM.has_point(p):
		var key=c.modal.trim_prefix("purchase_")
		c.modal=""
		var ok=false
		if key in ["warehouse","garage"]:
			ok=c.screen in ["base","development"] and c.progress.logistics.purchase_upgrade(c.progress,key)
		else:
			ok=Service.purchase_medical(c) if key=="medical" else (Service.purchase_hq(c) if key=="hq" else Service.purchase(c,key))
		if not ok:
			c.hint="Покупка не выполнена. Монеты сохранены"
	c.queue_redraw()

static func draw_dialog(c):
	var key=c.modal.trim_prefix("purchase_")
	var offer=quote(c,key)
	c.draw_rect(c.modal_backdrop(),Color("010914d9"))
	c.panel(Rect2(78,490,924,940),Color("0b192d"))
	c.label(95,585,890,"ПОДТВЕРЖДЕНИЕ",49,c.GOLD)
	c.label(95,672,890,{"medical":"MEDICAL","warehouse":"WAREHOUSE","garage":"GARAGE"}.get(key,TITLES[key]) if c.locale.language=="en" else TITLES[key],55)
	if not offer.is_empty():
		var old=1 if key in ["warehouse","garage"] else (c.progress.medical if key=="medical" else (c.progress.hq if key=="hq" else c.progress.levels[key]))
		c.label(95,755,890,"Открыть уровень %d"%offer.level if old==0 else "Уровень %d → %d"%[old,offer.level],51,c.GOLD)
		if key=="warehouse":
			c.label(95,844,890,("Capacity: %d → %d" if c.locale.language=="en" else "Ёмкость: %d → %d")%[c.progress.logistics.SUPPLY_CAPACITY[0],c.progress.logistics.SUPPLY_CAPACITY[1]],41)
			c.label(95,895,890,("+%d → +%d / %d sec" if c.locale.language=="en" else "+%d → +%d / %d сек.")%[c.progress.logistics.SUPPLY_BATCH[0],c.progress.logistics.SUPPLY_BATCH[1],c.progress.logistics.SUPPLY_INTERVAL],34)
		elif key=="garage":
			c.label(95,844,890,"Readiness loss −25%" if c.locale.language=="en" else "Потеря готовности −25%",41)
		elif key=="medical":
			c.label(95,844,890,("Healing: %d → %d sec/person" if c.locale.language=="en" else "Лечение: %d → %d сек./чел.")%[c.progress.logistics.medical_interval(c.progress.medical),offer.interval],41)
		elif key in ["hq","infantry"]:
			var before=c.capacity() if key=="hq" else c.r.classes.infantry[str(old)].offsets.size()
			var after=offer.capacity if key=="hq" else c.r.classes.infantry[str(offer.level)].offsets.size()
			c.label(95,844,890,("Отрядов: " if key=="hq" else "Бойцов в отряде: ")+"%d → %d"%[before,after],43)
		else:
			var after=c.r.bodies[c.r.classes[key][str(offer.level)].body]
			if old==0:
				c.label(95,844,890,"HP: %d • Урон: %d"%[after.hp,c.r.weapons[after.weapon].damage],41)
			else:
				var before=c.r.bodies[c.r.classes[key][str(old)].body]
				c.label(95,844,890,"HP: %d → %d • Урон: %d → %d"%[before.hp,after.hp,c.r.weapons[before.weapon].damage,c.r.weapons[after.weapon].damage],41)
		c.label(95,938,890,"Стоимость: %d ●"%offer.cost,45,c.GOLD)
		c.tile(CONFIRM,"КУПИТЬ • %d ●"%offer.cost,true,offer.affordable and offer.get("eligible",true),44)
	c.tile(CANCEL,"ОТМЕНА",false,true,43)
