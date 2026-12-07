class_name BusinessRecord
extends SimRecord
## A business living in a building. Closes after a long stretch of low health.

var id: StringName
var display_name: String
var kind: StringName
var building: StringName
var open: bool = true
var health: float = 60.0
var days_unhealthy: int
var revenue_per_day: int
var costs_per_day: int
var security_tier: int
var staff: Array[StringName] = []
var staff_slots: int
var robberies: int
