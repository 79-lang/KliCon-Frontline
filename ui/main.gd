extends Node2D
const Service=preload("../combat/upgrades.gd")
const Upgrades=preload("upgrade_screen.gd")
const Development=preload("development_screen.gd")
const ArtPreview=preload("art_preview.gd")
const Purchase=preload("purchase_dialog.gd")
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
const Progress=preload("../combat/progress.gd")
const Map=preload("base_map.gd")
const Nav=preload("navigation.gd")
const Waves=preload("wave_selector.gd")
const Inspection=preload("unit_inspection.gd")
var inspected={}
const Info=preload("info_window.gd")
const LocalePrefs=preload("locale.gd")
const SettingsDialog=preload("settings_dialog.gd")
const SaveTransfer=preload("save_transfer.gd")
var transfer=SaveTransfer.new()
var locale=LocalePrefs.new()
const Formation=preload("formation_view.gd")
const Onboarding=preload("onboarding.gd")
var onboarding=Onboarding.new()
const WOODS=preload("../art/forest.png")
var modal=""
var focus_key=""
const Rail=preload("unit_rail.gd")
var rail_press=false
var buildings=Node2D.new()
const PARTS={}
const View=preload("battle_view.gd")
const FRONT=Rect2(810,1734,270,186)
var view
var celebration=0.0
const INK=Color("09182bf5")
const GOLD=Color("ffcb63")
const WHITE=Color("fff3d7")
const BLUE=Color("70d5ff")
const RED=Color("ff9079")
const GREEN=Color("126653")
const GRID=Vector2(266,220)
const CELL=160
const PREVIEW_REFERENCE_CELL=174.0
var SETUP_GRID=Vector2(306,220)
var SETUP_CELL=152.0
var REMOVE_ZONE=Rect2(0,828,266,608)
var setup_growth=0.0
var setup_nav_shift=0.0
const REMOVE_FADE_SECONDS=0.14
const BACK=Rect2(36,32,132,100)
var FIGHT=Rect2(48,1582,984,128)
const AGAIN=Rect2(180,1120,720,120)
const NEXT=Rect2(180,970,720,120)
const HOME=Rect2(180,1270,720,110)
const VehicleRules=preload("../combat/vehicle_rules.gd")
const VehicleActor=preload("vehicle_actor.gd")
var r=VehicleRules.merge(preload("../data/rules.json").data)
var progress=Progress.new()
var screen="base"
var wave=0
var wave_page=0
var team=[]
var foes=[]
var sim
var pointer=-1
var finger=Vector2.ZERO
var origin=Vector2.ZERO
var drag=0
var drag_class="infantry"
var source=-1
var pressed=0
var pointer_moved=false
var held=false
var remove_alpha=0.0
var hint=""
var seed_rng=RandomNumberGenerator.new()

func _ready():
	add_child(buildings)
	Map.mount(buildings,PARTS)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	locale.restore()
	progress.restore(r)
	reset_team()
	seed_rng.randomize()
	get_viewport().size_changed.connect(layout)
	layout()
	# Test/sandbox profiles opt in explicitly; real player profile starts automatically.
	onboarding.restore(self,progress.path=="user://frontline.json" and not progress.sandbox)

func replay_tutorial():
	onboarding.start(self)

func layout():
	var box=get_viewport_rect()
	if OS.get_name()=="Android":
		box=safe_box(box,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area()))
	fit_box(box)

func safe_box(box,display_size,safe_area):
	# Convert physical display coordinates into the current canvas viewport.
	if display_size.x<=0 or display_size.y<=0 or not safe_area.has_area():
		return box
	var factor=box.size/display_size
	var safe=Rect2(box.position+safe_area.position*factor,safe_area.size*factor).intersection(box)
	return safe if safe.has_area() else box

func fit_box(box):
	var k=minf(box.size.x/1080,box.size.y/1920)
	scale=Vector2.ONE*k
	position=box.get_center()-Vector2(540,960)*k
	# The original 9:16 canvas is centred, but tall safe areas offer extra space below it.
	# Keep five square cells within the space beside the unit rail. On tall screens,
	# use the additional height to centre the board and anchor navigation to the safe bottom.
	setup_nav_shift=floorf(maxf(0.0,(box.end.y-position.y)/maxf(k,0.001)-1920.0))
	setup_growth=minf(176.0,setup_nav_shift)
	SETUP_CELL=152.0+setup_growth/22.0
	SETUP_GRID=Vector2(1066.0-Form.COLS*SETUP_CELL,220.0+(setup_growth-8.0*(SETUP_CELL-152.0))/2.0)
	REMOVE_ZONE=Rect2(0,828+setup_growth/2,266,608+setup_growth/2)
	FIGHT=Rect2(48,1582+setup_growth,984,128)
	if pointer!=-1:
		cancel_drag()
	queue_redraw()

func nav_offset():
	return setup_nav_shift if screen in ["base","upgrades","development","deploy"] else 0.0

func nav_point(key):
	return Nav.tab_center(key,nav_offset())

