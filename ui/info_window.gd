extends RefCounted
const Rail=preload("unit_rail.gd")
const Vehicles=preload("../combat/vehicle_rules.gd")
const NOTE=["","Тяжёлая броня для передовой.","Высадка пехоты при 20 HP.","Огонь по дальним целям.","Воздушная поддержка отрядов.","Удары с воздуха по наземным целям."]
const Map=preload("base_map.gd")
const CLOSE=Rect2(228,1125,624,126)
const SERVICE_ACTION=Rect2(228,907,624,78)
const HQ_ACTION=Rect2(228,1031,624,78)
const Service=preload("../combat/upgrades.gd")

static func click(c,p):
	if CLOSE.has_point(p):
		c.modal=""
	elif c.modal in ["Headquarters","Medical","Warehouse","Garage"] and SERVICE_ACTION.has_point(p):
		c.progress.logistics.perform(c.progress,c.modal)
	elif c.modal in ["Warehouse","Garage"] and HQ_ACTION.has_point(p):
		var key=c.modal.to_lower()
		var offer=c.progress.logistics.upgrade_quote(c.progress,key)
		if not offer.is_empty() and offer.eligible and offer.affordable:
			c.Purchase.request(c,key)
	elif c.modal=="Headquarters" and HQ_ACTION.has_point(p):
		var offer=Service.hq_quote(c.progress)
		if not offer.is_empty() and offer.affordable:
			c.Purchase.request(c,"hq")
	elif c.modal=="Medical" and HQ_ACTION.has_point(p):
		var offer=Service.medical_quote(c.progress)
		if not offer.is_empty() and offer.affordable:
			c.Purchase.request(c,"medical")
	c.queue_redraw()

static func show_hq(c):
	c.draw_rect(c.modal_backdrop(),Color("01091490"))
	c.panel(Rect2(86,532,908,792),Color("0b192dfc"))
	Map.draw_briefcase(c,Rect2(475,552,130,130),c.GOLD)
	c.label(86,725,908,"ШТАБ • УРОВЕНЬ %d"%c.progress.hq,47,c.GOLD)
	var l=c.progress.logistics
	c.label(86,780,908,loc(c,"Лагерь: %d / %d  •  Готовы: %d","Camp: %d / %d  •  Ready: %d")%[l.personnel,l.personnel_capacity(c.progress.hq),l.ready_personnel()],35)
	c.label(86,831,908,loc(c,"На поле: %d / %d отр. • %d чел.","Field: %d / %d squads • %d personnel")%[c.team.size(),c.capacity(),l.squad_personnel(c.team,c.r)],32,c.BLUE)
	c.label(86,876,908,loc(c,"Найм: +1 чел. / %d сек.","Recruit: +1 person / %d sec")%l.recruitment_interval(c.progress.hq),31,c.BLUE)
	draw_service(c,"Headquarters")

	var offer=Service.hq_quote(c.progress)
	if not offer.is_empty():
		c.label(86,1013,908,loc(c,"Отряды %d → %d • Лагерь %d → %d","Squads %d → %d • Camp %d → %d")%[c.capacity(),offer.capacity,l.personnel_capacity(c.progress.hq),l.personnel_capacity(offer.level)],32)
		c.tile(HQ_ACTION,"ПОВЫСИТЬ ШТАБ  •  %d ●"%offer.cost if offer.affordable else "НЕ ХВАТАЕТ МОНЕТ",offer.affordable,offer.affordable,35)
	elif Service.hq_unlock_wave(c.progress.hq+1)>c.progress.cleared:
		var n=c.progress.hq+1
		c.label(86,1013,908,loc(c,"Отряды %d → %d • Лагерь %d → %d","Squads %d → %d • Camp %d → %d")%[c.capacity(),Service.capacity(n),l.personnel_capacity(c.progress.hq),l.personnel_capacity(n)],32)
		c.label(86,1080,908,loc(c,"Волна %d • %s","Wave %d • %s")%[Service.hq_unlock_wave(n),c.Progress.RANKS[{2:1,3:3,4:4}.get(n,0)].get(c.locale.language)],34,c.BLUE)
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
static func loc(c,ru,en):
	return en if c.locale.language=="en" else ru

