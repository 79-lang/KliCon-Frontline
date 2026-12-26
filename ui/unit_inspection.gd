extends RefCounted
# Read-only game stats, matching the same class body/override as the simulation.
const Roles=preload("infantry_roles.gd")
const CLOSE=Rect2(270,1255,540,112)
const CLASS_NAMES={
	"infantry":["Пехота","Infantry"],
	"tanks":["Танк","Tank"],
	"apc":["БТР","APC"],
	"artillery":["Артиллерия","Artillery"],
	"helicopters":["Вертолёт","Helicopter"],
	"aircraft":["Самолёт","Aircraft"]
}

static func data(r,squad):
	var level=r.classes[squad.class_id][str(squad.level)]
	var body=r.bodies[level.body]
	var hp=squad.get("upgrades",{}).get("body",{}).get("hp",body.hp)
	var count=level.offsets.size()
	return {"class_id":squad.class_id,"side":squad.side,"level":squad.level,"count":count,"hp":hp,"total_hp":hp*count,"spec":level}

static func open(c,cell):
	if c.screen!="deploy" or c.modal!="" or (not Rect2i(0,0,c.Form.COLS,c.Form.TOTAL_ROWS).has_point(cell) and cell!=c.Form.air_cell(0)):
		return false
	for squad in c.team+c.foes:
		if squad.col==cell.x and squad.row==cell.y:
			c.inspected=data(c.r,squad)
			c.modal="unit_inspection"
			c.queue_redraw()
			return true
	return false

static func click(c,p):
	if CLOSE.has_point(p):
		c.modal=""
		c.inspected={}

static func hp_text(value):
	if float(value)==floorf(float(value)):
		return str(int(value))
	return "%.2f"%float(value)

static func draw_dialog(c):
	var info=c.inspected
	if info.is_empty():
		return
	var lang=1 if c.locale.language=="en" else 0
	var side_color=c.BLUE if info.side==0 else c.RED
	c.draw_rect(c.modal_backdrop(),Color("020811e8"))
	c.panel(Rect2(86,500,908,918),Color("09182b"),side_color)
	c.label(100,578,880,["СВОЙ ОТРЯД","ALLY SQUAD"][lang] if info.side==0 else ["ОТРЯД ПРОТИВНИКА","ENEMY SQUAD"][lang],42,side_color)
	var names=CLASS_NAMES.get(info.class_id,[info.class_id,info.class_id])
	c.label(100,685,880,names[lang],68,c.WHITE)
	c.draw_line(Vector2(160,725),Vector2(920,725),Color("485d72"),3)
	c.label(120,820,840,["Уровень: %d","Level: %d"][lang]%info.level,44)
	c.label(120,920,840,(["Бойцов: %d","Fighters: %d"] if info.class_id=="infantry" else ["Машин: %d","Vehicles: %d"])[lang]%info.count,44)
	c.label(120,1020,840,(["HP одного бойца: %s","HP per fighter: %s"] if info.class_id=="infantry" else ["HP одной машины: %s","HP per vehicle: %s"])[lang]%hp_text(info.hp),44)
	c.label(120,1120,840,["Общее HP: %s","Total HP: %s"][lang]%hp_text(info.total_hp),48,c.GOLD)
	if info.class_id=="infantry" and info.spec.has("members"):
		c.label(120,1200,840,Roles.composition(info.spec,c.locale.language),36,c.BLUE)
	c.tile(CLOSE,["Закрыть","Close"][lang],true,true,42)
