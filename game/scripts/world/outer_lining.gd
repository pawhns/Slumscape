class_name OuterLining
extends RefCounted

const FRAME_M: float = 0.06 ## the body's window frame bars (HouseMass), the sash fits between them
const SASH_SETBACK_M: float = 0.12 ## the body's glass sits this far in from the wall face (reveal_m)
## The interior's lining of the house body's side and back walls (HouseMass), left open where the
## body has a window or door on that floor (mass_anchors), so the rear and side windows show from
## inside and the rooms show through them. The body's back door gets a shut leaf's back, as the
## front does when no leaf hangs. Works in a WalkupKit.Frame; holes come from
## RowhouseInterior._body_holes.


## The lining between plan u = ua and ub (one side wall), from d0 to d1, open at that side's windows.
static func side(shell: ShellMesh, f: WalkupKit.Frame, holes: Dictionary, ua: float, ub: float, d0: float, d1: float,
		y: float, top: float, col: Color) -> void:
	var mid: float = (ua + ub) * 0.5
	var cuts: Array = []
	for a: Dictionary in holes.side:
		var rel: Vector3 = (a.o as Vector3) - f.origin
		var u: float = rel.dot(f.u_dir)
		if (u < 0.0) != (mid < 0.5):   # the anchor is on the other side wall
			continue
		cuts.append({"c": rel.dot(f.d_dir), "w": float(a.w), "bottom": (a.o as Vector3).y, "top": (a.o as Vector3).y + float(a.h)})
	for r: Array in _solid(d0, d1, y, top, cuts):
		f.box(shell, ua, r[2], r[0], ub, r[3], r[1], col)


## The back wall's lining, plan u ua to ub, d0 to d1 (d0 its room face), open at the rear windows;
## the back door's opening is closed by the shut leaf's back.
static func back(shell: ShellMesh, f: WalkupKit.Frame, holes: Dictionary, ua: float, ub: float, d0: float, d1: float,
		y: float, top: float, col: Color) -> void:
	var cuts: Array = []
	for a: Dictionary in holes.rear:
		var rel: Vector3 = (a.o as Vector3) - f.origin
		var c: Dictionary = {"c": rel.dot(f.u_dir), "w": float(a.w), "bottom": (a.o as Vector3).y, "top": (a.o as Vector3).y + float(a.h)}
		cuts.append(c)
		if a.kind == "door":
			var dt: float = minf(c.top, top)
			f.box(shell, c.c - c.w * 0.5, c.bottom, d1 - InteriorAssembler.DOOR_BACK_M, c.c + c.w * 0.5, dt, d1,
				InteriorAssembler.DOOR_COLOR)
	for r: Array in _solid(ua, ub, y, top, cuts):
		f.box(shell, r[0], r[2], d0, r[1], r[3], d1, col)


## The solid parts of a wall from a to b along it and y to top, with openings {c, w, bottom, top}:
## [a, b, y0, y1] rects, column by column between the openings' edges.
static func _solid(a: float, b: float, y: float, top: float, holes: Array) -> Array:
	var lo: float = minf(a, b)
	var hi: float = maxf(a, b)
	var cuts: Array[float] = [lo, hi]
	for h: Dictionary in holes:
		cuts.append(clampf(h.c - h.w * 0.5, lo, hi))
		cuts.append(clampf(h.c + h.w * 0.5, lo, hi))
	cuts.sort()
	var out: Array = []
	for i: int in cuts.size() - 1:
		var p: float = cuts[i]
		var q: float = cuts[i + 1]
		if q - p < 0.001:
			continue
		var m: float = (p + q) * 0.5
		var gaps: Array = []
		for h: Dictionary in holes:
			if absf(m - float(h.c)) < float(h.w) * 0.5:
				gaps.append([clampf(h.bottom, y, top), clampf(h.top, y, top)])
		gaps.sort_custom(func(g0: Array, g1: Array) -> bool: return g0[0] < g1[0])
		gaps.append([top, top])
		var from: float = y
		for g: Array in gaps:
			if g[0] - from > 0.001:
				out.append([p, q, from, g[0]])
			from = maxf(from, g[1])
	return out


## Plan rects in front of the fire-escape windows, depth deep into the room from the back wall at d.
## The body's windows on this floor as plan strips 0.6 m into the room (side walls at u = 0 and
## width, the back wall at depth), each with its sill height above the floor at y: tall fitted pieces
## (a fridge, a stove's backguard) keep out of them. A door is skipped (doorway clearances cover it).
static func window_spans(holes: Dictionary, f: WalkupKit.Frame, y: float, width: float, depth: float) -> Array:
	var out: Array = []
	for a: Dictionary in holes.side:
		var rel: Vector3 = (a.o as Vector3) - f.origin
		var u: float = rel.dot(f.u_dir)
		var c: float = rel.dot(f.d_dir)
		var w: float = float(a.w)
		var u0: float = 0.0 if u < width * 0.5 else width - 0.6
		out.append({"rect": Rect2(u0, c - w * 0.5, 0.6, w), "sill": (a.o as Vector3).y - y})
	for a: Dictionary in holes.rear:
		if a.get("kind", "") == "door":
			continue
		var rel2: Vector3 = (a.o as Vector3) - f.origin
		var cu: float = rel2.dot(f.u_dir)
		out.append({"rect": Rect2(cu - float(a.w) * 0.5, depth - 0.6, float(a.w), 0.6), "sill": (a.o as Vector3).y - y})
	return out


