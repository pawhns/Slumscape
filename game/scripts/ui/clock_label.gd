class_name ClockLabel
extends Label
## Phase 0 boot check: shows GameClock time. Not the real HUD (that is the pager, 09_ui_audio.md).


func _ready() -> void:
	GameClock.minute_passed.connect(_on_minute_passed)
	text = GameClock.format_time()


func _on_minute_passed(_total_minutes: int) -> void:
	text = GameClock.format_time()
