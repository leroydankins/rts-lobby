class_name CommandController
extends Node

## Used by the local player to initiate commands and send commands to the units
## Keeps arrays of all selected units, can have hotkeys for multiple units, uses Input to read inputs before anything else and then stops their input
## this should not have to RPC its own functions, only the people it makes do things
## Selectable layer is on LAYER 5!

const MAP_GRID_COLLISION_MASK: int = 0b1000000000000; #layer 13
const WORLD_ENTITY_COLLISION_MASK: int = 0b10001; #layer 5 and 1
const WORLD_COLLISION_MASK: int = 0b1 #layer 1

## Used by the local player to initiate commands and send commands to the units
## Keeps arrays of all selected units, can have hotkeys for multiple units, uses Input to read inputs before anything else and then stops their input
## this should not have to RPC its own functions, only the people it makes do things
## Selectable layer is on LAYER 5!
# reference Game because we need that for updating data
var game: GameScene;
var entity_holder: EntityHolder;
var map_grid: MapGrid;
var state_manager: StateManager;
var local_player: PlayerData;
var player_data_manager: PlayerDataManager
var action_log: ActionLog = preload("uid://wgm62a18h2ce")

#used by GAME UI to show options for first unit
## Subscibers: [InputGUI]
signal selected_signal(first_unit: Entity);
## Subscibers: [InputGUI]
signal deselected_signal();

var mouse_dragging: bool = false  # Are we currently dragging?
var selected: Array[Entity] = []  # Array of selected units.
var drag_start_position: Vector2 = Vector2.ZERO  # Location where drag began.
@onready var selection_rect: ColorRect = $SelectionRect
@onready var target: MeshInstance3D = $Target
@onready var building_preview: BuildingPreview = $BuildingPreview
@onready var target_mesh : Resource = preload("uid://byfj4352ef6tj")



var groups_dict: Dictionary[int, Array] = {};
var active_unit: int = 0;
var pending_cmd: Dictionary = {};
var debug_int: int = 0;


## Used for discarding un-needed return values
var _discard: bool

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Discard function
	var _n: int
	game = get_tree().get_first_node_in_group("game");
	player_data_manager = get_tree().get_first_node_in_group("player_data_manager");
	entity_holder = get_tree().get_first_node_in_group("entity_holder");
	map_grid = get_tree().get_first_node_in_group("map_grid");
	state_manager = get_tree().get_first_node_in_group("state_manager")
	# Check if its one of our selected units and drop them from the UI
	_n = entity_holder.entity_died.connect(on_entity_died);
	# Subscribe to local player event to get the local player
	_n = game.player_data_manager.local_player_added.connect(on_local_player_added);
	target.hide();


func _process(_delta: float) -> void:
	# Consider moving this to input someday? Not sure
	# Initial boolean checks before initializing all local variables
	# we do not update our display if we have the menu open
	if (
		state_manager.is_in_menu() or selected.is_empty()
		or pending_cmd.is_empty() or !pending_cmd.has("grid_location")
	):
		return;

	var result: Dictionary;
	var pos: Vector3;
	## this will be the floor int value of the collider position based on vertex
	var index: Vector3i;
	## we want to snap to grid tile corners if its an even tile_size, if its odd we want dead center of center
	var preview_position: Vector3
	var size: Vector3i;
	var start_index: Vector3i;
	var x_displacement: int
	var z_displacement: int
	result = get_world_raycast(MAP_GRID_COLLISION_MASK);
	# Combining the if check to make this clearer but may cause an issue
	if (!result or !map_grid.is_location_in_tile_layer(result["position"])): #if the dictionary is empty
		building_preview.hide_preview();
		return;
	building_preview.show_preview();
	pos = result["position"];
	index = Vector3i(floor(pos.x), 0, floor(pos.z));
	size = Vector3i(pending_cmd["tile_size"][0], 0, pending_cmd["tile_size"][1]);
	preview_position = pos;
	x_displacement = floori(float(size.x) / 2)  # if tile_size is 9, this would be 9 - 5 = 4;, if this was 8, this would be 8 - 4 = 4
	z_displacement = floori(float(size.z) / 2) # maybe we dont need to do an int and we can instead just div
	if (size.x % 2): # tile.x is odd, we want to get the x starting value

		preview_position.x = floori(pos.x) + .5 # preview middle positionposition
	else: # tile.x is even
		preview_position.x = roundi(pos.x) # preview middle position
		#if it is on the upper end of the tile we do subtract one less value from start index (displacement is a negative)
		if ((pos.x - floori(pos.x)) >  0.5):
			x_displacement -= 1
	start_index.x = index.x - x_displacement
	if (size.z % 2): # tile.z size is odd
		preview_position.z = floori(pos.z) + .5
	else: # tile.z size is even
		preview_position.z = roundi(pos.z)
		# if it is on the upper end of the tile we do subtract one less value from start index (displacement is a negative)
		if ((pos.z - floori(pos.z)) >  0.5):
			z_displacement -= 1
	start_index.z = index.z - z_displacement
	# Call to building_preview to move preview to new location at X!
	building_preview.update_placement(preview_position,start_index);