func nav_rect():
	return Rect2(Nav.BAR.position+Vector2(0,nav_offset()),Nav.BAR.size)

func modal_backdrop():
	# Dialogs stay on the original canvas; the backdrop also covers the moved nav.
	return Rect2(0,0,1080,1920+nav_offset())

func clear_view():
	if is_instance_valid(view):
		view.hide()
		view.queue_free()
	view=null
	celebration=0

func deploy(i):
	modal=""
	clear_view()
	remove_alpha=0.0
	wave=i
	foes=campaign_foes(i)
	screen="deploy"
	sim=null
	hint="Расстановка восстановлена по умолчанию" if progress.recovered_deployment else ""
	onboarding.maybe_start(self,"deploy")
	queue_redraw()

func campaign_foes(i):
	return preload("../combat/campaign.gd").enemies(r,i)

# Camp services are free, but no resources are fabricated at launch.
func training_recovery():
	return false

func preparation_facility():
	var l=progress.logistics
	var needed=l.squad_personnel(team,r)
	if l.ready_personnel()<needed:
		return "Headquarters" if l.personnel<needed else "Medical"
	if l.supplies<l.minimum_supply(team,r):
		return "Warehouse"
	return "Garage"

func begin():
	progress.refresh_logistics()
	if not Form.player(team,0,r,capacity(),progress.levels):
		hint="Перенесите пехоту на поле"
		return
	if not progress.logistics.can_deploy(team,r,progress.hq):
		screen="base"
		modal=preparation_facility()
		hint=""
		queue_redraw()
		return
	sim=Sim.new()
	if sim.setup({"mode":"Defense","player_side":0,"teams":[team,foes],"capacity":capacity(),"levels":progress.levels,"seed":seed_rng.randi(),"shared_supply":progress.logistics.supplies},r):
		clear_view()
		view=View.new()
		add_child(view)
		screen="battle"
		view.setup(sim,point)
		sim.ended.connect(finished,CONNECT_ONE_SHOT)

func finished(result):
	if not progress.accept_logistics(result,wave,sim.config.player_side,r,sim,team):
		hint="Прогресс не сохранён"
	view.capture(sim)
	celebration=0.75
	screen="result"
	queue_redraw()

var logistics_refresh_elapsed=0.0
func _process(delta):
	if screen=="battle" or modal=="save_transfer": return
	logistics_refresh_elapsed+=delta
	if logistics_refresh_elapsed<1.0: return
	logistics_refresh_elapsed=fmod(logistics_refresh_elapsed,1.0)
	if progress.refresh_logistics() or modal in ["Headquarters","Medical","Warehouse"]:
		queue_redraw()

func _physics_process(delta):
	if screen=="battle":
		var before=sim.tick
		sim.update(delta)
		if screen=="battle" and sim.tick!=before:
			view.capture(sim)
		queue_redraw()
	elif screen=="result" and celebration>0:
		celebration-=delta
		if celebration<=0:
			view.hide()
		queue_redraw()
	elif screen=="deploy":
		if source>=0 and not held and Time.get_ticks_msec()-pressed>=180:
			held=true
			queue_redraw()
		var target=1.0 if source>=0 and held else 0.0
		var next=move_toward(remove_alpha,target,delta/REMOVE_FADE_SECONDS)
		if next!=remove_alpha:
			remove_alpha=next
			queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_drag()

func cancel_drag():
	pointer_moved=false
	rail_press=false
	pointer=-1
	focus_key=""
	drag=0
	drag_class="infantry"
	source=-1
	held=false
	queue_redraw()

func _input(e):
	if onboarding.active and e is InputEventKey:
		return
	if OS.is_debug_build() and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F3,KEY_F4] and screen in ["base","deploy","upgrades","development"]:
		debug_hq(progress.hq+(1 if e.keycode==KEY_F4 else -1))
		return
	if OS.is_debug_build() and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F1,KEY_F2]:
		set_level("infantry",1 if e.keycode==KEY_F1 else 2)
		return
	if e is InputEventScreenTouch:
		if e.canceled:
			cancel_drag()
		else:
			touch(e.index,e.pressed,to_local(e.position))
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		touch(99,e.pressed,to_local(e.position))
	elif (e is InputEventScreenDrag and e.index==pointer) or (e is InputEventMouseMotion and pointer==99):
		finger=to_local(e.position)
		if finger.distance_to(origin)>=30:
			pointer_moved=true
		queue_redraw()

func reset_team():
	var restored=progress.restored_team(r)
	if restored!=null:
		team=restored
		return
	team=Form.line(r.formation,0)
	for squad in team:
		squad.level=progress.levels[squad.class_id]
		squad.squad_id=Form.cell_id(squad.col,squad.row)

func set_level(key,n):
	return Service.apply_debug(self,key,n)

func capacity():
	return Service.capacity(progress.hq)

func debug_hq(n):
	var ok=set_level("hq",n)
	if not ok:
		hint="Сначала снимите лишние отряды" if Service.capacity(n)>0 and team.size()>Service.capacity(n) else "Изменение штаба недоступно"
	queue_redraw()
	return ok

