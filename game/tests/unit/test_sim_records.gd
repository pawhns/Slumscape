extends GutTest
## Records survive to_dict -> JSON -> from_dict unchanged (saves are JSON, 11_technical_architecture.md).


func _round_trip(r: SimRecord, fresh: SimRecord) -> void:
	var before: Dictionary = r.to_dict()
	var parsed: Variant = JSON.parse_string(JSON.stringify(before))
	var after: Dictionary = fresh.from_dict(parsed).to_dict()
	# Compared as JSON values: whole numbers inside untyped dicts come back as floats,
	# which every reader already passes through int() or float().
	assert_eq(JSON.stringify(JSON.parse_string(JSON.stringify(after))), JSON.stringify(parsed))


func test_every_record_in_a_live_world_round_trips() -> void:
	var w: SimWorld = SimWorld.create_test(42)
	w.advance_minutes(3 * SimWorld.MINUTES_PER_DAY)
	_round_trip(w.citizens.values()[0], CitizenRecord.new())
	_round_trip(w.buildings.values()[0], BuildingRecord.new())
	_round_trip(w.blocks.values()[0], BlockRecord.new())
	_round_trip(w.businesses.values()[0], BusinessRecord.new())
	_round_trip(w.factions.values()[0], FactionRecord.new())
	w.dispose()


func test_typed_fields_come_back_typed() -> void:
	var c := CitizenRecord.new()
	c.id = &"cit_0001"
	c.age = 34
	c.traits.assign([&"nosy", &"gossip"])
	c.schedule.assign([ScheduleBlock.make(480, &"work", &"bld_x", 0b0011111)])
	var back: CitizenRecord = CitizenRecord.new().from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(typeof(back.age), TYPE_INT)
	assert_eq(typeof(back.id), TYPE_STRING_NAME)
	assert_eq(typeof(back.traits[0]), TYPE_STRING_NAME)
	assert_true(back.schedule[0] is ScheduleBlock)
	assert_eq(back.schedule[0].days, 0b0011111)


func test_event_log_round_trips() -> void:
	var a := EventLog.new()
	a.add(100, &"burglary", &"block_0", &"bld_b0_0", [&"cit_0001"], "test")
	var b := EventLog.new()
	b.from_array(JSON.parse_string(JSON.stringify(a.to_array())))
	assert_eq(b.entries.size(), 1)
	assert_eq(b.count(&"burglary"), 1)
