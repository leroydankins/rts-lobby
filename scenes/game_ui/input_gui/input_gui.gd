class_name InputGUI
extends Control
## This class is a new class just so documentation works [br]
## IDK MAN
@onready var command_container: GridContainer = $Control/CommandPanelContainer/MarginContainer/CommandContainer

@onready var selected_army_container: HFlowContainer = $Control/EntityContainer/MarginContainer/SelectedArmyContainer
@onready var entity_label: Label = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/EntityLabel
## Displays the larger (128x128) pixel image of the unit when a unit is selected
@onready var entity_image: TextureRect = $Control/EntityContainer/MarginContainer/EntityInfoBox/ImageAndHealth/ImageControl/EntityImage
@onready var entity_health_label: Label = $Control/EntityContainer/MarginContainer/EntityInfoBox/ImageAndHealth/EntityHealthLabel

## Parent control node that includes [member build_box], [member stats_box], [member construction_box] and is hidden when multiple units are selected
@onready var entity_info_box: HBoxContainer = $Control/EntityContainer/MarginContainer/EntityInfoBox
###################

## Build box is parent node for [member build_label], [member build_slot], [member build_progress_bar], and [member build_queue_container] [br]
@onready var build_box: VBoxContainer = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/BuildBox
## Updated in [method update_build_label] to say if we are currently training, researching, or doing nothing
@onready var build_label: Label = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/BuildBox/HBoxContainer/VBoxContainer/BuildLabel
@onready var build_slot: BuildSlot = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/BuildBox/HBoxContainer/BuildSlot0
@onready var build_progress_bar: ProgressBar = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/BuildBox/HBoxContainer/VBoxContainer/BuildProgressBar
@onready var build_queue_container: HBoxContainer = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/BuildBox/BuildQueueContainer
###################

@onready var stats_box: VBoxContainer = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/StatsBox
@onready var stats_label: Label = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/StatsBox/StatsLabel
@onready var construction_box: VBoxContainer = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/ConstructionBox
@onready var construction_bar: ProgressBar = $Control/EntityContainer/MarginContainer/EntityInfoBox/VBoxContainer/ConstructionBox/ConstructionBar

var cmd_gui_arr: Array[CommandGUI] = [];
var build_slot_arr: Array[BuildSlot]
var selected_army_arr: Array[Control];
var command_controller: CommandController;
var player_data_manager: PlayerDataManager;



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# initialize variables
	var _null_var: int;
	var command_children: Array[Node] = command_container.get_children()
	var build_children: Array[Node] = build_queue_container.get_children()
	var unit_children: Array[Node] = selected_army_container.get_children();
	if(get_tree().get_first_node_in_group("game")):
		command_controller = get_tree().get_first_node_in_group("command_controller");
		player_data_manager = get_tree().get_first_node_in_group("player_data_manager");
		_null_var = command_controller.selected_signal.connect(on_selected_signal);
		_null_var = command_controller.deselected_signal.connect(on_deselected_signal);
	# Create array of CommandGUI
	for child: CommandGUI in command_children:
		cmd_gui_arr.append(child);
		_null_var = child.command_pressed.connect(on_cmd_gui_pressed)
	# Create array of BuildSlot
	for child: BuildSlot in build_children:
		build_slot_arr.append(child)
		_null_var = child.slot_pressed.connect(on_build_slot_pressed)
	for child: Control in unit_children:
		selected_army_arr.append(child);
	# Connect to signals
	_null_var = build_slot.slot_pressed.connect(on_build_slot_pressed);
	# Hide UI
	clear_ui();


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	var entity: Entity
	## Used to get rid of warning signs and explicity cast entity into type for scenarios
	var building: Building;

	# For opening the gui in a non game scene (backend work)
	if(!command_controller):
		return;
	if (command_controller.selected.is_empty()):
		return;
	entity = command_controller.selected[0]
	if(command_controller.selected.size() > 1):
		selected_army_container.show();
		entity_info_box.hide();
	else:
		selected_army_container.hide();
	if(entity.entity_type == GlobalConstants.EntityType.BUILDING):
		building = entity;
		if(!building.is_constructed):
			build_box.hide();
			stats_box.hide();
			construction_box.show();
			construction_bar.value = building.construction_value;
			construction_bar.max_value = building.time_to_construct;
			return;
		elif(!building.unit_trainer_component.build_item.is_empty()):
			#placeholder function
			update_build_label(building);
			# TODO only update the textures when we see something has changed (the number being built is not the same as the number we had last frame)
			return;
		else:
			build_box.hide()
			construction_box.hide();
			stats_box.show();
		# Show standard stuff
	# Entity Data
	# show specific unit data
	# END _process