func blocked():
	return "Лимит штаба. Снимите отряд или переместите его" if team.size()>=capacity() else ""

func stats():
	return [team.size(),capacity(),Form.cost(team,r),capacity()-team.size()]

func slot(i):
	return Rail.slot(i,setup_growth if screen=="deploy" else 0.0)

func air_slot():
	return Rect2(20,480,210,220)

func cell(p):
	if air_slot().has_point(p) and progress.levels.get("aircraft",0)>0:
		return Form.air_cell(0)
	var q=(p-SETUP_GRID)/SETUP_CELL
	var c=Vector2i(floori(q.x),Form.TOTAL_ROWS-1-floori(q.y))
	# Locations outside the grid must never alias the special reserve slot.
	if c.x<0:
		return Vector2i(-99,-99)
	return c

func at(c):
	for i in team.size():
		if team[i].col==c.x and team[i].row==c.y:
			return i
	return -1

func touch(id,down,p):
	if down:
		if pointer!=-1 or screen=="battle" or celebration>0:
			return
		pointer=id
		pressed=Time.get_ticks_msec()
		pointer_moved=false
		origin=p
		finger=p
		if modal!="" or (onboarding.active and not onboarding.allow_drag(self,p)):
			return
		focus_key=Nav.hit(p,nav_offset()) if screen in ["base","upgrades","development","deploy"] else ""
		if screen=="base" and focus_key=="":
			focus_key=Map.hit(p,progress)
		if screen=="deploy":
			if focus_key!="":
				return
			hint=""
			for i in Rail.ORDER.data.order.size():
				if not Rail.visible_class(self,i) or not slot(i).has_point(p):
					continue
				rail_press=true
				hint=blocked()
				if hint=="":
					drag_class=Rail.ORDER.data.order[i]
					drag=progress.levels[drag_class]
					held=true
				break
			source=at(cell(p))
			if source>=0:
				drag=team[source].level
				drag_class=team[source].class_id
				pressed=Time.get_ticks_msec()
	elif pointer==id:
		var quick=not pointer_moved and origin.distance_to(p)<30 and Time.get_ticks_msec()-pressed<180
		var same_cell=cell(origin)==cell(p)
		if drag:
			if held or Time.get_ticks_msec()-pressed>=180:
				drop(p)
			elif quick and same_cell and source>=0:
				Inspection.open(self,cell(p))
		elif not rail_press and origin.distance_to(p)<55:
			if not (screen=="deploy" and modal=="" and not onboarding.active and quick and same_cell and Inspection.open(self,cell(p))):
				click(p)
		cancel_drag()
	queue_redraw()

func issue(c):
	var air=c==Form.air_cell(0)
	var is_plane=drag_class=="aircraft"
	if air and not is_plane:
		return "Aircraft only" if locale.language=="en" else "Только самолёт"
	if is_plane and not air:
		return "Use the air slot" if locale.language=="en" else "Используй авиаслот"
	if not air and not Rect2i(0,0,Form.COLS,Form.ROWS).has_point(c):
		return "Выберите клетку своей стороны"
	if at(c)>=0:
		return "Клетка занята"
	return blocked() if source<0 else ""

func drop(p):
	if source<0:
		drag=progress.levels[drag_class]
	if source<0 and origin.distance_to(p)<15 and cell(p).x<0:
		return
	if source>=0 and REMOVE_ZONE.has_point(p):
		var remaining=team.duplicate(true)
		remaining.remove_at(source)
		commit_formation(remaining)
		return
	var c=cell(p)
	if source>=0 and at(c)==source:
		return
	hint=issue(c)
	if hint!="":
		return
	var proposed=team.duplicate(true)
	if source>=0:
		proposed.remove_at(source)
	proposed.append({"side":0,"row":c.y,"col":c.x,"squad_id":Form.cell_id(c.x,c.y),"level":drag,"class_id":drag_class if source<0 else team[source].class_id})
	# Reindex presets after moving to keep IDs unique.
	for s in proposed:
		s.squad_id=Form.cell_id(s.col,s.row)
	if Form.player(proposed,0,r,capacity(),progress.levels):
		commit_formation(proposed)
	else:
		hint="Невозможно разместить отряд"

func commit_formation(proposed):
	var before=team.duplicate(true)
	if progress.save_team(proposed,r):
		team=proposed
		onboarding.formation_changed(self,before)
		hint=""
		return true
	hint="Не удалось сохранить расстановку"
	return false

