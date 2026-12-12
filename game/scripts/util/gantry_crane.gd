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
			# the leg's foot widens into the sill over the bogie; plate stiffeners band it every 5 m
			m.box(Vector3(x - LEG_W * 0.8, 2.2, z - LEG_W * 1.1), Vector3(x + LEG_W * 0.8, 3.4, z + LEG_W * 1.1), CELL.flashing, [], 0.9)
			var sy: float = 6.0
			while sy < GIRDER_Y - 3.0:
				m.box(Vector3(x - LEG_W * 0.5 - 0.06, sy, z - LEG_W * 0.5 - 0.06), Vector3(x + LEG_W * 0.5 + 0.06, sy + 0.18, z + LEG_W * 0.5 + 0.06), CELL.flashing, [], 0.85)
				sy += 5.0
			HouseMass._box(body, Vector3(LEG_W, GIRDER_Y, LEG_W), Vector3(x, GIRDER_Y * 0.5, z))
			# the travel bogie: a box on wheels running on the rail
			m.tint = Color(0.55, 0.55, 0.55)
			m.box(Vector3(x - 1.3, 0.6, z - 2.4), Vector3(x + 1.3, 2.2, z + 2.4), CELL.flashing)
			for wz: float in [-1.6, -0.55, 0.55, 1.6]:
				m.tube([Vector3(x - 1.0, 0.45, z + wz), Vector3(x + 1.0, 0.45, z + wz)], [0.45, 0.45], CELL.iron, true, 0.8)
			HouseMass._box(body, Vector3(2.6, 2.2, 4.8), Vector3(x, 1.1, z))
			# buffers on the bogie's ends, striped yellow, and the storm pin housing
			m.tint = Color(1.15, 0.92, 0.35)
			for e: float in [-1.0, 1.0]:
				m.box(Vector3(x - 0.9, 0.9, z + e * 2.4 - 0.01 * e), Vector3(x + 0.9, 1.9, z + e * 2.4 + 0.25 * e), CELL.flashing, [], 0.9)
			m.tint = Color(0.55, 0.55, 0.55)
			m.pipe(Vector3(x + (1.3 if x > 0.0 else -1.3), 1.0, z), Vector3(x + (1.3 if x > 0.0 else -1.3) * 1.25, 1.0, z), 0.25, CELL.iron, true)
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
	# its sides: a band of louvres low down, a row of small windows (lit at night: the crane works
	# round the clock), ribs every 1.2 m like the cladding's seams
	for sx: float in [-1.0, 1.0]:
		var o := Vector3((gx + 1.2) * sx, 0, 0)
		var r: Vector3 = Vector3.BACK if sx > 0.0 else Vector3.FORWARD
		var n := Vector3(sx, 0, 0)
		var u0: float = (zb + 0.5) * (1.0 if sx > 0.0 else -1.0)
		var u1: float = (zb + 11.0) * (1.0 if sx > 0.0 else -1.0)
		var ua: float = minf(u0, u1)
		var ub: float = maxf(u0, u1)
		var u: float = ua + 0.6
		while u < ub - 0.3:
			m.slab(o, r, Vector3.UP, n, u, u + 0.08, GIRDER_Y + 2.7, GIRDER_Y + 8.5, 0.0, 0.06, CELL.flashing, 0.92)
			u += 1.2
		m.tint = Color(0.5, 0.5, 0.52)
		for k in 6:
			m.slab(o, r, Vector3.UP, n, ua + 1.5, ua + 6.5, GIRDER_Y + 3.4 + k * 0.22, GIRDER_Y + 3.52 + k * 0.22, 0.0, 0.1, CELL.flashing, 0.8)
		m.tint = Color.WHITE
		for k in 3:
			var wu: float = ua + 7.2 + k * 1.1
			m.rect(o, r, Vector3.UP, n, wu, wu + 0.8, GIRDER_Y + 6.2, GIRDER_Y + 7.4, CELL.glass, 1.0, 900.0 + k + (4 if sx > 0.0 else 0), 0.07)
		m.tint = WHITE
	m.tint = WHITE
	m.tint = Color(0.6, 0.6, 0.62)
	m.box(Vector3(-gx - 1.4, GIRDER_Y + 8.6, zb + 0.3), Vector3(gx + 1.4, GIRDER_Y + 9.0, zb + 11.2), CELL.flashing)
	# trolley on the girders (or parked at the back with the boom up), cab hung under it, spreader on ropes
	var tz: float = lerpf(zl + 4.0, zw + OUTREACH_M - 8.0, float(spec.get("trolley", rng.randf_range(0.45, 0.85)))) \
		if not boom_up else zl + 2.0
	m.tint = WHITE
	m.box(Vector3(-gx - 0.2, GIRDER_Y + 2.6, tz - 3.0), Vector3(gx + 0.2, GIRDER_Y + 4.6, tz + 3.0), CELL.flashing)
	m.box(Vector3(-gx + 0.6, GIRDER_Y - 3.4, tz + 1.0), Vector3(-gx + 3.2, GIRDER_Y - 0.2, tz + 3.6), CELL.flashing)   # cab
	m.tint = Color.WHITE
	# the operator looks down and out: glass on the front, both sides and a floor window
	m.rect(Vector3(0, 0, tz + 3.6), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -gx + 0.75, -gx + 3.05, GIRDER_Y - 2.6, GIRDER_Y - 0.5, CELL.glass, 1.0, 910.0, 0.01)
	for cx: float in [-gx + 0.6, -gx + 3.2]:
		var cn := Vector3(signf(cx - (-gx + 1.9)), 0, 0)
		m.rect(Vector3(cx, 0, 0), Vector3.BACK if cn.x > 0.0 else Vector3.FORWARD, Vector3.UP, cn,
			minf((tz + 1.4) * cn.x, (tz + 3.4) * cn.x), maxf((tz + 1.4) * cn.x, (tz + 3.4) * cn.x), GIRDER_Y - 2.6, GIRDER_Y - 0.6, CELL.glass, 1.0, 910.0, 0.01)
	m.rect(Vector3(0, GIRDER_Y - 3.4, 0), Vector3.RIGHT, Vector3.BACK, Vector3.DOWN, -gx + 0.9, -gx + 2.9, tz + 2.2, tz + 3.4, CELL.glass, 1.0, 910.0, 0.01)
	m.tint = WHITE
	m.box(Vector3(-gx + 0.5, GIRDER_Y - 3.6, tz + 0.9), Vector3(-gx + 3.3, GIRDER_Y - 3.4, tz + 3.8), CELL.flashing, [], 0.8)   # its floor's rim
	m.tint = Color.WHITE
	var spreader_y: float = rng.randf_range(14.0, 30.0) if not boom_up else GIRDER_Y - 6.0
	m.tint = Color(0.5, 0.5, 0.5)
	for rx: float in [-1.6, 1.6]:
		for rz: float in [-1.0, 1.0]:
			LandmarkKit.member(m, Vector3(rx * 0.6, GIRDER_Y, tz + rz), Vector3(rx, spreader_y + 1.2, tz + rz * 1.2), 0.08, CELL.iron)
	m.tint = Color(1.15, 0.92, 0.35)   # the spreader's safety yellow
	m.box(Vector3(-6.1, spreader_y, tz - 1.2), Vector3(6.1, spreader_y + 1.2, tz + 1.2), CELL.flashing)
	_detail(m, root, boom_up, hinge, tip, dir, up_side, apex_z, gx, zl, zw, zb, tz)
	m.tint = Color.WHITE
	LandmarkKit.weather(m, 0, 0.0, 4.0)
	var mi := MeshInstance3D.new()
	mi.name = "crane"
	mi.mesh = m.commit(LandmarkKit.material(), [CELL.glass])
	root.add_child(mi)
	LandmarkKit.beacons(root, [Vector3(0, APEX_Y + 1.3, apex_z), tip + Vector3(0, 1.6, 0),
		Vector3(gx + 1.2, GIRDER_Y + 9.4, zb + 0.5)], 0.6)
	root.set_meta("height_m", maxf(APEX_Y + 1.0, tip.y + 2.0))
	root.set_meta("boom", "up" if boom_up else "down")
	return root