# end Process

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		# MOUSE PRESS LOGIC
		if(event.is_action_pressed("select")):
			if(local_player == null):
				return;
			var result: Dictionary
			var obj: Node3D;
			var location: Vector3
			var _err: Error
			var cntrl: bool
			var node_path: String;
			# Attack Move Vars
			var attack_move: bool
			# Grid Location Vars
			var building_properties: Array;
			var tile_size: Array
			var x_size: int
			var z_size: int
			var result_position: Vector3
			var resultant_grid_dictionary: Dictionary
			var cost: Array;
			# Vars used in Selecting
			## Used when control clicking an object to see if we have already selected it [br]
			## If we have the objected in our selected array already, we unselect it
			var has_entity_in_selected: bool;
# Pending Command Block
			if(!pending_cmd.is_empty() && !selected.is_empty()):
				# Color is the same as player_id and used as such
				if (selected[active_unit].color != local_player.player_id && !DebugGlobal.ignore_unit_team):
					clear_pending_cmd();
					return;
				if(pending_cmd.has("cost")):
					cost = pending_cmd["cost"]
					if(!local_player.can_afford(cost[0],cost[1])):
						return;
				# copy command before we edit the arguments
		# the pending command requires a location input
				if(pending_cmd.has("location")):
					attack_move = false; #If we are attack move, we switch to regular attack command for command
					if(pending_cmd["command"] == GlobalConstants.Commands.ATTACK_MOVE):
						attack_move = true;
					result = get_world_click(); #returns null if object is empty
					if (result.is_empty()):
						return;
					obj = result["collider"];
					if (obj is Entity):
						# If this is an entity and we are doing attack move, we switch to just attack command
						if(attack_move):
							node_path = obj.get_path();
							pending_cmd = GlobalConstants.ATTACK_TARGET_DICTIONARY.duplicate();
							pending_cmd["target_node_path"] = node_path;
						else:
							clear_pending_cmd();
							return;
					else:
						location = result["position"];
						pending_cmd["location"] = location;
		# / if(pending_cmd.has("location")):

				# the pending command is targeting a node
				elif(pending_cmd.has("target_node_path")):
					result = get_world_click(); #returns null if object is empty
					if (result.is_empty()):
						return;
					obj = result["collider"];
					if obj is Entity:
						node_path = obj.get_path();
						pending_cmd["target_node_path"] = node_path;
		# end elif(pending_cmd.has("target_node_path")):

		# elif(pending_cmd.has("grid_location")):
				elif(pending_cmd.has("grid_location")):
					# Local Var Defines
					building_properties = pending_cmd["building_properties"];

					# Breakout array into ints for clarity on function calls
					tile_size = pending_cmd["tile_size"];
					x_size = tile_size[0];
					z_size = tile_size[1];

					result = get_world_raycast(MAP_GRID_COLLISION_MASK)
					if(!result):
						clear_pending_cmd();
						return;
					result_position = result["position"];

					# Input the position and size to get the dictionary needded for placement
					resultant_grid_dictionary = map_grid.get_building_placement_dictionary(result_position, x_size, z_size, building_properties);

					# If this was not a part of the grid we quit and return
					if(!resultant_grid_dictionary):
						clear_pending_cmd();
						return;

					# Add gained grid_tile data and associated world position to command
					pending_cmd.merge(resultant_grid_dictionary)
			# End elif(pending_cmd.has("grid_location")):
	# End of Pending Command Block

				# Remove the argument so handle command processes correctly
				_discard = pending_cmd.erase("argument")
				# Send back to handle_cmd function
				handle_cmd(pending_cmd)
				return
			# End pending command block

			# Check if we clicked on an object
			cntrl = Input.is_action_pressed("control");
			result = get_world_click(); #returns null if object is empty

			# If we hit something with our click
			if (!result.is_empty()):
				obj = result["collider"];
				if(obj is Entity):
					# If we are not control click, or its not our unit, clear out our selection
					if(!cntrl  || obj.team != local_player.team):
						clear_selection();

					has_entity_in_selected = false;
					for i : int in range(selected.size(),0, -1):
						if(is_same(selected[i-1],obj)):
							# Tell the specific unit it is no longer selected if it was already in our array
							selected[i-1].unset_selected();
							selected.remove_at(i-1);
							has_entity_in_selected = true;
					if(!has_entity_in_selected):
						obj.set_selected();
						selected.append(obj);
					selected_signal.emit(selected[0]);
					return;

			#if we didn't hit anything
			else:
				if (!cntrl):
					clear_selection();

			# entity is not a unit aka, its scenery or doesnt exist, lets set start dragging
			# we made it through and we didnt select anything
			mouse_dragging = true;
			drag_start_position = event.position;
			selection_rect.show();
			selection_rect.position =drag_start_position;
			selection_rect.size = Vector2.ZERO;

		elif (event.is_action_released("select")):
			if(mouse_dragging == true):
				select_units_2d_projected()
			mouse_dragging = false;
			selection_rect.hide();
		# END OF LEFT MOUSE CLICK LOGIC
	# LEFT MOUSE DRAG LOGIC
	if mouse_dragging && event is InputEventMouseMotion:
		var m_start : Vector2 = drag_start_position;
		var m_end: Vector2 = event.position;

		var diff :Vector2 = m_end - m_start;
		var rect : Rect2 = Rect2(m_start, diff).abs();
		selection_rect.position = rect.position;
		selection_rect.size = rect.size;
	# END OF LEFT MOUSE DRAG LOGIC

	# ONLY PROCESS THESE IF WE HAVE SELECTED UNITS
	if(selected.is_empty()):
		return;
	# Unneccessary check when in the future they will be validated as entities?
	if(!"cmd_dict" in selected[active_unit]):
		return;

	# RIGHT CLICK LOGIC
	if (event.is_action_pressed("action")):
		building_preview.clear_data()
		var cmd: Dictionary = {};
		var target_node_path: String;
		var obj: Node3D
		var result: Dictionary
		var location: Vector3
		if (selected[active_unit].color != local_player.player_id && !DebugGlobal.ignore_unit_team):
			clear_selection();
			return;
		if(!pending_cmd.is_empty()):
			clear_pending_cmd();
			return;
		result = get_world_click();
		if (result.is_empty()):
			target.hide();
			return;
		obj = result["collider"];
		if (obj is Entity):
			target_node_path = obj.get_path();
			#duplication of command dictionary can be redundant since handle_cmd does this as well
			cmd = GlobalConstants.TARGET_UNIT_DICTIONARY.duplicate();
			cmd["target_node_path"] = target_node_path;
			target.hide();
			#unit
		else:
			cmd = GlobalConstants.MOVE_TO_DICTIONARY.duplicate();
			location = result["position"]
			cmd["location"] = location;
			target.global_position = location;
			target.show();
		handle_cmd(cmd);

