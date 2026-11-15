extends Unit
#ENTITY CONSTANTS
#const ENTITY_NUMBER: EntityConstants.Units = EntityConstants.Units.DWARF_WORKER;
#const ENTITY_HEIGHT_OFFSET: float = .5;
#const MOVE_SPEED: float = 4.0;
#const UNIT_COLLISION_MASK: int = 3;

var action_log : ActionLog = preload(GlobalConstants.ACTION_LOG_PATH)

@onready var interact_component: Area3D = get_node("InteractComponent")
@onready var aggro_component: AggroComponent = get_node("AggroComponent")
@onready var anim: AnimationPlayer = get_node("Anim")
@onready var command_component: CommandComponent = get_node("CommandComponent")
@onready var nav_component: NavComponent = get_node("NavComponent")


# Export functions to allow for property syncing
@export var target_pos: Vector3;
@export var target: Node3D;


#LOCAL VARIABLE, DO NOT SYNC ACROSS PLAYERS
var interactable_array: Array = [];

## Shows commands that the unit can take
var cmd_dict: Dictionary[int, Dictionary] = {
	0: {},
	1: GlobalConstants.MOVE_TO_DICTIONARY,
	2: GlobalConstants.ATTACK_MOVE_DICTIONARY,
	3: {},
	4: {},
	5: {},
	6: {},
	7: {},
	8: {},
	9: {},
	10: {},
	11: GlobalConstants.CANCEL_ACTION_DICTIONARY,
	}

func _ready() -> void:
	var _discard_return: int;

	_discard_return = nav_component.navigation_finished.connect(on_nav_finished);
	_discard_return = interact_component.body_entered.connect(on_interact_component_entered);
	_discard_return = interact_component.area_entered.connect(on_interact_component_entered);
	_discard_return = interact_component.body_exited.connect(on_interact_component_exited);
	_discard_return = interact_component.area_exited.connect(on_interact_component_exited);
	_discard_return = aggro_component.aggrod.connect(on_aggrod)

# This should already be called by the authority? Not sure if it is an RPC
@rpc("any_peer","call_local","reliable")
func request_command(cmd_data: Dictionary) -> void:
	if(!is_multiplayer_authority()):
		return
	command_component.request_command(cmd_data);
	#all unit specific commands like special abilities may be in here but for the most part we just queue the command
	if(command_component.cmd_queue.size() == 1):
		start_command();
	action_log.add_message("Dwarf Brawler requested  %s  command!" % cmd_data["name"])


func start_command() -> void:
	var cmd: Dictionary = command_component.cmd_queue[0];
	var t_pos: Vector3;
	var tar: Node3D
	aggro_component.can_aggro = false;
	action_log.add_message("Dwarf Worker started  %s  command!" % cmd["name"])
	match cmd["command"]:
		GlobalConstants.Commands.MOVE:
			#assign location to local var so that we dont have to keep going through dictionary every frame
			t_pos = cmd["location"];
			if(t_pos !=nav_component.target_position):
				nav_component.set_target_position(t_pos)
			if(nav_component.is_navigating == false):
				nav_component.is_navigating = true;
			target_pos = t_pos;
		GlobalConstants.Commands.HOLD:
			nav_component.is_navigating = false;
			#need a hold bool?
			return
		GlobalConstants.Commands.TARGET:
			#decide what to do based on entity type
			tar = get_tree().root.get_node(cmd["target_node_path"]);
			# Check validity of target AND check if visible to player
			if (!is_instance_valid(tar)):
				push_error("target did not exist")
				finish_command();
				return;
			else:
				target = tar;
			nav_component.set_target_position(target.global_position);
			nav_component.is_navigating = true;
			# Reassign command type based on entity
			match target.entity_type:
				GlobalConstants.EntityType.UNIT:
					#Is this unit an enemy? Attack, else, follow
					if (target.team != team):
						cmd["command"] = GlobalConstants.Commands.ATTACK;
					else:
						cmd["command"] = GlobalConstants.Commands.FOLLOW;
				GlobalConstants.EntityType.BUILDING:
					if (target.team != team):
						cmd["command"] = GlobalConstants.Commands.ATTACK;
					else:
						cmd["command"] = GlobalConstants.Commands.FOLLOW;
				GlobalConstants.EntityType.RESOURCE:
					cmd["command"] = GlobalConstants.Commands.FOLLOW;
		GlobalConstants.Commands.ATTACK:
			#currently there is no way to send an attack command directly to this point, but will probably implement an attack command via hotkey - erh 2/28/26
			tar = get_tree().root.get_node(cmd["target_node_path"]);
			if (!tar):
				push_error("target did not exist")
				finish_command();
				return;
			else:
				target = tar;
			nav_component.set_target_position(target.global_position);
			nav_component.is_navigating = true;
		GlobalConstants.Commands.FOLLOW:
			#currently there is no way to send an follow command directly to this point - erh 2/28/26
			tar = get_tree().root.get_node(cmd["target_node_path"]);
			if (!tar):
				push_error("target did not exist")
				finish_command();
				return;
			else:
				target = tar;
			nav_component.set_target_position(target.global_position);
			nav_component.is_navigating = true;
		GlobalConstants.Commands.ATTACK_MOVE:
			# assign location to local var so that we dont have to keep going through dictionary every frame
			t_pos = cmd["location"];
			if(t_pos != nav_component.target_position):
				nav_component.set_target_position(t_pos)
			if(nav_component.is_navigating == false):
				nav_component.is_navigating = true;
			target_pos = t_pos;
			aggro_component.can_aggro = true;
	if(target):
		for i: int in interactable_array.size(): #check if the target is already in range
			if(target == interactable_array[i]):
				on_nav_finished();


