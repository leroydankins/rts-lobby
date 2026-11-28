class_name AggroComponent
extends Area3D
signal aggrod(enemy: Entity);

@onready var parent: Entity = get_parent();
@onready var col: CollisionShape3D = $CollisionShape3D
@export var aggro_range: int;
@export var can_aggro: bool = false;
@export var auto_aggro: bool = true;
var enemy_array: Array[Entity] = [];

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var _n: int;
	(col.shape as CylinderShape3D).radius = aggro_range;
	_n = area_entered.connect(on_aggro_entered);
	_n = body_entered.connect(on_aggro_entered);
	_n = area_exited.connect(on_aggro_exited);
	_n = body_exited.connect(on_aggro_exited);
	if(auto_aggro):
		can_aggro = true;
	pass # Replace with function body.

func on_aggro_entered(body: Node3D) ->void:
	if(!is_multiplayer_authority()):
		return
	if body is Entity:
		if (body as Entity).team == parent.team:
			return;
		#should always be something interactable because its my god damn setting!
		enemy_array.append(body);
		aggrod.emit(body);


func on_aggro_exited(body: Node3D) ->void:
	if(!is_multiplayer_authority()):
		return
	if body is Entity:
		if (body as Entity).team == parent.team:
			return;
		for i: int in enemy_array.size():
			if (body == enemy_array[i]):
				enemy_array.remove_at(i);
				break;

func _process(_delta: float) -> void:
	if(can_aggro):
		if (!enemy_array.is_empty()):
			print(can_aggro)
			aggrod.emit(enemy_array[0])
