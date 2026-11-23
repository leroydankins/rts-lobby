class_name EntityHolder
extends Node3D
## Entity holder does RPC updates and changes across all players for entity and unit tracking[br][br]
## Builders/Buildings and local players will do their own checks if something is creatable with resources/supply [br]
## However, another final check at the server

## Subscribers: [GameScene]
signal player_lost(player_id: int);
## Subscibers: [CommandController]
signal entity_died(path: String);

var map_grid:  MapGrid;
var player_data_manager: PlayerDataManager;

var global_entity_array: Array[Node3D] = [];
var global_unit_array: Array[Node3D] = [];
##
var global_building_array: Array[Node3D] = [];
## @experimental: This var may be updated or removed in later versions
## Dictionary holding the following information: [br][br]
## Key: [code] node_path [/code] : String of the node_path. [br][br]
## Value: Building's location on MapGrid in the following Array [br] [br]
## [code] x_start [/code] :    Starting X Tile in MapGrid [br]
## [code] z_start [/code] :    Starting Z Tile in MapGrid [br]
## [code] x_size [/code] :     Length of Tiles in X Direction on MapGrid [br]
## [code] z_size [/code] :     Length of Tiles in Z Direction on MapGrid [br]
var grid_dictionary: Dictionary[String, Array] = {};
## @experimental: This var may be updated or removed in later versions
## Not sure
var global_resource_array: Array[Node3D] = [];
## Each player has a [Dictionary] of Arrays for units and buildings owned by their player, tracked here
## Keys: [br][br]
## [code]buildings[/code] : [Array][[Node3D]] of each instanced Building for given Player [br][br]
## [code]units[/code] : [Array][[Node3D]] of each instanced Unit for given Player[br][br]
## Each array is looped through when registering or deregistering units, the  owning player's [Dictionary] is accessed via the color [int] of the entity



#ENTITY HOLDER WILL KEEP ARRAYS OF ALL THE PLAYERS UNITS, WE WILL ADD THEM TO GROUPS AND ITERATE THROUGH GROUPS TO GET SUPPLY
#WE WILL THEN UPDATE THIS INFORMATION BY SAYING INDIVIDUAL PLAYER NOW HAS BLANK SUPPLY 3/23
#we need to have a dictionary for each player that details the team, units, supply, etc

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map_grid = get_tree().get_first_node_in_group("map_grid");
	player_data_manager = get_tree().get_first_node_in_group("player_data_manager")
	var entities: Array[Node] = get_children();
	for entity: Node3D in entities:
		global_entity_array.append(entity);
		if(entity.ENTITY_TYPE == GlobalConstants.EntityType.BUILDING):
			global_building_array.append(entity);
		elif(entity.ENTITY_TYPE == GlobalConstants.EntityType.UNIT):
			global_unit_array.append(entity);
		elif(entity.ENTITY_TYPE == GlobalConstants.EntityType.RESOURCE):
			global_resource_array.append(entity);

## Request to instantiate building called by client RPC [br]
## Called by requesting client (possibly already authority) [br][br]
## Validates the command has requisite data and the tiles are available for placement
## Calls [method instantiate_building] as an RPC
@rpc("any_peer","call_local","reliable")
func request_instantiate_building(spawn_dict: Dictionary) ->void:
	# Only proceed if you are host
	if (!is_multiplayer_authority()):
		return;
	# Checks are done by auhtority here before instantiating the building
	if (
		!spawn_dict.has("grid_tiles") or !spawn_dict.has("building_properties")
	):
		print("EntityHolder: request_instantiate_building() failed. Did not contain 'grid_tiles' or 'building_properties' in spawn_dict");
		return;
	## Array of [x_start, z_start, x_size, z_size] integer values
	var grid_tiles: Array = spawn_dict["grid_tiles"];
	var start_index: Vector3i = Vector3i(grid_tiles[0],0, grid_tiles[1])
	var size : Vector3i = Vector3i(grid_tiles[2],0, grid_tiles[3])
	## Building Properties is an array of [enum GlobalConstants.BuildingType] values to indicate properties of instantiated building
	var building_properties: Array = spawn_dict["building_properties"];
	if !map_grid.is_tiles_valid(start_index,size, building_properties):
		return;
	instantiate_building.rpc(spawn_dict);


