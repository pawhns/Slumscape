class_name SimMapView
extends Control
## Top-down debug map. 04_alife.md, Debug and tuning tools: citizens as dots colored by
## activity, faction turf as tints, police pressure as a heat overlay, click to inspect.

signal picked(kind: StringName, id: StringName)

const ACTIVITY_COLORS: Dictionary = {
	&"sleep": Color(0.25, 0.3, 0.55), &"home": Color(0.45, 0.6, 0.95), &"work": Color(0.3, 0.85, 0.4),
	&"haunt": Color(0.95, 0.6, 0.2), &"travel": Color(0.85, 0.85, 0.85), &"prowl": Color(1.0, 0.15, 0.6),
	&"deal": Color(1.0, 0.9, 0.1), &"hang": Color(0.8, 0.5, 0.1), &"jail": Color(0.5, 0.5, 0.5),
	&"sick": Color(0.6, 0.9, 0.9),
}
const MARGIN: float = 30.0
const SIDE_BOX: Vector2 = Vector2(90, 60)

var show_pressure: bool = true
var selected: StringName
var _scale: float = 1.0
var _origin: Vector2
var _bounds: Rect2
var _font: Font


func _ready() -> void:
	_font = get_theme_default_font()
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	queue_redraw()


func sim() -> SimWorld:
	return World.sim


func _fit() -> void:
	var w: SimWorld = sim()
	_bounds = Rect2()
	for i: int in w.district.blocks.size():
		var r: Rect2 = w.district.blocks[i].rect
		_bounds = r if i == 0 else _bounds.merge(r)
	for bd: BuildingDef in w.district.buildings:
		_bounds = _bounds.merge(Rect2(bd.plan_position, Vector2.ZERO)) # Phase 3: real lots can sit far outside the synthetic block grid
	_bounds = _bounds.grow(15.0)
	var avail: Vector2 = size - Vector2(MARGIN * 2 + SIDE_BOX.x * 2 + 20, MARGIN * 2)
	_scale = minf(avail.x / _bounds.size.x, avail.y / _bounds.size.y)
	_origin = Vector2(MARGIN + SIDE_BOX.x + 10, MARGIN) + (avail - _bounds.size * _scale) * 0.5


func to_screen(p: Vector2) -> Vector2:
	return _origin + (p - _bounds.position) * _scale


## Off-map places get boxes at the edges instead of their far-away plan positions.
func place_screen(place: StringName) -> Vector2:
	match place:
		SimWorld.PLACE_ELSEWHERE:
			return Vector2(MARGIN + SIDE_BOX.x * 0.5, size.y * 0.5)
		SimWorld.PLACE_JAIL:
			return Vector2(size.x - MARGIN - SIDE_BOX.x * 0.5, size.y * 0.5)
	return to_screen(sim().pos_of(place))


func citizen_screen(c: CitizenRecord) -> Vector2:
	var jitter: Vector2 = Vector2(fposmod(c.id.hash() * 0.618, 1.0) - 0.5, fposmod(c.id.hash() * 0.377, 1.0) - 0.5) * 14.0
	if c.activity == &"travel":
		var a: Vector2 = place_screen(c.travel_from)
		var b: Vector2 = place_screen(c.travel_to)
		var span: float = maxf(1.0, c.next_wake - c.travel_start)
		return a.lerp(b, clampf((sim().now - c.travel_start) / span, 0.0, 1.0)) + jitter * 0.3
	return place_screen(c.location) + jitter


func _draw() -> void:
	var w: SimWorld = sim()
	if w == null:
		return
	_fit()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.08))
	for bd: BlockDef in w.district.blocks:
		var r := Rect2(to_screen(bd.rect.position), bd.rect.size * _scale)
		draw_rect(r, Color(0.16, 0.16, 0.18))
		if show_pressure:
			var blk: BlockRecord = w.blocks[bd.id]
			draw_rect(r, Color(0.9, 0.1, 0.1, blk.police_pressure * 0.45))
		draw_rect(r, Color(0.3, 0.3, 0.33) if bd.id != selected else Color.WHITE, false, 1.0)
		draw_string(_font, r.position + Vector2(4, 14), String(bd.id), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.6, 0.6))
	for corner: StringName in w.corner_ids:
		var p: Vector2 = to_screen(w.pos_of(corner))
		var holder: StringName = w.corner_holder(corner)
		if holder != &"":
			var col: Color = w.faction_colors.get(holder, Color.WHITE)
			var pressure: float = float((w.factions[holder] as FactionRecord).turf[corner])
			draw_circle(p, 10.0 + pressure * 0.25 * _scale * 0.2, Color(col, 0.35))
		draw_circle(p, 4.0, Color(0.5, 0.5, 0.5) if holder == &"" else w.faction_colors[holder])
	for bd: BuildingDef in w.district.buildings:
		var rec: BuildingRecord = w.buildings[bd.id]
		var col := Color(0.55, 0.55, 0.6)
		if bd.kind == &"civic":
			col = Color(0.3, 0.6, 0.3)
		elif bd.kind != &"residential":
			col = Color(0.3, 0.75, 0.75) if rec.business != &"" else Color(0.45, 0.25, 0.25)
		var p: Vector2 = to_screen(bd.plan_position)
		draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), col, bd.id == selected, 1.5)
	for place: StringName in [SimWorld.PLACE_ELSEWHERE, SimWorld.PLACE_JAIL]:
		var c: Vector2 = place_screen(place)
		draw_rect(Rect2(c - SIDE_BOX * 0.5, SIDE_BOX), Color(0.25, 0.25, 0.28), false, 1.0)
		draw_string(_font, c - SIDE_BOX * 0.5 + Vector2(4, -4), String(place).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.6, 0.6))
	for c: CitizenRecord in w.citizens.values():
		if not c.is_active():
			continue
		var p: Vector2 = citizen_screen(c)
		var col: Color = ACTIVITY_COLORS.get(c.activity, Color.MAGENTA)
		var r: float = 3.5 if c.archetype == &"arch_citizen" else 4.5
		draw_circle(p, r, col)
		if c.faction != &"":
			draw_arc(p, r + 1.5, 0, TAU, 10, w.faction_colors.get(c.faction, Color.WHITE), 1.2)
		if c.id == selected:
			draw_arc(p, 8, 0, TAU, 16, Color.WHITE, 2.0)


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var w: SimWorld = sim()
	var best: StringName = &""
	var best_d: float = 9.0
	for c: CitizenRecord in w.citizens.values():
		if c.is_active():
			var d: float = mb.position.distance_to(citizen_screen(c))
			if d < best_d:
				best_d = d
				best = c.id
	if best != &"":
		_pick(&"citizen", best)
		return
	for bd: BuildingDef in w.district.buildings:
		if mb.position.distance_to(to_screen(bd.plan_position)) < 9.0:
			_pick(&"building", bd.id)
			return
	for corner: StringName in w.corner_ids:
		if mb.position.distance_to(to_screen(w.pos_of(corner))) < 12.0:
			_pick(&"corner", corner)
			return
	for bd: BlockDef in w.district.blocks:
		if Rect2(to_screen(bd.rect.position), bd.rect.size * _scale).has_point(mb.position):
			_pick(&"block", bd.id)
			return


func _pick(kind: StringName, id: StringName) -> void:
	selected = id
	picked.emit(kind, id)
