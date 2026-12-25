extends RefCounted
const Service=preload("../combat/upgrades.gd")
const Nav=preload("navigation.gd")
const ACTION=Rect2(70,1020,940,128)
const MINUS=Rect2(660,1534,140,128)
const PLUS=Rect2(861,1534,140,128)

static func click(c,p):
	if c.BACK.has_point(p):
		c.screen="base"
		return
	if ACTION.has_point(p):
		var offer=Service.hq_quote(c.progress)
		if offer.is_empty():
			c.hint="Следующий уровень штаба пока не настроен"
		elif not offer.affordable:
			c.hint="Недостаточно монет"
		elif not Service.purchase_hq(c):
			c.hint="Не удалось сохранить улучшение штаба"
		return
	if OS.is_debug_build() and OS.get_name()!="Android" and (PLUS.has_point(p) or MINUS.has_point(p)):
		c.debug_hq(c.progress.hq+(1 if PLUS.has_point(p) else -1))

static func draw_screen(c):
	c.strip(0,156)
	c.label(0,114,200,"‹",108,c.GOLD)
	c.label(200,101,680,"РАЗВИТИЕ БАЗЫ",50)
	c.label(865,96,184,"%d ●"%c.progress.coins,36,c.GOLD)
	c.panel(Rect2(48,184,984,984),Color("0d2037"),Color("435e78"))
	c.draw_texture_rect(Nav.ICONS.Headquarters,Rect2(415,242,250,250),false,c.GOLD)
	c.label(48,562,984,"ШТАБ • УРОВЕНЬ %d"%c.progress.hq,58,c.GOLD)
	c.label(48,640,984,"Доступно отрядов: %d"%c.capacity(),48,c.WHITE)
	c.label(48,708,984,"На поле: %d / %d"%[c.team.size(),c.capacity()],39,c.BLUE)
	for i in 16:
		var rect=Rect2(103+(i%8)*111,750+floori(i/8.0)*65,95,52)
		c.draw_rect(rect,Color("376a8c") if i<c.capacity() else Color("243749"))
		if i<c.team.size(): c.draw_rect(rect.grow(-5),c.GOLD)
	var offer=Service.hq_quote(c.progress)
	if offer.is_empty():
		c.label(48,991,984,"Следующий этап пока не настроен",38,c.BLUE)
	else:
		c.label(48,944,984,"Уровень %d  •  Отряды %d → %d"%[offer.level,c.capacity(),offer.capacity],41)
		c.label(48,993,984,"Стоимость: %d монет"%offer.cost,34,c.GOLD)
		c.tile(ACTION,"ПОВЫСИТЬ ШТАБ  •  %d ●"%offer.cost if offer.affordable else "НЕ ХВАТАЕТ МОНЕТ",offer.affordable,offer.affordable)
	for i in 3:
		var key=["Garage","Medical","Ammunition"][i]
		var label=["ГАРАЖ","МЕДПУНКТ","СКЛАД"][i]
		var box=Rect2(48+i*332,1210,316,240)
		c.panel(box,Color("0e1d31"),Color("344f69"))
		c.draw_texture_rect(Nav.ICONS[key],Rect2(box.get_center()-Vector2(52,77),Vector2(104,104)),false,Color("8396ac"))
		c.lock(box.end-Vector2(40,194))
		c.label(box.position.x,box.end.y-55,box.size.x,label,31,c.BLUE)
		c.label(box.position.x,box.end.y-17,box.size.x,"В разработке",24,Color("8396ac"))
	if OS.is_debug_build() and OS.get_name()!="Android":
		c.label(40,1616,590,"Тест штаба (ПК)",30,c.BLUE)
		c.tile(MINUS,"−",false,true,62)
		c.tile(PLUS,"+",false,true,62)
	if c.hint!="": c.label(40,1705,1000,c.hint,32,c.RED)
