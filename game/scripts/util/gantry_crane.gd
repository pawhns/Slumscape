class_name GantryCrane
extends RefCounted
## A ship-to-shore container crane for the Docks' container yard (01_world.md: "the container yard
## with a gatehouse, cranes"): the city's tallest landmark by the water, seen across Mercer Flats so
## the player always knows where the harbour is (developer 2026-12-12: tall monuments to steer by).
## Sized like a 2003 post-Panamax crane: a portal on four legs 30 m apart across the quay rail and
## 17 m apart along it, twin box girders at 42 m running back over the yard and out over the water
## as the boom, an A-frame to 72 m with forestays to the boom tip and backstays to the machinery
## house, a trolley with the operator's cab and the spreader on its ropes. The boom is down working
## a ship, or raised when the berth is empty. Red lamps on the apex and the boom tip.
## Local space: x along the quay, +z toward the water, y up from the rail.

const CELL: Dictionary = HouseMass.CELL
const GAUGE_M: float = 30.0      ## leg centres across the quay (land rail to water rail)
const SPAN_M: float = 17.0       ## leg centres along the quay
const GIRDER_Y: float = 42.0
const APEX_Y: float = 72.0
const OUTREACH_M: float = 48.0   ## boom tip beyond the water rail
const BACKREACH_M: float = 16.0  ## girders behind the land rail
const LEG_W: float = 1.6

## Paints, as tints on the galvanised cell: the Port Authority's red and white.
const RED: Color = Color(1.0, 0.32, 0.26)
const WHITE: Color = Color(1.12, 1.12, 1.1)