## The front windows on this floor (the facade's holes, InteriorAssembler.front_wall) as window_spans
## does the rear and side ones: {rect, sill} in plan space, the rect on the front wall (d = 0) reaching
## 0.6 m into the room. Doors are left out.
static func front_spans(holes: Array, f: WalkupKit.Frame, y: float) -> Array:
	var out: Array = []
	for h: Dictionary in holes:
		if h.door:
			continue
		var u: float = (Vector3(float(h.x), 0.0, f.origin.z) - f.origin).dot(f.u_dir)
		out.append({"rect": Rect2(u - float(h.w) * 0.5, 0.0, float(h.w), 0.6), "sill": float(h.bottom) - y})
	return out


static func fire_window_clearances(house: Node3D, holes: Dictionary, f: WalkupKit.Frame, d: float, depth: float) -> Array[Rect2]:
	var keys: Array = (house.get_meta("fire_escape", {}) as Dictionary).get("window_keys", [])
	var out: Array[Rect2] = []
	for a: Dictionary in holes.rear:
		if keys.has(a.key):
			var u: float = ((a.o as Vector3) - f.origin).dot(f.u_dir)
			out.append(Rect2(u - float(a.w) * 0.5 - 0.1, d - depth, float(a.w) + 0.2, depth))
	return out


## Plan rects in front of the body's back doors on this floor (the shut leaf OuterLining.back draws),
## depth deep into the room from the back wall at d: a door no one uses still reads as a door, so
## nightstands keep out of it (window_spans leaves doors to the doorway clearances, and the
## planner's clearances only know its own walls' doors). Not in the doorway clearances: there it
## cost four ground-floor bedrooms their bed.
static func rear_door_clearances(holes: Dictionary, f: WalkupKit.Frame, d: float, depth: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for a: Dictionary in holes.rear:
		if a.get("kind", "") == "door":
			var u: float = ((a.o as Vector3) - f.origin).dot(f.u_dir)
			out.append(Rect2(u - float(a.w) * 0.5 - 0.1, d - depth, float(a.w) + 0.2, depth))
	return out


## Each rear window that opens onto the fire escape (house meta fire_escape.window_keys) gets a real
## SashWindow: the body's collider is open there (sill to head), so the lower sash carries the
## collider and slides up to let the player climb out, and a fixed upper pane closes the rest. The
## body's own glass and frame stay drawn; this adds the sash's rail and the colliders.
static func fire_windows(unit: Node3D, house: Node3D, holes: Dictionary) -> void:
	var fe: Dictionary = house.get_meta("fire_escape", {})
	var keys: Array = fe.get("window_keys", [])
	for a: Dictionary in holes.rear:
		if not keys.has(a.key):
			continue
		var out: Vector3 = a.out
		var right: Vector3 = a.right
		var w: float = float(a.w) - FRAME_M * 2.0       # between the body's frame bars
		var h: float = float(a.h)
		var sh_h: float = h * 0.5 - 0.025 - FRAME_M     # the lower sash: frame to the meeting rail
		var root := Node3D.new()
		root.name = "fire_window_%s" % String(a.key).replace(":", "_")
		root.basis = Basis(right, Vector3.UP, out)
		root.position = (a.o as Vector3) - out * (SASH_SETBACK_M + 0.02)   # just inside the body's upper pane
		unit.add_child(root)
		var sash := AnimatableBody3D.new()
		sash.name = "sash"
		sash.position = Vector3(0, FRAME_M + sh_h * 0.5, 0)
		root.add_child(sash)
		var glass := MeshInstance3D.new()   # nearly clear: the body's glass is what reads
		var gm := BoxMesh.new()
		gm.size = Vector3(w, sh_h, 0.03)
		glass.mesh = gm
		glass.transparency = 0.85
		sash.add_child(glass)
		var scs := CollisionShape3D.new()
		var ssh := BoxShape3D.new()
		ssh.size = gm.size
		scs.shape = ssh
		sash.add_child(scs)
		var rail := MeshInstance3D.new()   # the sash's top rail, which visibly rides up
		var rm := BoxMesh.new()
		rm.size = Vector3(w, 0.05, 0.05)
		rail.mesh = rm
		rail.position = Vector3(0, sh_h * 0.5 - 0.025, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.83, 0.78)
		rail.material_override = mat
		sash.add_child(rail)
		var upper := StaticBody3D.new()   # the fixed top pane: the body's glass shows it
		upper.name = "upper_pane"
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(w, h * 0.5, 0.03)
		cs.shape = sh
		cs.position = Vector3(0, h * 0.75, 0.05)
		upper.add_child(cs)
		root.add_child(upper)
		var win := SashWindow.new()
		win.name = "window"
		win.state = &"locked"   # latched from inside, as tenants keep them
		win.sash = sash
		win.glass = glass
		win.inside_dir = Vector3.FORWARD
		win.lift_m = sh_h - 0.02
		win.position = Vector3(0, h * 0.5, 0)
		root.add_child(win)
