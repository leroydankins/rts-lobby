class_name GameScene
extends Node3D

## Subscribers: NONE
signal quit_event();
## Subscribers: Main
signal score_screen_event();
## Susbcribers: NONE
signal game_finished();
signal settings_pressed();

@onready var game_clock: Label = $UI_Layer/GameClock
@export var player_data_manager: PlayerDataManager;
@onready var command_controller: Node = $CommandController
@onready var state_manager: StateManager = $StateManager
@onready var camera_controller: Node3D = $CameraController
@onready var entity_holder: EntityHolder = $EntityHolder
@onready var spawn_holder: Node3D = $MapHolder/SpawnHolder
@onready var in_game_menu: InGameMenu = $UI_Layer/InGameMenu
@onready var map_grid: MapGrid = $MapGrid

## Array Marker3Ds of used in establishing each player's initial TownHall and Workers
var spawns: Array[Node3D];

var player_resource: int = 400; ## Initial [code] Mineral [/code] count at the start of the game
var player_gas: int = 0; ## Initial [code] Gas [/code] count at the start of the game
var elapsed_time: float = 0; ## Time since [method start_game] has been called
var start_time: float = 0;
var game_is_active: bool = false;
var hr: int = 0;
var minutes: int = 0;
var sec: int = 0;

#used in initialize function
const PLAYER_DICTIONARY_KEY: String = "player_dictionary";



func _ready() -> void:
	for spawn: Node3D in spawn_holder.get_children():
		spawns.append(spawn);
	multiplayer.multiplayer_peer = Lobby.multiplayer.multiplayer_peer;
	# Connect to signals from Lobby
	var _null_var: int = Lobby.start_game.connect(on_start);
	entity_holder.player_lost.connect(on_player_lost);
	player_data_manager.team_won.connect(on_team_won);
	_null_var = in_game_menu.quit_pressed.connect(on_quit);
	_null_var = in_game_menu.settings_pressed.connect(on_settings);
	_null_var = in_game_menu.resume_pressed.connect(on_resume);
	_null_var = in_game_menu.return_to_game_pressed.connect(on_return);
	_null_var = in_game_menu.score_screen_pressed.connect(on_score_screen);
	# Tells the Lobby we have loaded for it to startr the whole thing
	Lobby.call_deferred("rpc_id",get_multiplayer_authority(),"game_scene_loaded")
	#Lobby.game_scene_loaded.rpc_id(get_multiplayer_authority());

func _process(_delta: float) -> void:
	if (!game_is_active):
		return;
	elapsed_time = Time.get_ticks_msec() - start_time;
	sec = int(elapsed_time / 1000) % 60
	minutes = int(elapsed_time/ (1000 * 60)) % 60
	hr = int(elapsed_time/ (1000 * 60 * 60)) % 24
	game_clock.text = "%s: %s: %s" % [hr, minutes, sec]
	pass

