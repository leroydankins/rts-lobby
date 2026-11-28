class_name DwarfWorker
extends Entity
var action_log : ActionLog = preload(GlobalConstants.ACTION_LOG_PATH)

func _ready() -> void:
	cmd_dict = {
		0: {},
		1: GlobalConstants.MOVE_TO_DICTIONARY,
		2: GlobalConstants.ATTACK_MOVE_DICTIONARY,
		3: {},
		4: GlobalConstants.BUILD_DWARF_BARRACKS_DICTIONARY,
		5: {},
		6: {},
		7: GlobalConstants.BUILD_DWARF_SETTLEMENT_DICTIONARY,
		8: {},
		9: {},
		10: {},
		11: GlobalConstants.CANCEL_ACTION_DICTIONARY,
	}
	var _discard_return: int;
	map_grid = get_tree().get_first_node_in_group("map_grid")
	player_data_manager = get_tree().get_first_node_in_group("player_data_manager");
	entity_holder = get_tree().get_first_node_in_group("entity_holder")
	if(is_multiplayer_authority()):
		_discard_return = nav_component.navigation_finished.connect(on_nav_finished);
		_discard_return = interact_component.body_entered.connect(on_interact_component_entered);
		_discard_return = interact_component.area_entered.connect(on_interact_component_entered);
		_discard_return = interact_component.body_exited.connect(on_interact_component_exited);
		_discard_return = interact_component.area_exited.connect(on_interact_component_exited);
		_discard_return = aggro_component.aggrod.connect(on_aggrod)
		_discard_return = anim.animation_finished.connect(on_anim_finished);
	if(health_component):
		health_component.health_bar.max_value = max_health;
		health_component.health_bar.value = health;

func _process(delta: float) -> void:
	if(!is_alive):
		return;
	## Find where to look eventually
	if(!is_multiplayer_authority()):
		return;
	if(command_component.cmd_queue.is_empty()):
		return;
	match command_component.cmd_queue[0]["command"]:
		GlobalConstants.Commands.BUILD:
			if(!nav_component.is_navigating):
				if(!target.is_constructed):
					target.construction_value += 1 * delta;
					# add to the value of the building
				else:
					finish_command()
		# END BUILD BUILDING
		# CURRENTLY NEVER IN HERE
		GlobalConstants.Commands.TARGET:
			# This will only branch out to other types of commands, we do not stay in the target command
			# assign location to local var so that we dont have to keep going through dictionary every frame
			# if the target is not valid, dump the command?
			if(!is_instance_valid(target)):
				finish_command();
				return;
		# END OF TARGET
		GlobalConstants.Commands.FOLLOW:
			# Find refernced target in the tree, RPC passes this data as a string nodepath
			##TODO Drop them if they leave in game sight? cant target something that is not visible?
			if(!target):
				# drop the command because we no longer have a valid target but we did not finish the command
				target = get_tree().root.get_node(command_component.cmd_queue[0]["target_node_path"]);
				if (!target):
					nav_component.is_navigating = false;
					finish_command();
					return;
			# check if we can visibly see the target when we implement fog of war
			nav_component.set_target_position(target.global_position);
		#End of follow
		GlobalConstants.Commands.ATTACK:
			# Find refernced target in the tree, RPC passes this data as a string nodepath
			if(!target || !target.is_alive):
				finish_command();
				return;
			##check if we can visibly see the target when we implement fog of war
			nav_component.set_target_position(target.global_position);
		GlobalConstants.Commands.GET_RESOURCE:
			# Currently just WAITS for the them it to be in use
			if(nav_component.is_navigating == false && anim.current_animation != "extract_resource"):
				if(!interact_component.interactable_array.has(target)):
					nav_component.set_target_position(target.global_position);
					nav_component.is_navigating = true;
					return
				if (target.in_use):
					return;
				if (target.resource_amount <= 0):
					finish_command();
					return;
				target.in_use = true;
				play_anim_rpc.rpc("extract_resource")
		GlobalConstants.Commands.RETURN_RESOURCE:
			## RETURN RESOURCE
			# CURRENTLY HARD CODED HOME BUILDING UWU
			if(!resource_depot):
				finish_command();
				return;
			if (resource_depot.global_position != nav_component.target_position):
				nav_component.set_target_position(resource_depot.global_position);
		#DEFAULT CASE
		_:
			pass;