static func draw_service(c,key):
	var offer=c.progress.logistics.quote(c.progress,key)
	var l=c.progress.logistics
	if key in ["Headquarters","Medical","Warehouse"]:
		var countdown=l.next_recruit_tick(c.progress.hq) if key=="Headquarters" else (l.next_medical_tick(c.progress.medical) if key=="Medical" else l.next_supply_tick())
		var text=loc(c,"СЛЕДУЮЩЕЕ ПОПОЛНЕНИЕ: %d СЕК.","NEXT RECOVERY: %d SEC")%countdown
		if key=="Medical": text=loc(c,"СЛЕДУЮЩЕЕ ЛЕЧЕНИЕ: %d СЕК.","NEXT HEAL: %d SEC")%countdown
		if offer.amount==0: text=loc(c,"ВСЁ ГОТОВО","ALL READY")
		c.tile(SERVICE_ACTION,text,false,false,32)
		return
	var names={"Garage":loc(c,"ПОЧИНИТЬ • +%d%% • БЕСПЛАТНО","REPAIR • +%d%% • FREE")}
	var text=names[key]%offer.amount if offer.amount>0 else loc(c,"ВСЁ ГОТОВО","ALL READY")
	if not offer.available: text=loc(c,"НУЖНА ТЕХНИКА","VEHICLE REQUIRED")
	c.tile(SERVICE_ACTION,text,false,offer.available and offer.amount>0,32)

static func show_service(c,key):
	var l=c.progress.logistics
	var warehouse=key=="Warehouse"
	c.draw_rect(c.modal_backdrop(),Color("01091490"))
	c.panel(Rect2(86,532,908,792),Color("0b192dfc"))
	var title=(loc(c,"СКЛАД • УРОВЕНЬ %d","WAREHOUSE • LEVEL %d")%l.warehouse_level if warehouse else loc(c,"ГАРАЖ • УРОВЕНЬ %d","GARAGE • LEVEL %d")%l.garage_level)
	c.label(86,700,908,title,55,c.GOLD)
	c.label(86,805,908,loc(c,"Боезапас: %d/%d","Ammo: %d/%d")%[l.supplies,l.supply_capacity()] if warehouse else loc(c,"Готовность техники: %d%%","Vehicle readiness: %d%%")%l.vehicle_readiness,42,c.BLUE)
	c.label(86,865,908,loc(c,"Автопополнение: +%d / %d сек.","Automatic refill: +%d / %d sec")%[l.supply_batch(),l.SUPPLY_INTERVAL] if warehouse else loc(c,"Бесплатное восстановление техники","Free vehicle repair"),34)
	draw_service(c,key)
	var upgrade=l.upgrade_quote(c.progress,key.to_lower())
	if not warehouse and not l.has_vehicles(c.progress):
		c.label(86,1045,908,loc(c,"Откроется после покупки техники","Unlocks when you buy a vehicle"),36,c.BLUE)
	elif not upgrade.is_empty():
		var effect=loc(c,"Склад II: %d ед. • +%d/%d сек.","Warehouse II: %d • +%d/%d sec")%[l.SUPPLY_CAPACITY[1],l.SUPPLY_BATCH[1],l.SUPPLY_INTERVAL] if warehouse else loc(c,"Гараж II: −25% потерь готовности","Garage II: −25% readiness loss")
		c.label(86,1013,908,effect,34,c.BLUE)
		if upgrade.eligible:
			c.tile(HQ_ACTION,loc(c,"УЛУЧШИТЬ • %d ●","UPGRADE • %d ●")%upgrade.cost,upgrade.affordable,upgrade.affordable,35)
		else:
			c.label(86,1084,908,loc(c,"Штаб II + волна %d","HQ II + wave %d")%upgrade.wave,36,c.BLUE)
	else:
		c.label(86,1045,908,loc(c,"Максимальный уровень","Maximum level"),36,c.BLUE)
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)