## function that server does to set everyone's information [br][br]
## iterates over the Lobby dictionary and establish their information [br][br]
func on_start() -> void:
	if(!is_multiplayer_authority()):
		return
	var p_dict: Dictionary
	var player_id: int;
	var player_username: String;
	var player_race: int;
	var player_team: int;
	var player_data: Array = []
	## See [PlayerDataManager] for dictionary contents
	var initializing_dict: Dictionary = {};
	## Initializing Dictionary for game start in [method GameScene.initialize_local_start]
	var init_dict: Dictionary = {};
	## Spawning Dictionary used to spawn each player
	var spawn_dictionary: Dictionary = {};
	## Int used to dictate which starting location each player [br][br]
	var start_spot: int = 0;
	var spawn_loc: Vector3
	# before all data has been collected for each player and our game dictionary has been created, create the player arr in entity_holder
	var player_arr: Array[int] = [];
	for player: String in Lobby.lobby_player_dictionary:
		player_arr.append(Lobby.lobby_player_dictionary[player][GlobalConstants.COLOR_KEY])
	# Removed entity_holder initialize rpc because it is nwo done at the playerdatamanager
	#entity_holder.initialize_player_arr.rpc(player_arr);
	# For each peer_id in the Lobby
	for peer_id: String in Lobby.lobby_player_dictionary:
		p_dict = Lobby.lobby_player_dictionary[peer_id];
		player_id = p_dict[GlobalConstants.COLOR_KEY];
		player_username = p_dict[GlobalConstants.USERNAME_KEY]
		player_race = p_dict[GlobalConstants.RACE_KEY];
		player_team = p_dict[GlobalConstants.TEAM_KEY];

		# Data is collected from the lobby node and then we do not communicate with lobby after
		initializing_dict = {
		"player_id" = player_id, #num int and also is the same as color
		"player_username" = player_username,
		"player_race" = player_race,
		"player_team" = player_team,
		"player_color" = player_id,
		"player_mineral" = player_resource,
		"player_gas" = player_gas,
		"player_used_supply" = 0,
		"player_max_supply" = 0,
		"player_peer_id" = peer_id,
		"player_playing" = true,
		"player_is_cpu" = p_dict[GlobalConstants.IS_CPU_KEY],
		}

		# Call function on player_data_manager to add unit

		# Create this PlayerData object in the player_data_manager
		player_data_manager.request_new_player(initializing_dict)
		## Establish this data in the player_data_manager
		#player_data_manager.player_dict[player_id] = initializing_dict; #player is an int key for the

		init_dict["spawn_id"] = start_spot; #Package starting location to send in RPC
		spawn_loc = spawns[start_spot].global_position;
		#spawn the starting player's command center via RPC to all players
		spawn_dictionary = {
			"team" = initializing_dict[PlayerDataManager.TEAM_KEY],
			"player_id" = player_id,
			"position" = spawn_loc,
			"color" =  initializing_dict[PlayerDataManager.COLOR_KEY],
			"race" = initializing_dict[PlayerDataManager.RACE_KEY]
		}
		create_initial_player_entities.rpc(spawn_dictionary)
		start_spot += 1;
		# If this is not a CPU player, we call an RPC to establish their local client's configuration
		if(!p_dict[GlobalConstants.IS_CPU_KEY]):
			initialize_local_start.rpc_id(peer_id.to_int(), init_dict, player_id); # RPC To create local player data, data is repeated in local dict for ease of access

	## Initialize every client dictionaries of all player data after establishing it on the host
	## This may be outdated now since we RPC every new player on request_new_player
	#player_data_manager.push_game_data_batch.rpc(player_data_manager.player_dict)

	# RPC call in the next frame so that we can let all the other RPCs get called a frame earlier and keep better sync
	call_deferred("rpc","start_game")


@rpc("authority", "call_local", "reliable")
func add_entity_from_dict(spawn_dictionary: Dictionary) -> void:
	if (multiplayer.get_remote_sender_id() != Lobby.multiplayer_server_id):
		return;
	if (spawn_dictionary.is_empty()):
		return;
	var obj: Node3D = load(spawn_dictionary["file_path"]).instantiate();
	obj.team = spawn_dictionary["team"];
	obj.player_id = spawn_dictionary["player_id"];
	obj.global_position = spawn_dictionary["position"];
	obj.color = spawn_dictionary["color"]; #color is an int, the object will access the actual color via GlobalConstants
	entity_holder.add_child(obj);
	pass;

## Establishes initial units and buildings for each player
@rpc("authority", "call_local", "reliable")
func create_initial_player_entities(dict: Dictionary) -> void:
	var start_building : Node3D;
	var spawn_path : String;
	var packed_scene: PackedScene;
	var spawn_dictionary: Dictionary
	var building_properties: Array;
	var tile_size: Array
	var grid_tiles: Array;
	var resultant_grid_dictionary: Dictionary
	if (dict.is_empty()):
		push_error("BUG AT GAME_SCENE TRYING TO SPAWN INITIAL UNITS");
		return;
	match(dict["race"]):
		0:#dwarf
			spawn_dictionary = GlobalConstants.BUILD_DWARF_SETTLEMENT_DICTIONARY
			# Include units as well for the spawns?
		_:
			#Default is dwarf rn
			spawn_dictionary = GlobalConstants.BUILD_DWARF_SETTLEMENT_DICTIONARY
	# Local Var Defines
	building_properties = spawn_dictionary["building_properties"];
	# Breakout array into ints for clarity on function calls
	tile_size = spawn_dictionary["tile_size"];
	resultant_grid_dictionary = map_grid.get_building_placement_dictionary(dict["position"],tile_size[0],tile_size[1],building_properties)
	spawn_path = spawn_dictionary["file_path"];
	grid_tiles = resultant_grid_dictionary["grid_tiles"]
	# Check that it is still valid
	if(map_grid.is_tiles_valid(Vector3i(grid_tiles[0],0,grid_tiles[1]),Vector3i(grid_tiles[2],0,grid_tiles[3]),building_properties)):
		map_grid.use_tiles(grid_tiles[0], grid_tiles[1], grid_tiles[2], grid_tiles[3])
	else: push_error("WTF")
	packed_scene = load(spawn_path);
	start_building = packed_scene.instantiate();
	start_building.team = dict["team"];
	# color is an int, the object will access the actual color via GlobalConstants
	start_building.color = dict["color"];
	## Sets is_constructed to true prior to adding the building to skip the build process
	start_building.is_constructed = true;
	entity_holder.register_building(start_building, grid_tiles);
	start_building.global_position = dict["position"];
	pass;

