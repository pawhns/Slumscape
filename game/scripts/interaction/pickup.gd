class_name Pickup
extends Interactable
## Something you can take. Child of a RigidBody3D. Pocket items go straight to inventory;
## one- and two-handed items go to the hands. Also makes the impact noise when it lands
## or is thrown (05_npc_ai.md: dropped object 5 to 12 m by weight), and breaks windows it hits hard.

@export var item_id: StringName
@export var min_impact_speed: float = 1.5
@export var smash_speed: float = 3.5

var item: ItemDef


func _ready() -> void:
	super()
	item = ItemDb.get_item(item_id)
	var body: RigidBody3D = get_parent()
	body.mass = maxf(0.1, item.weight_kg)
	body.contact_monitor = true
	body.max_contacts_reported = 2
	body.body_entered.connect(_on_body_entered)
	claim(body)


## Builds a graybox world pickup for an item. The model replaces the box once it exists.
static func spawn(id: StringName, parent: Node, xform: Transform3D) -> RigidBody3D:
	var def: ItemDef = ItemDb.get_item(id)
	var body := RigidBody3D.new()
	body.name = String(id)
	body.collision_layer = 4
	body.collision_mask = 1 | 4
	var mesh := MeshInstance3D.new()
	if def.model:
		mesh.add_child(def.model.instantiate())
	else:
		var box := BoxMesh.new()
		box.size = def.graybox_size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = def.graybox_color
		mat.roughness = 1.0
		box.material = mat
		mesh.mesh = box
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = def.graybox_size
	col.shape = shape
	body.add_child(col)
	var p := Pickup.new()
	p.item_id = id
	body.add_child(p)
	parent.add_child(body)
	body.global_transform = xform
	return body


func get_label(player: Player) -> String:
	if item.hands > 0 and player.carrier.is_holding():
		return "Hands full"
	var verb: String = "Take" if item.hands == 0 else "Pick up"
	if item.weight_kg >= 1.0:
		return "%s (%s, %d kg)" % [verb, item.display_name, roundi(item.weight_kg)]
	return "%s (%s)" % [verb, item.display_name]


func interact(player: Player, _careful: bool) -> void:
	if item.hands == 0:
		if player.inventory.add(item) != &"":
			get_parent().queue_free()
		return
	if not player.carrier.is_holding():
		player.carrier.hold(get_parent(), item)


func _on_body_entered(other: Node) -> void:
	var body: RigidBody3D = get_parent()
	var speed: float = body.linear_velocity.length()
	if speed < min_impact_speed:
		return
	var w: Interactable = Interactable.from_collider(other)
	if w is SashWindow and speed >= smash_speed:
		(w as SashWindow).smash()
	var base: float = lerpf(5.0, 12.0, clampf(item.weight_kg / 30.0, 0.0, 1.0))
	var mult: float = Player.surface_mult(Surfaces.of(other))
	NoiseEvent.emit(&"impact", body.global_position, base * mult * clampf(speed / 4.0, 0.5, 1.0), body, &"impact_hard" if item.weight_kg > 4.0 else &"impact_soft")
