class_name UnitTrainerComponent
extends Node3D
@onready var parent: Building = get_parent();
#constant used for spawning
const SPAWN_DISTANCE: int = 3;
const CONSTRUCTION_COMPLETE: int = 10;
#const BUILD_LIMIT: int = 8;

@export var build_time: int;
@export var build_item: Dictionary;
@export var build_queue: Array[Dictionary];
@export var build_progress: float;
@export var build_speed_mult: float = 1;

var game: GameScene;
var entity_holder: EntityHolder;
var action_log: ActionLog = preload("uid://wgm62a18h2ce")
var player_data: PlayerData;

func _ready() ->void:
	game = get_tree().get_first_node_in_group("game");
	entity_holder = get_tree().get_first_node_in_group("entity_holder");
	player_data = game.player_data_manager.player_data_dict[parent.color];

## Used to check before actually appending
func can_add_build() -> bool:
	# Subtract 1 because the build queue does not include the build item
	if(build_queue.size() >= GlobalConstants.BUILD_LIMIT - 1):
		return false
	else: return true;

## Does not return bool because it is an action, we will push an ERROR if we are unable to accept this
func add_build(build_dic: Dictionary) ->void:
	# Subtract 1 because the build queue does not include the build item
	if(build_queue.size() >= GlobalConstants.BUILD_LIMIT - 1):
		push_error("The game took in an actualy unit than it was supposed to")
	# Quality checks are done above this at the Building level currently
	build_queue.append(build_dic)

## called in process of the building
func build(delta: float) -> void:
	# If we dont have an item to build
	if (build_item == null || build_item.is_empty()):
		# if we have something in the queue, start it
		if(!build_queue.is_empty()):
			start_build();
		return;
		# add to progress of build
	if(build_progress < build_time):
		build_progress += 1 * delta * build_speed_mult;
	else:
		# rpc call build item
		finish_build();
		pass;

func start_build() -> void:
	# When we start a build, assign the dictionary to build_item and get rid of it in the queue
	build_item = build_queue.pop_front()
	print(build_item)
	# if there was nothing in the queue then we just close out our build data
	if (build_item == null || build_item.is_empty()):
		build_time = 0;
		build_progress = 0;
		return;
	assert(build_item.has("build_time")) # assert to make sure no bug occurred from building
	build_time = build_item.build_time;

func finish_build() -> void:
	if (!is_multiplayer_authority()):
		return;
	if(build_item.has("file_path")):
		if(!player_data.has_supply_for(build_item["supply"])):
			# Cannot spawn the unit yet, hold off
			# Set unable to finish build
			return;
		spawn_unit(build_item["file_path"]);
	elif (build_item.has("upgrade")):
		#match upgrade int
		#call game.update player upgrades
		#10/8/26 call updated PlayerData?
		pass;
	elif (build_item.has("research")):
		#call game.update player research
		#argument is array [player_id,race_id,research_id]
		pass;
	#reset build characteristics
	build_item = {};
	build_time = 0;
	build_progress = 0;
	if (!build_queue.is_empty()):
		start_build();

# TEMPORARY, MOVE THIS TO BE ACTION CALLED VIA A COMMAND REQUEST HANDLE COMMAND
# i did
## Should these be called via RPC? Do not believe so since this is being handled as a command from the building sent from [CommandController]
func cancel_build(p_int: int) -> void:
	var queued: Dictionary
	var cost_arr: Array;
	## The slotting starts at 1 because slot 0 is the [member UnitTrainerComponent.build_item] and not in the [member UnitTrainerComponent.build_queue]
	var slot_num: int = p_int - 1
	#refund the cost if you are clearing out the queue
	if(!is_multiplayer_authority()):
		return;
	if(build_item.is_empty()):
		return;
	# If it is the build item in progress
	if(p_int == 0):
		cost_arr = build_item["cost"]
		get_tree().call_group("player_data_manager","refund_resources",parent.color,cost_arr)
		build_item = {};
		build_time = 0;
		build_progress = 0;
		if (!build_queue.is_empty()):
			start_build();
	# It is a queued build item
	else:
		queued = build_queue.pop_at(slot_num);
		cost_arr = queued["cost"]
		get_tree().call_group("player_data_manager","refund_resources",parent.color,cost_arr)


## Spawn function called by multiplayer authority only [br][br]
## Creates spawning dictionary for the unit but does NOT instantiate here, has to check if supply is allowed otherwise it waits
## Will build command for the unit if the building has a pre-set target unit or location [br]
func spawn_unit(filepath: String) -> void:
	## Initial vector2 used to determine which position to spawn player
	var start_vector: Vector2 = Vector2(global_position.x, global_position.z)
	var end_vector: Vector2 = start_vector + Vector2.ONE;
	## Final vector from parent position
	var final_vector: Vector2
	var spawn_position: Vector3
	var spawn_dict: Dictionary;
	## any command you want the unit to have at start
	var cmd: Dictionary;
	if (!is_multiplayer_authority()): # Will call RPC to sync with all players
		return;

	if(parent.target != null):
		end_vector = Vector2(parent.target.global_position.x, parent.target.global_position.z);
		# Update command to target the unit the parent is targeting
		cmd = GlobalConstants.TARGET_UNIT_DICTIONARY.duplicate();
		# assign target by getting path
		cmd["target_node_path"] = parent.target.get_path();
	elif(parent.target_location != Vector3.ZERO):
		end_vector = Vector2(parent.target_location.x, parent.target_location.z);
		cmd = GlobalConstants.MOVE_TO_DICTIONARY.duplicate();
		cmd["location"] = parent.target_location;

	final_vector= (end_vector - start_vector).normalized() * SPAWN_DISTANCE;
	spawn_position= Vector3(global_position.x + final_vector.x, global_position.y, global_position.z + final_vector.y)    ;
	spawn_dict = {
	"file_path" = filepath,
	"team" = parent.team,
	"position" = spawn_position,
	"color" = parent.color
	}
	# Resource Depot is checked as a property in the entity when they are instantaited in entity holder
	if(parent.building_type.has(GlobalConstants.BuildingType.DEPOT)):
		spawn_dict["resource_depot"] = parent.get_path(); #set path of this unit in the tree for RPC call

	entity_holder.instantiate_entity.rpc(spawn_dict, cmd); # call this on every player
