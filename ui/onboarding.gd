extends RefCounted
# A profile-scoped walkthrough; no tutorial action changes campaign progression.
const NEXT=Rect2(530,1260,450,120)
const SKIP=Rect2(100,1260,400,120)
const PAGES=[
	{"ru":["Добро пожаловать!","Твой гарнизон охраняет дорогу через каньон.","Развивай базу и открой путь конвою.","Начни с первой волны."],"en":["Welcome!","Your garrison guards the canyon road.","Develop your base and open the convoy route.","Start with the first wave."]},
	{"ru":["Монеты","Число рядом с золотым значком — баланс.","Победы над новыми волнами дают монеты.","На них можно улучшать войска и штаб."],"en":["Coins","The number next to the gold icon is your balance.","New wave victories earn coins.","Spend them to improve troops and headquarters."]},
	{"ru":["Вместимость армии","Число рядом со шлемом — отряды / лимит.","Штаб определяет лимит отрядов,","а каждый отряд может включать несколько бойцов."],"en":["Army capacity","The helmet shows squads / capacity.","Headquarters sets your squad capacity.","A squad may contain several fighters."]},
	{"ru":["Навигация","Нижняя панель ведёт в основные разделы.","Улучшения — войска; развитие — штаб.","Фронт открывает поле и волны."],"en":["Navigation","The bottom bar opens the main sections.","Upgrades improves troops; Development improves HQ.","Frontline opens the field and waves."]},
	{"ru":["Расстановка","Слева находятся доступные отряды.","Перетащи отряд на свободную синюю клетку.","Зажми отряд на поле, чтобы переместить или снять.","Короткое касание покажет характеристики."],"en":["Deployment","Available squads are on the left.","Drag a squad to a free blue cell.","Hold a placed squad to move or remove it.","Tap a squad to view its details."]},
	{"ru":["Первая волна","Когда отряды готовы, нажми «В бой».","Бой идёт автоматически. Победа открывает","следующую волну; повтор не стоит монет."],"en":["First wave","When your squads are ready, tap Fight.","Combat runs automatically. A victory opens","the next wave; retries cost no coins."]},
	{"ru":["Улучшения","После победы загляни в раздел улучшений.","Монеты помогут усилить доступные войска.","Штаб в разделе развития увеличивает лимит."],"en":["Upgrades","Visit Upgrades after a victory.","Coins improve available units.","Headquarters upgrades increase squad capacity."]}
]
var active=false
var stage=0
var completed=false
var marker=""
var previous_screen="base"

func restore(c, allow_auto=true):
	marker=c.progress.path+".tutorial-v1"
	completed=FileAccess.file_exists(marker) if not c.progress.sandbox else false
	# A progressed older save is never forced into a beginner tutorial.
	if c.progress.cleared>0 or c.progress.hq>1:
		completed=true
	if allow_auto and not completed:
		start(c)

func start(c):
	previous_screen=c.screen
	c.cancel_drag()
	c.modal=""
	c.screen="base"
	active=true
	stage=0
	c.queue_redraw()

func finish(c, go_to_field=false):
	active=false
	completed=true
	if not c.progress.sandbox and not marker.is_empty():
		var f=FileAccess.open(marker+".tmp",FileAccess.WRITE)
		if f!=null:
			f.store_string("1")
			f.flush()
			var ok=f.get_error()==OK
			f.close()
			if ok:
				DirAccess.rename_absolute(ProjectSettings.globalize_path(marker+".tmp"),ProjectSettings.globalize_path(marker))
	if go_to_field:
		c.deploy(mini(c.progress.cleared,c.r.waves.size()-1))
	else:
		c.screen=previous_screen if previous_screen in ["base","upgrades","development"] else "base"
	c.cancel_drag()
	c.queue_redraw()

func card_offset():
	return Vector2(0,-210) if stage in [4,5] else Vector2.ZERO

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
		if stage==PAGES.size()-1:
			finish(c,true)
			return
		stage+=1
		if stage==4:
			c.deploy(mini(c.progress.cleared,c.r.waves.size()-1))
		elif stage==6:
			c.screen="upgrades"
		c.queue_redraw()

func language(c):
	if "locale" in c and c.locale.language=="en":
		return "en"
	return "ru"

func draw(c):
	if not active:
		return
	var lang=language(c)
	var page=PAGES[stage][lang]
	# Dim background without intercepting drawing; input is isolated in Main.
	c.draw_rect(c.modal_backdrop(),Color("01091485"))
	var focus=Rect2()
	match stage:
		1: focus=Rect2(190,8,322,108)
		2: focus=Rect2(550,8,365,108)
		3: focus=Rect2(5,1730,1070,184)
		4: focus=c.slot(0)
		5: focus=c.FIGHT
		6: focus=c.Upgrades.row_action(0)
	if focus.has_area():
		c.draw_rect(focus.grow(8),c.GOLD,false,8)
	var offset=card_offset().y
	var card=Rect2(70,625+offset,940,815)
	c.panel(card,Color("09182b"),c.GOLD)
	c.label(94,710+offset,892,("%d / %d"%[stage+1,PAGES.size()]),35,c.BLUE)
	c.label(94,830+offset,892,page[0],55,c.GOLD)
	c.draw_line(Vector2(160,875+offset),Vector2(920,875+offset),Color("485d72"),3)
	var y=963+offset
	for line in page.slice(1):
		c.label(100,y,880,line,39,c.WHITE)
		y+=72
	c.tile(skip_rect(),"Skip" if lang=="en" else "Пропустить",false,true,38)
	var next_text="Next" if lang=="en" else "Далее"
	if stage==PAGES.size()-1:
		next_text="Frontline"
	c.tile(next_rect(),next_text,true,true,42)