# This should already be called by the authority so we can play local things like animations here before authority only actions
@rpc("authority","call_local","reliable")
func request_command(cmd_data: Dictionary) -> void:
	var entity: Entity
	## Array [ Mineral Cost , Gas Cost]
	var cost_arr: Array;
	## Determines if the command was accepted, initially false and must return be made true
	var success: bool;
	# If we have unit specific commands they get handled here
	if cmd_data["command"] == GlobalConstants.Commands.UNIQUE:
		match cmd_data["mnemonic"]:
			"GC007":
				if cmd_data.has("target_node_path"):
					if (!has_node(cmd_data["target_node_path"])):
						action_log.add_message("Unable to set home base as resource depot because could not find target_node_path")
						return;
					entity = get_node(cmd_data["target_node_path"]);
					if entity.building_type.has(GlobalConstants.BuildingType.DEPOT):
						resource_depot = entity;
					else:
						action_log.add_message("Unable to set home base as resource depot")
				return;
	if(!is_multiplayer_authority()):
		return;
	# Had an Array[int] here called resources not sure what it was for and deleted
	if(cmd_data.has("cost")): # Rework to use team id instead of cost
		cost_arr= cmd_data["cost"];
		# Hard reference here to get rid of, we need to somehow access the current resources to be able to gate this activity?
		success = player_data_manager.spend_resources(color, cost_arr);
		if (!success):
			return;
	# If we do not queue command, clear the command queue and refund
	if(!cmd_data["queue"] && !command_component.cmd_queue.is_empty()):
		flush_command_queue();
		if(anim.current_animation == "extract_resource"):
			target.in_use = false;
			target = null;
			target_pos = Vector3.ZERO;
			nav_component.is_navigating = false;
		play_anim_rpc.rpc("RESET");
	command_component.cmd_queue.append(cmd_data);
	# all unit specific commands like special abilities may be in here but for the most part we just queue the command
	if(command_component.cmd_queue.size() == 1):
		start_command();
	action_log.add_message("Dwarf Worker requested  %s  command!" % cmd_data["name"])