## Called via RPC from [method request_instantiate_building] after authority has checked validity
## Instantiates the building, uses the MapGrid metadata to validate request and then request MapGrid use the tiles. Logs what tiles are in use for freeing
@rpc("authority", "call_local", "reliable")
func instantiate_building(spawn_dict: Dictionary) ->void:
	var grid_tiles: Array = spawn_dict["grid_tiles"];
	var x_start: int = grid_tiles[0]
	var z_start: int = grid_tiles[1]
	var x_size: int = grid_tiles[2]
	var z_size : int = grid_tiles[3]
	var entity: Node3D
	var file_path : String = spawn_dict["file_path"]
	var pack : PackedScene = load(file_path);
	entity = pack.instantiate();
	entity.team = spawn_dict["team"];
	#color is an int, the object will access the actual color via GlobalConstants
	entity.color = spawn_dict["color"];

	map_grid.use_tiles(x_start, z_start, x_size, z_size)

	register_entity(entity);
	var entity_node_path: String = entity.get_path();
	grid_dictionary[entity_node_path] = grid_tiles;

	entity.global_position = spawn_dict["building_position"];


## Called via RPC from the authority after doing final checks
@rpc("authority", "call_local", "reliable")
func instantiate_entity(spawn_dict: Dictionary, cmd: Dictionary) -> void: #Called in most scenarios, only builders need direct access to node for building
	# Loading from disk is very slow in gameplay and we should preload all of these things ahead of time
	var entity: Entity = load(spawn_dict["file_path"]).instantiate();
	var depot_cmd: Dictionary = GlobalConstants.SET_DEPOT_DICTIONARY.duplicate();
	var depot_path: String
	entity.team = spawn_dict["team"];
	#color is an int, the object will access the actual color via GlobalConstants
	entity.color = spawn_dict["color"];
		#if(spawn_dict.has("resource_depot") && "resource_depot" in entity):
		#	depot_path = spawn_dict["resource_depot"];
		#var depot: Node3D = get_tree().root.get_node(depot_path);
		#entity.resource_depot = depot
	register_entity(entity);
	entity.global_position = spawn_dict["position"];
	entity.global_position.y += entity.ENTITY_HEIGHT_OFFSET;
	## We need to create a controller that this command goes through if its NOT the command controller, for command logging
	if(is_multiplayer_authority()):
		# This makes the worker node initially target the resource depot to assign it to the entity
		if(spawn_dict.has("resource_depot") && "resource_depot" in entity):
			# Lets skip some steps and just set it here? Why not just set the entity's resource depot to be this object already
			depot_path = spawn_dict["resource_depot"];
			depot_cmd["target_node_path"] = depot_path
			entity.request_command.rpc(depot_cmd)
		if(cmd.is_empty()):
			return;
		entity.request_command.rpc(cmd);


## Called locally on every player after we instantiate since you cannot rpc Nodes
## Assigns buildings to [member global_building_array] and units to [member global_unit_array] [br][br]
## Do not use map_grid tiles here due to the fact that we check that BEFORE node creation [br][br]
## Not an RPC, called inside of RPCs
func register_building(building: Building, grid_tiles: Array) -> void:
	var entity_node_path: String
	var player_id: int = building.color;
	global_entity_array.append(building);
	global_building_array.append(building);
	add_child(building);
	entity_node_path = building.get_path();
	player_data_manager.push_new_building(player_id, entity_node_path);
	grid_dictionary[entity_node_path] = grid_tiles;

