extends RefCounted
const Rail=preload("unit_rail.gd")
const Service=preload("../combat/upgrades.gd")
const INFO_CLOSE=Rect2(228,1125,624,126)
# Compatibility alias for the single infantry purchase action.
const ACTION=Rect2(788,193,226,88)
const INFO_PREFIX="upgrade_info_"
const Roles=preload("infantry_roles.gd")

static func card(i):
	return Rect2(48,180+126*i,984,114)

static func row_action(i):
	var box=card(i)
	return Rect2(box.end.x-244,box.position.y+13,226,88)

static func visible(c,key):
	return key in Rail.ORDER.data.order

static func is_locked(c,key):
	var offer=Service.quote(c.progress,c.r,key)
	return c.progress.levels.get(key,0)<=0 and (offer.is_empty() or not offer.eligible)

static func click(c,p):
	if c.BACK.has_point(p):
		c.screen="base"
		return
	for i in Rail.ORDER.data.order.size():
		var key=Rail.ORDER.data.order[i]
		if not visible(c,key) or not card(i).has_point(p):
			continue
		var offer=Service.quote(c.progress,c.r,key)
		if row_action(i).has_point(p) and not is_locked(c,key) and not offer.is_empty() and offer.cost!=null and offer.eligible:
			c.Purchase.request(c,key)
		else:
			c.hint=""
			c.modal=INFO_PREFIX+key
		return

static func info_active(c):
	return c.modal.begins_with(INFO_PREFIX)

static func click_info(c,p):
	if INFO_CLOSE.has_point(p):
		c.modal=""
		c.queue_redraw()

static func stats(c,key,level):
	var spec=c.r.classes.get(key,{}).get(str(level),{})
	if spec.is_empty():
		return {}
	var body=c.r.bodies[spec.body]
	var count=spec.offsets.size()
	return {"count":count,"hp":int(body.hp),"damage":int(c.r.weapons[body.weapon].damage),"total_hp":int(count*body.hp)}

static func draw_info(c):
	var key=c.modal.trim_prefix(INFO_PREFIX)
	var i=Rail.ORDER.data.order.find(key)
	if i<0:
		return
	var level=c.progress.levels.get(key,0)
	var now=stats(c,key,level)
	var offer=Service.quote(c.progress,c.r,key)
	var after=stats(c,key,offer.level) if not offer.is_empty() else {}
	c.draw_rect(c.modal_backdrop(),Color("010914d9"))
	c.panel(Rect2(86,375,908,943),Color("0b192dfc"))
	c.label(98,440,884,"ИНФОРМАЦИЯ",42,c.BLUE)
	c.label(98,515,884,Rail.NAMES[i],58,c.GOLD)
	var count_label="Бойцов в отряде: %d" if key=="infantry" else "Машин в отряде: %d"
	if key in ["helicopters","aircraft"]:
		count_label="Aircraft in squad: %d" if c.locale.language=="en" else "Летательных аппаратов: %d"
	if is_locked(c,key):
		var grey=Color("91a0ad")
		Rail.icon(c,Vector2(540,677),i,grey,160)
		c.label(98,806,884,Rail.unlock_message(c,i),44,grey)
		var en=c.locale.language=="en"
		c.label(98,868,884,"Available after unlock" if en else "Доступен после открытия",32,grey)
	elif now.is_empty() and not after.is_empty():
		c.label(98,600,884,"Доступен для покупки",38,c.BLUE)
		c.label(98,686,884,"Уровень %d"%offer.level,43)
		c.label(98,754,884,count_label%after.count,40)
		c.label(98,820,884,"HP единицы: %d"%after.hp,40)
		c.label(98,886,884,"Урон единицы: %d"%after.damage,40)
		c.label(98,952,884,"Общее HP: %d"%after.total_hp,40,c.BLUE)
	elif not now.is_empty():
		c.label(98,582,884,"Уровень %d"%level,42)
		c.label(98,643,884,count_label%now.count,39)
		c.label(98,705,884,"HP единицы: %d • Урон единицы: %d"%[now.hp,now.damage] if key!="infantry" or level<3 else ("HP: %d • Regular damage: %d" if c.locale.language=="en" else "HP: %d • Урон стрелка: %d")%[now.hp,now.damage],38)
		c.label(98,763,884,Roles.composition(c.r.classes.infantry[str(level)],c.locale.language) if key=="infantry" and level>=3 else "Общее HP: %d"%now.total_hp,38,c.BLUE)
		if not after.is_empty():
			c.draw_line(Vector2(142,799),Vector2(938,799),Color("435e78"),3)
			c.label(98,853,884,"СЛЕДУЮЩИЙ УРОВЕНЬ %d"%offer.level,41,c.GOLD)
			var format="Бойцов: %d → %d" if key=="infantry" else "Машин: %d → %d"
			c.label(98,913,884,format%[now.count,after.count],37)
			c.label(98,970,884,Roles.composition(c.r.classes.infantry[str(offer.level)],c.locale.language) if key=="infantry" and offer.level>=3 else "HP: %d → %d • Урон: %d → %d"%[now.hp,after.hp,now.damage,after.damage],35)
			c.label(98,1027,884,"Общее HP: %d → %d (+%d)"%[now.total_hp,after.total_hp,after.total_hp-now.total_hp],36,c.BLUE)
	if key=="infantry" and level>=2:
		var next_level=int(offer.level) if not offer.is_empty() else level
		var msg="Support acts more often; specialist vs armor" if c.locale.language=="en" else "Пулемётчик чаще действует; гранатомётчик против брони"
		if next_level<4:
			msg="Support acts more often" if c.locale.language=="en" else "Пулемётчик действует чаще"
		if not offer.is_empty() and not offer.eligible:
			msg=("Requires HQ %d • wave %d" if c.locale.language=="en" else "Требуется штаб %d • волна %d")%[offer.hq,offer.rank_wave]
		c.label(98,1080,884,msg,29,c.BLUE)
	if key=="apc" and not is_locked(c,key):
		var next_level=int(offer.level) if not offer.is_empty() else level
		var passenger_text="Высадка при 20 HP: %d → %d бойцов"%[level,next_level] if not offer.is_empty() else "Высадка при 20 HP: %d бойцов"%level
		if c.locale.language=="en":
			passenger_text="Deploys at 20 HP: %d → %d troops"%[level,next_level] if not offer.is_empty() else "Deploys at 20 HP: %d troops"%level
		c.label(98,1080,884,passenger_text,30,c.BLUE)
	c.button(INFO_CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)

