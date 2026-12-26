extends RefCounted
const RUSSIAN=Rect2(130,700,390,148)
const ENGLISH=Rect2(560,700,390,148)
const REPLAY=Rect2(130,865,820,94)
const TRANSFER=Rect2(130,975,820,94)
const CLOSE=preload("info_window.gd").CLOSE
static func click(c,p):
	if CLOSE.has_point(p):
		c.modal=""
	elif RUSSIAN.has_point(p) or ENGLISH.has_point(p):
		var value="ru" if RUSSIAN.has_point(p) else "en"
		c.hint="" if c.locale.choose(value) else "Не удалось сохранить язык"
	elif REPLAY.has_point(p) and c.has_method("replay_tutorial"):
		c.replay_tutorial()
	elif TRANSFER.has_point(p):
		c.transfer.open(c)
	c.queue_redraw()

static func draw_dialog(c):
	c.draw_rect(Rect2(0,0,1080,1920),Color("010914d9"))
	c.panel(Rect2(86,510,908,804),Color("0b192dfc"))
	c.label(86,610,908,"НАСТРОЙКИ",52,c.GOLD)
	c.label(86,675,908,"Язык игры",34,c.WHITE)
	c.tile(RUSSIAN,"Русский",c.locale.language=="ru",true,42)
	c.tile(ENGLISH,"English",c.locale.language=="en",true,42)
	if c.has_method("replay_tutorial"):
		c.tile(REPLAY,"ПОВТОРИТЬ ОБУЧЕНИЕ",false,true,34)
	else:
		c.label(86,1053,908,"Изменения сохраняются автоматически",32,c.BLUE)
	c.tile(TRANSFER,"SAVE TRANSFER" if c.locale.language=="en" else "ПЕРЕНОС СОХРАНЕНИЯ",false,true,34)
	if c.hint=="Не удалось сохранить язык":
		c.label(86,1120,908,c.hint,29,c.RED)
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
