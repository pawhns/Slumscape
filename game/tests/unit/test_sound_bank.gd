extends GutTest
## docs/plans/sound.md: every key the game can play has a file, so no action goes silent.

const BANK: SoundBank = preload("res://data/audio/sound_bank.tres")
## Keys passed to NoiseEvent.emit / Events.sound_cue in scripts/ (kept in step by hand).
const EMITTED: Array[String] = ["door_unlock", "door_rattle", "door_open", "door_close", "door_kick", "switch",
	"glass_break", "window_slide", "drawer", "impact_hard", "impact_soft", "mantle", "land", "swim",
	"step_ladder", "step_wet", "bag_open", "bag_close", "item_take"]


func _has_file(key: String) -> bool:
	return ResourceLoader.exists("res://assets/audio/%s.wav" % key) or ResourceLoader.exists("res://assets/audio/%s_0.wav" % key)


func test_every_bank_sound_has_a_file() -> void:
	for key: String in BANK.sounds:
		assert_true(_has_file(key), key)
	for key: String in BANK.beds:
		assert_true(_has_file(key), key)
	for d: Array in BANK.distant:
		assert_true(BANK.sounds.has(d[0]), d[0])


func test_every_emitted_key_and_surface_is_in_the_bank() -> void:
	for key: String in EMITTED:
		assert_true(BANK.sounds.has(key), key)
	var t: PlayerMovementTuning = preload("res://data/tuning/player_movement.tres")
	for surface: StringName in t.surface_noise:
		assert_true(BANK.sounds.has("step_" + surface), "step_" + surface)