## Clears the pending command and all associated nodes referencing pending command data [br][br]
## Removes the current preview mesh and preview grid tiles from display in building_preview
## Hides building_preview
func clear_pending_cmd() ->void:
	pending_cmd = {};
	building_preview.clear_data();

func clear_selection() -> void:
	for node: Entity in selected:
		node.unset_selected();
	selected.clear();
	deselected_signal.emit();
	clear_pending_cmd();

# local method that is called before requesting the command over the server. If additional arguments required will defer cmd, otherwise will continue to request_unit_cmd
func handle_cmd(p_cmd: Dictionary) -> void:
	# Clear out any current command we have in pending command
	clear_pending_cmd();
	# ONLY PROCESS THESE IF WE HAVE SELECTED UNITS
	if(selected.is_empty()):
		return;
	# create a new dictionary to not overwrite data incase this comes from the cmd gui
	var cmd: Dictionary = p_cmd.duplicate();
	var unit_path_arr: Array[String] = [];
	var unit_path: String
	var building_properties: Array;
	var preview_string: String;
	var tile_size: Vector3i;
	var supply: int;
	var mineral_cost: int
	var gas_cost: int
	# For ones that will require an argument like a location or target, set up so unhandled input will pick up the cmd
	# This will catch duplicated commands that dont remove the argument section first
	if (cmd.has("argument")):
		if (cmd["argument"] is Array):
			for arg: String in cmd["argument"]:
				if(!cmd.has(arg)):
					cmd[arg] = null;
				if (arg == "grid_location"):
					# We will perhaps move this to background thread loading
					# TODO update this to reflect new grid
					if(cmd.has("grid_location")):
						# Will start updating location as a grid object
						tile_size = Vector3i(cmd["tile_size"][0], 0, cmd["tile_size"][1]);
						building_properties = cmd["building_properties"];
						preview_string = cmd["entity_preview"]
						building_preview.update_preview_data(preview_string,tile_size,building_properties)
			pending_cmd = cmd;
			return;
		else:
			# Only make it a pending command if this does not have an entry for the argument in question
			if(!cmd.has(cmd["argument"])):
				cmd[cmd["argument"]] = null;
				pending_cmd = cmd;
				return;
	# /end if cmd.has("argument")
	# group command
	if(cmd["is_group"] == true):
		for i: int in selected.size():
			unit_path_arr.append(selected[i].get_path())
	# individual command
	else:
		unit_path = selected[active_unit].get_path()
		unit_path_arr.append(unit_path);
		if(active_unit < selected.size() - 1):
			active_unit+= 1
		else:
			active_unit = 0
	# We must check if the command is queueable and we are queueing when we HANDLE the command, because doing it in RPC will not read local input
	if (Input.is_action_pressed("shift")):
		if (cmd["can_queue"] == true):
			# queue not an initialized term in each command, only created in this scenario and used by the receiving unit
			cmd["queue"] = true;
		pending_cmd = cmd;
	else:
		clear_pending_cmd();
	if(cmd.has("cost")):
			mineral_cost = cmd["cost"][0];
			gas_cost = cmd["cost"][1];
			if !local_player.can_afford(mineral_cost, gas_cost):
				action_log.add_message("Not enough resources")
				pending_cmd = {};
				return;
	# We do not prevent sending the command to make units with max supply, you only do not let them finish training the unit
	#if (cmd.has("supply")):
	#		supply = cmd["supply"];
	#		if !local_player.has_supply_for(supply):
	#			action_log.add_message("Not enough supply")
	#			pending_cmd = {};
	#			return;
	request_unit_cmd.rpc_id(get_multiplayer_authority(), unit_path_arr, cmd, local_player.player_id); # We will need to fix this
