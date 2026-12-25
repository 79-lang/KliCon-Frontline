extends RefCounted
const Service=preload("../combat/upgrades.gd")
const CONFIRM=Rect2(130,1100,820,125)
const CANCEL=Rect2(130,1250,820,125)

static func active(c):
	return c.modal in ["purchase_infantry","purchase_hq"]

static func quote(c,key):
	return Service.hq_quote(c.progress) if key=="hq" else Service.quote(c.progress,c.r,key)

static func request(c,key):
	var offer=quote(c,key)
	if offer.is_empty():
		c.hint="Следующий уровень пока недоступен"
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
		var key="hq" if c.modal=="purchase_hq" else "infantry"
		c.modal=""
		var ok=Service.purchase_hq(c) if key=="hq" else Service.purchase(c,key)
		if not ok:
			c.hint="Покупка не выполнена. Монеты сохранены"
	c.queue_redraw()

static func draw_dialog(c):
	var key="hq" if c.modal=="purchase_hq" else "infantry"
	var offer=quote(c,key)
	c.draw_rect(Rect2(0,0,1080,1920),Color("010914d9"))
	c.panel(Rect2(78,490,924,940),Color("0b192d"))
	c.label(95,585,890,"ПОДТВЕРЖДЕНИЕ",49,c.GOLD)
	c.label(95,672,890,"ШТАБ" if key=="hq" else "ПЕХОТА",55)
	if not offer.is_empty():
		var old=c.progress.hq if key=="hq" else c.progress.levels.infantry
		c.label(95,755,890,"Уровень %d → %d"%[old,offer.level],51,c.GOLD)
		var before=c.capacity() if key=="hq" else c.r.classes.infantry[str(old)].offsets.size()
		var after=offer.capacity if key=="hq" else c.r.classes.infantry[str(offer.level)].offsets.size()
		c.label(95,844,890,("Отрядов: " if key=="hq" else "Бойцов в отряде: ")+"%d → %d"%[before,after],43)
		c.label(95,938,890,"Стоимость: %d ●"%offer.cost,45,c.GOLD)
		c.label(95,1016,890,"Баланс после покупки: %d ●"%(c.progress.coins-int(offer.cost)),36,c.BLUE)
		c.tile(CONFIRM,"КУПИТЬ • %d ●"%offer.cost,true,offer.affordable,44)
	c.tile(CANCEL,"ОТМЕНА",false,true,43)
