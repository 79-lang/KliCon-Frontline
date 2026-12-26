extends RefCounted
const Service=preload("../combat/upgrades.gd")
const Map=preload("base_map.gd")
const LOGISTICS_CARD=Rect2(48,184,984,340)
const WAREHOUSE_CARD=Rect2(60,339,470,173)
const GARAGE_CARD=Rect2(550,339,470,173)
const MEDICAL_CARD=Rect2(48,1190,984,318)
const ACTION=Rect2(70,1020,940,128)
const MINUS=Rect2(660,1534,140,128)
const PLUS=Rect2(861,1534,140,128)

static func click(c,p):
	if c.BACK.has_point(p):
		c.screen="base"
		return
	if WAREHOUSE_CARD.has_point(p) or GARAGE_CARD.has_point(p):
		c.modal="Warehouse" if WAREHOUSE_CARD.has_point(p) else "Garage"
		c.queue_redraw()
		return
	if MEDICAL_CARD.has_point(p):
		c.modal="Medical"
		c.queue_redraw()
		return
	if ACTION.has_point(p):
		var offer=Service.hq_quote(c.progress)
		if not offer.is_empty() and offer.affordable:
			c.Purchase.request(c,"hq")
		return
	if OS.is_debug_build() and OS.get_name()!="Android" and (PLUS.has_point(p) or MINUS.has_point(p)):
		c.debug_hq(c.progress.hq+(1 if PLUS.has_point(p) else -1))

static func draw_screen(c):
	c.strip(0,156)
	c.label(0,114,200,"‹",108,c.GOLD)
	c.label(200,101,680,"РАЗВИТИЕ БАЗЫ",50)
	c.label(865,96,184,"%d ●"%c.progress.coins,36,c.GOLD)
	c.panel(LOGISTICS_CARD,Color("0d2037"),Color("435e78"))
	var l=c.progress.logistics
	c.label(48,250,984,("Camp: %d / %d • Ready: %d" if c.locale.language=="en" else "Лагерь: %d / %d • Готовы: %d")%[l.personnel,l.personnel_capacity(c.progress.hq),l.ready_personnel()],38,c.GOLD)
	c.label(48,305,984,("Field: %d personnel • Wounded: %d" if c.locale.language=="en" else "На поле: %d чел. • Ранены: %d")%[l.squad_personnel(c.team,c.r),l.wounded],33,c.BLUE)
	for card in [WAREHOUSE_CARD,GARAGE_CARD]:
		c.panel(card,Color("09182b"),Color("435e78"))
		var warehouse=card==WAREHOUSE_CARD
		c.label(card.position.x,card.position.y+65,card.size.x,("WAREHOUSE %d" if c.locale.language=="en" else "СКЛАД %d")%l.warehouse_level if warehouse else ("GARAGE %d" if c.locale.language=="en" else "ГАРАЖ %d")%l.garage_level,37,c.GOLD)
		c.label(card.position.x,card.position.y+122,card.size.x,("%d/%d ›"%[l.supplies,l.supply_capacity()] if warehouse else "%d%% ›"%l.vehicle_readiness) if warehouse or l.has_vehicles(c.progress) else ("VEHICLE REQUIRED ›" if c.locale.language=="en" else "НУЖНА ТЕХНИКА ›"),31,c.BLUE)
	c.panel(Rect2(48,538,984,630),Color("0d2037"),Color("435e78"))
	c.label(48,600,984,"ШТАБ • УРОВЕНЬ %d"%c.progress.hq,58,c.GOLD)
	c.label(48,662,984,"Доступно отрядов: %d"%c.capacity(),48,c.WHITE)
	c.label(48,708,984,"На поле: %d / %d"%[c.team.size(),c.capacity()],39,c.BLUE)
	for i in 16:
		var rect=Rect2(103+(i%8)*111,750+floori(i/8.0)*65,95,52)
		c.draw_rect(rect,Color("376a8c") if i<c.capacity() else Color("243749"))
		if i<c.team.size(): c.draw_rect(rect.grow(-5),c.GOLD)
	var offer=Service.hq_quote(c.progress)
	if not offer.is_empty():
		c.label(48,944,984,"Уровень %d  •  Отряды %d → %d"%[offer.level,c.capacity(),offer.capacity],41)
		c.label(48,993,984,"Стоимость: %d монет"%offer.cost,34,c.GOLD)
		c.tile(ACTION,"ПОВЫСИТЬ ШТАБ  •  %d ●"%offer.cost if offer.affordable else "НЕ ХВАТАЕТ МОНЕТ",offer.affordable,offer.affordable)
	if offer.is_empty() and Service.hq_unlock_wave(c.progress.hq+1)>c.progress.cleared:
		var n=c.progress.hq+1
		c.label(48,944,984,("Level %d • Squads %d → %d" if c.locale.language=="en" else "Уровень %d • Отряды %d → %d")%[n,c.capacity(),Service.capacity(n)],40)
		c.label(48,1009,984,("Unlocks after wave %d" if c.locale.language=="en" else "Откроется после волны %d")%Service.hq_unlock_wave(n),34,c.BLUE)
	c.panel(MEDICAL_CARD,Color("0d2037"),Color("435e78"))
	Map.draw_medical_icon(c,Rect2(100,1255,144,144),c.GOLD)
	c.label(265,1295,710,("MEDICAL • LEVEL %d" if c.locale.language=="en" else "МЕДПУНКТ • УРОВЕНЬ %d")%c.progress.medical,42,c.GOLD)
	c.label(265,1360,710,("Wounded: %d • 1/%ds" if c.locale.language=="en" else "Ранены: %d • 1/%d сек.")%[l.wounded,l.medical_interval(c.progress.medical)],37,c.BLUE)
	c.label(265,1425,710,"DETAILS ›" if c.locale.language=="en" else "ПОДРОБНЕЕ ›",36)
	if c.hint!="": c.label(40,1705,1000,c.hint,32,c.RED)
