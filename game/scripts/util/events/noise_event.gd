class_name NoiseEvent
extends RefCounted
## A sound the world can hear. 05_npc_ai.md, Hearing: every sound has a type and a radius.
## Listeners (Phase 4) apply wall, door and sleep damping on their side.

var type: StringName ## footstep, door, glass, impact, voice, alarm, gunshot, engine
var position: Vector3
var radius: float
var source: Node
var sound: StringName ## which sound plays (data/audio/sound_bank.tres); empty: chosen from the type


static func make(p_type: StringName, p_position: Vector3, p_radius: float, p_source: Node = null, p_sound: StringName = &"") -> NoiseEvent:
	var n := NoiseEvent.new()
	n.sound = p_sound
	n.type = p_type
	n.position = p_position
	n.radius = p_radius
	n.source = p_source
	return n


## Emits on the bus. Kept here so every emitter builds the payload the same way.
static func emit(p_type: StringName, p_position: Vector3, p_radius: float, p_source: Node = null, p_sound: StringName = &"") -> void:
	if p_radius > 0.0:
		Events.noise_emitted.emit(make(p_type, p_position, p_radius, p_source, p_sound))