static func show_medical(c):
	c.draw_rect(c.modal_backdrop(),Color("01091490"))
	c.panel(Rect2(86,532,908,792),Color("0b192dfc"))
	Map.draw_medical_icon(c,Rect2(475,550,130,130),c.GOLD)
	c.label(86,725,908,loc(c,"МЕДПУНКТ • УРОВЕНЬ %d","MEDICAL • LEVEL %d")%c.progress.medical,46,c.GOLD)
	c.label(86,786,908,loc(c,"Ранены: %d • Готовы: %d","Wounded: %d • Ready: %d")%[c.progress.logistics.wounded,c.progress.logistics.ready_personnel()],37)
	c.label(86,848,908,loc(c,"Лечение: 1 чел. / %d сек.","Healing: 1 person / %d sec")%c.progress.logistics.medical_interval(c.progress.medical),34,c.BLUE)
	draw_service(c,"Medical")
	var offer=Service.medical_quote(c.progress)
	if not offer.is_empty():
		c.label(86,1013,908,loc(c,"Уровень %d: 1 чел. / %d сек.","Level %d: 1 person / %d sec")%[offer.level,offer.interval],39)
		c.tile(HQ_ACTION,(loc(c,"ОТКРЫТЬ • %d ●","UNLOCK • %d ●") if c.progress.medical==0 else loc(c,"УЛУЧШИТЬ • %d ●","UPGRADE • %d ●"))%offer.cost if offer.affordable else loc(c,"НЕ ХВАТАЕТ МОНЕТ","NOT ENOUGH COINS"),offer.affordable,offer.affordable,35)
	elif not c.progress.medical_available():
		c.label(86,1006,908,loc(c,"Улучшение после волны %d","Upgrade after wave %d")%c.Progress.MEDICAL_UNLOCK,35,c.BLUE)
	elif c.progress.medical==1:
		c.label(86,1006,908,loc(c,"Уровень II: штаб II + волна %d","Level II: HQ II + wave %d")%c.Progress.MEDICAL_UPGRADE,35,c.BLUE)
	else:
		c.label(86,1006,908,loc(c,"Максимальный уровень","Maximum level"),35,c.BLUE)
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)

static func show_info(c,key):
	if key in ["Warehouse","Garage"]:
		show_service(c,key)
		return
	if key=="Medical":
		show_medical(c)
		return
	if key=="Headquarters":
		show_hq(c)
		return
	var info=Map.TEXT.get(key,[key,"Раздел пока недоступен."])
	c.draw_rect(c.modal_backdrop(),Color("01091490"))
	c.panel(Rect2(86,647,908,667),Color("0b192dfc"))
	var i=Rail.NAMES.find(key)
	if i>0:
		Rail.icon(c,Vector2(540,738),i,c.GOLD)
		c.label(86,864,908,key,58)
		c.label(86,966,908,NOTE[i],39)
		var id=Rail.ORDER.data.order[i]
		var unlock=Vehicles.unlock_after(id)
		var available=c.progress.levels.get(id,0)>0
		var text="Уровень %d • доступен на Фронте"%c.progress.levels[id] if available else ("Откроется после волны %d"%unlock if unlock>0 else "Класс пока недоступен")
		c.label(86,1035 if available else 1053,908,text,37,c.GOLD)
		if available:
			var body=c.r.bodies[c.r.classes[id][str(c.progress.levels[id])].body]
			c.label(86,1090,908,"HP: %d • Урон: %d"%[body.hp,c.r.weapons[body.weapon].damage],34,c.BLUE)
		c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
		return
	c.label(86,745,908,key if key in Map.TEXT else "РАЗДЕЛ ЗАКРЫТ",32,c.GOLD)
	c.label(86,849,908,info[0],58)
	c.draw_line(Vector2(230,894),Vector2(850,894),Color("556681"),3)
	var y=985
	for line in info[1].split("\n"):
		c.label(86,y,908,line,37)
		y+=56
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