func start_command() -> void:
	if(!is_multiplayer_authority()):
		return;
	var cmd: Dictionary = command_component.cmd_queue[0];
	var t_pos: Vector3;
	aggro_component.can_aggro = false;
	target = null; # Set target to null and only update target in each command
	match cmd["command"]:
		GlobalConstants.Commands.MOVE:
			# assign location to local var so that we dont have to keep going through dictionary every frame
			nav_component.set_target_position(cmd["location"])
			nav_component.is_navigating = true;
			target_pos = cmd["location"];
		GlobalConstants.Commands.HOLD:
			nav_component.is_navigating = false;
			#need a hold bool?
			return
		GlobalConstants.Commands.TARGET:
			#decide what to do based on entity type
			target = get_node(cmd["target_node_path"]);
			match target.entity_type:
				GlobalConstants.EntityType.UNIT:
					#Is this unit an enemy? Attack, else, follow
					if (target.team != team):
						cmd["command"] = GlobalConstants.Commands.ATTACK;
						nav_component.set_target_position(target.global_position);
						if(interact_component.interactable_array.has(target)):
							if (anim.current_animation != "attack_target"):
								play_anim_rpc.rpc("attack_target");
						else:
							nav_component.is_navigating = true;
					else:
						cmd["command"] = GlobalConstants.Commands.FOLLOW;
						nav_component.set_target_position(target.global_position);
						if(!interact_component.interactable_array.has(target)):
							nav_component.is_navigating = true;
				GlobalConstants.EntityType.BUILDING:
					if (target.team != team):
						cmd["command"] = GlobalConstants.Commands.ATTACK;
						nav_component.set_target_position(target.global_position);
						if(interact_component.interactable_array.has(target)):
							if(anim.current_animation != "attack_target"):
								play_anim_rpc.rpc("attack_target");
						else:
							nav_component.is_navigating = true;
					else:
						if(!target.is_constructed):
							cmd["command"] = GlobalConstants.Commands.BUILD;
							nav_component.set_target_position(target.global_position);
							if(!interact_component.interactable_array.has(target)):
								nav_component.is_navigating = true;
						elif(target.building_type.has(GlobalConstants.BuildingType.DEPOT) && held_resource[0] > 0):
							if(interact_component.interactable_array.has(target)):
								resource_depot = target;
								player_data_manager.gain_resources(color,held_resource)
								# Reset the resource to base
								held_resource[0] = 0;
								resource_mesh.hide();
							else:
								cmd["command"] = GlobalConstants.Commands.RETURN_RESOURCE;
								nav_component.set_target_position(target.global_position);
								nav_component.is_navigating = true;
						else:
							cmd["command"] = GlobalConstants.Commands.FOLLOW;
							nav_component.set_target_position(target.global_position);
							if(!interact_component.interactable_array.has(target)):
								nav_component.is_navigating = true;
				GlobalConstants.EntityType.RESOURCE:
					cmd["command"] = GlobalConstants.Commands.GET_RESOURCE;
					nav_component.set_target_position(target.global_position);
					if(!interact_component.interactable_array.has(target)):
						nav_component.is_navigating = true;
					else:
						if (target.in_use):
							return;
						if (target.resource_amount <= 0):
							finish_command();
							return;
						target.in_use = true;
						play_anim_rpc.rpc("extract_resource")
		GlobalConstants.Commands.ATTACK:
			target = get_node(cmd["target_node_path"]);
			if(target.team == team || target.entity_type == GlobalConstants.EntityType.RESOURCE):
				command_component.cmd_queue[0]["command"] = GlobalConstants.Commands.FOLLOW;
				nav_component.set_target_position(target.global_position);
				nav_component.is_navigating = true;
				return;
			if(interact_component.interactable_array.has(target)):
				if(anim.current_animation != "attack_target"):
					play_anim_rpc.rpc("attack_target");
			else:
				nav_component.set_target_position(target.global_position);
				nav_component.is_navigating = true;
		GlobalConstants.Commands.FOLLOW:
			#currently there is no way to send an follow command directly to this point - erh 2/28/26
			target = get_node(cmd["target_node_path"]);
			nav_component.set_target_position(target.global_position);
			if(!interact_component.interactable_array.has(target)):
				nav_component.is_navigating = true;
		GlobalConstants.Commands.BUILD:
			pass; 
		GlobalConstants.Commands.PLACE_BUILDING:
			# If this is a building grid command
			if(cmd.has("grid_location")):
				t_pos = cmd["building_position"];
				nav_component.set_target_position(t_pos)
				nav_component.is_navigating = true;
				target_pos = cmd["building_position"];
			elif (cmd.has("location")):
				t_pos = cmd["location"];
				nav_component.set_target_position(t_pos)
				nav_component.is_navigating = true;
				target_pos = t_pos;
			else:
				#Refund
				player_data_manager.refund_resources(color, cmd["cost"]);
				#move on to next cmd
				finish_command();
				return;
		GlobalConstants.Commands.ATTACK_MOVE:
			# assign location to local var so that we dont have to keep going through dictionary every frame
			nav_component.set_target_position(cmd["location"])
			nav_component.is_navigating = true;
			target_pos = cmd["location"];
			aggro_component.can_aggro = true;

## Resets all state data and clears out the current command in the command queue [br]
func finish_command() -> void:
	command_component.cmd_queue.pop_front();
	# reinit state data
	##TODO  Set navigation flags here
	if(anim.current_animation == "extract_resource"):
		target.in_use = false;
	target = null;
	target_pos = Vector3.ZERO;
	nav_component.is_navigating = false;
	aggro_component.can_aggro = false;
	play_anim_rpc.rpc("RESET");
	#IDLE STATE DATA
	if(command_component.cmd_queue.is_empty()):
		if(aggro_component.auto_aggro):
			aggro_component.can_aggro = true;
	else:
		start_command();

## Refunds each command if they have an associated cost and the spending has not started
func flush_command_queue()->void:
	# If we do not queue command, clear the command queue and refund
	if(command_component.cmd_queue[0]["command"] == GlobalConstants.Commands.PLACE_BUILDING):
		player_data_manager.refund_resources(color,command_component.cmd_queue[0]["cost"])
	for i: int in range(1,command_component.cmd_queue.size()):
		if(command_component.cmd_queue[i].has("cost")):
			player_data_manager.refund_resources(color,command_component.cmd_queue[i]["cost"])
	# Clear the queued commands queued after refunding for them all, if you do not want to clear the queue, use queue_cmd()
	command_component.cmd_queue.clear();

