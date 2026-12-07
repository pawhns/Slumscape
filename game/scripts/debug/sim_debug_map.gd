extends Control
## Sim debug map: the map view plus time controls up to 100x, "run 7 days", seed control,
## an inspector and the event log viewer with type, block and actor filters.
## 04_alife.md, Debug and tuning tools. Open scenes/debug/sim_debug_map.tscn and run it (F6).

const LOG_LINES: int = 300

var map: SimMapView
var clock_label: Label
var stats_label: RichTextLabel
var inspector: RichTextLabel
var log_view: RichTextLabel
var type_filter: OptionButton
var block_filter: OptionButton
var actor_filter: LineEdit
var seed_box: SpinBox
var _picked_kind: StringName
var _picked_id: StringName
var _log_seen: int = -1
var _known_types: Array[String] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var split := HSplitContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(split)
	map = SimMapView.new()
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.picked.connect(_on_picked)
	split.add_child(map)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 460
	split.add_child(panel)
	clock_label = Label.new()
	clock_label.add_theme_font_size_override("font_size", 20)
	panel.add_child(clock_label)
	panel.add_child(_time_controls())
	panel.add_child(_seed_controls())
	stats_label = _rich(110)
	panel.add_child(stats_label)
	inspector = _rich(230)
	panel.add_child(inspector)
	panel.add_child(_log_filters())
	log_view = _rich(0)
	log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(log_view)
	_set_speed(10.0)


func _process(_delta: float) -> void:
	var w: SimWorld = World.sim
	clock_label.text = "%s   day %d   x%d%s" % [GameClock.format_time(), w.day(), int(GameClock.time_scale), "  PAUSED" if GameClock.paused else ""]
	if w.event_log.entries.size() != _log_seen:
		_log_seen = w.event_log.entries.size()
		_refresh_stats()
		_refresh_log()
		_refresh_inspector()


func _time_controls() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_child(_button("Pause", func() -> void: GameClock.paused = not GameClock.paused))
	for s: float in [1.0, 10.0, 100.0]:
		row.add_child(_button("%dx" % int(s), _set_speed.bind(s)))
	row.add_child(_button("Run 7 days", func() -> void: GameClock.advance_minutes(7 * SimWorld.MINUTES_PER_DAY)))
	return row


func _seed_controls() -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = "Seed"
	row.add_child(l)
	seed_box = SpinBox.new()
	seed_box.max_value = 999999
	seed_box.value = World.DEFAULT_SEED
	row.add_child(seed_box)
	row.add_child(_button("New city", func() -> void:
		World.new_world(int(seed_box.value))
		_log_seen = -1
		_picked_id = &""))
	var cb := CheckBox.new()
	cb.text = "Police pressure"
	cb.button_pressed = true
	cb.toggled.connect(func(on: bool) -> void: map.show_pressure = on)
	row.add_child(cb)
	return row


func _log_filters() -> HBoxContainer:
	var row := HBoxContainer.new()
	type_filter = OptionButton.new()
	type_filter.add_item("all types")
	type_filter.item_selected.connect(func(_i: int) -> void: _refresh_log())
	row.add_child(type_filter)
	block_filter = OptionButton.new()
	block_filter.add_item("all blocks")
	for bd: BlockDef in World.sim.district.blocks:
		block_filter.add_item(String(bd.id))
	block_filter.item_selected.connect(func(_i: int) -> void: _refresh_log())
	row.add_child(block_filter)
	actor_filter = LineEdit.new()
	actor_filter.placeholder_text = "actor id"
	actor_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actor_filter.text_changed.connect(func(_t: String) -> void: _refresh_log())
	row.add_child(actor_filter)
	return row


func _set_speed(s: float) -> void:
	GameClock.time_scale = s
	GameClock.paused = false


func _on_picked(kind: StringName, id: StringName) -> void:
	_picked_kind = kind
	_picked_id = id
	if kind == &"citizen":
		actor_filter.text = String(id) # log follows the person you clicked
		_refresh_log()
	_refresh_inspector()


func _refresh_stats() -> void:
	var w: SimWorld = World.sim
	var open: int = 0
	for b: BusinessRecord in w.businesses.values():
		open += 1 if b.open else 0
	var t: String = "Population %d / %d   Businesses open %d   Open cases %d\n" % [w.active_citizens().size(), w.district.population_capacity, open, _open_cases()]
	for f: FactionRecord in w.factions.values():
		var col: Color = w.faction_colors.get(f.id, Color.WHITE)
		t += "[color=#%s]%s[/color]  corners %d  members %d  $%d  (%s)\n" % [col.to_html(false), f.display_name, f.turf.size(), f.members.size(), f.treasury, f.last_action if f.last_action != &"" else "no turn yet"]
	stats_label.text = t


func _open_cases() -> int:
	var n: int = 0
	for k: CaseRecord in World.sim.cases.values():
		n += 1 if k.state == &"open" else 0
	return n


