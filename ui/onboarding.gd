extends RefCounted
# The officer only teaches the current screen. Real navigation and placement use normal game input.
const NEXT=Rect2(530,1260,450,120)
const SKIP=Rect2(100,1260,400,120)
const LESSONS={
	"base":[
		{"ru":["Добро пожаловать, командир!","Это наш маленький пограничный пост.","Меня зовут лейтенант Мира.","Вместе защитим дорогу и вырастим гарнизон."],"en":["Welcome, commander!","This is our small frontier outpost.","I'm Lieutenant Mira.","Together we'll protect the road and grow our garrison."]},
		{"ru":["Твои ресурсы","Сверху — монеты и люди в лагере.","Сейчас у нас 30 бойцов и 3 места отрядов.","Звание и опыт находятся под ними."],"en":["Your resources","The top bar shows coins and camp personnel.","We have 30 people and 3 squad slots.","Rank and experience are shown below."]},
		{"ru":["На передовую","Поступило сообщение с границы.","Нижнее меню открывает разделы базы.","Нажми «Фронт» внизу справа."],"en":["To the frontline","A report just arrived from the border.","The bottom bar opens each camp section.","Tap Frontline at the bottom right."]}
	],
	"deploy":[
		{"ru":["Разведывательное донесение","Красные клетки — территория врага.","Смотри, какие отряды там стоят."],"en":["Reconnaissance report","Red cells are the opposing side.","Look at the incoming enemy squads."]},
		{"ru":["Твой первый отряд","Потяни пехоту из левой панели","на любую свободную синюю клетку."],"en":["Your first squad","Drag Infantry from the left panel","onto any free blue cell."]},
		{"ru":["Готов к бою!","Нажми «В бой», когда расстановка готова.","Сражение пройдёт автоматически.","Первая победа принесёт монеты и опыт."],"en":["Ready for battle!","Tap Fight when deployment is ready.","Combat runs automatically.","Your first victory earns coins and XP."]}
	],
	"upgrades":[
		{"ru":["Улучшения войск","Здесь открывают и усиливают отряды.","Коснись информации, чтобы сравнить уровни.","Три отряда пехоты III = 9 бойцов.","На улучшения тратятся монеты."],"en":["Unit upgrades","Unlock and improve squads here.","Tap information to compare levels.","Three Infantry III squads use 9 people.","Upgrades cost coins."]},
		{"ru":["Новые классы","Повышай звание, чтобы открывать классы.","Когда класс станет доступен, открой его здесь.","Затем его можно поставить на поле."],"en":["New classes","Raise your rank to gain access to new classes.","Unlock an available class here first.","Then place it on the battlefield."]}
	],
	"development":[
		{"ru":["Развитие","На базе идёт лечение и пополнение по времени.","Гараж откроется после покупки техники.","Улучшения открываются постепенно."],"en":["Development","Healing and resupply happen over time at Base.","The garage opens after buying a vehicle.","Facility upgrades unlock as you progress."]}
	],
	"facility":[
		{"ru":["Штаб","Уровень штаба определяет лимит отрядов.","Свободные места лагеря пополняются со временем.","Улучшение расширяет лагерь и число отрядов."],"en":["Headquarters","HQ level determines your squad limit.","Free camp spaces fill with recruits over time.","Upgrades expand your camp and squad slots."]}
	]
}
var active=false
var stage=0
var lesson="base"
var completed=false
var marker=""
var auto_enabled=false
var manual_replay=false
var seen={}
var practice_team=[]

func restore(c, allow_auto=true):
	marker=c.progress.path+".tutorial-v2"
	auto_enabled=allow_auto
	manual_replay=false
	active=false
	seen.clear()
	practice_team.clear()
	var loaded=false
	if not c.progress.sandbox and FileAccess.file_exists(marker):
		var saved=JSON.parse_string(FileAccess.get_file_as_string(marker))
		if saved is Dictionary:
			for key in LESSONS:
				if saved.get(key,false)==true:
					seen[key]=true
			loaded=true
	# v1 taught all screens at once; an established profile is not forced to repeat it.
	# A valid v2 marker takes priority: a player might have won before visiting Upgrades.
	if not loaded and (c.progress.cleared>0 or c.progress.hq>1 or (not c.progress.sandbox and FileAccess.file_exists(c.progress.path+".tutorial-v1"))):
		for key in LESSONS:
			seen[key]=true
	completed=seen.size()==LESSONS.size()
	if allow_auto:
		maybe_start(c,"base")

func persist(c):
	if c.progress.sandbox or marker.is_empty():
		return
	var f=FileAccess.open(marker+".tmp",FileAccess.WRITE)
	if f==null:
		return
	f.store_string(JSON.stringify(seen))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if ok:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(marker+".tmp"),ProjectSettings.globalize_path(marker))

