class_name InteractHud
extends Control
## The small white dots on usable things; the one you look at within 2 m becomes its label.
## No outlines, no glow (03, The rule). Temporary home until the pager HUD (Phase 4+).

var interactor: Interactor
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if interactor == null:
		return
	var cam: Camera3D = interactor.player.camera
	for i: Interactable in interactor.visible_dots:
		if not is_instance_valid(i):
			continue
		var p: Vector2 = cam.unproject_position(i.global_position)
		if i == interactor.target:
			var text: String = interactor.label_for(i)
			if text == "":
				continue
			var sz: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
			draw_rect(Rect2(p - Vector2(sz.x * 0.5 + 6, sz.y * 0.5 + 3), sz + Vector2(12, 6)), Color(0, 0, 0, 0.55))
			draw_string(_font, p + Vector2(-sz.x * 0.5, sz.y * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		else:
			draw_circle(p, 3.0, Color(1, 1, 1, 0.85))