func clear_entity_info_box() ->void:
	entity_info_box.hide();
	entity_label.text = "";
	entity_image.texture = null;
	entity_health_label.text = ""
	build_box.hide();
	stats_box.hide();
	construction_box.hide();
	for slot: BuildSlot in build_queue_container.get_children():
		slot.remove_texture();

func clear_cmd_gui() ->void:
	for cmd: CommandGUI in cmd_gui_arr:
		cmd.clear_data();

func clear_ui() ->void:
	clear_entity_info_box();
	selected_army_container.hide();
	#Update image and data for each cmd box here
	clear_cmd_gui();

#


func init_entity_info_box(entity: Entity) ->void:
	var hp: int = entity.health
	var max_hp: int = entity.max_health;
	entity_label.text = entity.ENTITY_NAME;
	entity_image.texture = entity.PREVIEW;
	# Resources (minerals and gas) will just have 1/1 and be invulnerable
	# We currently dont discriminmate between enemy and player because the local info is missing
	entity_health_label.text = " %s / %s " % [hp, max_hp];
	# Show health bar eventually
	entity_info_box.show();

func init_entity_stats_box(entity: Entity) ->void:
	# Same as "entity is Building" but maybe faster in runtime?
	if(entity.entity_type == GlobalConstants.EntityType.UNIT):
		stats_label.show();
	else:
		stats_label.hide();
	stats_box.show();

func init_cmd_gui(entity: Entity) ->void:
	var cmd_dict: Dictionary[int,Dictionary] = entity.cmd_dict;
	if (entity.entity_type == GlobalConstants.EntityType.BUILDING):
		if(!entity.is_constructed):
			# TODO Include destroy and partial refund (cancel build) command here
			for i: int in cmd_gui_arr.size():
				cmd_gui_arr[i].clear_data();
			return;
	for i: int in cmd_gui_arr.size():
		if (cmd_dict[i].is_empty() || !cmd_dict.has(i)):
			#if there is not a command in this box, dont do anything and hide the data in there currently
			cmd_gui_arr[i].clear_data();
		else:
			cmd_gui_arr[i].update_data(cmd_dict[i])

func init_build_label(building:Building) ->void:
	if building.building_type.has(GlobalConstants.BuildingType.RESEARCH):
		pass;
	elif building.building_type.has(GlobalConstants.BuildingType.TRAINING):
		pass;


## @experimental: This is a placeholder function for when we update the word in the GUI [br]
## To specifically say if this is research or a unit training, small QOL change
func update_build_label(building: Building) ->void:
	var text: Texture2D
	var unit_trainer_component: UnitTrainerComponent = building.unit_trainer_component;
	var slot: BuildSlot;
	# Hide stats box
	stats_box.hide();
	construction_box.hide();
	build_box.show();
	if(!build_slot.has_texture()):
		text = load(unit_trainer_component.build_item["sprite_path"]);
		build_slot.update_texture(text)
	build_progress_bar.max_value = unit_trainer_component.build_time;
	build_progress_bar.value = unit_trainer_component.build_progress;
	for i: int in build_slot_arr.size():
		slot = build_slot_arr[i];
		if(i < unit_trainer_component.build_queue.size()):
			text = load(unit_trainer_component.build_queue[i]["sprite_path"])
			slot.update_texture(text);
		else:
			# Show the number
			slot.remove_texture()

func update_entity_info_box(entity: Entity) ->void:
	var hp: int = entity.health
	var max_hp: int = entity.max_health;
	# Resources (minerals and gas) will just have 1/1 and be invulnerable
	# We currently dont discriminmate between enemy and player because the local info is missing
	entity_health_label.text = " %s / %s " % [hp, max_hp];