# Explicit replay re-enables later lessons but immediately shows only the main menu.
func start(c):
	manual_replay=true
	seen.clear()
	completed=false
	persist(c)
	c.cancel_drag()
	c.modal=""
	c.screen="base"
	show_lesson(c,"base")

func maybe_start(c,key):
	if (not auto_enabled and not manual_replay) or active or not LESSONS.has(key) or seen.get(key,false):
		return false
	if (key=="facility" and (c.screen!="base" or c.modal!="Headquarters")) or (key!="facility" and (c.screen!=key or c.modal!="")):
		return false
	show_lesson(c,key)
	return true

func show_lesson(c,key):
	c.cancel_drag()
	lesson=key
	stage=0
	active=true
	c.queue_redraw()

func finish(c):
	# A fresh-player practice slot is temporary until a real placement is saved.
	if not practice_team.is_empty() and c.progress.deployment==null:
		c.team=practice_team.duplicate(true)
	practice_team.clear()
	active=false
	seen[lesson]=true
	completed=seen.size()==LESSONS.size()
	persist(c)
	# Preserve the screen and any facility panel so the user can act immediately.
	c.cancel_drag()
	c.queue_redraw()

func page_count():
	return LESSONS[lesson].size()

# The first briefing keeps the original skip target for accessibility.
# During active placement and battle-start instructions the card moves above
# the blue cells, leaving the real game controls unobstructed.
func action_stage():
	return (lesson=="base" and stage==2) or (lesson=="deploy" and stage>=1)

func card_rect():
	if lesson=="deploy" and stage>=1:
		return Rect2(70,260,940,410)
	if lesson=="deploy":
		return Rect2(70,835,940,405)
	return Rect2(70,625,940,815)

func next_rect():
	if lesson=="deploy" and stage==0:
		return Rect2(530,1050,450,120)
	if lesson=="deploy" and stage>=1:
		return Rect2(530,565,450,78)
	return NEXT

func skip_rect():
	if lesson=="deploy" and stage==0:
		return Rect2(100,1050,400,120)
	if lesson=="deploy" and stage>=1:
		return Rect2(100,565,380,78)
	return SKIP

func allow_drag(c,p):
	if not active or lesson!="deploy" or stage!=1 or c.screen!="deploy":
		return false
	if c.slot(0).has_point(p):
		return true
	var idx=c.at(c.cell(p))
	return idx>=0 and c.team[idx].class_id=="infantry"

func formation_changed(c,before):
	if not active or lesson!="deploy" or stage!=1:
		return
	# A newly placed infantry squad is the normal path. Existing full
	# formations may also demonstrate a real repositioning without discarding
	# the player's saved formation.
	if c.team.size()>before.size() or (before.size()>=c.capacity() and c.team.size()==before.size() and c.team!=before):
		practice_team.clear()
		stage=2
	c.queue_redraw()

func advance(c):
	stage+=1
	if lesson=="deploy" and stage==1:
		# The old default formation is full. A brand-new commander practises
		# filling a single empty slot, leaving the other two default squads.
		if c.progress.cleared==0 and c.progress.deployment==null and c.team.size()>=c.capacity() and c.team.size()>1:
			practice_team=c.team.duplicate(true)
			c.team.pop_back()
	c.queue_redraw()

func click(c,p):
	if not active:
		return
	if skip_rect().has_point(p):
		finish(c)
		return
	if lesson=="base" and stage==2:
		if c.Nav.hit(p,c.nav_offset())=="Frontline":
			finish(c)
			c.click(p)
		return
	if lesson=="deploy" and stage>=1:
		if stage==2 and c.FIGHT.has_point(p):
			finish(c)
			c.begin()
		return
	if next_rect().has_point(p):
		if stage==page_count()-1:
			finish(c)
		else:
			advance(c)

func language(c):
	if "locale" in c and c.locale.language=="en":
		return "en"
	return "ru"

# A hand-drawn, original pixel-style head-and-shoulders illustration,
# using only the game's navy, gold and warm skin palettes.
func portrait(c,box):
	var u=box.size.x/16.0
	var o=box.position
	c.draw_rect(box,Color("102d43"))
	c.draw_rect(box.grow(-2),Color("728b97"),false,3)
	var pixels=[
		[2,12,12,4,"293f57"],[3,11,10,5,"354e61"],[5,11,6,2,"bc9478"],
		[6,12,4,4,"233951"],[1,14,5,2,"47657a"],[10,14,5,2,"47657a"],
		[2,13,4,1,"d1af65"],[10,13,4,1,"d1af65"],
		[4,2,8,9,"503a32"],[3,3,10,7,"503a32"],[4,5,8,5,"b98265"],
		[5,4,6,7,"dca77d"],[6,5,4,6,"e8b68b"],[4,7,1,2,"b98265"],
		[11,7,1,2,"aa765e"],[5,6,2,1,"573f38"],[9,6,2,1,"573f38"],
		[6,7,1,1,"1d2c39"],[9,7,1,1,"1d2c39"],[7,9,2,1,"944d47"],
		[5,0,6,1,"5d7890"],[3,1,10,2,"48647a"],[2,3,12,1,"354e61"],
		[3,4,10,1,"1e334a"],[6,2,4,1,"d1af65"],[7,1,2,1,"ffe0a2"]
	]
	for r in pixels:
		c.draw_rect(Rect2(o+Vector2(r[0],r[1])*u,Vector2(r[2],r[3])*u),Color(r[4]))
	c.draw_rect(box,Color("d1af65"),false,3)

