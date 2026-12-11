class_name BagView
extends Node3D
## The diegetic inventory. 03_player_and_controls.md, Inventory: the player looks down into the
## open bag and the items lie there as small objects with labels; looking at one and pressing
## interact takes it out. Secondary toggles the list view (accessibility).

const BAG_SIZE: Vector3 = Vector3(0.55, 0.22, 0.36)
const LOOK_DOWN_DEG: float = -58.0

var player: Player
var is_open: bool = false
var _list_panel: PanelContainer
var _list_label: Label
var _saved_pitch: float


func _init(p: Player) -> void:
	player = p


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	is_open = true
	Events.sound_cue.emit(&"bag_open", Vector3.INF)
	_saved_pitch = player.head.rotation.x
	var tw: Tween = create_tween()
	tw.tween_property(player.head, "rotation:x", deg_to_rad(LOOK_DOWN_DEG), 0.25).set_trans(Tween.TRANS_SINE)
	_rebuild()


func close() -> void:
	is_open = false
	Events.sound_cue.emit(&"bag_close", Vector3.INF)
	var tw: Tween = create_tween()
	tw.tween_property(player.head, "rotation:x", _saved_pitch, 0.25).set_trans(Tween.TRANS_SINE)
	for c: Node in get_children():
		c.queue_free()
	if _list_panel:
		_list_panel.visible = false


func toggle_list() -> void:
	_ensure_list()
	_list_panel.visible = not _list_panel.visible
	_refresh_list()


## Lays the contents out in the bag: bag items in a grid, pockets along the front edge.
func _rebuild() -> void:
	for c: Node in get_children():
		c.queue_free()
	var feet: Transform3D = Transform3D(player.global_basis, player.global_position)
	global_transform = feet * Transform3D(Basis(), Vector3(0.0, 0.75, -0.5))
	var shell := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(BAG_SIZE.x, 0.02, BAG_SIZE.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.16, 0.22)
	mat.roughness = 1.0
	box.material = mat
	shell.mesh = box
	add_child(shell)
	var label := Label3D.new()
	label.text = "%s  %.0f / %.0f L   %.1f kg" % [String(player.inventory.bag_kind).capitalize(), player.inventory.bag_used_l(), player.inventory.bag_capacity_l(), player.inventory.weight_kg()]
	label.font_size = 24
	label.pixel_size = 0.0012
	label.position = Vector3(0, 0.02, -BAG_SIZE.z * 0.5 - 0.03)
	label.rotation_degrees.x = -60
	add_child(label)
	_lay_out(player.inventory.bag, Vector3(-BAG_SIZE.x * 0.5 + 0.07, 0.03, -BAG_SIZE.z * 0.5 + 0.08), 4)
	_lay_out(player.inventory.pockets, Vector3(-BAG_SIZE.x * 0.5 + 0.06, 0.03, BAG_SIZE.z * 0.5 + 0.06), 6)
	_refresh_list()


func _lay_out(list: Array[Dictionary], origin: Vector3, per_row: int) -> void:
	for i: int in list.size():
		var e: Dictionary = list[i]
		var def: ItemDef = ItemDb.get_item(e.id)
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.position = origin + Vector3((i % per_row) * 0.13, 0.0, (i / per_row) * 0.11)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		# Shrunk so a laptop and a key both fit the tray; the list view has true sizes.
		bm.size = def.graybox_size.clamp(Vector3.ONE * 0.02, Vector3(0.11, 0.06, 0.09))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = def.graybox_color
		mat.roughness = 1.0
		bm.material = mat
		m.mesh = bm
		body.add_child(m)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.11, 0.08, 0.09)
		col.shape = shape
		body.add_child(col)
		var slot := BagSlot.new()
		slot.item_id = e.id
		slot.bag_view = self
		body.add_child(slot)
		var l := Label3D.new()
		l.text = def.display_name + ("" if int(e.count) == 1 else " x%d" % int(e.count))
		l.font_size = 18
		l.pixel_size = 0.001
		l.position = Vector3(0, 0.05, 0)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		body.add_child(l)
		add_child(body)


## Takes one out: one- and two-handed things go to the hands, pocket things drop at your feet.
func take_out(id: StringName) -> void:
	var def: ItemDef = ItemDb.get_item(id)
	if def.hands > 0 and player.carrier.is_holding():
		return
	Events.sound_cue.emit(&"item_take", Vector3.INF)
	if not player.inventory.remove(id):
		return
	var spot := Transform3D(Basis(), player.global_position + (-player.global_basis.z) * 0.5 + Vector3.UP * 0.9)
	var body: RigidBody3D = Pickup.spawn(id, player.get_parent(), spot)
	if def.hands > 0:
		player.carrier.hold(body, def)
		close()
	else:
		_rebuild()


func _ensure_list() -> void:
	if _list_panel:
		return
	var layer := CanvasLayer.new()
	add_sibling(layer)
	_list_panel = PanelContainer.new()
	_list_panel.position = Vector2(40, 40)
	_list_label = Label.new()
	_list_label.add_theme_font_size_override("font_size", 20)
	_list_panel.add_child(_list_label)
	layer.add_child(_list_panel)


func _refresh_list() -> void:
	if _list_panel == null or not _list_panel.visible:
		return
	var inv: Inventory = player.inventory
	var lines: PackedStringArray = ["POCKETS (%d / %d)" % [inv.pockets.size(), Inventory.POCKET_SLOTS]]
	for e: Dictionary in inv.pockets:
		lines.append("  %s x%d" % [ItemDb.get_item(e.id).display_name, int(e.count)])
	lines.append("BAG: %s  %.1f / %.0f L" % [String(inv.bag_kind).capitalize(), inv.bag_used_l(), inv.bag_capacity_l()])
	for e: Dictionary in inv.bag:
		var d: ItemDef = ItemDb.get_item(e.id)
		lines.append("  %s x%d   %.1f L  %.1f kg" % [d.display_name, int(e.count), d.volume_l, d.weight_kg])
	lines.append("Carrying %.1f kg" % inv.weight_kg())
	_list_label.text = "\n".join(lines)
