extends RefCounted
const Rail=preload("unit_rail.gd")
const Service=preload("../combat/upgrades.gd")
const Vehicles=preload("../combat/vehicle_rules.gd")
const ACTION=Rect2(70,1350,940,128)

static func card(i):
	return Rect2(48,180+126*i,984,114)

static func row_action(i):
	var box=card(i)
	return Rect2(box.end.x-244,box.position.y+13,226,88)

static func click(c,p):
	if c.BACK.has_point(p):
		c.screen="base"
		return
	for i in 3:
		var key=Rail.ORDER.data.order[i]
		if row_action(i).has_point(p) and c.progress.levels.get(key,0)>0:
			c.Purchase.request(c,key)
			return
	if card(0).has_point(p):
		c.hint=""
		c.screen="art_preview"
		return
	for i in range(1,6):
		if card(i).has_point(p):
			c.modal=Rail.NAMES[i]
			return
	if ACTION.has_point(p):
		c.Purchase.request(c,"infantry")

static func draw_screen(c):
	c.strip(0,156)
	c.label(0,114,200,"‹",108,c.GOLD)
	c.label(200,101,680,"УЛУЧШЕНИЯ",53)
	c.label(865,96,184,"%d ●"%c.progress.coins,36,c.GOLD)
	for i in 6:
		var box=card(i)
		var id=Rail.ORDER.data.order[i]
		var unlocked=c.progress.levels.get(id,0)>0
		var ink=c.GOLD if unlocked else Color("8396ac")
		c.panel(box,Color("172d43") if unlocked else Color("0e1d31"),c.GOLD if unlocked else Color("344f69"))
		var badge=box.position+Vector2(68,57)
		c.draw_circle(badge,49,Color("09182b"))
		c.draw_arc(badge,48,0,TAU,40,ink,3,true)
		Rail.icon(c,badge,i,ink)
		var level=c.progress.levels.get(id,0)
		c.label(188,box.position.y+46,392,Rail.NAMES[i],38,c.WHITE if unlocked else ink)
		for segment in 10:
			var bar=Rect2(201+segment*35,box.position.y+70,26,13)
			c.draw_rect(bar,c.GOLD if segment<level else Color("344f69"))
		if unlocked:
			c.label(565,box.position.y+46,215,"УР. %d / 10"%level,30,c.GOLD)
			c.label(565,box.position.y+91,215,"Стиль ↗" if i==0 else "Подробнее ↗",26,c.BLUE)
			var offer=Service.quote(c.progress,c.r,id)
			if not offer.is_empty() and offer.cost!=null:
				var enabled=offer.eligible and offer.affordable
				c.tile(row_action(i),"↑ %d ●"%offer.cost if offer.eligible else "ШТАБ %d"%offer.hq,enabled,enabled,38 if offer.eligible else 28)
			else:
				c.tile(row_action(i),"ПОЗЖЕ",false,false,27)
		else:
			c.lock(box.end-Vector2(52,57))
			var unlock=Vehicles.unlock_after(id)
			c.label(615,box.position.y+72,305,"ПОСЛЕ ВОЛНЫ %d"%unlock if unlock>0 else "ЗАКРЫТО",29,ink)
	var level=c.progress.levels.infantry
	var levels=c.r.classes.infantry
	var count=levels[str(level)].offsets.size()
	var q=Service.quote(c.progress,c.r,"infantry")
	c.panel(Rect2(48,960,980,550),Color("0d2037"),Color("435e78"))
	c.label(56,1020,968,"ПЕХОТА    /    УР. %d"%level,50,c.GOLD)
	c.label(56,1080,968,"Бойцов в отряде   %d"%count,42)
	var body=c.r.bodies[levels[str(level)].body]
	var damage=c.r.weapons[body.weapon].damage
	c.label(56,1140,968,"На бойца    %d HP     •     %d урона"%[body.hp,damage],36,c.BLUE)
	if q.is_empty():
		c.label(56,1270,968,"Достигнут предел прототипа",43)
		c.label(56,1340,968,"Следующий уровень пока не настроен",34,c.BLUE)
	else:
		var n=levels[str(q.level)].offsets.size()
		c.label(56,1200,968,"Ур. %d    •    Бойцы %d → %d    •    Штаб %d"%[q.level,count,n,q.hq],39)
		c.label(56,1250,968,"HP отряда   %d → %d     •     Залп   %d → %d"%[count*body.hp,n*body.hp,count*damage,n*damage],36)
		if q.cost!=null:
			c.label(56,1305,968,"Предварительная цена   %d монет"%q.cost,39,c.GOLD)
		if q.eligible and q.affordable:
			c.tile(ACTION,"УЛУЧШИТЬ  •  %d ●"%q.cost,true)
		else:
			c.tile(ACTION,"НЕ ХВАТАЕТ МОНЕТ" if not q.affordable else "ТРЕБУЕТСЯ ШТАБ",false,false)
	c.label(40,1616,590,"Штаб %d   •   Мест для отрядов %d"%[c.progress.hq,c.capacity()],36)
	c.label(620,1616,414,"Управление: Development",27,c.BLUE)
	if c.hint!="": c.label(40,1710,1000,c.hint,32,c.RED)
