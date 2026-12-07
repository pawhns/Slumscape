class_name ScheduleSystem
extends SimSystem
## Moves citizens between places by their schedule blocks. 04_alife.md, offline level:
## once per in-game minute. Only citizens with a wake-up due this minute are touched,
## so the minute tick costs nothing for the hundreds who are mid-block.

var _queue: Dictionary = {} ## minute -> Array of citizen ids


## Puts a citizen where their schedule says they are right now, with no travel (new game, move-in).
func place_now(c: CitizenRecord) -> void:
	var b: ScheduleBlock = active_block(c, w.now)
	c.location = b.place
	c.activity = b.activity
	wake(c, next_change(c, w.now))


func wake(c: CitizenRecord, minute: int) -> void:
	c.next_wake = minute
	if not _queue.has(minute):
		_queue[minute] = []
	(_queue[minute] as Array).append(c.id)


func on_minute(now: int) -> void:
	var ids: Variant = _queue.get(now)
	if ids == null:
		return
	_queue.erase(now)
	for id: StringName in ids:
		var c: CitizenRecord = w.citizens.get(id)
		# Stale entries (rescheduled since) are skipped: only next_wake is authoritative.
		if c and c.next_wake == now and c.status == &"normal":
			_update(c, now)


func _update(c: CitizenRecord, now: int) -> void:
	if c.activity == &"travel":
		c.location = c.travel_to
	var b: ScheduleBlock = active_block(c, now)
	if c.location != b.place:
		c.travel_from = c.location
		c.travel_to = b.place
		c.travel_start = now
		c.activity = &"travel"
		c.location = SimWorld.PLACE_STREET
		wake(c, now + w.travel_minutes(c.travel_from, b.place))
		return
	c.activity = b.activity
	wake(c, next_change(c, now))


func active_block(c: CitizenRecord, minute: int) -> ScheduleBlock:
	var mod: int = minute % SimWorld.MINUTES_PER_DAY
	var wd: int = (minute / SimWorld.MINUTES_PER_DAY) % 7
	var best: ScheduleBlock = null
	for b: ScheduleBlock in c.schedule:
		if b.start <= mod and b.on_weekday(wd):
			best = b
	if best:
		return best
	# Before today's first block: still in yesterday's last one (asleep, at the bar).
	for back: int in range(1, 8):
		var pwd: int = posmod(wd - back, 7)
		for b: ScheduleBlock in c.schedule:
			if b.on_weekday(pwd):
				best = b
		if best:
			return best
	return ScheduleBlock.make(0, &"home", c.home_building)


func next_change(c: CitizenRecord, minute: int) -> int:
	var day_start: int = minute - minute % SimWorld.MINUTES_PER_DAY
	var mod: int = minute % SimWorld.MINUTES_PER_DAY
	var wd: int = (minute / SimWorld.MINUTES_PER_DAY) % 7
	for d: int in 8:
		for b: ScheduleBlock in c.schedule:
			if b.on_weekday((wd + d) % 7) and (d > 0 or b.start > mod):
				return day_start + d * SimWorld.MINUTES_PER_DAY + b.start
	return minute + SimWorld.MINUTES_PER_DAY