#set up game for player, called by rpc_id to each specific player
@rpc("authority", "call_local", "reliable")
func initialize_local_start(init_dict: Dictionary, player_id: int) -> void:
	player_data_manager.initialize_local_start(player_id);
	if (init_dict.is_empty()):
		push_error(multiplayer.get_unique_id(), "cannot initialize game start data, init dict was empty")
		return;
	if (init_dict.has("spawn_id")):
		var spawn : Marker3D = spawns[init_dict["spawn_id"]];
		camera_controller.global_position = Vector3(spawn.global_position.x, 0, spawn.global_position.z);

## called by the server, each local person starts the _process function [br][br]
@rpc("authority","call_local","reliable")
func start_game() -> void:
	print("started game game start at %s" % Time.get_ticks_msec())
	process_mode = Node.PROCESS_MODE_INHERIT
	game_is_active = true;
	game_clock.text = "00:00";
	start_time = Time.get_ticks_msec();

@rpc("any_peer","call_local","reliable")
func request_player_lost(losing_player: int) ->void:
	if(!is_multiplayer_authority()):
		return;
	var peer_id: int = int(player_data_manager.player_data_dict[losing_player].peer_id)
	player_data_manager.request_player_lost(losing_player); #will emit team won if team wins
	push_player_lost_rpc.rpc(peer_id); # tell the clients that this person quit so they stop syncing

@rpc("authority","call_local","reliable")
func push_player_lost_rpc(peer_id: int) ->void:
	var sync_array: Array[Node] = get_tree().get_nodes_in_group("sync_component")
	# If we are the local peer, disable our process mode and end the game
	if(peer_id == int(player_data_manager.player_data_dict[player_data_manager.local_id].peer_id)):
		process_mode = Node.PROCESS_MODE_DISABLED;
		game_is_active = false;
		in_game_menu.show_defeat();
		get_tree().call_group("sync_component","stop_sync");
	# Regardless of this being local, iterate on them all after to set visibility
	for sync: SyncComponent in sync_array:
		sync.set_visibility_for(peer_id, false)

@rpc("authority", "call_local", "reliable")
func end_game_rpc(is_winner: bool) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED;
	get_tree().call_group("sync_component","stop_sync");
	game_is_active = false;
	if (is_winner):
		in_game_menu.show_victory();
	else:
		in_game_menu.show_defeat();


## @deprecated: does not work with PlayerData
func get_player_data() ->Dictionary:
	return player_data_manager.player_data_dict;
func get_player_history() ->Dictionary:
	return {};
func get_cmd_array() -> Dictionary:
	return {};
func get_elapsed_time() -> float:
	var time: float = Time.get_ticks_msec() - start_time;
	return time;



## Gets called via signal when multiplayer authority from entity_holder signal [br][br]
## For consistency with [method on_quit] method we will still just RPC the player_lost method
func on_player_lost(player_id: int) ->void:
	request_player_lost.rpc_id(get_multiplayer_authority(),player_id);

#players lose individually, but its a team that wins in the game logic
func on_team_won(winner_team: int) ->void:
	if(!is_multiplayer_authority()):
		return;
	var player_dict: Dictionary = player_data_manager.player_data_dict;
	var peer_id: String;
	for player: int in player_dict:
		# Skip CPUs
		if (player_data_manager.player_data_dict[player].is_cpu):
			continue;
		peer_id = player_dict[player].peer_id;
		if player_dict[player].team == winner_team:
			end_game_rpc.rpc_id(int(peer_id), true); # Winner
		else:
			end_game_rpc.rpc_id(int(peer_id), false);

func on_quit() -> void:
	# tell the server that we quit
	request_player_lost.rpc_id(get_multiplayer_authority(),player_data_manager.local_id);
	#player_data_manager.player_lost.rpc(player_data_manager.local_id);

func on_resume() ->void:
	in_game_menu.toggle_menu();
	pass;

func on_return() -> void:
	in_game_menu.toggle_menu(); #same as resume for now until we implement paused single player gaming :3 3/25/26
	pass;

func on_score_screen() ->void:
	#emit signal to main menu to swap to that and get the hell out of here
	score_screen_event.emit();
	pass;

func on_settings() ->void:
	settings_pressed.emit();
	pass;