#later this may be done via collision shapes?
func attack_target() ->void:
	var dmg: int
	if(!is_multiplayer_authority()):
		return;
	if(target == null):
		return;
	#Why am i checking for something that doesnt matter? get rid of it?
	if ("team" not in target):
		return;
	if (target.team == team):
		return;
	dmg = base_attack + attack_modifier;
	target.take_damage(dmg, team);

## Resets all state data and clears out the current command in the command queue
## called only by multipalyer instance
func finish_command() -> void:
	# finish any animation you are on
	#anim.play("RESET")
	# sync this with network state
	if(!command_component.is_queue_empty()):
		action_log.add_message("Dwarf Scout finished  %s  command!" % command_component.cmd_queue[0]["name"])
		command_component.end_command();
	# reinit state data
	set_collision_mask_value(UNIT_COLLISION_MASK, true)
	set_collision_layer_value(UNIT_COLLISION_MASK,true);
	target = null;
	target_pos = Vector3.ZERO;
	nav_component.is_navigating = false;
	aggro_component.can_aggro = false;
	anim.stop();

	# IDLE STATE DATA
	if(command_component.is_queue_empty()):
		if(aggro_component.auto_aggro):
			aggro_component.can_aggro = true;
	else:
		# start command sets wait_bool to false at the end
		start_command();

## Called when we reach a state in action where we proceed to a future step in a command or complete command
func update_state() ->void:
	var current_command: Dictionary = command_component.get_current_command();
	if(!is_multiplayer_authority()):
		return
	if !current_command:
		return;
	match current_command["command"]:
		GlobalConstants.Commands.MOVE:
			nav_component.is_navigating = false;
			finish_command();
		GlobalConstants.Commands.FOLLOW:
			# Finish command if it reaches a building
			if(target.entity_type == GlobalConstants.EntityType.BUILDING):
				finish_command();
			# Hold until they move again
			else:
				nav_component.is_navigating = false;
		GlobalConstants.Commands.ATTACK:
			nav_component.is_navigating = false;
		# All other non-compatible command types for this unit
		_:
			nav_component.is_navigating = false;
			finish_command();

#combat
# called by enemy unit or attack area?
# Only portion of this is called by the authority?
@rpc("authority", "call_local", "reliable")
func take_damage(damage_int: int, attacking_team: int) -> void:
	if(attacking_team == team):
		# Do we care if the attack came from an enemy or teammate?
		return;
	#later we will play death animations!!
	var is_died: bool = health_component.take_damage(damage_int);
	if(is_died):
		# Call death animation play across network?
		anim.play("RESET");
		# Set up dying state
		if(!is_multiplayer_authority()):
			#refund command queue
			command_component.flush_command_queue();
			# We should call the die method here
			var entity_path: String = get_path();
			# Should this be done via RPC?
			print("we died and called the entity older group")
			get_tree().call_group("entity_holder","request_remove_entity", entity_path) # Called by authority
		return;
	return;

func heal(heal_int: int, healing_node: Entity) -> void:
	if(!is_multiplayer_authority()):
		return;
	# Do we care if they are not the right team here?
	if(healing_node.team != team):
		return;
	health_component.heal(heal_int);


## Called when nav_component emits signal that we have reached the location desired
func on_nav_finished() ->void:
	update_state();

func on_interact_component_entered(body: Node3D) ->void:
	var current_command: Dictionary
	var command_int: int
	if(!is_multiplayer_authority()):
		return
	#should always be something interactable because its my god damn setting!
	interactable_array.append(body);
	if(command_component.is_queue_empty()):
		return;
	current_command= command_component.get_current_command()
	command_int = current_command["command"];
	if(!is_instance_valid(target)):
		return;
	if (body != target):
		return;
	match command_int:
		GlobalConstants.Commands.FOLLOW:
			nav_component.is_navigating = false;
		GlobalConstants.Commands.ATTACK:
			nav_component.is_navigating = false;
			anim.play("attack_target");

func on_interact_component_exited(body: Node3D) ->void:
	var current_command: Dictionary
	var command_int: int
	if(!is_multiplayer_authority()):
		return
	for i: int in interactable_array.size():
		if interactable_array[i] == body:
			interactable_array.pop_at(i);
			break;
	if(command_component.is_queue_empty()):
		return;
	if(!target):
		return;
	if (body != target):
		return;
	current_command = command_component.get_current_command()
	command_int = current_command["command"];
	match command_int:
		GlobalConstants.Commands.FOLLOW:
			nav_component.is_navigating = true;
		GlobalConstants.Commands.ATTACK:
			if(anim.current_animation == "attack_target"):
				anim.stop();
			nav_component.is_navigating = true;

func on_aggrod(enemy: Node3D) -> void:
	var cmd: Dictionary
	#if aggro-able
	if(!aggro_component.can_aggro):
		return;
	# flush the command queue
	command_component.flush_command_queue();
	#finish whatever you were doing, put that command into history dictionary
	finish_command();

	cmd = GlobalConstants.ATTACK_TARGET_DICTIONARY.duplicate();
	cmd["target_node_path"] = enemy.get_path();
	command_component.add_command(cmd);
	# will start the command via a signal from command component
	start_command();