func focus(c):
	match lesson:
		"base":
			if stage==1: return Rect2(190,8,725,108)
			if stage==2: return Rect2(c.nav_rect().end.x-c.Nav.TAB_WIDTH,c.nav_rect().position.y,c.Nav.TAB_WIDTH,c.Nav.BAR.size.y)
		"deploy":
			if stage==0:
				return Rect2(c.SETUP_GRID,Vector2(c.SETUP_CELL*c.Form.COLS,c.SETUP_CELL*c.Form.ROWS))
			if stage==1:
				return c.slot(0)
			return c.FIGHT
		"upgrades":
			if stage==0: return c.Upgrades.row_action(0)
		"development":
			return c.nav_rect()
	return Rect2()

func draw(c):
	if not active:
		return
	var lang=language(c)
	var page=LESSONS[lesson][stage][lang]
	# Keep actionable controls and highlighted enemy cells visible.
	if not action_stage():
		c.draw_rect(c.modal_backdrop(),Color("01091465"))
	var target=focus(c)
	if target.has_area():
		c.draw_rect(target.grow(5),c.GOLD,false,6)
	if lesson=="deploy" and stage==1:
		var own=Rect2(c.SETUP_GRID+Vector2(0,c.SETUP_CELL*c.Form.ROWS),Vector2(c.SETUP_CELL*c.Form.COLS,c.SETUP_CELL*c.Form.ROWS))
		c.draw_rect(own.grow(4),c.BLUE,false,6)
	var card=card_rect()
	c.panel(card,Color("09182bf7"),c.GOLD)
	var compact=lesson=="deploy"
	var portrait_size=140 if compact else 192
	var pic=Rect2(card.position+Vector2(26,29),Vector2.ONE*portrait_size)
	portrait(c,pic)
	var text_x=pic.end.x+16
	var text_w=card.end.x-text_x-26
	c.label(text_x,card.position.y+52,text_w,"LT. MIRA" if lang=="en" else "ЛЕЙТЕНАНТ МИРА",31,c.BLUE)
	c.label(text_x,card.position.y+100,text_w,page[0],42 if compact else 52,c.GOLD)
	c.draw_line(Vector2(text_x,card.position.y+121),Vector2(card.end.x-26,card.position.y+121),Color("485d72"),3)
	var y=card.position.y+(150 if lesson=="deploy" and stage==0 else 168 if compact else 265)
	var lines=page.slice(1)
	if lesson=="base" and stage==1:
		lines[1]=("Camp: %d people. Squad slots: %d." if lang=="en" else "Лагерь: %d бойцов. Мест отрядов: %d.")%[c.progress.logistics.personnel,c.capacity()]
	if lesson=="deploy" and stage==1 and c.team.size()>=c.capacity():
		lines=["Your squad slots are full.","Drag an existing Infantry to a free blue cell."] if lang=="en" else ["Места заняты. Перетащи пехоту","с поля на свободную синюю клетку."]
	for line in lines:
		c.label(text_x if compact else card.position.x+30,y,text_w if compact else card.size.x-60,line,30 if compact else 37,c.WHITE)
		y+=(33 if lesson=="deploy" and stage==0 else 40) if compact else 61
	c.tile(skip_rect(),"Skip" if lang=="en" else "Пропустить",false,true,35)
	if not action_stage():
		var next_text="Next" if lang=="en" else "Далее"
		if stage==page_count()-1:
			next_text="Done" if lang=="en" else "Готово"
		c.tile(next_rect(),next_text,true,true,39)
	else:
		var action=""
		if lesson=="base": action="Tap Frontline" if lang=="en" else "Нажми «Фронт»"
		elif stage==1: action="Drag Infantry" if lang=="en" else "Перетащи пехоту"
		else: action="Tap Fight" if lang=="en" else "Нажми «В бой»"
		var box=next_rect()
		c.label(box.position.x,box.get_center().y+11,box.size.x,action,34,c.GOLD)