func click(p):
	if onboarding.active:
		onboarding.click(self,p)
		return
	if modal!="":
		if Upgrades.info_active(self):
			Upgrades.click_info(self,p)
		elif modal=="unit_inspection":
			Inspection.click(self,p)
		elif modal=="wave_picker":
			Waves.click(self,p)
		elif modal=="Settings":
			SettingsDialog.click(self,p)
		elif modal=="save_transfer":
			transfer.click(self,p)
		elif Purchase.active(self):
			Purchase.click(self,p)
		elif modal in ["Headquarters","Medical","Warehouse","Garage"]:
			Info.click(self,p)
		elif Info.CLOSE.has_point(p):
			modal=""
		queue_redraw()
		return
	if screen in ["base","upgrades","development","deploy"]:
		var action=Nav.hit(p,nav_offset())
		if action!="":
			hint=""
			if action=="Upgrades":
				screen="upgrades"
			elif action=="Development":
				screen="development"
			elif action=="Base":
				screen="base"
			elif action=="Frontline":
				if screen!="deploy":
					deploy(mini(progress.cleared,r.waves.size()-1))
			else:
				modal=action
			onboarding.maybe_start(self,screen)
			queue_redraw()
			return
	match screen:
		"upgrades":
			Upgrades.click(self,p)
		"development":
			Development.click(self,p)
		"art_preview":
			if BACK.has_point(p):
				screen="upgrades"
		"base":
			modal=Map.hit(p,progress)
			if modal=="Headquarters":
				onboarding.maybe_start(self,"facility")
			queue_redraw()
		"deploy":
			if BACK.has_point(p):
				screen="base"
			elif FIGHT.has_point(p):
				begin()
			elif progress.cleared>0 and Waves.OPEN.has_point(p):
				wave_page=floori(wave/50.0)
				modal="wave_picker"
		"result":
			if AGAIN.has_point(p):
				deploy(wave)
			elif HOME.has_point(p):
				clear_view()
				screen="base"
			elif NEXT.has_point(p) and can_next():
				deploy(wave+1)

func recommended_investment():
	if screen!="result" or celebration>0:
		return {}
	var infantry=Service.quote(progress,r,"infantry")
	if not infantry.is_empty() and infantry.eligible and infantry.affordable:
		return {"screen":"upgrades","label":"УЛУЧШИТЬ ПЕХОТУ • %d УР. • %d ●"%[infantry.level,infantry.cost]}
	var base=Service.hq_quote(progress)
	if not base.is_empty() and base.affordable:
		return {"screen":"development","label":"ПОВЫСИТЬ ШТАБ • %d УР. • %d ●"%[base.level,base.cost]}
	for key in ["tanks","apc"]:
		if progress.levels.get(key,0)==0:
			var offer=Service.quote(progress,r,key)
			if not offer.is_empty() and offer.eligible and offer.affordable:
				var title=("BUY TANK" if key=="tanks" else "BUY APC") if locale.language=="en" else ("КУПИТЬ ТАНК" if key=="tanks" else "КУПИТЬ БТР")
				return {"screen":"upgrades","label":"%s • %d ●"%[title,offer.cost]}
	return {}

func can_next():
	return wave+1<r.waves.size() and progress.cleared>wave

func panel(rect,fill,edge=GOLD):
	draw_rect(rect,fill)
	draw_rect(rect.grow(-2),edge,false,4)

func label(x,y,w,msg,size=36,color=WHITE):
	msg=locale.text(str(msg))
	while size>20 and ThemeDB.fallback_font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w-8:
		size-=1
	draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_CENTER,w,size,color)

func button(rect,msg,fill=INK,color=GOLD,size=36):
	panel(rect,fill,color)
	label(rect.position.x,rect.get_center().y+size*0.35,rect.size.x,msg,size,color)

func point(x,y):
	if screen=="deploy":
		return SETUP_GRID+Vector2(x,Form.TOTAL_ROWS-y)*SETUP_CELL
	return GRID+Vector2(x,Form.TOTAL_ROWS-y)*CELL

func lock(p):
	if Nav.ICONS.has("Locked"):
		draw_texture_rect(Nav.ICONS.Locked,Rect2(p-Vector2(21,21),Vector2(42,42)),false,GOLD)
		return
	draw_arc(p-Vector2(0,6),9,PI,TAU,12,GOLD,4)
	draw_rect(Rect2(p-Vector2(13,6),Vector2(26,19)),GOLD)
	draw_circle(p+Vector2(0,2),3,INK)

func group(pos,level,side,key="infantry"):
	if key!="infantry":
		VehicleActor.draw_unit(self,pos,key,side,SETUP_CELL/PREVIEW_REFERENCE_CELL if screen=="deploy" else 1.0,level)
		return
	var spec=r.classes.infantry[str(level)]
	var n=spec.offsets.size()
	var index=0
	var roles=preload("infantry_roles.gd")
	var tex=View.Actor.BANKS[side].get_frame_texture("Idle",0)
	for original in Formation.layout(n):
		var rect=Rect2(original.position*SETUP_CELL/PREVIEW_REFERENCE_CELL,original.size*SETUP_CELL/PREVIEW_REFERENCE_CELL) if screen=="deploy" else original
		if side==1:
			draw_set_transform(pos+rect.get_center(),0,Vector2(-1,1))
			draw_texture_rect(tex,Rect2(-rect.size/2,rect.size),false)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(tex,Rect2(pos+rect.position,rect.size),false)
		roles.marker(self,pos+rect.get_center()+Vector2(0,-rect.size.y*0.37),roles.role_for(spec,index),0.9)
		index+=1

