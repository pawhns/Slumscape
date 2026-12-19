class_name HallDressing
extends RefCounted
## The things that make a walk-up's stair hall read as lived in (bible 11 "Walk-up layouts"): a bank
## of mailboxes and the buzzer panel just inside the street door, a radiator in the entry hall, a
## bare bulb in a ceiling fixture on every landing, and a mat outside each flat's door with its
## number plate. All of it goes into the floor's shell (one draw call) except the bulb.
##
## Works in a WalkupKit.Frame: u across from the stair-side party wall, d back from the front wall.

const MAILBOX_W: float = 0.24
const MAILBOX_H: float = 0.32
const MAILBOX_D: float = 0.1


## Ground-floor entry: mailboxes (one per flat) and the buzzer on the party wall by the street
## door, a radiator further along under the flight's start. d_end is where the entry hall ends.
## parent: where the modelled radiator goes (tuning hall_radiator_scene); without one it is drawn
## into the shell as boxes.
static func entry(shell: ShellMesh, f: WalkupKit.Frame, y: float, flats: int, d_end: float, t: HouseInteriorTuning,
		parent: Node3D = null) -> void:
	var d0: float = 0.5
	var cols: int = mini(flats, 4)
	var rows: int = ceili(float(flats) / cols)
	var base: float = y + 1.15
	for k: int in flats:
		var c: int = k % cols
		var r: int = k / cols
		var da: float = d0 + c * (MAILBOX_W + 0.02)
		var ya: float = base + r * (MAILBOX_H + 0.02)
		f.box(shell, 0, ya, da, MAILBOX_D, ya + MAILBOX_H, da + MAILBOX_W, t.mailbox_color, false)
		# the name slot and the little window, darker
		f.box(shell, MAILBOX_D, ya + MAILBOX_H - 0.08, da + 0.04, MAILBOX_D + 0.005, ya + MAILBOX_H - 0.05, da + MAILBOX_W - 0.04, Color(0.12, 0.1, 0.08), false)
	# the buzzer panel beside the mailboxes, a button per flat
	var bd: float = d0 + cols * (MAILBOX_W + 0.02) + 0.12
	f.box(shell, 0, y + 1.3, bd, 0.03, y + 1.3 + 0.06 * flats + 0.1, bd + 0.12, Color(0.6, 0.58, 0.55), false)
	for k: int in flats:
		var by: float = y + 1.35 + 0.06 * k
		f.box(shell, 0.03, by, bd + 0.04, 0.045, by + 0.03, bd + 0.07, Color(0.15, 0.14, 0.13), false)
	# a radiator against the party wall, short of the stair
	var rd0: float = maxf(bd + 0.4, d_end - 1.5)
	if rd0 + 0.9 < d_end - 0.1:
		if parent != null and t.hall_radiator_scene != "":
			radiator_piece(parent, f, 0.05, y, rd0, rd0 + 0.9, t)
		else:
			radiator(shell, f, 0.05, y, rd0, rd0 + 0.9, t)


## The modelled radiator against the wall at plan u (its back u metres off it), centred between d0
## and d1, its front into the hall, in the hall's paint.
static func radiator_piece(parent: Node3D, f: WalkupKit.Frame, u: float, y: float, d0: float, d1: float, t: HouseInteriorTuning) -> void:
	var n: Node3D = (load(t.hall_radiator_scene) as PackedScene).instantiate()
	n.name = "hall_radiator"
	var depth: float = 0.2   # furn_radiator_a's depth, front to back
	n.basis = Basis.looking_at(-f.u_dir, Vector3.UP)
	n.position = f.p(u + depth * 0.5, y, (d0 + d1) * 0.5)
	if n.has_method("set_tint"):
		n.call("set_tint", t.radiator_color)
	parent.add_child(n)


## A cast-iron radiator against a wall at plan u (its back), running d0 to d1.
static func radiator(shell: ShellMesh, f: WalkupKit.Frame, u: float, y: float, d0: float, d1: float, t: HouseInteriorTuning) -> void:
	f.box(shell, u, y + 0.08, d0, u + 0.18, y + 0.68, d1, t.radiator_color)
	f.box(shell, u + 0.02, y, d0 + 0.03, u + 0.16, y + 0.08, d0 + 0.08, t.radiator_color, false)
	f.box(shell, u + 0.02, y, d1 - 0.08, u + 0.16, y + 0.08, d1 - 0.03, t.radiator_color, false)


## The mat and the number plate at a flat door in a wall along d at plan u = wall_u, the hall on
## the low-u side. n is the flat's number, its colour picks the mat.
static func flat_door(shell: ShellMesh, f: WalkupKit.Frame, wall_u: float, y: float, at: float, w: float, n: int, t: HouseInteriorTuning) -> void:
	mat(shell, f, wall_u - 0.5, at - w * 0.4, wall_u - 0.06, at + w * 0.4, y, n, t)
	# brass plate beside the frame, at eye height, on the hall face
	var pd: float = at + w * 0.5 + 0.08
	f.box(shell, wall_u - 0.005 - t.partition_m * 0.5, y + 1.5, pd, wall_u - t.partition_m * 0.5, y + 1.6, pd + 0.08, t.mailbox_color, false)


## A doormat over plan rect (u0, d0)-(u1, d1), coloured by flat number n.
static func mat(shell: ShellMesh, f: WalkupKit.Frame, u0: float, d0: float, u1: float, d1: float, y: float, n: int, t: HouseInteriorTuning) -> void:
	var c: Color = t.mat_colors[posmod(hash(n * 7919), t.mat_colors.size())] if t.mat_colors.size() > 0 else Color(0.3, 0.25, 0.2)
	f.box(shell, u0, y, d0, u1, y + 0.015, d1, c, false)


## The landing's ceiling fixture and its bulb, at plan (u, d) under the ceiling at top. Returns
## the light (named "hall_lamp"), already under parent. Always lit: halls burn all night.
static func bulb(shell: ShellMesh, parent: Node3D, f: WalkupKit.Frame, u: float, d: float, top: float, t: HouseInteriorTuning) -> OmniLight3D:
	f.box(shell, u - 0.12, top - 0.04, d - 0.12, u + 0.12, top, d + 0.12, Color(0.75, 0.72, 0.66), false)
	f.box(shell, u - 0.07, top - 0.14, d - 0.07, u + 0.07, top - 0.04, d + 0.07, Color(0.95, 0.9, 0.78), false)
	var lamp := OmniLight3D.new()
	lamp.name = "hall_lamp"
	lamp.position = f.p(u, top - 0.25, d)
	lamp.light_color = t.hall_bulb_color
	lamp.light_energy = t.hall_bulb_energy
	lamp.omni_range = t.hall_bulb_range_m
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = t.lamp_fade_begin_m
	lamp.distance_fade_length = 5.0
	parent.add_child(lamp)
	return lamp
