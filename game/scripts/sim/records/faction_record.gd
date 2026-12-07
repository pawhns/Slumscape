class_name FactionRecord
extends SimRecord
## 04_alife.md, Factions. Turf is corner id -> pressure (0 to 100).

var id: StringName
var display_name: String
var treasury: int
var turf: Dictionary = {}
var members: Array[StringName] = []
var relationships: Dictionary = {} ## faction id or "player" -> -100..100
var goals: Dictionary = {} ## goal -> weight
var grudges: Dictionary = {} ## faction id -> score from rumors and attacks
var last_action: StringName
