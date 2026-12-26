extends RefCounted
# The colored abstract diamonds are role markers, not modelled equipment.
static func marker(canvas,p,role,scale=1.0):
	var color=Color("89e4db") if role=="support" else Color("ffc76b")
	if role not in ["support","specialist"]:
		return
	var size=6.5*scale
	var polygon=PackedVector2Array([p+Vector2(0,-size),p+Vector2(size,0),p+Vector2(0,size),p+Vector2(-size,0)])
	canvas.draw_colored_polygon(polygon,Color("122334"))
	canvas.draw_polyline(PackedVector2Array([polygon[0],polygon[1],polygon[2],polygon[3],polygon[0]]),color,maxf(1,1.6*scale),true)
	if role=="support":
		canvas.draw_line(p+Vector2(-size*.50,0),p+Vector2(size*.50,0),color,maxf(1,1.4*scale),true)
	else:
		canvas.draw_line(p+Vector2(0,-size*.50),p+Vector2(0,size*.50),color,maxf(1,1.4*scale),true)

static func composition(spec,lang):
	var n=spec.offsets.size()
	var members=spec.get("members",[])
	var support=members.count("support")
	var specialist=members.count("specialist")
	var out=[("%d regular" if lang=="en" else "%d стрелк.")%(n-support-specialist)]
	if support:
		out.append(("%d support" if lang=="en" else "%d пулем.")%support)
	if specialist:
		out.append(("%d specialist" if lang=="en" else "%d гранатом.")%specialist)
	return " • ".join(out)

static func role_for(spec,index):
	if not spec.has("members"):
		return ""
	return spec.members[index] if index<spec.members.size() else ""
