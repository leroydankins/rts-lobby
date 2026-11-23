class_name NavComponent
extends NavigationAgent3D

var parent: Entity
var is_navigating: bool;
@export var sync_state: PackedByteArray:
	get:
		var sync_array: PackedByteArray;
		sync_array.resize(4)
		sync_array.encode_u8(0,is_navigating)
		return sync_array;
	set(value):
		assert(typeof(value) == TYPE_PACKED_BYTE_ARRAY and value.size() == 4, "Invalid 'sync_state' array type or size (must be TYPE_PACKED_BYTE_ARRAY of size 4).")
		is_navigating = value.decode_u8(0);

var physics_delta: float;
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	parent = get_parent();
	var agent: RID = get_rid()
	# Enable avoidance
	NavigationServer3D.agent_set_avoidance_enabled(agent, true)
	# Create avoidance callback
	NavigationServer3D.agent_set_avoidance_callback(agent, Callable(self, "_avoidance_done"))
	## Switch to not avoidance
	#NavigationServer3D.agent_set_use_3d_avoidance(agent, false)
	var _n: int = velocity_computed.connect(Callable(_on_velocity_computed));
	pass;

func _physics_process(delta: float) -> void:
	#only do stuff if we are
	#1. the multipalyer authority
	#2. we are currently navigating around or moving
	var new_velocity: Vector3;
	var next_path_position: Vector3;
	var current_agent_position: Vector3;
	physics_delta = delta
	if(!is_multiplayer_authority()):
		return;
	if NavigationServer3D.map_get_iteration_id(get_navigation_map()) == 0:
		return
	if(is_navigation_finished()):
		return;
	if(is_navigating):
		current_agent_position= parent.global_position
		next_path_position= get_next_path_position()
		new_velocity = current_agent_position.direction_to(next_path_position) * parent.speed
	else:
		new_velocity = Vector3.ZERO
	if avoidance_enabled:
		set_velocity(new_velocity);
	else:
		_on_velocity_computed(new_velocity)

func _on_velocity_computed(safe_velocity: Vector3) -> void:
	if(!is_navigating):
		return;
	parent.global_position = parent.global_position.move_toward(parent.global_position + safe_velocity, physics_delta * parent.speed)

func actor_setup() -> void:
	#wait for the first physics frame so the navigation server can sync
	await get_tree().physics_frame;
	#dont do anything in this because we arent moving right away
