class_name PlayerDataManager
extends Node
## Manages the player data and syncs it across the network due to the player data objects being resources and not SYNC'd in the scene tree [br][br]
## Player ID, Username, Race, Team, Color, Peer ID, shouldn't change so there is no access function to update these after initialization [br][br]
## Individual methods called for updates to supply, max supply, mineral and gas. Possible method for updating "playing" for if a player quits
## Subscribers: [GameScene]
signal team_won(winning_team: int);
## Subscribers: [CommandGUI], [ResourceBox] [br]
## Emitted when player data is updated on each client (this includes the server in P2P gameplay)
signal data_updated(player_id: int, player_dict: Dictionary);
## Subscribers: [ResourceBox]
signal local_player_added(player: PlayerData)
## Subscribers: [CommandGUI], [ResourceBox]
signal mineral_updated(player_id: int, mineral: int);
## Subscribers: [CommandGUI], [ResourceBox]
signal gas_updated(player_id: int, gas: int);



#################################################################
##var player_dictionary: Dictionary[String, Variant] = { ##Data is collected from the lobby node and then we do not communicate with lobby after

# dictionary of all players and their in game data (like minerals/gas/supply)

## Each player has a dictionary of the following fields
## Accessed by the int value of their player id [br][br]
##[code] player_id[/code] :  [int] Assigned to all units owned by of player_id player, same as player_color  [br][br]
##[code] player_username[/code] :  [String] Username associated with the player established in the Menus, [br][br]
##[code] player_race[/code] :  [int] Player Race chosen in [Lobby], Race string is accessed from [constant GlobalConstants.RACES] [br][br]
##[code] player_team[/code] :  [int] value representing Team, used in win condition testing and for determining what is visible [br][br]
##[code] player_color[/code] :  [int] value same as player_id but used to determine color of units [br][br]
##[code] player_mineral[/code] :  [int] Amount of mineral resource, managed by [PlayerDataManager] [br][br]
##[code] player_gas[/code] :  [int] Amount of gas resource, managed by [PlayerDataManager] [br][br]
##[code] player_used_supply[/code] :  [int] of Current Supply, managed by [PlayerDataManager] [br][br]
##[code] player_max_supply[/code] :  [int] of Max Supply, managed by [PlayerDataManager] [br][br]
##[code] player_peer_id[/code] :  [String] Online Multiplayer Peer ID for the individual, used in RPC ID calls but game logic should rely on player_id [br][br]
##[code] player_playing[/code] :  [bool] for checking players still in game in win/loss conditionals [br][br]
##[code] player_is_cpu[/code] :  [bool] determines if player is a cpu or a player to RPC [br][br]
#var player_dict: Dictionary[int, Dictionary] = {};
## See [PlayerData] for information on the resource type
var player_data_dict: Dictionary[int, PlayerData] = {};

var local_id: int ## This is the player color id number that is tied to local machine's player identity

const USERNAME_KEY: String = "player_username";
const RACE_KEY: String = "player_race";
const COLOR_KEY: String = "player_color"; ##the color will be the same as the player id!
const TEAM_KEY: String = "player_team";
const PEER_ID_KEY: String = "player_peer_id";
const USED_SUPPLY_KEY: String = "player_used_supply";
const MAX_SUPPLY_KEY: String = "player_max_supply";
const GAS_KEY: String = "player_gas";
const MINERAL_KEY: String = "player_mineral";
const PLAYING_KEY: String = "player_playing";
const IS_CPU_KEY: String = "player_is_cpu";

#
#func get_player_data(player_id: int, player_property: String) -> Variant:
#	if(!player_data_dict.has(player_id)):
#		return;
#	return player_dict[player_id][player_property];

## Defines local ID as the given player_id and emits signal for local_player_added
func initialize_local_start(player_id: int) ->void:
	local_id = player_id
	if player_data_dict.has(player_id):
		print("we had a local player in the player data dict!");
		local_player_added.emit(player_data_dict[player_id])

######################## PLAYER DATA OBJECT VERSIONS
@rpc("any_peer", "call_local", "reliable")
func request_new_player(data: Dictionary) ->void:
	if (!is_multiplayer_authority()):
		return;
	# Do some check of valid player data?
	push_new_player.rpc(data)

@rpc("any_peer", "call_local", "reliable")
func request_mineral_update(player_id: int, mineral: int) ->void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_mineral_update: Unable to update mineral, requested data change on non-existant player")
		return;
	push_mineral_update.rpc(player_id, mineral)

@rpc("any_peer", "call_local", "reliable")
func request_gas_update(player_id: int,gas: int) ->void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_gas_update: Unable to update mineral, requested data change on non-existant player")
		return;
	push_gas_update.rpc(player_id, gas)