func _draw():
	var full=Rect2(-position/scale,get_viewport_rect().size/scale)
	draw_rect(full,Color("081422"))
	buildings.visible=screen=="base" and modal==""
	if screen=="base":
		Map.draw_base(self,modal if modal!="" else focus_key)
		draw_rank_hud()
	elif screen=="upgrades":
		Upgrades.draw_screen(self)
	elif screen=="development":
		Development.draw_screen(self)
	elif screen=="art_preview":
		ArtPreview.draw_screen(self,full)
	else:
		draw_texture_rect(WOODS,full,false)
		if screen=="deploy":
			draw_setup()
		else:
			draw_battle()
		if screen=="result" and celebration<=0:
			draw_result()
	if screen in ["base","upgrades","development","deploy"]:
		Nav.draw_bar(self,{"base":"Base","upgrades":"Upgrades","development":"Development","deploy":"Frontline"}[screen],focus_key,nav_offset())
	if Upgrades.info_active(self):
		Upgrades.draw_info(self)
	elif modal=="unit_inspection":
		Inspection.draw_dialog(self)
	elif modal=="wave_picker":
		Waves.draw_dialog(self)
	elif modal=="Settings":
		SettingsDialog.draw_dialog(self)
	elif modal=="save_transfer":
		transfer.draw_dialog(self)
	elif Purchase.active(self):
		Purchase.draw_dialog(self)
	elif modal!="":
		Info.show_info(self,modal)
	if onboarding.active:
		onboarding.draw(self)

func draw_rank_hud():
	var experience=progress.experience()
	var next_threshold=progress.next_rank_xp()
	var label_text=progress.rank_name(locale.language)
	panel(Rect2(25,142,430,136),Color("0b172aea"),Color("485d72"))
	preload("rank_badge.gd").draw(self,Rect2(43,151,70,70),progress.rank_index(),GOLD)
	label(115,190,322,label_text,36,GOLD)
	var xp_text=("%d / %d XP"%[experience,next_threshold]) if next_threshold>0 else ("%d XP"%experience)
	label(115,230,322,xp_text,28,WHITE)
	var track=Rect2(46,245,388,12)
	draw_rect(track,Color("344f69"))
	var previous=Progress.RANKS[progress.rank_index()].xp
	var amount=clampf(float(experience-previous)/maxf(1,next_threshold-previous),0,1) if next_threshold>0 else 1.0
	draw_rect(Rect2(track.position,Vector2(track.size.x*amount,track.size.y)),GOLD)

func strip(y,h):
	draw_rect(Rect2(0,y,1080,h),Color("09182b"))
	draw_rect(Rect2(0,152 if y==0 else y,1080,4),GOLD)

func tile(box,text,selected,enabled=true,size=38):
	var skin=StyleBoxFlat.new()
	skin.bg_color=GOLD if selected else Color("0d2037")
	skin.border_color=GOLD if selected else Color("344f69")
	skin.set_corner_radius_all(14)
	skin.set_border_width_all(3)
	draw_style_box(skin,box)
	label(box.position.x,box.get_center().y+size*0.35,box.size.x,text,size,INK if selected else (WHITE if enabled else Color("92a4bb")))

