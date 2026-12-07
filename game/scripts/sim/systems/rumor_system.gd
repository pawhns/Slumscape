class_name RumorSystem
extends SimSystem
## 04_alife.md, Lasting impact: what citizens saw spreads along relationship links, one hop per
## day for Gossips and slower for everyone else, and eventually reaches factions and police.

var rumors: Array[Dictionary] = [] ## {event, day, suspect, suspect_faction, knowers: {id: day}, reached: [faction ids]}


func seed(entry: Dictionary, witnesses: Array) -> void:
	if entry.is_empty() or witnesses.is_empty():
		return
	var actors: Array = entry.actors
	var suspect: String = actors[0] if not actors.is_empty() and w.citizens.has(StringName(actors[0])) else ""
	var faction: String = ""
	if suspect != "":
		faction = String((w.citizens[StringName(suspect)] as CitizenRecord).faction)
	var knowers: Dictionary = {}
	for id: Variant in witnesses:
		knowers[String(id)] = w.day()
	rumors.append({"event": w.event_log.entries.size() - 1, "text": entry.text, "day": w.day(), "suspect": suspect, "suspect_faction": faction, "knowers": knowers, "reached": []})


func on_day() -> void:
	var t: SimTuning = w.tuning
	var live: Array[Dictionary] = []
	for r: Dictionary in rumors:
		if w.day() - int(r.day) > t.rumor_lifetime_days:
			continue
		live.append(r)
		var knowers: Dictionary = r.knowers
		for id: String in knowers.keys():
			if int(knowers[id]) == w.day():
				continue # learned today: passes it on tomorrow at the earliest
			var c: CitizenRecord = w.citizens[StringName(id)]
			if not c.is_active() or not chance(1.0 if c.has_trait(&"gossip") else t.rumor_slow_chance):
				continue
			for other: Variant in c.relationships:
				var oid: String = String(other)
				if not knowers.has(oid):
					knowers[oid] = w.day()
					_heard(r, w.citizens[StringName(oid)])
	rumors = live


func _heard(r: Dictionary, c: CitizenRecord) -> void:
	var t: SimTuning = w.tuning
	if r.suspect == "":
		return
	if c.faction != &"" and String(c.faction) != r.suspect_faction and not (r.reached as Array).has(String(c.faction)):
		(r.reached as Array).append(String(c.faction))
		if r.suspect_faction != "":
			var f: FactionRecord = w.factions[c.faction]
			f.grudges[r.suspect_faction] = float(f.grudges.get(r.suspect_faction, 0.0)) + t.rumor_grudge
		w.record(&"rumor_reached", &"", &"", [c.faction, r.suspect], "Word reached %s: \"%s\"" % [w.name_of(c.faction), r.text])
	elif c.faction == &"" and (c.has_trait(&"nosy") or c.has_trait(&"religious")) and chance(t.rumor_tip_chance):
		w.police.add_evidence(StringName(r.suspect), t.rumor_evidence)
