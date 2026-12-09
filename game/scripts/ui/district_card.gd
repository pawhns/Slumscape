class_name DistrictCard
extends Control
## Plays a district's title card, top centre, when Events.district_entered fires
## (09_ui_audio.md, District cards). Each district picks its look and entrance in its DistrictCardDef.

const CARD_DIR: String = "res://data/ui/district_cards/%s.tres" ## after dark, "<slug>_night" if it exists
const CYCLE: DayNightCycle = preload("res://data/tuning/day_night.tres") ## when night falls
const REPEAT_S: float = 90.0 ## the same district again within this long shows nothing (border dithering)
const TOP_PX: float = 70.0 ## from the top of the screen, at 1080p
## The card is drawn on the same pixel grid as the world (print_run_post's retro_lines) with
## unsmoothed type, then scaled up with hard pixels, so it sits in the PS2 frame.
const LINES: float = 360.0
const OUTLINE := Color(0.06, 0.05, 0.07) ## the dark outline and slab border on every card
const TITLE_SHADER: Shader = preload("res://shaders/ui/card_title.gdshader")
const SCREEN_SHADER: Shader = preload("res://shaders/ui/card_screen.gdshader")

var _last_shown: Dictionary = {} # slug -> msec
var _box: VBoxContainer
var _tween: Tween
var _sub: SubViewport
var _screen: TextureRect


func _process(_delta: float) -> void:
	if is_instance_valid(_box):
		(_screen.material as ShaderMaterial).set_shader_parameter("fade", _box.modulate.a)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub = SubViewport.new()
	_sub.transparent_bg = true
	_sub.disable_3d = true
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sub)
	_screen = TextureRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.texture = _sub.get_texture()
	_screen.material = ShaderMaterial.new()
	(_screen.material as ShaderMaterial).shader = SCREEN_SHADER
	add_child(_screen)
	Events.district_entered.connect(_on_district_entered)


func _on_district_entered(slug: StringName) -> void:
	var path: String = CARD_DIR % slug
	var night_path: String = CARD_DIR % (String(slug) + "_night")
	if CYCLE.night_weight(GameClock.total_minutes % (24 * 60)) >= 0.5 and ResourceLoader.exists(night_path):
		path = night_path
	if not ResourceLoader.exists(path):
		return
	var now: int = Time.get_ticks_msec()
	if _last_shown.has(slug) and now - int(_last_shown[slug]) < REPEAT_S * 1000.0:
		return
	var def := load(path) as DistrictCardDef
	if def == null:
		return
	_last_shown[slug] = now
	play(def)