#end handle_cmd

## client RPCs server/host to start the action, final checks here before sending command
@rpc("any_peer","call_local","reliable")
func request_unit_cmd(unit_path_arr: Array[String], cmd: Dictionary, player_id: int) ->void:
	if (!is_multiplayer_authority()):
		return;
	var target_entity: Entity; # Cast as entity in the future?
	var mineral_cost: int
	var gas_cost: int
	var node_path: String
	var cmd_time: float
	var logged_cmd: Dictionary

	## newly constructed command so that no 2 units are accessing same dictionary data [br][br]
	var constructed_cmd: Dictionary
	# Check unit type
	for unit_path: String in unit_path_arr:
		target_entity = get_tree().root.get_node(unit_path)
		if("entity_type" not in target_entity): # This currently is the workaround for Entity class
			continue;
		if(target_entity.color != player_id): # this does work because the player id is passed into local var player_dict
			if(!DebugGlobal.ignore_unit_team):
				continue;
		# check if cmd has a cost to it and deny if  t afford
		if(cmd.has("cost")):
			mineral_cost = cmd["cost"][0];
			gas_cost = cmd["cost"][1];
			if !player_data_manager.player_data_dict[player_id].can_afford(mineral_cost, gas_cost):
				continue
		# We do not prevent sending the command to make units with max supply, you only do not let them finish training the unit
		#if(cmd.has("supply")):
		#	supply = cmd["supply"];
		#	if !player_data_manager.player_data_dict[player_id].has_supply_for(supply):
		#		continue
		node_path = target_entity.get_path();
		cmd_time = game.get_elapsed_time();
		constructed_cmd = cmd.duplicate();

		# The host is calling this function already, request the command
		target_entity.request_command.rpc_id(get_multiplayer_authority(), constructed_cmd);
		# We may not need to RPC this if we are already the authority as Command Controller

		logged_cmd = {
			#ReplayConstants.TIME_KEY
			"time" = cmd_time,
			#ReplayConstants.PATH_KEY
			"path" = node_path,
			#ReplayConstants.COMMAND_KEY
			"command" = cmd,
		}
		# Currently doesnt do anything yet
		ReplayManager.log_cmd(logged_cmd)

