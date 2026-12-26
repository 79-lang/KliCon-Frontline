extends RefCounted
const ORDER=preload("../data/army.json")
static var ICONS=preload("art_catalog.gd").icons()
const Vehicles=preload("../combat/vehicle_rules.gd")
const Service=preload("../combat/upgrades.gd")
const NAMES=["Пехота","Танки","БТР","Артиллерия","Вертолёты","Самолёты"]

static func slot(i,offset=0.0):
	return Rect2(9+(i%2)*124,1312+offset-floori(i/2.0)*130,120,120)

static func visible_class(c,i):
	var id=ORDER.data.order[i]
	return c.progress.levels.get(id,0)>0 and c.r.classes.has(id)

static func state(c,i):
	if not visible_class(c,i):
		return "Locked"
	if c.blocked()!="":
		return "Unavailable"
	if c.source<0 and c.drag and c.drag_class==ORDER.data.order[i]:
		return "Pressed" if c.finger.distance_to(c.origin)<15 else "Dragging"
	return "Normal"

# Keep the ownership gate separate from visibility: locked classes are previewed
# but are never accepted by the deployment input path.
static func unlock_message(c,i,compact=false):
	var id=ORDER.data.order[i]
	var wave=Vehicles.unlock_after(id)
	var en=c.locale.language=="en"
	if wave<=0 or not c.r.classes.get(id,{}).has("1") or not Service.OFFERS.data.get(id,{}).has("1"):
		return ("Later" if en else "Позже") if compact else ("Coming later" if en else "Появится позже")
	if not Vehicles.eligible(c.progress,id):
		return ("Wave %d" if en else "Волна %d")%wave if compact else ("Win wave %d" if en else "Пройди волну %d")%wave
	var need=int(Service.OFFERS.data[id]["1"].get("required_hq",1))
	if c.progress.hq<need:
		return ("HQ %d" if en else "Штаб %d")%need if compact else ("Requires HQ %d" if en else "Нужен штаб %d")%need
	return ("Shop" if en else "Купить") if compact else ("Buy in Upgrades" if en else "Купи в улучшениях")

static func draw(c):
	for i in ORDER.data.order.size():
		var id=ORDER.data.order[i]
		var p=c.slot(i).get_center()
		var mode=state(c,i)
		var locked=mode=="Locked"
		var disabled=mode=="Unavailable"
		var ink=Color("899caf") if locked or disabled else c.GOLD
		c.draw_circle(p,56,Color("09182b"))
		c.draw_circle(p,53,Color("282f38") if locked or disabled else Color("1c3349"))
		c.draw_arc(p,54,0,TAU,72,ink,5,true)
		if mode=="Dragging":
			c.draw_arc(p,58,0,TAU,72,c.GOLD,4,true)
		if not locked and not disabled:
			c.draw_circle(p,50,c.GOLD)
			ink=Color("081629")
			if mode=="Pressed": p.y+=4
		var q=p-Vector2(0,13 if locked else 6)
		icon(c,q,i,ink,62 if locked else 76)
		if locked:
			c.label(p.x-58,p.y+34,116,unlock_message(c,i,true),22,ink)
			continue
		var badge=p+Vector2(37,38)
		c.draw_circle(badge,21,Color("071525"))
		c.draw_arc(badge,20,0,TAU,40,c.GOLD if not locked else ink,3,true)
		if locked:
			c.lock(badge)
		else:
			c.label(badge.x-20,badge.y+9,40,str(c.progress.levels[id]),27,c.WHITE)
			if disabled:
				c.draw_line(p+Vector2(-35,-35),p+Vector2(35,32),c.RED,6)

static func icon(c,q,i,ink,size=98):
	var id=ORDER.data.order[i]
	if i in [1,2]:
		vehicle_silhouette(c,q,i,ink,float(size))
	elif ICONS.has(id):
		c.draw_texture_rect(ICONS[id],Rect2(q-Vector2.ONE*size/2,Vector2.ONE*size),false,ink)
	else:
		symbol(c,q,i,ink,float(size))

# Original compact game icons, made from stepped pixel-like silhouettes.
# No actual vehicle model is intended. Scale coherently for cards/rail.
static func pixels(c,p,pts,k,scale):
	var poly=PackedVector2Array()
	for pair in pts:
		poly.append(p+Vector2(pair[0],pair[1])*scale)
	c.draw_colored_polygon(poly,k)