func draw_setup():
	strip(0,156)
	panel(Rect2(20,220,210,228),INK,Color("485d72"))
	label(20,275,210,"ПРОЙДЕНО",29,GOLD)
	label(20,326,210,"%d / %d"%[progress.cleared,r.waves.size()],42)
	label(20,367,210,"ШТАБ %d"%progress.hq,29,BLUE)
	label(20,425,210,"%d ●"%progress.coins,38,GOLD)
	label(0,114,200,"‹",108,GOLD)
	if progress.cleared>0:
		Waves.draw_open(self)
	label(310,100,730,"Волна %02d"%(wave+1),52,GOLD)
	var enemy_header=preload("../combat/campaign.gd").enemy_header(r,wave)
	if wave>=12:
		var lines=enemy_header.split(" • ")
		label(310,179,608,lines[0],30,RED)
		label(310,210,608," • ".join(lines.slice(1)),28,RED)
	else:
		label(310,202,608,enemy_header,30,RED)
	for row in Form.TOTAL_ROWS:
		for col in Form.COLS:
			var c=Vector2i(col,row)
			var player=row<Form.ROWS
			var active=held and cell(finger)==c
			var center=point(col+0.5,row+0.5)
			var fill=Color("254f69bb") if player else Color("713b39aa")
			var edge=Color("59849e") if player else Color("ac7064")
			if player and at(c)>=0:
				edge=BLUE
			if active:
				var ok=issue(c)==""
				edge=GOLD if ok else RED
				fill=Color("816132") if ok else Color("932f38")
			if player and (not active or issue(c)!=""):
				var skin=preload("res://art/living/deployment/CellOccupied.png") if at(c)>=0 else preload("res://art/living/deployment/CellAvailable.png")
				if active:
					skin=preload("res://art/living/deployment/CellUnavailable.png")
				draw_texture_rect(skin,Rect2(center-Vector2.ONE*SETUP_CELL/2,Vector2.ONE*SETUP_CELL),false)
			else:
				panel(Rect2(center-Vector2.ONE*(SETUP_CELL-6)/2,Vector2.ONE*(SETUP_CELL-6)),fill,edge)
	for s in foes+team:
		if held and source>=0 and s==team[source]:
			continue
		if s.class_id!="aircraft":
			group(point(s.col+0.5,s.row+0.5),s.level,s.side,s.class_id)
	if progress.levels.get("aircraft",0)>0:
		var air=air_slot()
		var air_index=at(Form.air_cell(0))
		var active_air=held and cell(finger)==Form.air_cell(0)
		panel(air,INK,(RED if issue(Form.air_cell(0))!="" else GOLD) if active_air else BLUE if air_index>=0 else Color("485d72"))
		label(air.position.x,air.position.y+35,air.size.x,"AIR SLOT" if locale.language=="en" else "АВИАСЛОТ",29,GOLD)
		if air_index>=0 and not (held and source==air_index):
			group(air.get_center()+Vector2(0,12),team[air_index].level,0,"aircraft")
		else:
			label(air.position.x,air.position.y+122,air.size.x,"Drag aircraft" if locale.language=="en" else "Перетащи",26,BLUE)
		label(air.position.x,air.end.y-18,air.size.x,"1 squad slot" if locale.language=="en" else "1 отряд штаба",22,WHITE)
	Rail.draw(self)
	if remove_alpha>0:
		var removing=source>=0 and held and REMOVE_ZONE.has_point(finger)
		var backing=Color("3b1820") if removing else Color("09182b")
		backing.a=remove_alpha*0.94
		draw_rect(REMOVE_ZONE,backing)
		var tint=Color.WHITE if removing else Color("c8c8c8")
		tint.a=remove_alpha
		var zone=Rect2(12,REMOVE_ZONE.position.y,238,REMOVE_ZONE.size.y)
		draw_texture_rect(preload("res://art/living/deployment/RemoveZone.png"),zone,false,tint)
		label(12,REMOVE_ZONE.get_center().y-12,238,"СНЯТЬ",42,Color(WHITE,remove_alpha))
		label(12,REMOVE_ZONE.get_center().y+38,238,"Сюда",30,Color(WHITE,remove_alpha))
		draw_rect(zone,Color(RED if removing else GOLD,remove_alpha),false,6)
	var counts=stats()
	var infantry_count=0
	var vehicle_count=0
	for squad in team:
		if squad.class_id=="infantry":
			infantry_count+=r.classes.infantry[str(squad.level)].offsets.size()
		else:
			vehicle_count+=1
	strip(1450+setup_growth,nav_rect().position.y-1450-setup_growth)
	var note=hint
	if held and (Rect2i(0,0,Form.COLS,Form.TOTAL_ROWS).has_point(cell(finger)) or cell(finger)==Form.air_cell(0)):
		note=issue(cell(finger))
	if note!="":
		panel(Rect2(185,152,850,64),Color("401e29"),RED)
		label(185,198,850,note,34,RED)
	var reserve=progress.logistics.squad_personnel(team,r)
	var readiness=("На поле %d чел. • Боезапас %d/%d" if locale.language=="ru" else "Field %d personnel • Ammo %d/%d")%[reserve,progress.logistics.supplies,progress.logistics.supply_capacity()]
	var ammo_color=BLUE
	if progress.logistics.supplies<120:
		ammo_color=GOLD
	if not team.is_empty():
		if not progress.logistics.can_deploy(team,r,progress.hq):
			readiness+=(" • Нужна подготовка" if locale.language=="ru" else " • Prepare camp")
			ammo_color=RED
		elif progress.logistics.supplies<120:
			readiness+=(" • Мало запаса" if locale.language=="ru" else " • Low ammo")
	label(36,1488+setup_growth,1008,readiness if not team.is_empty() else deployment_help(),30,ammo_color)
	for i in 3:
		label(i*360,1542+setup_growth,360,["Отряды: %d/%d"%[counts[0],counts[1]],("Бойцы: %d" % infantry_count if vehicle_count==0 else "Пехота %d • Техника %d"%[infantry_count,vehicle_count]),("Готовы: %d" if locale.language=="ru" else "Ready: %d")%progress.logistics.ready_personnel()][i],42)
	if team.is_empty():
		tile(FIGHT,"РАЗМЕСТИ ОТРЯД",false,false,47)
	elif not progress.logistics.can_deploy(team,r,progress.hq):
		tile(FIGHT,"НА БАЗУ • ПОДГОТОВКА" if locale.language=="ru" else "BASE • PREPARE",true,true,47)
	else:
		draw_texture_rect(preload("res://art/living/deployment/GoldAction.png"),FIGHT,false)
		label(48,1668+setup_growth,984,"В БОЙ",58,INK)
	if held and drag and (source>=0 or finger.distance_to(origin)>=15):
		group(finger-Vector2(0,108),drag,0,drag_class)