func _refresh_log() -> void:
	var w: SimWorld = World.sim
	for e: Dictionary in w.event_log.entries.slice(maxi(0, w.event_log.entries.size() - 200)):
		if not _known_types.has(e.type):
			_known_types.append(e.type)
			type_filter.add_item(e.type)
	var want_type: String = "" if type_filter.selected <= 0 else type_filter.get_item_text(type_filter.selected)
	var want_block: String = "" if block_filter.selected <= 0 else block_filter.get_item_text(block_filter.selected)
	var actor: String = actor_filter.text.strip_edges()
	var lines: PackedStringArray = []
	for i: int in range(w.event_log.entries.size() - 1, -1, -1):
		var e: Dictionary = w.event_log.entries[i]
		if (want_type != "" and e.type != want_type) or (want_block != "" and e.block != want_block) or (actor != "" and not (e.actors as Array).has(actor)):
			continue
		lines.append("[color=#888]%s[/color] [color=#e0b050]%s[/color]  %s" % [_stamp(int(e.t)), e.type, e.text])
		if lines.size() >= LOG_LINES:
			break
	log_view.text = "\n".join(lines)


func _stamp(t: int) -> String:
	return "D%d %s %02d:%02d" % [t / 1440, GameClock.DAY_NAMES[(t / 1440) % 7], t % 1440 / 60, t % 60]


func _refresh_inspector() -> void:
	var w: SimWorld = World.sim
	match _picked_kind:
		&"citizen":
			inspector.text = _citizen_text(w.citizens.get(_picked_id))
		&"building":
			inspector.text = _building_text(w.buildings.get(_picked_id))
		&"corner":
			var holder: StringName = w.corner_holder(_picked_id)
			var dealer: StringName = w.faction_sys.dealer_at(_picked_id)
			inspector.text = "[b]%s[/b]\nheld by %s  pressure %.0f\ndealer %s" % [w.corner_name(_picked_id), w.name_of(holder) if holder != &"" else "nobody", float((w.factions[holder] as FactionRecord).turf[_picked_id]) if holder != &"" else 0.0, w.name_of(dealer) if dealer != &"" else "none"]
		&"block":
			inspector.text = _block_text(w.blocks.get(_picked_id))
		_:
			inspector.text = "[i]Click a dot, building, corner or block.[/i]"


func _citizen_text(c: CitizenRecord) -> String:
	if c == null:
		return ""
	var w: SimWorld = World.sim
	var rels: PackedStringArray = []
	for id: Variant in c.relationships:
		rels.append("%s (%s)" % [w.name_of(StringName(id)), c.relationships[id].type])
	var mem: PackedStringArray = []
	for m: Dictionary in c.memory:
		mem.append("D%d %s %s" % [int(m.day), m.kind, w.name_of(StringName(m.about))])
	return "[b]%s[/b]  %s, age %d  [%s]\n%s %s at %s\nhome %s   job %s\nwealth %d  cash $%d  car %s  dog %s\nfaction %s   traits %s\nknows: %s\nremembers: %s" % [
		w.name_of(c.id), c.id, c.age, c.archetype.trim_prefix("arch_"), c.status, c.activity, w.name_of(c.location),
		c.home_unit, w.name_of(c.job_business) if c.job_business != &"" else "none",
		c.wealth, int(c.possessions.cash), c.possessions.car if c.possessions.car != "" else "none", c.possessions.dog,
		w.name_of(c.faction) if c.faction != &"" else "none", ", ".join(c.traits), ", ".join(rels), "; ".join(mem) if not mem.is_empty() else "nothing yet"]


func _building_text(b: BuildingRecord) -> String:
	if b == null:
		return ""
	var w: SimWorld = World.sim
	var t: String = "[b]%s[/b]  %s  %s  security %d\n" % [w.name_of(b.id), b.kind, b.block, b.security_tier]
	var biz: BusinessRecord = w.businesses.get(b.business)
	if biz:
		t += "%s (%s): health %.0f, staff %d/%d, robbed %d times, $%d/$%d a day\n" % [biz.display_name, biz.kind, biz.health, biz.staff.size(), biz.staff_slots, biz.robberies, biz.revenue_per_day, biz.costs_per_day]
	elif b.vacant_since_day >= 0:
		t += "Vacant since day %d\n" % b.vacant_since_day
	for u: StringName in b.occupants:
		var names: PackedStringArray = []
		for id: StringName in b.occupants[u]:
			names.append(w.name_of(id))
		t += "%s: %s\n" % [String(u).get_slice("_", String(u).get_slice_count("_") - 1), ", ".join(names) if not names.is_empty() else "empty"]
	return t


func _block_text(b: BlockRecord) -> String:
	if b == null:
		return ""
	var w: SimWorld = World.sim
	var t: String = "[b]%s[/b]\nrent $%d  value $%d  crime %.0f  vacancy %.0f%%  traffic %.0f  police %.2f%s\n" % [b.id, b.rent_level, b.property_value, b.crime_index, b.vacancy * 100.0, b.foot_traffic, b.police_pressure, "  (bribed)" if b.bribed_until_day >= w.day() else ""]
	for id: StringName in b.businesses:
		var biz: BusinessRecord = w.businesses[id]
		t += "%s  %s  health %.0f\n" % [biz.display_name, "open" if biz.open else "closed", biz.health]
	return t


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _rich(min_h: float) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.custom_minimum_size.y = min_h
	r.scroll_following = false
	r.fit_content = false
	return r
