extends RefCounted
const Progress=preload("../combat/progress.gd")
const FORMAT="KliConFrontlineSave"
const VERSION=1
const MAX_BYTES=16384
const EXPORT=Rect2(130,880,820,105)
const IMPORT=Rect2(130,1010,820,105)
const CONFIRM=Rect2(555,1355,395,125)
const CANCEL=Rect2(130,1355,395,125)
const BACK=Rect2(130,1355,820,125)
var pending={}
var current={}
var status=""

static func integer(n,lo,hi):
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and float(n)==floorf(float(n)) and n>=lo and n<=hi

static func payload(c):
	var p=c.progress
	return {"format":FORMAT,"version":VERSION,"schema":3,"hq":p.hq,"medical":p.medical,"logistics":p.logistics.snapshot(),"coins":p.coins,"cleared":p.cleared,"levels":p.levels.duplicate(true),"deployment":p.encode_deployment(c.team)}

func open(c):
	pending={}
	current={}
	status=""
	c.modal="save_transfer"
	c.queue_redraw()

static func decode(c,raw):
	if raw.is_empty() or raw.to_utf8_buffer().size()>MAX_BYTES:
		return {}
	var d=JSON.parse_string(raw)
	if not d is Dictionary or d.size()!=8+int(d.has("medical"))+int(d.has("logistics")):
		return {}
	if d.get("format")!=FORMAT or not integer(d.get("version"),VERSION,VERSION) or not integer(d.get("schema"),3,3):
		return {}
	if not integer(d.get("hq"),1,Progress.HQ.data.capacity.size()) or not integer(d.get("coins"),0,1000000000) or not integer(d.get("cleared"),0,c.r.waves.size()):
		return {}
	if not d.get("levels") is Dictionary or d.levels.size()!=Progress.ARMY.data.order.size() or not d.get("deployment") is Array:
		return {}
	var medical=d.get("medical",0)
	if not integer(medical,0,2) or (medical>0 and d.cleared<Progress.MEDICAL_UNLOCK) or (medical==2 and d.cleared<Progress.MEDICAL_UPGRADE):
		return {}
	var levels={}
	for key in Progress.ARMY.data.order:
		var n=d.levels.get(key)
		if not integer(n,0,100):
			return {}
		if key=="infantry" and n<1:
			return {}
		if key in Progress.Vehicles.DATA.data.unlock_after:
			# Eligibility no longer implies ownership. Grandfather legitimate
			# v0.3 purchases/unlocks at the original wave thresholds.
			var earliest=Progress.Vehicles.legacy_owned_after(key)
			if n>0 and int(d.cleared)<earliest:
				return {}
		if n>0 and not c.r.classes.get(key,{}).has(str(int(n))):
			return {}
		levels[key]=int(n)
	var check=Progress.new()
	check.hq=int(d.hq)
	check.logistics.reset(check.hq)
	if d.has("logistics") and not check.logistics.restore(d.logistics,check.hq):
		return {}
	check.levels=levels
	check.cleared=int(d.cleared)
	if not check.logistics.valid_upgrades(check):
		return {}
	var team=check.decode_deployment(d.deployment,c.r)
	if team==null:
		return {}
	var placements=check.encode_deployment(team)
	return {"format":FORMAT,"version":VERSION,"schema":3,"hq":int(d.hq),"medical":int(medical),"logistics":check.logistics.snapshot(),"coins":int(d.coins),"cleared":int(d.cleared),"levels":levels,"deployment":placements}

func preview_text(c,raw):
	pending=decode(c,raw)
	current=payload(c) if not pending.is_empty() else {}
	status="invalid" if pending.is_empty() else ""
	c.queue_redraw()
	return not pending.is_empty()

func commit_pending(c):
	if pending.is_empty() or current!=payload(c):
		status="changed"
		pending={}
		current={}
		return false
	var p=c.progress
	if not p.writable:
		status="failed"
		return false
	var old={"hq":p.hq,"medical":p.medical,"logistics":p.logistics.snapshot(),"coins":p.coins,"cleared":p.cleared,"reward":p.reward,"first_victory":p.first_victory,"levels":p.levels,"deployment":p.deployment,"recovered":p.recovered_deployment}
	p.hq=pending.hq
	p.medical=pending.medical
	p.logistics.restore(pending.logistics,p.hq)
	p.coins=pending.coins
	p.cleared=pending.cleared
	p.levels=pending.levels.duplicate(true)
	p.deployment=pending.deployment.duplicate(true)
	p.reward=0
	p.first_victory=false
	p.recovered_deployment=false
	# Existing atomic temp/rename writer leaves the old profile untouched if persistence fails.
	if not p.save():
		p.hq=old.hq
		p.medical=old.medical
		p.logistics.restore(old.logistics,p.hq)
		p.coins=old.coins
		p.cleared=old.cleared
		p.reward=old.reward
		p.first_victory=old.first_victory
		p.levels=old.levels
		p.deployment=old.deployment
		p.recovered_deployment=old.recovered
		status="failed"
		return false
	c.reset_team()
	pending={}
	current={}
	status="imported"
	return true

