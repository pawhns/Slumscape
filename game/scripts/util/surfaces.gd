class_name Surfaces
extends RefCounted
## What a collider is made of, for footstep and impact noise. Colliders carry it as
## metadata "surface"; anything untagged counts as concrete.

const DEFAULT: StringName = &"concrete"


static func of(collider: Object) -> StringName:
	if collider and collider.has_meta(&"surface"):
		return collider.get_meta(&"surface")
	return DEFAULT


static func tag(collider: Object, surface: StringName) -> void:
	collider.set_meta(&"surface", surface)
