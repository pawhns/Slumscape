class_name BuildingRecord
extends SimRecord
## Owner, units and occupants for one building. 04_alife.md, Lasting impact: owned stays owned.

var id: StringName
var block: StringName
var kind: StringName
var owner: StringName = &"city" ## a citizen id, faction id, city, harbor_light or player
var security_tier: int
var occupants: Dictionary = {} ## unit id -> Array of citizen ids
var unit_capacity: Dictionary = {} ## unit id -> max occupants
var business: StringName ## business currently in the building, empty when vacant
var vacant_since_day: int = -1
## unit id -> furniture id -> {pos: [x, y, z], rot_y: float}. Written when a procedural
## minor interior unloads, read back when it loads again. 11_technical_architecture.md,
## World streaming. JSON-safe: positions are arrays, never Vector3.
var interior_state: Dictionary = {}
## blind name -> [tilt, lift] for every real blind behind this building's windows, kept when its
## interior streams out (HouseWindows). 11, "Seeing in through windows": blind tilt and lift are
## building state, like broken windows. JSON-safe: arrays, never Vector2.
var blind_state: Dictionary = {}
