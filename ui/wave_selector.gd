extends RefCounted
# UI-only paginated wave list. Cells without implemented levels stay locked.
const OPEN=Rect2(176,20,112,112)
const CLOSE=Rect2(910,190,100,92)
const PREV=Rect2(96,1535,240,98)
const NEXT=Rect2(744,1535,240,98)
const PAGE_SIZE=50

static func pages(c):
	return maxi(2,ceili(c.r.waves.size()/50.0))

static func box(i):
	var j=i%PAGE_SIZE
	return Rect2(96+(j%5)*180,330+floori(j/5.0)*118,168,106)

static func available(c,i):
	return i>=0 and i<c.r.waves.size() and i<=c.progress.cleared

static func click(c,p):
	if CLOSE.has_point(p):
		c.modal=""
	elif PREV.has_point(p) and c.wave_page>0:
		c.wave_page-=1
	elif NEXT.has_point(p) and c.wave_page+1<pages(c):
		c.wave_page+=1
	else:
		for j in PAGE_SIZE:
			var i=c.wave_page*PAGE_SIZE+j
			if box(j).has_point(p) and available(c,i):
				c.deploy(i)
				break

static func draw_open(c):
	var center=OPEN.get_center()
	c.draw_circle(center,52,c.GOLD)
	c.draw_circle(center,47,c.INK)
	for y in 2:
		for x in 2:
			c.draw_rect(Rect2(center+Vector2(-28+30*x,-28+30*y),Vector2(25,25)),c.GOLD)

static func draw_dialog(c):
	c.draw_rect(Rect2(0,0,1080,1920),Color("020811e8"))
	c.panel(Rect2(56,176,968,1490),Color("09182b"))
	c.label(80,260,800,"ВЫБОР ВОЛНЫ",51,c.GOLD)
	c.tile(CLOSE,"×",false,true,50)
	for j in PAGE_SIZE:
		var i=c.wave_page*PAGE_SIZE+j
		var rect=box(j)
		var enabled=available(c,i)
		c.tile(rect,"%02d"%(i+1),i==c.wave and enabled,enabled,38)
		if not enabled:
			c.lock(rect.position+Vector2(137,20))
		elif i<c.progress.cleared:
			c.label(rect.position.x,rect.end.y-10,rect.size.x,"✓",24,c.BLUE)
	c.tile(PREV,"‹",false,c.wave_page>0,55)
	c.tile(NEXT,"›",false,c.wave_page+1<pages(c),55)
	c.label(344,1595,392,"%d–%d"%[c.wave_page*50+1,(c.wave_page+1)*50],42,c.WHITE)