@rpc("authority", "call_local", "reliable")
func spawn_building_rpc(spawn_dict: Dictionary) -> void:
	var grid_tiles: Array = spawn_dict["grid_tiles"];
	var file_path : String = spawn_dict["file_path"]
	var entity: Entity = (load(file_path) as PackedScene).instantiate();
	var move_cmd: Dictionary = GlobalConstants.MOVE_TO_DICTIONARY.duplicate()
	var target_cmd: Dictionary = GlobalConstants.TARGET_UNIT_DICTIONARY.duplicate();
	var command_queue: Array[Dictionary]
	print("We are TRYING to spawn")
	entity.team = team;
	#color is an int, the object will access the actual color via GlobalConstants
	entity.color = color;
	# We add child in entity_holder, call the group to not have to get a reference to the node
	entity_holder.register_building(entity, grid_tiles);
	entity.global_position = spawn_dict["building_position"];
	if(is_multiplayer_authority()):
		move_cmd["queue"] = true;
		move_cmd["location"] = Vector3(global_position.x + 2, global_position.y, global_position.z + 2)
		target_cmd["target_node_path"] = entity.get_path();
		target_cmd["queue"] = true;
		command_queue = command_component.cmd_queue.duplicate();
		command_queue.reverse();
		command_queue.pop_back();
		command_queue.append(target_cmd);
		command_queue.append(move_cmd);
		command_queue.reverse();
		command_component.cmd_queue = command_queue;
		move_cmd["queue"] = true;
		move_cmd["location"] = Vector3(global_position.x + 2, global_position.y, global_position.z + 2)
		target_cmd["target_node_path"] = entity.get_path();
		target_cmd["queue"] = true;
		start_command();

func attack_target() ->void:
	## base attack damage +
	var dmg: int = base_attack + attack_modifier;
	if(!is_multiplayer_authority()):
		return;
	if(!target):
		return;
	if (target.team == team):
		return;
	target.take_damage.rpc(dmg);

# Only portion of this is called by the authority?
@rpc("authority", "call_local", "reliable")
func take_damage(damage_int: int) -> void:
	var dmg_taken: int = damage_int - armor;
	health -= dmg_taken;
	if (health <= 0):
		die();
		health = 0;
		is_alive = false;
		# Call death animation play across network?
		# Set up dying state
		if(is_multiplayer_authority()):
			play_anim_rpc.rpc("RESET");
			#refund command queue
			flush_command_queue();
			# We should call the die method here
			entity_holder.request_remove_entity(get_path())
	health_component.health_bar.value = health;

@rpc("authority", "call_local", "reliable")
## override this
func heal(heal_int: int, healing_team: int) -> void:
	if(!is_multiplayer_authority()):
		return;
	if(health >= max_health || healing_team != team):
		return;
	health += heal_int;
	if (health >= max_health):
		health = max_health;
	health_component.health_bar.value = health;

@rpc("authority", "call_local", "reliable")
func play_anim_rpc(anim_name: String) ->void:
	anim.play(anim_name);

## Called when nav_component emits signal that we have reached the location desired
func on_nav_finished() ->void:
	if(!is_multiplayer_authority()):
		return
	var current_command: Dictionary = command_component.cmd_queue[0];
	var spawn_dict: Dictionary;
	nav_component.is_navigating = false;
	match current_command["command"]:
		GlobalConstants.Commands.BUILD:
			nav_component.is_navigating = false;
		GlobalConstants.Commands.PLACE_BUILDING:
			# Map Grid Version
			# Validate these are still available locations
			if current_command.has("grid_location"):
				# Move var to start later
				spawn_dict = {
					"grid_tiles" = current_command["grid_tiles"],
					"building_properties" = current_command["building_properties"],
					"file_path" = current_command["file_path"],
					"building_position" = current_command["building_position"]
				}
				# Check that it is still valid
				if(map_grid.is_tiles_valid(Vector3i(spawn_dict["grid_tiles"][0],0,spawn_dict["grid_tiles"][1]),Vector3i(spawn_dict["grid_tiles"][2],0,spawn_dict["grid_tiles"][3]),spawn_dict["building_properties"])):
					#use tiles needs to move to RPC
					print("Getting stuck here")
					map_grid.use_tiles(spawn_dict["grid_tiles"][0], spawn_dict["grid_tiles"][1], spawn_dict["grid_tiles"][2], spawn_dict["grid_tiles"][3])
					spawn_building_rpc.rpc(spawn_dict)
				else:
					finish_command();
		GlobalConstants.Commands.MOVE:
			nav_component.is_navigating = false;
			finish_command();