## spec: boom ("down" or "up"; default by seed), trolley (0..1 along the girders), seed.
## Returns a Node3D "gantry_crane" with meta height_m, boom.
static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1)) ^ 0xC4A2
	var boom_up: bool = String(spec.get("boom", "up" if rng.randf() < 0.4 else "down")) == "up"
	var root := Node3D.new()
	root.name = "gantry_crane"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var m := MassMesh.new()
	var zl: float = -GAUGE_M * 0.5   # land rail
	var zw: float = GAUGE_M * 0.5    # water rail
	var hx: float = SPAN_M * 0.5
	m.tint = RED
	# legs, with a sill beam low across each side and the portal beams under the girders
	for x: float in [-hx, hx]:
		for z: float in [zl, zw]:
			m.box(Vector3(x - LEG_W * 0.5, 2.2, z - LEG_W * 0.5), Vector3(x + LEG_W * 0.5, GIRDER_Y - 1.5, z + LEG_W * 0.5), CELL.flashing)
			HouseMass._box(body, Vector3(LEG_W, GIRDER_Y, LEG_W), Vector3(x, GIRDER_Y * 0.5, z))
			# the travel bogie: a box on wheels running on the rail
			m.tint = Color(0.55, 0.55, 0.55)
			m.box(Vector3(x - 1.3, 0.6, z - 2.4), Vector3(x + 1.3, 2.2, z + 2.4), CELL.flashing)
			for wz: float in [-1.6, -0.55, 0.55, 1.6]:
				m.tube([Vector3(x - 1.0, 0.45, z + wz), Vector3(x + 1.0, 0.45, z + wz)], [0.45, 0.45], CELL.iron, true, 0.8)
			HouseMass._box(body, Vector3(2.6, 2.2, 4.8), Vector3(x, 1.1, z))
			m.tint = RED
		m.box(Vector3(x - 0.6, 12.0, zl), Vector3(x + 0.6, 13.4, zw), CELL.flashing)        # sill beam
		m.box(Vector3(x - 0.9, GIRDER_Y - 1.5, zl - 1.0), Vector3(x + 0.9, GIRDER_Y, zw + 1.0), CELL.flashing)   # portal beam
		LandmarkKit.member(m, Vector3(x, 13.4, zl + 1.0), Vector3(x, GIRDER_Y - 1.5, zw - 1.0), 0.5, CELL.flashing)   # diagonal brace
	for z: float in [zl, zw]:   # cross beams joining the leg pairs, high enough for a straddle carrier
		m.box(Vector3(-hx, GIRDER_Y - 3.0, z - 0.7), Vector3(hx, GIRDER_Y - 1.5, z + 0.7), CELL.flashing)
	# girders: twin boxes from the backreach to the water rail; the boom carries on from there
	var gx: float = 3.4
	var zb: float = zl - BACKREACH_M
	for x: float in [-gx, gx]:
		m.box(Vector3(x - 0.7, GIRDER_Y, zb), Vector3(x + 0.7, GIRDER_Y + 2.6, zw + 2.0), CELL.flashing)
	for z: float in [zb + 2.0, zl, 0.0, zw]:
		m.box(Vector3(-gx, GIRDER_Y + 0.4, z - 0.4), Vector3(gx, GIRDER_Y + 1.2, z + 0.4), CELL.flashing, [], 0.9)
	# the boom: a lattice off the water end, hinged at the water rail, down or raised to 80 degrees
	var hinge := Vector3(0, GIRDER_Y + 1.3, zw + 2.0)
	var dir: Vector3 = Vector3(0, sin(deg_to_rad(80.0)), cos(deg_to_rad(80.0))) if boom_up else Vector3(0, 0, 1)
	var tip: Vector3 = hinge + dir * OUTREACH_M
	var up_side: Vector3 = Vector3(0, -dir.z, dir.y) if boom_up else Vector3.UP
	LandmarkKit.lattice(m, hinge, tip, 6.8, 2.6, up_side, 0.45, 4.0, CELL.flashing)
	# A-frame: two legs from the girders up to the apex on each side, a head beam across
	var apex_z: float = zw - 6.0
	for x: float in [-gx, gx]:
		LandmarkKit.member(m, Vector3(x, GIRDER_Y + 2.6, zl + 4.0), Vector3(x * 0.6, APEX_Y, apex_z), 1.2, CELL.flashing)
		LandmarkKit.member(m, Vector3(x, GIRDER_Y + 2.6, zw + 1.0), Vector3(x * 0.6, APEX_Y, apex_z), 1.2, CELL.flashing)
	m.box(Vector3(-gx * 0.6 - 0.7, APEX_Y - 0.6, apex_z - 0.7), Vector3(gx * 0.6 + 0.7, APEX_Y + 0.8, apex_z + 0.7), CELL.flashing)
	# stays: forestays to the boom tip, backstays to the girders' back end
	m.tint = Color(0.5, 0.5, 0.5)
	for x: float in [-gx * 0.6, gx * 0.6]:
		LandmarkKit.member(m, Vector3(x, APEX_Y, apex_z), tip + Vector3(signf(x) * 3.0, 1.3, 0), 0.22, CELL.iron)
		LandmarkKit.member(m, Vector3(x, APEX_Y, apex_z), Vector3(signf(x) * gx, GIRDER_Y + 2.6, zb + 1.0), 0.3, CELL.iron)
	# machinery house over the backreach, white, with a darker roof
	m.tint = WHITE
	m.box(Vector3(-gx - 1.2, GIRDER_Y + 2.6, zb + 0.5), Vector3(gx + 1.2, GIRDER_Y + 8.6, zb + 11.0), CELL.flashing)
	m.tint = Color(0.6, 0.6, 0.62)
	m.box(Vector3(-gx - 1.4, GIRDER_Y + 8.6, zb + 0.3), Vector3(gx + 1.4, GIRDER_Y + 9.0, zb + 11.2), CELL.flashing)
	# trolley on the girders (or parked at the back with the boom up), cab hung under it, spreader on ropes
	var tz: float = lerpf(zl + 4.0, zw + OUTREACH_M - 8.0, float(spec.get("trolley", rng.randf_range(0.45, 0.85)))) \
		if not boom_up else zl + 2.0
	m.tint = WHITE
	m.box(Vector3(-gx - 0.2, GIRDER_Y + 2.6, tz - 3.0), Vector3(gx + 0.2, GIRDER_Y + 4.6, tz + 3.0), CELL.flashing)
	m.box(Vector3(-gx + 0.6, GIRDER_Y - 3.4, tz + 1.0), Vector3(-gx + 3.2, GIRDER_Y - 0.2, tz + 3.6), CELL.flashing)   # cab
	m.tint = Color.WHITE
	m.rect(Vector3(0, 0, tz + 3.61), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -gx + 0.8, -gx + 3.0, GIRDER_Y - 2.4, GIRDER_Y - 0.6, CELL.glass, 1.0, 900.0)
	var spreader_y: float = rng.randf_range(14.0, 30.0) if not boom_up else GIRDER_Y - 6.0
	m.tint = Color(0.5, 0.5, 0.5)
	for rx: float in [-1.6, 1.6]:
		for rz: float in [-1.0, 1.0]:
			LandmarkKit.member(m, Vector3(rx * 0.6, GIRDER_Y, tz + rz), Vector3(rx, spreader_y + 1.2, tz + rz * 1.2), 0.08, CELL.iron)
	m.tint = Color(1.15, 0.92, 0.35)   # the spreader's safety yellow
	m.box(Vector3(-6.1, spreader_y, tz - 1.2), Vector3(6.1, spreader_y + 1.2, tz + 1.2), CELL.flashing)
	m.tint = Color.WHITE
	var mi := MeshInstance3D.new()
	mi.name = "crane"
	mi.mesh = m.commit(HouseMass._material(), [CELL.glass])
	root.add_child(mi)
	LandmarkKit.beacons(root, [Vector3(0, APEX_Y + 1.3, apex_z), tip + Vector3(0, 1.6, 0),
		Vector3(gx + 1.2, GIRDER_Y + 9.4, zb + 0.5)], 0.6)
	root.set_meta("height_m", maxf(APEX_Y + 1.0, tip.y + 2.0))
	root.set_meta("boom", "up" if boom_up else "down")
	return root
