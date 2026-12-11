class_name HouseWindows
extends RefCounted
## Turns a built house's windows see-through when its interior is loaded behind them, and back.
## Developer rule (2026-12-11): you can see into a home through its windows, and blinds are real
## objects that open and close. So when the interior streams in, the glass surface HouseAssembler
## split out swaps to facade_glass.gdshader (clear glass, other coverings still drawn) and every
## window whose household has blinds gets a real Blind (scripts/interaction/blind.gd) in the room
## behind it. When the interior streams out, the glass goes back to the drawn room and the blinds
## go, after their state is kept for the next time: in the building record when one is given
## (BuildingRecord.blind_state, so it saves with the game), else in the house's meta.

const GLASS_SHADER: String = "res://shaders/facade_glass.gdshader"
const BLIND_KIND: int = 1 ## FrontDressingCatalog cover kinds: 1 is the venetian blind
const BEHIND_M: float = 0.05 ## the blind hangs this far into the room past the reveal


static func set_see_through(house: Node3D, on: bool, record: BuildingRecord = null) -> void:
	_mass_glass(house, on)
	var mi: MeshInstance3D = house.get_node_or_null("facade")
	if mi == null:
		return
	var gi: int = _glass_surface(mi.mesh)
	if gi < 0:
		return
	if on:
		var base: ShaderMaterial = mi.mesh.surface_get_material(gi)
		var m: ShaderMaterial = base.duplicate()
		m.shader = load(GLASS_SHADER)
		mi.set_surface_override_material(gi, m)
		_hang_blinds(house, record)
	else:
		mi.set_surface_override_material(gi, null)
		var b: Node = house.get_node_or_null("blinds")
		if b:
			keep_blinds(house, record)
			b.free()


## Copies the hung blinds' tilt and lift into the record (or the house's meta), without taking them
## down: what a save calls while the interior is still in.
static func keep_blinds(house: Node3D, record: BuildingRecord = null) -> void:
	var b: Node = house.get_node_or_null("blinds")
	if b == null:
		return
	var kept: Dictionary = {}
	for bl: Blind in b.get_children():
		kept[String(bl.name)] = [bl.tilt, bl.lift]
	if record:
		record.blind_state.merge(kept, true)
	else:
		house.set_meta("blind_state", kept)


static func is_see_through(house: Node3D) -> bool:
	return house.get_node_or_null("blinds") != null


static func _glass_surface(mesh: Mesh) -> int:
	for i in mesh.get_surface_count():
		if (mesh as ArrayMesh).surface_get_name(i) == "glass":
			return i
	return -1


## One Blind per window whose cover is a blind, sized to the opening and hung as the plan drew it:
## the shader's "drawn" step (0..7) is how far down it is, and a blind drawn most of the way is shut.
static func _hang_blinds(house: Node3D, record: BuildingRecord) -> void:
	if house.get_node_or_null("blinds"):
		return
	var plan: Dictionary = house.get_meta("dressing", {})
	var covers: Dictionary = plan.get("covers", {})
	var kept: Dictionary = record.blind_state if record else house.get_meta("blind_state", {})
	var root := Node3D.new()
	root.name = "blinds"
	house.add_child(root)
	var cat: FrontDressingCatalog = load(FrontDresser.CATALOG_PATH)
	for a: Dictionary in house.get_meta("anchors", []):
		if a.kind != "window" and a.kind != "basement":
			continue
		var cv: Variant = covers.get(a.key)
		if not (cv is Vector3i) or (cv as Vector3i).x != BLIND_KIND:
			continue
		var c: Vector3i = cv
		var bl := Blind.new()
		bl.name = (a.key as String).replace(":", "_")
		bl.width_m = float(a.w) - 0.08
		bl.height_m = float(a.h) - 0.1
		bl.color = cat.cover_colors[clampi(c.y, 0, cat.cover_colors.size() - 1)].lerp(Color.WHITE, 0.6)
		var drawn: float = (float(c.z) + 0.5) / 8.0
		bl.lift = 1.0 - drawn
		bl.tilt = 0.0 if drawn > 0.6 else 1.0
		if kept.has(String(bl.name)):
			var k: Array = kept[String(bl.name)]
			bl.tilt = float(k[0])
			bl.lift = float(k[1])
		var out: Vector3 = a.out
		var top: Vector3 = (a.o as Vector3) + Vector3.UP * (float(a.h) - 0.05) - out * (float(a.get("depth", 0.16)) + BEHIND_M)
		bl.transform = Transform3D(Basis(a.right, Vector3.UP, out), top)
		root.add_child(bl)


static var _clear_glass: StandardMaterial3D


## The body's rear and side glass (HouseMass surface "mass_glass") goes clear while the interior is
## in, both faces drawn, so the rooms show through it and the yard shows from inside.
static func _mass_glass(house: Node3D, on: bool) -> void:
	var mi: MeshInstance3D = house.get_node_or_null("mass")
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() < 2:
		return
	if not on:
		mi.set_surface_override_material(1, null)
		return
	if _clear_glass == null:
		_clear_glass = StandardMaterial3D.new()
		_clear_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear_glass.albedo_color = Color(0.62, 0.7, 0.72, 0.22)
		_clear_glass.roughness = 0.15
		_clear_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_clear_glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.set_surface_override_material(1, _clear_glass)
