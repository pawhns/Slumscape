class_name ScheduleBlock
extends SimRecord
## One block of a citizen's day. 05_npc_ai.md, Schedules.

const ALL_DAYS: int = 0b1111111

var start: int = 0 ## minute of day
var activity: StringName = &"home"
var place: StringName = &""
var days: int = ALL_DAYS ## bit 0 = Monday


static func make(p_start: int, p_activity: StringName, p_place: StringName, p_days: int = ALL_DAYS) -> ScheduleBlock:
	var b := ScheduleBlock.new()
	b.start = p_start
	b.activity = p_activity
	b.place = p_place
	b.days = p_days
	return b


func on_weekday(weekday: int) -> bool:
	return days & (1 << weekday) != 0
