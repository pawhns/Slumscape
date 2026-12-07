class_name BagSlot
extends Interactable
## An item lying in the open bag view.

var item_id: StringName
var bag_view: BagView


func _ready() -> void:
	super()
	claim(get_parent() as CollisionObject3D)


func get_label(_player: Player) -> String:
	return "Take out (%s)" % ItemDb.get_item(item_id).display_name


func interact(_player: Player, _careful: bool) -> void:
	bag_view.take_out(item_id)