## Interact component should only be grabbing entities due to collision layers
func on_interact_component_entered(p_entity: Entity) ->void:
	if(!is_multiplayer_authority()):
		return
	if(command_component.cmd_queue.is_empty()):
		return;
	# Special case scenario when we dont want generic update_state command to just get called right away
	match command_component.cmd_queue[0]["command"]:
		GlobalConstants.Commands.MOVE:
			return;
		GlobalConstants.Commands.ATTACK:
			if(p_entity == target):
				play_anim_rpc.rpc("attack_target");
				nav_component.is_navigating = false;
		GlobalConstants.Commands.FOLLOW:
			if(target.entity_type == GlobalConstants.EntityType.BUILDING):
				if(p_entity.building_type.has(GlobalConstants.BuildingType.DEPOT)):
					resource_depot = p_entity;
			nav_component.is_navigating = false;
		GlobalConstants.Commands.BUILD:
			if(p_entity == target):
				nav_component.is_navigating = false;
		GlobalConstants.Commands.GET_RESOURCE:
			if (p_entity == target):
				nav_component.is_navigating = false;
				if (target.resource_amount <= 0):
					##TODO
					#switch to nearby resource or finish command
					finish_command();
					return;
				if (target.in_use):
					return;
				else:
					target.in_use = true;
					play_anim_rpc.rpc("extract_resource")
		GlobalConstants.Commands.RETURN_RESOURCE:
			if (p_entity == resource_depot):
				nav_component.is_navigating = false;
				player_data_manager.gain_resources(color,held_resource)
				# Reset the resource to base
				held_resource[0] = 0;
				resource_mesh.hide();
				command_component.cmd_queue[0]["command"] = GlobalConstants.Commands.GET_RESOURCE;
				if(target.entity_type == GlobalConstants.EntityType.RESOURCE):
					nav_component.set_target_position(target.global_position);
					nav_component.is_navigating = true;
				else:
					finish_command();
		_: 
			return;

# multiplayer authority is checked prior to signal emission
func on_interact_component_exited(body: Entity) ->void:
	if(!is_multiplayer_authority()):
		return
	if (body != target):
		return;
	match command_component.cmd_queue[0]:
		GlobalConstants.Commands.FOLLOW:
			nav_component.is_navigating = true;
		GlobalConstants.Commands.ATTACK:
			if(anim.current_animation == "attack_target"):
				anim.stop();
			nav_component.is_navigating = true;
		_:
			pass;

func on_aggrod(enemy: Entity) -> void:
	if(!is_multiplayer_authority()):
		return
	var cmd: Dictionary
	#if aggro-able
	if(!aggro_component.can_aggro):
		return;
	# flush the command queue
	flush_command_queue();
	#finish whatever you were doing, put that command into history dictionary
	finish_command();
	cmd = GlobalConstants.ATTACK_TARGET_DICTIONARY.duplicate();
	cmd["target_node_path"] = enemy.get_path();
	command_component.cmd_queue.append(cmd);
	start_command();

func on_anim_finished(anim_name: StringName) ->void:
	if(!is_multiplayer_authority()):
		return
	match anim_name:
		"extract_resource":
			if(target.entity_type != GlobalConstants.EntityType.RESOURCE):
				finish_command();
				return
			# returns arr as [resource_amount, resource_type]
			held_resource = target.extract_resource()
			if(held_resource[0] == 0):
				finish_command();
			resource_mesh.show();
			target.in_use = false;
			if(resource_depot):
				nav_component.set_target_position(resource_depot.global_position);
				nav_component.is_navigating = true;
				command_component.cmd_queue[0]["command"] = GlobalConstants.Commands.RETURN_RESOURCE;
			else:
				finish_command()
		"attack_target":
			var dmg: int = base_attack + attack_modifier;
			if(!target):
				return;
			if (target.team == team):
				return;
			target.take_damage.rpc(dmg);