## Gets called directly from [method GameScene.on_quit] and [method GameScene.on_player_lost]
@rpc("any_peer","call_local","reliable")
func request_player_lost(player_id:int) -> void:
	if(!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_player_lost: Unable to update player state, requested data change on non-existant player")
		return;
	var player: PlayerData = player_data_dict[player_id];
	var team: int = player.team;
	var team_lost: bool = true;
	var teams_left: Array[int] = [];
	var p_player: PlayerData;
	# manually update player so that checks are done NOW and not messed up with RPC timing
	player.is_playing = false;
	push_player_lost.rpc(player_id) # sends player update to all players
	# From here check if the game is over
	for p_id: int in player_data_dict.keys():
		p_player = player_data_dict[p_id]
		if(p_player.team == team): # checks if we or other playersif we have teammates that are still in the game and havent lost
			if(p_player.is_playing):
				team_lost = false;
	if (team_lost):#  if this team lost, check other teams to see who won or if game continues
		# we should definitely get here in 1v1
		print(team, "is the team that lost")
		for p_id: int in player_data_dict.keys():
			p_player = player_data_dict[p_id]
			if (p_player.team == team):
				continue;
			if (teams_left.has(p_player.team)):
				continue;
			if(p_player.is_playing): # this is the issue? What was the issue? lmao got rid of it # 10/2/26
				teams_left.append(p_player.team);
		if(teams_left.size() == 1):
			#We say which team won! goes to multiplayer authority and then rpc out
			team_won.emit(teams_left[0]);

## TODO
@rpc("any_peer","call_local","reliable")
func request_new_unit(player_id:int, node_path: String) ->void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_new_unit: Unable to update, requested data change on non-existant player")
		return;
	push_new_building.rpc(player_id,node_path)

@rpc("any_peer","call_local","reliable")
func request_remove_unit(player_id:int, node_path: String) ->void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_new_unit: Unable to update, requested data change on non-existant player")
		return;
	push_remove_building.rpc(player_id,node_path)

@rpc("any_peer","call_local","reliable")
func request_remove_building(player_id:int, node_path: String) ->void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_new_unit: Unable to update, requested data change on non-existant player")
		return;
	push_remove_building.rpc(player_id,node_path)

@rpc("any_peer","call_local","reliable")
func request_new_building(player_id:int, node_path: String) ->void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_new_buiding: Unable to update, requested data change on non-existant player")
		return;
	push_new_building.rpc(player_id,node_path)


@rpc("authority", "call_local", "reliable")
func push_new_player(data: Dictionary) ->void:
	var player_id: int = data[COLOR_KEY];
	var username: String = data[USERNAME_KEY];
	var race: int = data[RACE_KEY]
	var team: int = data[TEAM_KEY]
	## Multiplayer Peer ID
	var peer_id: String = data[PEER_ID_KEY];
	var is_cpu: bool = data[IS_CPU_KEY];
	var minerals: int = data[MINERAL_KEY];
	var gas: int = data[GAS_KEY];
	# Create the new player (this gets done on all guys at the same time
	var new_player: PlayerData = PlayerData.new(
		player_id, username, race,
		team, peer_id, is_cpu, minerals, gas
		)
	player_data_dict[player_id] = new_player;
	print(player_data_dict.keys(), "are the keys to the playerdata objects!")


@rpc("authority", "call_local", "reliable")
func push_mineral_update(player_id: int, mineral: int ) ->void:
	var player: PlayerData = player_data_dict[player_id];
	var val: int = player.mineral;
	var new_val: int = val + mineral;
	if (new_val <= 0):
		new_val = 0;
	elif(new_val >= GlobalVariables.max_mineral):
		new_val = GlobalVariables.max_mineral
	player.mineral = new_val;
	mineral_updated.emit(player_id, player.mineral)

@rpc("authority", "call_local", "reliable")
func push_gas_update(player_id: int, gas:int ) ->void:
	var player: PlayerData = player_data_dict[player_id];
	var val: int = player.gas;
	var new_val: int = val + gas;
	if (new_val <= 0):
		new_val = 0;
	elif(new_val >= GlobalVariables.max_gas):
		new_val = GlobalVariables.max_gas
	player.gas = new_val;
	gas_updated.emit(player_id, player.gas)

@rpc("authority", "call_local", "reliable")
func push_player_lost(player_id: int) ->void:
	var player: PlayerData = player_data_dict[player_id];
	player.is_playing = false;

## Gets called outside of RPC without request method when registering units in [EntityHolder]
@rpc("authority", "call_local", "reliable")
func push_new_unit(player_id:int, node_path: String) ->void:
	var player: PlayerData = player_data_dict[player_id]
	var unit: Unit;
	if (!has_node(node_path)):
		return;
	unit = get_node(node_path)
	player.add_unit(unit);


## Gets called outside of RPC without request method when removing units in [EntityHolder]
@rpc("authority", "call_local", "reliable")
func push_remove_unit(player_id:int, node_path: String) ->void:
	var unit: Unit;
	var player_data: PlayerData;
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_new_unit: Unable to update, requested data change on non-existant player")
		return;
	unit = get_node(node_path);
	player_data = player_data_dict[player_id];
	player_data.remove_unit(unit);


## Gets called outside of RPC without request method when registering buildings in [EntityHolder]
@rpc("authority", "call_local", "reliable")
func push_new_building(player_id:int, node_path: String) ->void:
	var player: PlayerData = player_data_dict[player_id]
	var building: Building;
	if (!has_node(node_path)):
		return;
	building = get_node(node_path)
	player.add_building(building);

## Gets called outside of RPC without request method when removing buildings in [EntityHolder]
@rpc("authority", "call_local", "reliable")
func push_remove_building(player_id:int, node_path: String) ->void:
	var building: Building;
	var player_data: PlayerData;
	if (!is_multiplayer_authority()):
		return;
	if (!player_data_dict.has(player_id)):
		push_error("request_new_unit: Unable to update, requested data change on non-existant player")
		return;
		var unit: Unit;
	building = get_node(node_path);
	player_data = player_data_dict[player_id];
	player_data.remove_building(building);

#########################################################################################################
#############################################  OLD DICTIONARY VERSIONS
#########################################################################################################
## Changes to mineral/gas resources are additive in request data
#@rpc("any_peer", "call_local", "reliable")
#func request_player_data_update(player_id: int, key: String, data: Variant) -> void:
#	if (!is_multiplayer_authority()):
#		return;
#	if (!player_dict.has(player_id)):
#		return;
#	if(key == MINERAL_KEY || key == GAS_KEY):
#		var val: int = player_dict[player_id][key];
#		var new_val: int = val + data;
#		if (val <= 0):
#			val = 0;
#		data = new_val;
#	player_dict[player_id][key] = data;
#	# Update is made to everyone when the push is sent out
#	push_player_data_update.rpc(player_id,key,data); # Update signal (for other subscribed nodes) is sent here
#
###TODO
#@rpc("any_peer", "call_local", "reliable")
#func request_player_data_update_batch(_player_id: int, _new_dict: Dictionary[String,Variant]) ->void:
#	#send a full local player dictionary to that player
#	pass;
#
###TODO
#@rpc("authority", "call_local", "reliable")
#func push_player_data_update(updated_player: int, key: String, data: Variant) ->void:
#	#if this is not a valid player return;
#	if (!player_dict.has(updated_player)):
#		push_error("not a valid player in dictionary");
#		return;
#	#update our player_dictionary
#
#	player_dict[updated_player][key] = data;
#	data_updated.emit(updated_player, player_dict[updated_player]);
#	pass;
#
#@rpc("authority", "call_local", "reliable")
#func push_player_data_update_batch(updated_player:int, dict: Dictionary[int, Variant]) ->void:
#	#if this is not a valid player return;
#	if (!player_dict.has(updated_player)):
#		push_error("not a valid player in dictionary");
#		return;
#		#if we are updating the local player's information
#	#update our player_dictionary
#	player_dict[updated_player] = dict;
#	data_updated.emit(updated_player, player_dict[updated_player]);

# Called during the game initialization startup
@rpc("authority","call_local","reliable")
func push_game_data_batch(dict: Dictionary[int, Dictionary]) ->void:
	#player_data_dict = dict;
	#for player: int in player_data_dict:
		#data_updated.emit(player, player_dict[player]);
	pass;

## Used by Worker [Unit] and UnitTrainerComponent [br]
## Actually spends the resources so if this command is accepted there can be no further checks on accepting command[br]
## [br] Meaning: Do this LAST, no supply checks no build queue checks can be done fater this
func spend_resources(player_id: int, cost_arr: Array) -> bool:
	var player: PlayerData = player_data_dict[player_id];
	var mineral_cost: int = cost_arr[0];
	var gas_cost: int = cost_arr[1];
	# final check on resources
	if (mineral_cost > player.mineral):
		return false;
	if (gas_cost> player.gas):
		return false;
	# cost array is converted to absolute values
	request_mineral_update.rpc(player_id,-1 *abs(mineral_cost))
	#request_player_data_update.rpc(player_id, MINERAL_KEY, -1 * abs(mineral_cost));
	request_gas_update.rpc(player_id,-1 * abs(gas_cost))
	#request_player_data_update.rpc(player_id, GAS_KEY, -1 * abs(gas_cost));
	return true;

# cost array is converted to absolute values
func refund_resources(player_id: int, cost_arr: Array) ->void:
	var mineral_cost: int = cost_arr[0];
	var gas_cost: int = cost_arr[1];
	request_mineral_update.rpc(player_id,abs(mineral_cost))
	#request_player_data_update.rpc(player_id, MINERAL_KEY, abs(mineral_cost));
	request_gas_update.rpc(player_id,abs(gas_cost))
	#request_player_data_update.rpc(player_id, GAS_KEY, abs(gas_cost));
	return

# check which resource to supply in this scenario, different than spend or refund
func gain_resources(player_id: int, cost_arr: Array) ->void:
	var amt: int = cost_arr[0];
	# slot 0 is amount, slot 1 is resource type
	match(cost_arr[1]):
		GlobalConstants.ResourceType.MINERAL:
			request_mineral_update.rpc(player_id,amt)
			return;
		GlobalConstants.ResourceType.GAS:
			request_gas_update.rpc(player_id,amt)
			return;
