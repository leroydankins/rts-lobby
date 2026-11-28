class_name Barracks
extends Entity
@onready var mesh_node: Node3D = $MeshNode
@onready var col: CollisionShape3D = $MainCol
var action_log: ActionLog = preload("uid://wgm62a18h2ce")
# resources (body mesh)
const DB_BUILT: BoxMesh = preload("uid://tsx37vxlw7q0")
const DB_UNBUILT: BoxMesh = preload("uid://kcy7uyo5blag")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	cmd_dict = {
		0: {},
		1: GlobalConstants.TRAIN_DWARF_WORKER_DICTIONARY,
		2: GlobalConstants.TRAIN_DWARF_BRAWLER_DICTIONARY,
		3: GlobalConstants.TRAIN_DWARF_SCOUT_DICTIONARY,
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
	if(!is_constructed):
		entity_mesh.mesh = DB_UNBUILT;
		mesh_node.position.y = (DB_UNBUILT.size.y / 2);
		(col.shape as BoxShape3D).size = DB_UNBUILT.size;
		col.position = mesh_node.position;
	else:
		entity_mesh.mesh = DB_BUILT;
		mesh_node.position.y = (DB_BUILT.size.y / 2);
		(col.shape as BoxShape3D).size = DB_BUILT.size;
		col.position = mesh_node.position;

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if(!is_constructed):
		# Check if we have completed construction
		if(construction_value >= time_to_construct):
			print("this happe")
			is_constructed = true;
			entity_mesh.mesh = DB_BUILT;
			mesh_node.position.y = (DB_BUILT.size.y / 2);
			(col.shape as BoxShape3D).size = DB_BUILT.size;
			col.position = mesh_node.position;
	if (!is_multiplayer_authority()):
		return;
	unit_trainer_component.build(delta)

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
			if("ENTITY_TYPE" not in target):
				print("just an object in the scene, not an ally or neutral, ignore it");
				target = null;
		#Cancel action
		"GC002":
			if(unit_trainer_component.build_item != null):
				unit_trainer_component.cancel_build(0);
		#Target location / Move to Location
		"GC003":
			if (!cmd_data.has("location")):
				return;
			target_pos = cmd_data["location"];
		#cancel specific queued
		"GC004":
			if(!cmd_data.has("int")):
				return;
			unit_trainer_component.cancel_build(cmd_data["int"]);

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