func get_click_pos() -> Vector3:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_length: int = 100
	var camera: Camera3D = get_viewport().get_camera_3d();
	var from: Vector3 = camera.project_ray_origin(mouse_pos)
	var to: Vector3 = from + camera.project_ray_normal(mouse_pos) * ray_length
	var space: PhysicsDirectSpaceState3D = get_viewport().get_world_3d().direct_space_state;

	#To get intersection with colliders
	var ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from,to,1);
	ray_query.collide_with_areas = true
	var raycast_result: Dictionary = space.intersect_ray(ray_query)

	if (raycast_result.is_empty()):
		return Vector3.ZERO;
	else:
		return raycast_result["position"]

func get_world_click() -> Dictionary:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_length: int = 100
	var camera: Camera3D = get_viewport().get_camera_3d();
	var from: Vector3 = camera.project_ray_origin(mouse_pos)
	var to: Vector3 = from + camera.project_ray_normal(mouse_pos) * ray_length
	var space: PhysicsDirectSpaceState3D = get_viewport().get_world_3d().direct_space_state;
	var ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from,to,0b10001); #this is layer 5 and 1 for unit and world
	ray_query.collide_with_areas = true
	var raycast_result: Dictionary = space.intersect_ray(ray_query)
	return raycast_result;

func get_world_raycast(collision_mask: int) -> Dictionary:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_length: int = 100
	var camera: Camera3D = get_viewport().get_camera_3d();
	var from: Vector3 = camera.project_ray_origin(mouse_pos)
	var to: Vector3 = from + camera.project_ray_normal(mouse_pos) * ray_length
	var space: PhysicsDirectSpaceState3D = get_viewport().get_world_3d().direct_space_state;
	var ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from,to,collision_mask);
	ray_query.collide_with_areas = true
	var raycast_result: Dictionary = space.intersect_ray(ray_query)
	return raycast_result;

func select_units_2d_projected() -> void:
	if(!Input.is_action_pressed("control") || selected[0].team != local_player.team):
		clear_selection();
	var cam: Camera3D = get_viewport().get_camera_3d();
	var rect: Rect2 = Rect2();
	rect.position = selection_rect.position;
	rect.size = selection_rect.size;
	var all_entities: Array[Node3D] = entity_holder.global_entity_array;
	var all_units : Array[Node3D] = entity_holder.global_unit_array;
	for unit: Unit in all_units:
		if(rect.has_point(cam.unproject_position(unit.global_position))):
			if(unit.team == local_player.team):
				unit.set_selected();
				selected.append(unit);
	if(selected.is_empty()):
		for entity: Entity in all_entities:
			if(rect.has_point(cam.unproject_position(entity.global_position))):
				entity.set_selected();
				selected.append(entity);
				return;
	if(!selected.is_empty()):
		selected_signal.emit(selected[0])
	pass;

## Called as an event trigger because the player will get initialized AFTER the scene tree has called _ready()
func on_local_player_added(player: PlayerData) ->void:
	print("this never happened")
	var _n: int;
	local_player = player;
	game.player_data_manager.local_player_added.disconnect(on_local_player_added);


func on_entity_died(path: String) ->void:
	var entity: Entity
	# Return if we do not have anything selected
	if (!selected):
		print ("this is getting stopped at !selected")
		return;
	if(!has_node(path)):
		print("this is getting stopped at no node_path probably because its already been freed")
		return;
	entity = get_node(path);
	for i: int in range(selected.size() -1, -1, -1):
		if entity == selected[i]:
			print(selected[i].get_path());
			# InputGUI should update so we call emit selected after we remove it from our group
			entity.unset_selected();
			selected.remove_at(i);
			print("selected now has this much stuff", selected);
			if(!selected):
				deselected_signal.emit()
			else:
				selected_signal.emit(selected[0]);
			return;
