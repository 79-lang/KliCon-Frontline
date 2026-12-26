extends RefCounted
# Each lesson belongs to its current screen. It never navigates or changes progress.
const NEXT=Rect2(530,1260,450,120)
const SKIP=Rect2(100,1260,400,120)
const EARLY_WINS=3
const LESSONS={
	"base":[
		{"ru":["Добро пожаловать!","Твой гарнизон охраняет дорогу через каньон.","Развивай базу и открой путь конвою."],"en":["Welcome!","Your garrison guards the canyon road.","Develop your base and open the convoy route."]},
		{"ru":["Монеты и армия","Слева вверху — баланс монет.","Лимит отрядов и люди в лагере — разные вещи.","Начальный лагерь: 30 человек, 3 места отрядов.","Под монетами — звание и опыт."],"en":["Coins and army","Your coin balance is in the upper left.","Squad slots and camp personnel are separate.","Starting camp: 30 people, 3 squad slots.","Your rank and XP are shown below."]},
		{"ru":["Главное меню","Нижняя панель открывает разделы игры.","Коснись объекта базы, чтобы узнать о нём.","Другие возможности откроются позже."],"en":["Main menu","The bottom bar opens the game sections.","Tap a base facility to learn about it.","New features will become available later."]}
	],
	"deploy":[
		{"ru":["Расстановка","Слева находятся доступные отряды.","Перетащи отряд на свободную синюю клетку.","Удерживай отряд, чтобы переместить или снять.","Короткое касание покажет характеристики."],"en":["Deployment","Available squads are on the left.","Drag a squad to a free blue cell.","Hold a squad to move or remove it.","Tap a squad to view its details."]},
		{"ru":["Волны","Нажми «В бой», когда армия готова.","Бой идёт автоматически, первая победа","даёт монеты и опыт; повтор приносит монеты.","После первой победы доступен выбор волн."],"en":["Waves","Tap Fight when your army is ready.","Combat runs automatically. A first victory","earns coins and XP; repeat wins earn coins.","The wave selector opens after the first win."]}
	],
	"upgrades":[
		{"ru":["Улучшения войск","Здесь открывают и усиливают отряды.","Коснись информации, чтобы сравнить уровни.","Три отряда пехоты III = 9 бойцов.","На улучшения тратятся монеты."],"en":["Unit upgrades","Unlock and improve squads here.","Tap information to compare levels.","Three Infantry III squads use 9 people.","Upgrades cost coins."]},
		{"ru":["Новые классы","Повышай звание, чтобы открывать классы.","Когда класс станет доступен, открой его здесь.","Затем его можно поставить на поле."],"en":["New classes","Raise your rank to gain access to new classes.","Unlock an available class here first.","Then place it on the battlefield."]}
	],
	"development":[
		{"ru":["Развитие","На базе обслуживай армию: лечи и пополняй.","Гараж откроется после покупки техники.","Улучшения открываются постепенно."],"en":["Development","Use Base to heal and restock your army.","The garage opens after buying a vehicle.","Facility upgrades unlock as you progress."]}
	],
	"facility":[
		{"ru":["Штаб","Уровень штаба определяет лимит отрядов.","Здесь нанимают людей в свободные места лагеря.","Улучшение расширяет лагерь и число отрядов."],"en":["Headquarters","HQ level determines your squad limit.","Recruit people into available camp spaces here.","Upgrades expand your camp and squad slots."]}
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

func restore(c, allow_auto=true):
	marker=c.progress.path+".tutorial-v2"
	auto_enabled=allow_auto
	manual_replay=false
	active=false
	seen.clear()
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
	if c.progress.cleared>=EARLY_WINS and not manual_replay:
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
	active=false
	seen[lesson]=true
	completed=seen.size()==LESSONS.size()
	persist(c)
	# Preserve the screen and any facility panel so the user can act immediately.
	c.cancel_drag()
	c.queue_redraw()

func page_count():
	return LESSONS[lesson].size()

func card_offset():
	return Vector2(0,-210) if lesson=="deploy" else Vector2.ZERO

func next_rect():
	return Rect2(NEXT.position+card_offset(),NEXT.size)

func skip_rect():
	return Rect2(SKIP.position+card_offset(),SKIP.size)

func click(c,p):
	if not active:
		return
	if skip_rect().has_point(p):
		finish(c)
	elif next_rect().has_point(p):
		if stage==page_count()-1:
			finish(c)
			return
		stage+=1
		c.queue_redraw()

func language(c):
	if "locale" in c and c.locale.language=="en":
		return "en"
	return "ru"

func draw(c):
	if not active:
		return
	var lang=language(c)
	var page=LESSONS[lesson][stage][lang]
	c.draw_rect(c.modal_backdrop(),Color("01091485"))
	var focus=Rect2()
	match lesson:
		"base":
			if stage==1: focus=Rect2(190,8,725,108)
			elif stage==2: focus=c.nav_rect()
		"deploy":
			focus=c.slot(0) if stage==0 else c.FIGHT
		"upgrades":
			if stage==0: focus=c.Upgrades.row_action(0)
		"development":
			focus=c.nav_rect()
	if focus.has_area():
		c.draw_rect(focus.grow(8),c.GOLD,false,8)
	var offset=card_offset().y
	var card=Rect2(70,625+offset,940,815)
	c.panel(card,Color("09182b"),c.GOLD)
	c.label(94,710+offset,892,("%d / %d"%[stage+1,page_count()]),35,c.BLUE)
	c.label(94,830+offset,892,page[0],55,c.GOLD)
	c.draw_line(Vector2(160,875+offset),Vector2(920,875+offset),Color("485d72"),3)
	var y=963+offset
	for line in page.slice(1):
		c.label(100,y,880,line,39,c.WHITE)
		y+=72
	c.tile(skip_rect(),"Skip" if lang=="en" else "Пропустить",false,true,38)
	var next_text="Next" if lang=="en" else "Далее"
	if stage==page_count()-1:
		next_text="Done" if lang=="en" else "Готово"
	c.tile(next_rect(),next_text,true,true,42)
