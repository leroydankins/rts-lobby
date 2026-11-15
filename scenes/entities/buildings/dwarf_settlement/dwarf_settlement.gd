class_name Settlement
extends Building

#@export var highlight_mesh: MeshInstance3D;
#@export var health_component: HealthComponent;
@onready var unit_trainer_component: UnitTrainerComponent = get_node("UnitTrainerComponent");
@onready var mesh_node: Node3D = $MeshNode
@onready var body_mesh: MeshInstance3D = $MeshNode/BodyMesh

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
var game: GameScene;
var entity_holder: EntityHolder;
var player_data_manager: PlayerDataManager;
var action_log: ActionLog = preload("uid://wgm62a18h2ce")

#resources (body mesh)
const DS_BUILT:BoxMesh = preload("uid://bgbo6jbsedpk1")
const DS_UNBUILT: BoxMesh = preload("uid://ckom4tg5rygej")


##export so that in test environment everything is ok
#@export_category("Test Environment Variables")
#@export var team: int = 0;
#@export var color: int = 0;



#export for syncing
@export_group("Hidden sync'd categories")
@export var target_location: Vector3;
@export var target: Node3D;


## Shows commands that the unit can take
var cmd_dict: Dictionary[int, Dictionary] = {
	0: {},
	1: GlobalConstants.TRAIN_DWARF_WORKER_DICTIONARY,
	2: GlobalConstants.TRAIN_DWARF_SCOUT_DICTIONARY,
	3: {},
	4: {},
	5: {},
	6: {},
	7: {},
	8: {},
	9: {},
	10:{},
	11: GlobalConstants.CANCEL_ACTION_DICTIONARY,
}


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	game = get_tree().get_first_node_in_group("game");
	entity_holder = get_tree().get_first_node_in_group("entity_holder");
	player_data_manager = game.player_data_manager;
	if(!is_constructed):
		body_mesh.mesh = DS_UNBUILT;
		mesh_node.position.y = (DS_UNBUILT.size.y / 2);
	else:
		body_mesh.mesh = DS_BUILT;
		mesh_node.position.y = (DS_BUILT.size.y / 2);
	# Set for navigation agent to work with avoidance
	navigation_agent.target_position = position;
	pass # Replace with function body.

# Only process if you are the server?, properties will get synced to other players across RPC calls
func _process(delta: float) -> void:
	if(!is_constructed):
		if(construction_value >= time_to_construct):
			is_constructed = true;
			body_mesh.mesh = DS_BUILT;
			mesh_node.position.y = (DS_BUILT.size.y / 2);
	if (!is_multiplayer_authority()):
		return;
	unit_trainer_component.build(delta)

#This is the only real logic in the script
@rpc("any_peer","call_local","reliable")
func request_command(cmd_data: Dictionary) -> void:
	var cost_arr: Array;
	var cmd_mnemonic: String
	if(!is_multiplayer_authority()):
		return
	if(!is_constructed):
		print("cannot accept commands, we arent fully fleshed yet! :)");
		return;
	if !cmd_data.has("mnemonic"):
		push_error("command invalid");
		return;
	# All building commands that have a cost require building, easy check to not spend resources that will get rejected in command switch statement
	if(cmd_data.has("cost")):
		cost_arr = cmd_data["cost"];
		if (!unit_trainer_component.can_add_build()):
			action_log.add_message("Build queue is full!");
			return;
		# Returns false if unable to spend the resources, but actually does spend the resources so no more checks after this!
		if (!player_data_manager.spend_resources(color,cost_arr)):
			action_log.add_message("Not enough resources")
			return;
		# We do not prevent sending the command to make units with max supply, you only do not let them finish training the unit un UnitTrainerComponent
		unit_trainer_component.add_build(cmd_data);
		return
	cmd_mnemonic = cmd_data["mnemonic"]
	match cmd_mnemonic:
		#Target unit
		"GC001":
			if (!cmd_data.has("target_node_path")):
				return;
			target = get_tree().root.get_node(cmd_data["target_node_path"])
			if (target == null || !is_instance_valid(target)):
				push_error("target did not exist");
				target = null;
				return;
			if("entity_type" not in target):
				print("just an object in the scene, not an ally or neutral, ignore it");
				return;
		# Cancel action - Cancel all commands?
		"GC002":
			if(unit_trainer_component.build_item != null):
				unit_trainer_component.cancel_build(0);
			return;
		#Target location / Move to Location
		"GC003":
			if (!cmd_data.has("location")):
				return;
			target_location = cmd_data["location"];
			target = null;
		#cancel specific queued
		"GC004":
			if(!cmd_data.has("int")):
				return;
			unit_trainer_component.cancel_build(cmd_data["int"]);


#combat will eventually be handled outside of main script?
func take_damage(damage_int: int, attacking_team: int) -> void:
	if(!is_multiplayer_authority() || attacking_team == team):
		return;
	print(damage_int)
	#later we will play death animations!!
	var died: bool = health_component.take_damage(damage_int);
	if(died):
		var _discard:int =  entity_holder.rpc("remove_entity", get_path());
		#play death animation
		#anim.stop();


func heal(heal_int: int, healing_team: int) -> void:
	if(!is_multiplayer_authority() || healing_team != team):
		return;
	health_component.heal(heal_int);
