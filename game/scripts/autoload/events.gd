extends Node
## Global signal bus. Only signals, no state. Payloads are typed classes in scripts/util/events/.
## 11_technical_architecture.md, Event bus.

@warning_ignore("unused_signal")
signal noise_emitted(noise: NoiseEvent)
@warning_ignore("unused_signal")
signal player_collapsed(cause: StringName)
@warning_ignore("unused_signal")
signal district_entered(slug: StringName) ## the camera crossed into a district (data/world/districts.json)
@warning_ignore("unused_signal")
signal weather_changed(state: StringName) ## rain, downpour, drizzle or clear; also when forced from the debug key
