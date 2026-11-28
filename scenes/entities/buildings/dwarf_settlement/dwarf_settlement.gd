class_name Settlement
extends Entity
#@export var highlight_mesh: MeshInstance3D;
#@export var health_component: HealthComponent;
@onready var mesh_node: Node3D = $MeshNode

var action_log: ActionLog = preload("uid://wgm62a18h2ce")

#resources (body mesh)
const DS_BUILT:BoxMesh = preload("uid://bgbo6jbsedpk1")
const DS_UNBUILT: BoxMesh = preload("uid://ckom4tg5rygej")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	cmd_dict= {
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
	game = get_tree().get_first_node_in_group("game");
	entity_holder = get_tree().get_first_node_in_group("entity_holder");
	player_data_manager = game.player_data_manager;
	if(!is_constructed):
		entity_mesh.mesh = DS_UNBUILT;
		mesh_node.position.y = (DS_UNBUILT.size.y / 2);
	else:
		entity_mesh.mesh = DS_BUILT;
		mesh_node.position.y = (DS_BUILT.size.y / 2);
	# Set for navigation agent to work with avoidance
	nav_component.target_position = position;
	pass # Replace with function body.

# Only process if you are the server?, properties will get synced to other players across RPC calls
func _process(delta: float) -> void:
	if(!is_constructed):
		if(construction_value >= time_to_construct):
			is_constructed = true;
			entity_mesh.mesh = DS_BUILT;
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
			target_pos = cmd_data["location"];
			target = null;
		#cancel specific queued
		"GC004":
			if(!cmd_data.has("int")):
				return;
			unit_trainer_component.cancel_build(cmd_data["int"]);

## override this
@rpc("authority", "call_local", "reliable")
func take_damage(damage_int: int) -> void:
	var dmg_taken: int = damage_int - armor;
	health -= dmg_taken;
	if (health <= 0):
		health = 0;
		is_alive = false;
		# Call death animation play across network?
		#anim.play("RESET");
		# Set up dying state
		if(is_multiplayer_authority()):
			#refund command queue
			# If it is the build item in progress
			player_data_manager.refund_resources(color, unit_trainer_component.build_item["cost"])
			unit_trainer_component.build_item = {};
			for i: int in unit_trainer_component.build_queue.size():
				player_data_manager.refund_resources(color, unit_trainer_component.build_queue[i]["cost"])
			unit_trainer_component.build_queue.clear();
			entity_holder.request_remove_entity(get_path())
	health_component.health_bar.value = health;