func play(def: DistrictCardDef) -> void:
	if _tween:
		_tween.kill()
	if is_instance_valid(_box):
		_box.queue_free()
	var screen: Vector2 = get_viewport_rect().size
	# Under a CanvasLayer the full-rect anchors can leave this at zero size; size it from the screen.
	position = Vector2.ZERO
	size = screen
	_screen.size = screen
	_sub.size = Vector2i(roundi(screen.x / screen.y * LINES), int(LINES))
	(_screen.material as ShaderMaterial).set_shader_parameter("src_size", Vector2(_sub.size))
	var s: float = LINES / 1080.0
	_box = _build(def, s)
	_sub.add_child(_box)
	var sz: Vector2 = _box.get_combined_minimum_size()
	_box.size = sz
	_box.position = Vector2((_sub.size.x - sz.x) * 0.5, TOP_PX * s)
	_box.pivot_offset = sz * 0.5
	_tween = create_tween()
	match def.entrance:
		DistrictCardDef.Entrance.SLIDE:
			var home: Vector2 = _box.position
			_box.position.y -= 160.0 * s
			_box.modulate.a = 0.0
			_tween.tween_property(_box, "position", home, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(_box, "modulate:a", 1.0, 0.25)
		DistrictCardDef.Entrance.STAMP:
			_box.scale = Vector2.ONE * 1.6
			_box.rotation = deg_to_rad(-4.0)
			_box.modulate.a = 0.0
			_tween.tween_property(_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(_box, "modulate:a", 1.0, 0.1)
			_tween.parallel().tween_property(_box, "rotation", deg_to_rad(-2.0), 0.18)
		DistrictCardDef.Entrance.FOG:
			_box.modulate.a = 0.0
			_box.position.y += 24.0 * s
			_tween.tween_property(_box, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
			_tween.parallel().tween_property(_box, "position:y", _box.position.y - 24.0 * s, 1.6).set_trans(Tween.TRANS_SINE)
		DistrictCardDef.Entrance.FLICKER:
			# A neon tube striking: off, a few stutters, then on.
			_box.modulate.a = 0.0
			for a: float in [0.9, 0.0, 0.6, 0.1, 1.0, 0.3, 1.0]:
				_tween.tween_property(_box, "modulate:a", a, 0.05)
				_tween.tween_interval(randf_range(0.03, 0.12))
	_tween.tween_interval(def.hold_s)
	_tween.tween_property(_box, "modulate:a", 0.0, 0.8)
	_tween.tween_callback(_box.queue_free)


func _build(def: DistrictCardDef, s: float) -> VBoxContainer:
	var px: int = maxi(1, roundi(1080.0 / LINES * s)) # one pixel of the card's own grid
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4 * px) # keeps the kicker off the slab and the bar off descenders
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var neon: bool = def.entrance == DistrictCardDef.Entrance.FLICKER
	if def.kicker != "":
		var k := _label(def.kicker.to_upper(), _font(def.body_fonts, false, 700), int(36 * s), def.accent, OUTLINE, 0)
		_hard_shadow(k, px) # small type gets a shadow only: an outline clots it at this size
		box.add_child(k)
	# PS2 title treatment: a thick dark outline (the neon tube's own colour at night), a hard drop
	# shadow under everything, and a two-tone fill.
	var title := _label(def.title, _font(def.title_fonts, def.italic, 700), int(def.title_size * s), def.ink,
			def.accent.darkened(0.6) if neon else OUTLINE, 3 * px) # the tube's dark housing; the glow is the shadow
	_hard_shadow(title, 2 * px)
	if neon:
		title.add_theme_color_override("font_shadow_color", Color(def.accent, 0.7)) # the tube's glow, stippled by the screen dither
		title.add_theme_constant_override("shadow_offset_x", 0)
		title.add_theme_constant_override("shadow_offset_y", 0)
		title.add_theme_constant_override("shadow_outline_size", 14 * px)
	var fill := ShaderMaterial.new()
	fill.shader = TITLE_SHADER
	fill.set_shader_parameter("ink_top", def.ink)
	fill.set_shader_parameter("ink_bottom", def.ink_low if def.ink_low.a > 0.0 else def.ink.darkened(0.3))
	fill.set_shader_parameter("fill_key", def.ink)
	fill.set_shader_parameter("height_px", title.get_combined_minimum_size().y)
	title.material = fill
	if def.backing.a > 0.0:
		var slab := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = def.backing
		sb.border_color = OUTLINE
		sb.set_border_width_all(2 * px)
		sb.shadow_color = Color(0, 0, 0, 0.85)
		sb.shadow_offset = Vector2(2 * px, 2 * px)
		sb.content_margin_left = 10 * px
		sb.content_margin_right = 10 * px
		sb.content_margin_top = 2 * px
		sb.content_margin_bottom = 3 * px
		slab.add_theme_stylebox_override("panel", sb)
		slab.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slab.add_child(title)
		box.add_child(slab)
	else:
		box.add_child(title)
	var bar := ColorRect.new()
	bar.color = def.accent
	bar.custom_minimum_size = Vector2(70 * px, 2 * px)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(bar)
	if def.tagline != "":
		box.add_child(_label(def.tagline, _font(def.body_fonts, false, 400), int(26 * s), Color(0.92, 0.92, 0.9), OUTLINE, px))
	return box


func _hard_shadow(l: Label, offset: int) -> void:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", offset)
	l.add_theme_constant_override("shadow_offset_y", offset)
	l.add_theme_constant_override("shadow_outline_size", l.get_theme_constant("outline_size"))


func _label(text: String, font: Font, size: int, color: Color, outline: Color, outline_px: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", outline_px)
	return l


## ponytail: Windows system fonts (the game ships on Windows only); a licensed display face per
## district replaces these when the UI art pass comes (docs/IDEAS.md).
func _font(names: PackedStringArray, italic: bool, weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_weight = weight # bold holds up on a 360-line grid; thin script strokes break apart
	f.font_names = names + PackedStringArray(["Arial"])
	f.font_italic = italic
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE # hard-edged type, like a PS2 bitmap font
	f.hinting = TextServer.HINTING_NONE
	return f