func copy(c):
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		status="clipboard"
		return
	var raw=JSON.stringify(payload(c))
	if decode(c,raw).is_empty():
		status="invalid"
		return
	DisplayServer.clipboard_set(raw)
	status="copied" if DisplayServer.clipboard_get()==raw else "clipboard"

func click(c,p):
	if not pending.is_empty():
		if CANCEL.has_point(p):
			pending={}
			current={}
			status=""
		elif CONFIRM.has_point(p):
			commit_pending(c)
	elif BACK.has_point(p):
		c.modal="Settings"
		c.hint=""
	elif EXPORT.has_point(p):
		copy(c)
	elif IMPORT.has_point(p):
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			preview_text(c,DisplayServer.clipboard_get())
		else:
			status="clipboard"
	c.queue_redraw()

static func loc(c,ru,en):
	return en if c.locale.language=="en" else ru

static func summary(c,d):
	return loc(c,"Штаб %d • Медпункт %d • Монеты %d • Волн %d","HQ %d • Medical %d • Coins %d • Cleared %d")%[d.hq,d.medical,d.coins,d.cleared]

static func levels_summary(c,d):
	return loc(c,"Пех. %d • Танк %d • БТР %d • Отряды %d","Inf. %d • Tank %d • APC %d • Squads %d")%[d.levels.infantry,d.levels.tanks,d.levels.apc,d.deployment.size()]

func draw_dialog(c):
	c.draw_rect(c.modal_backdrop(),Color("010914d9"))
	c.panel(Rect2(86,445,908,1075),Color("0b192dfc"))
	c.label(110,550,860,loc(c,"ПЕРЕНОС СОХРАНЕНИЯ","SAVE TRANSFER"),49,c.GOLD)
	if pending.is_empty():
		c.label(110,665,860,loc(c,"Только игровой прогресс","Game progress only"),39,c.WHITE)
		c.label(110,740,860,loc(c,"Скопируй код и сохрани его перед обновлением.","Copy your code and keep it before updating."),32,c.BLUE)
		c.label(110,800,860,loc(c,"После вставки проверь данные перед заменой.","Review the imported data before replacing."),32,c.BLUE)
		c.tile(EXPORT,loc(c,"СКОПИРОВАТЬ КОД","COPY SAVE CODE"),false,true,39)
		c.tile(IMPORT,loc(c,"ВСТАВИТЬ КОД","PASTE SAVE CODE"),false,true,39)
		c.tile(BACK,loc(c,"НАЗАД","BACK"),false,true,39)
	else:
		c.label(110,650,860,loc(c,"ТЕКУЩЕЕ","CURRENT"),35,c.BLUE)
		c.label(110,710,860,summary(c,current),39)
		c.label(110,770,860,levels_summary(c,current),33)
		c.label(110,860,860,loc(c,"ИЗ КОДА","FROM CODE"),35,c.GOLD)
		c.label(110,920,860,summary(c,pending),39)
		c.label(110,980,860,levels_summary(c,pending),33)
		c.label(110,1080,860,loc(c,"Замена перезапишет текущий прогресс.","This replaces your current progress."),35,c.RED)
		c.label(110,1138,860,loc(c,"Отмена не изменит сохранение.","Cancel keeps your current save."),32)
		c.tile(CANCEL,loc(c,"ОТМЕНА","CANCEL"),false,true,38)
		c.tile(CONFIRM,loc(c,"ЗАМЕНИТЬ","REPLACE"),true,true,38)
	var messages={
		"invalid":loc(c,"Неверный или несовместимый код","Invalid or incompatible code"),
		"clipboard":loc(c,"Буфер обмена недоступен","Clipboard unavailable"),
		"copied":loc(c,"Код скопирован. Сохрани его отдельно.","Copied. Keep the code somewhere safe."),
		"failed":loc(c,"Не удалось записать. Прогресс сохранён.","Write failed. Current progress kept."),
		"changed":loc(c,"Прогресс изменился. Вставь код заново.","Progress changed. Paste the code again."),
		"imported":loc(c,"Прогресс успешно восстановлен","Progress restored successfully")
	}
	if messages.has(status):
		c.label(110,1250,860,messages[status],33,c.BLUE if status in ["copied","imported"] else c.RED)
