class_name DistrictCardDef
extends Resource
## The title card shown on entering a district (09_ui_audio.md, District cards).
## Instances: data/ui/district_cards/<slug>.tres, slug as in data/world/districts.json.

enum Entrance { SLIDE, STAMP, FOG, FLICKER }

@export var title: String = ""
@export var kicker: String = "" ## small line above the title
@export var tagline: String = "" ## optional small line under the bar; most cards leave it empty
@export var entrance: Entrance = Entrance.SLIDE
@export var title_fonts: PackedStringArray = ["Impact"] ## system font names, first found wins
@export var body_fonts: PackedStringArray = ["Bahnschrift"]
@export var title_size: int = 96 ## at 1080p
@export var ink: Color = Color.WHITE ## the title
@export var accent: Color = Color("c0392b") ## bar, kicker and outline or glow
@export var backing: Color = Color(0, 0, 0, 0) ## a slab behind the type; clear for none
@export var italic: bool = false
@export var hold_s: float = 3.5