func deployment_help():
	if team.is_empty():
		return "Перетащи пехоту из левой панели на свою клетку" if progress.levels.tanks==0 else "Перетащи отряд из левой панели"
	if team.size()<capacity():
		return "Перетащи пехоту на свободную клетку, чтобы усилить армию" if progress.levels.tanks==0 else "Перетащи отряд на свободную клетку"
	if progress.cleared==0:
		return "Зажми отряд для перемещения • бой идёт автоматически"
	return "Касание: характеристики • удержание: перемещение или снятие"

func campaign_complete():
	return progress.cleared>=r.waves.size() and wave==r.waves.size()-1 and sim!=null and sim.result.get("winner_side")==0

func totals():
	var live=[0,0]
	var lost=[0,0]
	for f in sim.fighters:
		if f.hp>0:
			live[f.side]+=1
		else:
			lost[f.side]+=1
	return {"alive":live,"lost":lost,"shots":sim.spent[0]+sim.spent[1]}

func clock_text():
	var cs=roundi(sim.tick*r.dt*100)
	return "%02d:%02d,%02d"%[floori(cs/6000.0),floori(cs/100.0)%60,cs%100]

func draw_battle():
	strip(0,156)
	label(0,100,520,"ВОЛНА  %02d"%(wave+1),51,GOLD)
	label(520,85,560,clock_text(),46)
	if sim.shared_supply>=0:
		var status=("RETREAT" if locale.language=="en" else "ОТСТУПЛЕНИЕ") if sim.retreating else ("Ammo: %d" if locale.language=="en" else "Боезапас: %d")%sim.shared_supply
		label(520,137,560,status,32,RED if sim.retreating or sim.shared_supply<sim.shared_initial/4 else BLUE)
	var field=Rect2(GRID,Vector2(CELL*Form.COLS,CELL*Form.TOTAL_ROWS))
	draw_rect(field,Color("0e2d4759"))
	draw_rect(field,Color("56839a"),false,3)
	for i in range(1,Form.TOTAL_ROWS):
		draw_line(point(0,i),point(Form.COLS,i),Color("7bb1ce20"),2)
	for i in range(1,Form.COLS):
		draw_line(point(i,0),point(i,Form.TOTAL_ROWS),Color("7bb1ce20"),2)
	label(0,265,245,"ВРАГ",35,RED)
	label(0,985,245,"СВОИ",35,BLUE)
	strip(1650,270)
	var t=totals()
	for i in 2:
		label(i*540,1750,540,["Свои","Противник"][i],41,[BLUE,RED][i])
		label(i*540,1859,540,str(t.alive[i]),76)

# Progress marks a successfully saved unique victory; repeat coins never award XP
# or repeat a milestone letter.
func first_victory():
	return sim!=null and sim.result.get("winner_side")==0 and progress.first_victory

func milestone_class():
	if not first_victory():
		return ""
	for key in ["tanks","apc","artillery","helicopters","aircraft"]:
		if wave+1==VehicleRules.unlock_after(key) and progress.levels.get(key,0)==0 and r.classes.get(key,{}).has("1"):
			return key
	return ""

func milestone_message():
	if not first_victory():
		return []
	var en=locale.language=="en"
	var key=milestone_class()
	match key:
		"tanks":
			return ["HEADQUARTERS • Tanks unlocked","Buy Tank I in Upgrades; this opens the garage."] if en else ["ШТАБ • Доступны танки","Купи танк I в Улучшениях: откроется гараж."]
		"apc":
			return ["HEADQUARTERS • APCs unlocked","Buy APC I in Upgrades to deploy it."] if en else ["ШТАБ • Доступны БТР","Купи БТР I в Улучшениях, чтобы выставить его."]
		"artillery":
			return ["HEADQUARTERS • Artillery unlocked","Buy Artillery I in Upgrades (HQ II)."] if en else ["ШТАБ • Доступна артиллерия","Купи артиллерию I в Улучшениях (штаб II)."]
		"helicopters":
			return ["HEADQUARTERS • Helicopters unlocked","Buy Helicopter I in Upgrades (HQ III)."] if en else ["ШТАБ • Доступны вертолёты","Купи вертолёт I в Улучшениях (штаб III)."]
		"aircraft":
			return ["HEADQUARTERS • Aircraft unlocked","Buy Aircraft I in Upgrades (HQ IV)."] if en else ["ШТАБ • Доступны самолёты","Купи самолёт I в Улучшениях (штаб IV)."]
	match wave+1:
		1:
			return ["HEADQUARTERS • First victory","Choose past waves for repeat coin rewards."] if en else ["ШТАБ • Первая победа","Выбирай пройденные волны и получай монеты."]
		2:
			return ["HEADQUARTERS • Manage your camp","30 people ≠ 3 slots. Three Infantry III use 9."] if en else ["ШТАБ • Лагерь и отряды","30 людей ≠ 3 места. Три пехоты III = 9 бойцов."]
		3:
			return ["HEADQUARTERS • Resupply","Medical station heals; warehouse restocks."] if en else ["ШТАБ • Снабжение","Медпункт лечит, склад пополняет запасы."]
		4:
			return ["HEADQUARTERS • Recruitment","Recruit at HQ; upgrades increase capacity."] if en else ["ШТАБ • Пополнение армии","Нанимай в штабе; улучшай вместимость."]
		6:
			return ["HEADQUARTERS • Medical upgrade","Learn more at the medical station on Base."] if en else ["ШТАБ • Улучшение медпункта","Узнай подробности в медпункте на базе."]
		10:
			return ["HEADQUARTERS • Facility upgrades","HQ II enables medical station II."] if en else ["ШТАБ • Развитие базы","Штаб II открывает медпункт II."]
	var chapter=preload("../combat/campaign.gd").chapter_message(wave)
	var rank=Progress.RANKS[progress.rank_index()]
	if rank.xp>0 and progress.experience()==rank.xp:
		return [("HEADQUARTERS • Promoted: " if en else "ШТАБ • Новое звание: ")+progress.rank_name(locale.language), locale.text(chapter) if chapter!="" else ("New opportunities await on Base." if en else "На базе тебя ждут новые возможности.")]
	if chapter!="":
		return ["HEADQUARTERS • Dispatch" if en else "ШТАБ • Донесение",locale.text(chapter)]
	return []

