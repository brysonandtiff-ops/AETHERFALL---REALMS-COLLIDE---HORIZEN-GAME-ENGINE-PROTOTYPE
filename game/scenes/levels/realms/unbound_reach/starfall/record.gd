extends RefCounted
const PATH := "user://starfall_matches_v1.cfg"
var file := ConfigFile.new()
var path := ""
var error := OK
var saved := false

func open(location := PATH) -> void:
	path = location
	error = file.load(location)
	if error==ERR_FILE_NOT_FOUND: error = OK

func value(id: String, stat: String) -> int:
	return maxi(0,int(file.get_value(id,stat,0)))

func result(hero, won: bool) -> void:
	if saved or error!=OK: return
	saved = true
	var gain := 1+int(won)+int(hero.objective>=10.)
	var totals := {"matches":1,"wins":int(won),"kills":hero.kills,"deaths":hero.deaths,
		"assists":hero.assists,"hold":int(hero.objective),"healing":roundi(hero.healing),
		"damage":roundi(hero.damage),"blocked":roundi(hero.mitigated),"mastery":gain}
	for key in totals:
		file.set_value(hero.kit,key,value(hero.kit,key)+totals[key])
	if path: error = file.save(path)

func summary(id: String) -> String:
	if error!=OK: return "Could not save the match record"
	return "Mastery %d   ·   %d wins / %d played   ·   %ds held" % [
		value(id,"mastery"),value(id,"wins"),value(id,"matches"),value(id,"hold")]
