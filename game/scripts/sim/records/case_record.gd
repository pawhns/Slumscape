class_name CaseRecord
extends SimRecord
## A police case. 04_alife.md, Police: closes in arrest, goes cold, or is dropped.

var id: StringName
var crime_type: StringName
var suspect: StringName
var block: StringName
var opened_day: int
var evidence: float
var state: StringName = &"open" ## open, arrest, cold, dropped
