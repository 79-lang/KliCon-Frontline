extends RefCounted
const Rail=preload("unit_rail.gd")
const Vehicles=preload("../combat/vehicle_rules.gd")
const NOTE=["","Тяжёлая броня для передовой.","Быстрый транспорт • пока без перевозки.","Огонь по дальним целям.","Воздушная поддержка отрядов.","Удары с воздуха по наземным целям."]
const Map=preload("base_map.gd")
const CLOSE=Rect2(228,1125,624,126)
const HQ_ACTION=Rect2(228,1031,624,78)
const Service=preload("../combat/upgrades.gd")

static func click(c,p):
	if CLOSE.has_point(p):
		c.modal=""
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
	Map.draw_briefcase(c,Rect2(454,562,172,172),c.GOLD)
	c.label(86,790,908,"ШТАБ • УРОВЕНЬ %d"%c.progress.hq,50,c.GOLD)
	c.label(86,860,908,"Доступно отрядов: %d"%c.capacity(),45)
	c.label(86,916,908,"На поле: %d / %d"%[c.team.size(),c.capacity()],36,c.BLUE)
	var offer=Service.hq_quote(c.progress)
	if not offer.is_empty():
		c.label(86,971,908,"Уровень %d  •  Отряды %d → %d"%[offer.level,c.capacity(),offer.capacity],39)
		c.label(86,1015,908,"Стоимость: %d монет"%offer.cost,31,c.GOLD)
		c.tile(HQ_ACTION,"ПОВЫСИТЬ ШТАБ  •  %d ●"%offer.cost if offer.affordable else "НЕ ХВАТАЕТ МОНЕТ",offer.affordable,offer.affordable,35)
	elif Service.hq_unlock_wave(c.progress.hq+1)>c.progress.cleared:
		var n=c.progress.hq+1
		c.label(86,971,908,loc(c,"Уровень %d • Отряды %d → %d","Level %d • Squads %d → %d")%[n,c.capacity(),Service.capacity(n)],39)
		c.label(86,1039,908,loc(c,"Откроется после волны %d","Unlocks after wave %d")%Service.hq_unlock_wave(n),34,c.BLUE)
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
static func loc(c,ru,en):
	return en if c.locale.language=="en" else ru

static func show_medical(c):
	c.draw_rect(c.modal_backdrop(),Color("01091490"))
	c.panel(Rect2(86,532,908,792),Color("0b192dfc"))
	Map.draw_medical_icon(c,Rect2(465,560,150,150),c.GOLD if c.progress.medical_available() else Color("86949d"))
	c.label(86,765,908,loc(c,"МЕДПУНКТ • УРОВЕНЬ %d","MEDICAL • LEVEL %d")%c.progress.medical,46,c.GOLD)
	c.label(86,835,908,loc(c,"Бесплатное восстановление остаётся","Recovery remains free"),35)
	c.label(86,890,908,loc(c,"Бонус снабжения: +%d ● за новую волну","Supply grant: +%d ● per new win")%c.progress.medical_bonus(),36,c.BLUE)
	var offer=Service.medical_quote(c.progress)
	if not offer.is_empty():
		c.label(86,977,908,loc(c,"Уровень %d: бонус +%d ●","Level %d: grant +%d ●")%[offer.level,offer.bonus],39)
		c.tile(HQ_ACTION,(loc(c,"ОТКРЫТЬ • %d ●","UNLOCK • %d ●") if c.progress.medical==0 else loc(c,"УЛУЧШИТЬ • %d ●","UPGRADE • %d ●"))%offer.cost if offer.affordable else loc(c,"НЕ ХВАТАЕТ МОНЕТ","NOT ENOUGH COINS"),offer.affordable,offer.affordable,35)
	elif not c.progress.medical_available():
		c.label(86,1006,908,loc(c,"Откроется после волны %d","Unlocks after wave %d")%c.Progress.MEDICAL_UNLOCK,35,c.BLUE)
	elif c.progress.medical==1:
		c.label(86,1006,908,loc(c,"Уровень II после волны %d","Level II after wave %d")%c.Progress.MEDICAL_UPGRADE,35,c.BLUE)
	else:
		c.label(86,1006,908,loc(c,"Максимальный уровень","Maximum level"),35,c.BLUE)
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)

static func show_info(c,key):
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
