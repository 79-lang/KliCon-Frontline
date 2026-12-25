extends RefCounted
const Rail=preload("unit_rail.gd")
const Service=preload("../combat/upgrades.gd")
const ACTION=Rect2(70,1350,940,128)
const MINUS=Rect2(660,1534,140,128)
const PLUS=Rect2(861,1534,140,128)

static func card(i):
	return Rect2(48+(i%3)*332,202+floori(i/3.0)*257,316,232)

static func click(c,p):
	if c.BACK.has_point(p):
		c.screen="base"
		return
	for i in range(1,6):
		if card(i).has_point(p):
			c.modal=Rail.NAMES[i]
			return
	if not OS.is_debug_build():
		return
	if PLUS.has_point(p) or MINUS.has_point(p):
		c.debug_hq(c.progress.hq+(1 if PLUS.has_point(p) else -1))
	if ACTION.has_point(p):
		var quote=Service.quote(c.progress,c.r,"infantry")
		if not quote.is_empty() and quote.eligible:
			if not c.set_level("infantry",quote.level):
				c.hint="Не удалось сохранить уровень"

static func draw_screen(c):
	c.strip(0,156)
	c.label(0,114,200,"‹",108,c.GOLD)
	c.label(200,101,680,"УЛУЧШЕНИЯ",53)
	c.label(865,96,184,"%d ●"%c.progress.coins,36,c.GOLD)
	for i in 6:
		var box=card(i)
		c.panel(box,Color("172d43") if i==0 else Color("0e1d31"),c.GOLD if i==0 else Color("344f69"))
		Rail.icon(c,box.get_center()-Vector2(0,28),i,c.GOLD if i==0 else Color("8396ac"))
		c.label(box.position.x,box.end.y-32,box.size.x,Rail.NAMES[i],35)
		if i: c.lock(box.end-Vector2(45,183))
	var level=c.progress.levels.infantry
	var levels=c.r.classes.infantry
	var count=levels[str(level)].offsets.size()
	var q=Service.quote(c.progress,c.r,"infantry")
	c.panel(Rect2(48,740,980,770),Color("0d2037"),Color("435e78"))
	c.label(56,832,968,"ПЕХОТА    /    УР. %d"%level,50,c.GOLD)
	c.label(56,914,968,"Бойцов в отряде   %d"%count,42)
	var body=c.r.bodies[levels[str(level)].body]
	var damage=c.r.weapons[body.weapon].damage
	c.label(56,982,968,"На бойца    %d HP     •     %d урона"%[body.hp,damage],36,c.BLUE)
	if q.is_empty():
		c.label(56,1150,968,"Достигнут предел прототипа",43)
		c.label(56,1250,968,"Следующий уровень пока не настроен",34,c.BLUE)
	else:
		var n=levels[str(q.level)].offsets.size()
		c.label(56,1088,968,"Ур. %d    •    Бойцы %d → %d    •    Штаб %d"%[q.level,count,n,q.hq],39)
		c.label(56,1168,968,"HP отряда   %d → %d     •     Залп   %d → %d"%[count*body.hp,n*body.hp,count*damage,n*damage],36)
		if q.cost!=null:
			c.label(56,1275,968,"Предварительная цена   %d монет"%q.cost,39,c.GOLD)
		if OS.is_debug_build() and q.eligible:
			c.tile(ACTION,"ТЕСТОВОЕ УЛУЧШЕНИЕ  •  БЕСПЛАТНО",true)
		else:
			c.label(56,1430,968,"Покупки пока недоступны",36,c.BLUE)
	c.label(40,1616,590,"Штаб %d   •   Мест для отрядов %d"%[c.progress.hq,c.capacity()],36)
	if OS.is_debug_build():
		c.tile(MINUS,"−",false,true,62)
		c.tile(PLUS,"+",false,true,62)
	if c.hint!="": c.label(40,1710,1000,c.hint,32,c.RED)