func update_cmd_gui(entity:Entity) ->void:
	var cmd_dict: Dictionary[int,Dictionary] = entity.cmd_dict;
	if (entity.entity_type == GlobalConstants.EntityType.BUILDING):
		if(!entity.is_constructed):
			# TODO Include destroy and partial refund (cancel build) command here
			for i: int in cmd_gui_arr.size():
				cmd_gui_arr[i].clear_data();
			return;
	for i: int in cmd_gui_arr.size():
		if (cmd_dict[i].is_empty() || !cmd_dict.has(i)):
			#if there is not a command in this box, dont do anything and hide the data in there currently
			cmd_gui_arr[i].clear_data();
		else:
			cmd_gui_arr[i].update_data(cmd_dict[i])


## See on_selected_signal for how cmd_gui's have command dictionary data [br]
## Command dictionary gets delivered to this function when cmd_gui is pressed
func on_cmd_gui_pressed(p_cmd: Dictionary)->void:
	#Universal function for handling commands before RPC to server in command_controller
	command_controller.handle_cmd(p_cmd)

func on_build_slot_pressed(slot_num: int) -> void:
	var cancel_cmd: Dictionary = GlobalConstants.CANCEL_BUILD_DICTIONARY.duplicate();
	cancel_cmd["int"] = slot_num;
	command_controller.handle_cmd(cancel_cmd);
	# unqueue that object

## Calls [method clear_ui]
func on_deselected_signal() ->void:
	clear_ui();


func on_selected_signal(entity: Entity) ->void:
	var text: Texture2D
	## Used to get rid of warning signs and explicity cast entity into type for scenarios
	var building: Building;
	var unit_trainer_component: UnitTrainerComponent;
	var slot: BuildSlot;
	## Used to get rid of warning signs and explicity cast entity into type for scenarios
	var unit: Unit;
	var cmd_dict: Dictionary[int, Dictionary]
	if(!entity):
		clear_ui();
		return;
	# Update Entity Information
	init_entity_info_box(entity);
	# Show standard information
	init_entity_stats_box(entity)
	if(
		entity.entity_type == GlobalConstants.EntityType.RESOURCE # Change to typing later? maybe. Or we dont have them all inherit from resource and leave as is
		or entity.team != player_data_manager.player_data_dict[player_data_manager.local_id].team
	):
		clear_cmd_gui();
		return;
	# Update CommandGUI
	if ("cmd_dict" in entity):
		update_cmd_gui(entity);
	# If we have more than 1 unit selected, show group selection and thats it
	if (command_controller.selected.size() > 1):
		selected_army_container.show();
		entity_info_box.hide();
		for i: int in selected_army_arr.size():
			if i < command_controller.selected.size():
				selected_army_arr[i].show();
			else:
				selected_army_arr[i].hide();
		# Show each unit specific
		return
	else:
		selected_army_container.hide();
		#show individual unit name and data
	if(entity.entity_type == GlobalConstants.EntityType.BUILDING):
		building = entity;
		construction_bar.max_value = building.time_to_construct;
		# All buildings currently have a unit trainer component
		unit_trainer_component = building.unit_trainer_component;
		if(!building.is_constructed):
			# Show construction progress
			build_box.hide();
			construction_bar.value = building.construction_value;
			construction_bar.max_value = building.time_to_construct;
		elif(!unit_trainer_component.build_item.is_empty()):
			# Show build control
			build_box.show();
			# Hide being constructed control
			# Hide stats box
			stats_box.hide();
			if(!build_slot.has_texture()):
				text = load(unit_trainer_component.build_item["sprite_path"]);
				build_slot.update_texture(text)
			build_progress_bar.max_value = unit_trainer_component.build_time;
			build_progress_bar.value = unit_trainer_component.build_progress;
			update_build_label(building)
			build_queue_container.show();
			for i: int in build_slot_arr.size():
				slot = build_slot_arr[i];
				if(i < unit_trainer_component.build_queue.size()):
					text = load(unit_trainer_component.build_queue[i]["sprite_path"])
					slot.update_texture(text);
					#set button
				else:
					# Show the number
					slot.remove_texture()
			return;
		else:
			build_box.hide();