## The working detail that makes it read as a machine and not a sculpture: walkways with rails along
## both girders and the boom, the stair tower up the land leg, the festoon cable loops under the
## girder, sheaves at the apex, and the floods under the girders that light the lane all night.
static func _detail(m: MassMesh, root: Node3D, boom_up: bool, hinge: Vector3, tip: Vector3, dir: Vector3,
		up_side: Vector3, apex_z: float, gx: float, zl: float, zw: float, zb: float, tz: float) -> void:
	var hx: float = SPAN_M * 0.5
	var top: float = GIRDER_Y + 2.6
	m.tint = Color(0.62, 0.62, 0.6)
	# walkways: grating outboard of each girder, railed on the outside, the length of the girders
	for sx: float in [-1.0, 1.0]:
		var x0: float = (gx + 0.7) * sx
		var x1: float = (gx + 1.6) * sx
		m.box(Vector3(minf(x0, x1), top - 0.08, zb), Vector3(maxf(x0, x1), top, zw + 2.0), CELL.iron, [], 0.75)
		LandmarkKit.rail(m, Vector3(x1, top, zb), Vector3(x1, top, zw + 2.0), 1.1, 2.0, 0.03)
		# and along the boom, when it lies flat over the ship
		if not boom_up:
			LandmarkKit.rail(m, Vector3(3.4 * sx, hinge.y + 1.3, hinge.z + 1.0), Vector3(3.4 * sx, tip.y + 1.3, tip.z - 1.0), 1.1, 2.4, 0.03)
	# the stair tower: switchback flights up the outside of the land-side leg to the portal beam
	m.tint = Color(1.15, 0.92, 0.35)
	LandmarkKit.switchback(m, Vector3(-hx - 2.2, 0, zl + 1.2), Vector3.BACK, 0.0, GIRDER_Y - 1.5, 3.2, 0.9)
	m.tint = Color(0.62, 0.62, 0.6)
	# ties from the stair tower back to its leg every few landings
	var ty: float = 6.0
	while ty < GIRDER_Y - 2.0:
		LandmarkKit.member(m, Vector3(-hx - 1.0, ty, zl + 1.0), Vector3(-hx - 0.8, ty, zl + 1.0), 0.15, CELL.iron)
		LandmarkKit.member(m, Vector3(-hx - 1.0, ty, zl + 4.4), Vector3(-hx - 0.8, ty, zl + 0.8), 0.12, CELL.iron)
		ty += 7.2
	# festoon: the trolley's power and control cables hang in loops from carriers on a track, bunched
	# behind the trolley and stretched in front of it
	m.tint = Color(0.25, 0.25, 0.25)
	var fx: float = -gx - 0.2
	var z: float = zb + 1.0
	var gap: float = 1.2
	while z < tz - 3.0:
		var a := Vector3(fx, GIRDER_Y - 0.1, z)
		var b := Vector3(fx, GIRDER_Y - 0.1, z + gap)
		var sag: float = gap * 0.9
		m.tube([a, Vector3(fx, a.y - sag, z + gap * 0.5), b], [0.06, 0.06, 0.06], CELL.iron, false, 1.0, 4)
		z += gap
	m.box(Vector3(fx - 0.15, GIRDER_Y - 0.15, zb + 0.5), Vector3(fx + 0.15, GIRDER_Y, zw + 1.0), CELL.iron, [], 0.8)   # the festoon track
	# sheaves at the apex and the boom tip: drums the hoist ropes turn on
	m.tint = Color(0.5, 0.5, 0.5)
	for x: float in [-1.2, 1.2]:
		m.pipe(Vector3(x - 0.15, APEX_Y + 0.8, apex_z), Vector3(x + 0.15, APEX_Y + 0.8, apex_z), 0.7, CELL.iron, true)
		m.pipe(tip + Vector3(x - 0.15, 0.6, 0), tip + Vector3(x + 0.15, 0.6, 0), 0.6, CELL.iron, true)
	# floods under both girders and the portal beams, aimed down at the lanes and the ship
	var pts: Array = []
	var nrm: Array = []
	m.tint = Color(0.4, 0.4, 0.4)
	z = zl + 2.0
	while z < zw + 1.0:
		for sx: float in [-1.0, 1.0]:
			var p := Vector3((gx + 1.2) * sx, GIRDER_Y - 0.25, z)
			LandmarkKit.flood(m, p + Vector3.UP * 0.25, Vector3.DOWN, 0.45)
			pts.append(p - Vector3.UP * 0.01)
			nrm.append(Vector3.DOWN)
		z += 7.5
	for sx: float in [-1.0, 1.0]:
		for zz: float in [zl, zw]:
			var p := Vector3(hx * sx - sx * 1.2, GIRDER_Y - 3.25, zz)
			LandmarkKit.flood(m, p + Vector3.UP * 0.25, Vector3.DOWN, 0.45)
			pts.append(p - Vector3.UP * 0.01)
			nrm.append(Vector3.DOWN)
	if not boom_up:
		for k in 3:
			var p: Vector3 = hinge.lerp(tip, 0.3 + k * 0.3) + Vector3(0, -1.6, 0)
			LandmarkKit.flood(m, p + Vector3.UP * 0.25, Vector3.DOWN, 0.45)
			pts.append(p - Vector3.UP * 0.01)
			nrm.append(Vector3.DOWN)
	m.tint = Color.WHITE
	LandmarkKit.lamps(root, pts, nrm, 0.7, LandmarkKit.SODIUM, "floods")