static func draw_screen(c):
	c.strip(0,156)
	c.label(0,114,200,"‹",108,c.GOLD)
	c.label(200,101,680,"УЛУЧШЕНИЯ",53)
	c.label(865,96,184,"%d ●"%c.progress.coins,36,c.GOLD)
	for i in Rail.ORDER.data.order.size():
		var id=Rail.ORDER.data.order[i]
		if not visible(c,id):
			continue
		var box=card(i)
		var level=c.progress.levels.get(id,0)
		var owned=level>0
		var locked=is_locked(c,id)
		var ink=Color("8996a5") if locked else (c.GOLD if owned else c.BLUE)
		c.panel(box,Color("222b36") if locked else (Color("172d43") if owned else Color("0e283d")),ink)
		var badge=box.position+Vector2(68,57)
		c.draw_circle(badge,49,Color("09182b"))
		c.draw_arc(badge,48,0,TAU,40,ink,3,true)
		Rail.icon(c,badge,i,ink)
		c.label(188,box.position.y+46,392,Rail.NAMES[i],38,ink if locked else c.WHITE)
		if locked:
			c.label(168,box.position.y+91,416,Rail.unlock_message(c,i),32,ink)
			c.label(565,box.position.y+46,215,"LOCKED" if c.locale.language=="en" else "ЗАКРЫТ",30,ink)
			c.label(565,box.position.y+91,215,"Информация ↗",26,ink)
			continue
		for segment in 10:
			var bar=Rect2(201+segment*35,box.position.y+70,26,13)
			c.draw_rect(bar,c.GOLD if segment<level else Color("344f69"))
		c.label(565,box.position.y+46,215,"УР. %d / 10"%level if owned else "ДОСТУПЕН",30,ink)
		c.label(565,box.position.y+91,215,"Информация ↗",26,c.BLUE)
		var offer=Service.quote(c.progress,c.r,id)
		if not offer.is_empty() and offer.cost!=null:
			var enabled=offer.eligible and offer.affordable
			var title="КУПИТЬ %d ●"%offer.cost if not owned else "↑ %d ●"%offer.cost
			var gate_text="ШТАБ %d"%offer.hq
			if c.progress.cleared<offer.get("rank_wave",0) and c.progress.hq>=offer.hq:
				gate_text=("WAVE %d" if c.locale.language=="en" else "ВОЛНА %d")%offer.rank_wave
			c.tile(row_action(i),title if offer.eligible else gate_text,enabled,enabled,32 if offer.eligible else 28)
	if c.hint!="":
		c.label(40,1710,1000,c.hint,32,c.RED)