## Called locally on every player after we instantiate since you cannot rpc Nodes
## Assigns unit to [member global_building_array] and to [member global_unit_array] [br][br]
## Calls [PlayerDataManager.push_new_unit] without doing an RPC since this is called already internal to an RPC
## Does NOT assign to Dictionary [member grid_dictionary] due to requiring grid_tiles data present in instantiate building[br][br]
## Not an RPC, called inside of RPCs
func register_unit(unit: Unit) -> void:
	var entity_node_path: String
	var player_id: int = unit.color;
	global_entity_array.append(unit);
	global_unit_array.append(unit);
	add_child(unit);
	entity_node_path = unit.get_path();
	player_data_manager.push_new_unit(player_id, entity_node_path);

## Called locally on every player after we instantiate since you cannot rpc Nodes
## Assigns buildings to [member global_building_array] and units to [member global_unit_array] [br][br]
## Does NOT assign to Dictionary [member grid_dictionary] due to requiring grid_tiles data present in instantiate building [br][br]
## Not an RPC, called inside of RPCs
func register_entity(entity: Entity) -> void:
	var player_id: int = entity.color;
	global_entity_array.append(entity);
	add_child(entity);
	# If the entity is a building, assign it to the map_grid and track it
	if(entity is Building):
		global_building_array.append(entity);
		player_data_manager.push_new_building(player_id, entity.get_path());
	elif(entity is Unit):
		global_unit_array.append(entity);
		player_data_manager.push_new_unit(player_id, entity.get_path());

## Does this need to be called as an RPC? When does this get called
@rpc("any_peer","call_local","reliable")
func request_remove_entity(entity_path: String) ->void:
	print("requested remove entity, are we the authority?" , is_multiplayer_authority())
	if(!is_multiplayer_authority()):
		return;
	if (!has_node(entity_path)):
		return;
	print("We requested the remove entity")
	remove_entity.rpc(entity_path);


## Iterates through
@rpc("authority", "call_local", "reliable")
func remove_entity(entity_path: String) -> void:
	var entity: Entity = get_node(entity_path);
	var ent_color: int = entity.color;
	var _n : int;
	var action_log : ActionLog = preload(GlobalConstants.ACTION_LOG_PATH)
	action_log.add_message("We are removing the entity from the scene so thats a good sign!");
	print("we are removing the entity")
	entity_died.emit(entity_path);
	for i: int in range(global_entity_array.size()-1,-1, -1):
		if (entity == global_entity_array[i]):
			global_entity_array.remove_at(i);
			break;
	if (entity is Unit):
		for i: int in range(global_unit_array.size()-1,-1, -1):
			if (entity == global_unit_array[i]):
				global_unit_array.remove_at(i);
				break;
		player_data_manager.push_remove_unit(ent_color, entity_path);
	elif(entity is Building):
		## Remove them from the MapGrid
		if(!grid_dictionary.has(entity_path)):
			push_warning("Building was not in the grid? May be functionality later if buildings fly like terran!! :3")
		var grid_tiles: Array = grid_dictionary[entity_path];
		# We will break the array into variables to make the code clearer
		var x_start: int = grid_tiles[0];
		var z_start: int = grid_tiles[1];
		var x_size: int = grid_tiles[2];
		var z_size: int = grid_tiles[3];
		map_grid.free_tiles(x_start,z_start,x_size,z_size);
		# discard var to ignore warning on discarded return type
		_n = grid_dictionary.erase(entity_path);
		player_data_manager.push_remove_building(ent_color, entity_path);
		#check to see if that was the last building and end game
		# This can be done at the player data level as well?
		if(is_multiplayer_authority()):
			if(player_data_manager.player_data_dict[ent_color].building_arr.is_empty()):
				player_lost.emit(ent_color); # Goes to game scene who calls player data manager
	# Do we remove child or do we queue free or do we just let them be dead after their own animation?
	entity.call_deferred("queue_free");

func scrub_lists() ->void:
	for i: int in range(global_building_array.size()-1,-1, -1):
		if (global_building_array[i] == null):
			global_building_array.remove_at(i);
	for i: int in range(global_unit_array.size()-1,-1, -1):
		if (global_unit_array[i] == null):
			global_unit_array.remove_at(i);
	for i: int in range(global_entity_array.size()-1,-1, -1):
		if (global_entity_array[i] == null):
			global_entity_array.remove_at(i);
