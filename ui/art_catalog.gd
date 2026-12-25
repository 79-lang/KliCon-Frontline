extends RefCounted
# Extra banks may contain directional clips or replace the single-frame reactions.
const BASES=[preload("../art/living/rifle/Blue_NE.tres"),preload("../art/living/red_se/Red_SE.tres")]
const ROOT="res://art/optional/"
const TEAMS=["Blue","Red"]

static func banks():
	var result=[]
	for i in 2:
		var bank=BASES[i].duplicate()
		var path=ROOT+TEAMS[i]+".tres"
		if ResourceLoader.exists(path):
			var extra=load(path)
			if extra is SpriteFrames:
				for key in extra.get_animation_names():
					if extra.get_frame_count(key)<1:
						continue
					if bank.has_animation(key):
						bank.remove_animation(key)
					bank.add_animation(key)
					bank.set_animation_speed(key,extra.get_animation_speed(key))
					bank.set_animation_loop(key,extra.get_animation_loop(key))
					for j in extra.get_frame_count(key):
						bank.add_frame(key,extra.get_frame_texture(key,j),extra.get_frame_duration(key,j))
		result.append(bank)
	return result

static func icons():
	var result={"infantry":preload("../art/living/icons/Infantry.png")}
	for key in ["tanks","apc","artillery","helicopters","aircraft"]:
		var path=ROOT+key+".png"
		if ResourceLoader.exists(path):
			result[key]=load(path)
	return result