func result_help():
	if sim.result.reason=="supply_exhausted":
		return ("Ammo depleted. Your troops retreated." if locale.language=="en" else "Боеприпасы закончились. Отряд отступил.") if sim.shared_supply==0 else ("Insufficient ammo. Your troops retreated." if locale.language=="en" else "Боеприпасов не хватило. Отряд отступил.")
	if sim.result.winner_side==0:
		var chapter=preload("../combat/campaign.gd").chapter_message(wave)
		if first_victory() and chapter!="":
			return chapter
		return "Repeat wins earn coins without XP." if locale.language=="en" else "За повторную победу — монеты, без опыта."
	if team.size()<capacity():
		return "Добавь отряды: свободно %d • повтор бесплатный"%(capacity()-team.size())
	if not recommended_investment().is_empty():
		return "Доступно улучшение • повтор бесплатный"
	return "Измени строй и попробуй снова • повтор бесплатный"

func draw_result():
	draw_rect(Rect2(0,0,1080,1920),Color("020811d9"))
	panel(Rect2(92,220,896,1410),Color("09182b"))
	var winner=sim.result.winner_side
	label(92,332,896,"ВОЛНА  %02d     /     "%(wave+1)+clock_text(),43)
	label(92,470,896,{0:"ПОБЕДА",1:"ПОРАЖЕНИЕ",null:"НИЧЬЯ"}[winner],83,RED if winner==1 else GOLD)
	var t=totals()
	for i in 2:
		var x=122+418*i
		panel(Rect2(x,547,410,252),Color("10263c"),Color("344f69"))
		label(x,622,410,["Свои","Противник"][i],42,[BLUE,RED][i])
		label(x,693,410,"Выжили   %d"%t.alive[i],39)
		label(x,758,410,"Потери   %d"%t.lost[i],39)
	if sim.shared_supply>=0:
		label(92,838,896,("Ammo spent %d • left %d" if locale.language=="en" else "Боезапас: −%d • остаток %d")%[sim.shared_spent,sim.shared_supply],34,RED if sim.result.reason=="supply_exhausted" else BLUE)
	label(92,895,896,("%s    +%d XP"%[progress.rank_name(locale.language),Progress.XP_PER_WAVE if first_victory() else 0]),40,GOLD if progress.reward>0 else BLUE)
	label(92,945,896,"НАГРАДА: +%d ●"%progress.reward,34,GOLD if progress.reward>0 else BLUE)
	if can_next():
		tile(NEXT,"СЛЕДУЮЩАЯ ВОЛНА",true)
	elif campaign_complete():
		tile(NEXT,("CAMPAIGN COMPLETE" if locale.language=="en" else "КАМПАНИЯ ПРОЙДЕНА")+" • %d/%d"%[progress.cleared,r.waves.size()],false,true,37)
	tile(AGAIN,"ПОВТОРИТЬ",not can_next())
	tile(HOME,"НА БАЗУ",false)
	var letter=milestone_message()
	if not letter.is_empty() and hint=="":
		panel(Rect2(115,1410,850,148),Color("162f42"),Color("547a91"))
		label(125,1464,830,letter[0],34,GOLD)
		label(125,1518,830,letter[1],30,WHITE)
	else:
		label(92,1545,896,hint if hint!="" else "Баланс: %d ●"%progress.coins,33,RED if hint!="" else BLUE)
		label(92,1590,896,result_help(),30,BLUE)