static func vehicle_silhouette(c,p,i,k,size):
	var z=size/96.0
	var dark=k.lerp(Color("09182b"),0.65)
	var mid=k.lerp(Color("09182b"),0.26)
	if i==1:
		pixels(c,p,[[-42,3],[-36,-5],[36,-5],[43,1],[46,12],[42,26],[35,31],[-35,31],[-43,26],[-46,13]],dark,z)
		pixels(c,p,[[-41,0],[-33,-13],[27,-13],[42,0],[38,13],[-38,13]],k,z)
		pixels(c,p,[[-26,-12],[-21,-27],[4,-30],[18,-21],[18,-13]],k,z)
		pixels(c,p,[[9,-25],[44,-30],[45,-23],[11,-18]],k,z)
		pixels(c,p,[[-29,-8],[23,-8],[34,1],[-36,1]],mid,z)
		for x in [-30,-15,0,15,30]:
			c.draw_rect(Rect2(p+Vector2(x-5,17)*z,Vector2(10,7)*z),mid)
	else:
		# Compact, jaunty turret distinguishes the fictional transport from a bus.
		pixels(c,p,[[-15,-21],[-13,-32],[2,-36],[15,-32],[17,-21]],k,z)
		pixels(c,p,[[6,-31],[31,-34],[33,-29],[10,-25]],k,z)
		pixels(c,p,[[-43,9],[-36,-19],[22,-23],[34,-16],[45,0],[44,12],[35,18],[-35,18]],k,z)
		pixels(c,p,[[-35,-15],[19,-18],[30,-10],[25,-3],[-35,-3]],mid,z)
		pixels(c,p,[[24,-14],[33,-9],[39,-1],[25,-1]],dark,z)
		pixels(c,p,[[-40,6],[43,6],[39,15],[-37,15]],mid,z)
		for x in [-29,-9,11,31]:
			pixels(c,p,[[x-8,14],[x-4,11],[x+4,11],[x+8,14],[x+8,25],[x+4,29],[x-4,29],[x-8,25]],dark,z)
			c.draw_rect(Rect2(p+Vector2(x-3,18)*z,Vector2(6,6)*z),k)

static func symbol(c,p,i,k,size=98.0):
	var z=float(size)/96.0
	var shadow=k.lerp(Color("09182b"),0.50)
	match i:
		3:
			# Compact stylized crawler emblem.
			pixels(c,p,[[-38,1],[-23,-13],[18,-13],[38,1],[37,19],[27,29],[-27,29],[-38,19]],shadow,z)
			pixels(c,p,[[-35,4],[-23,-5],[24,-5],[37,4],[34,13],[-35,13]],k,z)
			pixels(c,p,[[-20,-7],[-15,-21],[5,-24],[15,-17],[15,-8]],k,z)
			pixels(c,p,[[3,-23],[37,-38],[42,-31],[8,-16]],k,z)
			for x in [-22,-7,8,23]:
				c.draw_rect(Rect2(p+Vector2(x-4,17)*z,Vector2(8,6)*z),k)
		4:
			# Playful fictional rotorcraft emblem, not a real model.
			pixels(c,p,[[-11,-5],[-39,-15],[-44,-11],[-15,4],[-4,18],[26,18],[39,10],[39,-5],[25,-15],[6,-15]],k,z)
			pixels(c,p,[[9,-9],[26,-9],[33,-3],[20,4],[9,4]],shadow,z)
			c.draw_line(p+Vector2(-10,-26)*z,p+Vector2(38,-26)*z,k,5*z)
			c.draw_line(p+Vector2(12,-26)*z,p+Vector2(12,-12)*z,k,5*z)
			c.draw_line(p+Vector2(-6,27)*z,p+Vector2(35,27)*z,k,5*z)
		5:
			pixels(c,p,[[0,-42],[9,-29],[11,-8],[43,13],[43,22],[10,13],[7,28],[18,36],[18,42],[0,37],[-18,42],[-18,36],[-7,28],[-10,13],[-43,22],[-43,13],[-11,-8],[-9,-29]],k,z)
			pixels(c,p,[[0,-26],[5,-19],[5,-5],[-5,-5],[-5,-19]],shadow,z)
		_:
			pixels(c,p,[[-9,-32],[9,-32],[13,-20],[9,-10],[20,0],[28,29],[-28,29],[-20,0],[-9,-10],[-13,-20]],k,z)
