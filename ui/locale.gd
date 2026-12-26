extends RefCounted
# Preferences are isolated from battle progression. UI keys and action IDs never change.
const DICT=preload("../data/localization.json")
var language="ru"
var path="user://frontline-settings.cfg"
var _digits=RegEx.new()
var _cache={}

func _init():
	_digits.compile("[0-9]+")

func restore():
	var file=ConfigFile.new()
	language="ru"
	if file.load(path)==OK:
		var saved=file.get_value("interface","language","ru")
		if saved in ["ru","en"]:
			language=saved
	_cache.clear()

func choose(value):
	if value not in ["ru","en"]:
		return false
	var file=ConfigFile.new()
	file.set_value("interface","language",value)
	if file.save(path+".tmp")!=OK:
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
		return false
	language=value
	_cache.clear()
	return true

func text(message: String) -> String:
	var table=DICT.data.get(language,{})
	if table.has(message):
		return table[message]
	if language=="ru":
		return message
	if _cache.has(message):
		return _cache[message]
	var key=_digits.sub(message,"#",true)
	if not table.has(key):
		return message
	var translated:String=table[key]
	var numbers=_digits.search_all(message)
	if translated.count("#")!=numbers.size():
		return message
	for number in numbers:
		var i=translated.find("#")
		translated=translated.substr(0,i)+number.get_string()+translated.substr(i+1)
	# Scores/timers can vary every frame. Never keep an unbounded cache.
	if _cache.size()>256:
		_cache.clear()
	_cache[message]=translated
	return translated
