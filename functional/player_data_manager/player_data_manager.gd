class_name PlayerDataManager
extends Node
## Subscribers: [GameScene]
signal team_won(winning_team: int);
## Subscribers: [CommandGUI] [br]
## Emitted when player data is updated on each client (this includes the server in P2P gameplay)
signal data_updated(player_id: int, player_dict: Dictionary);

#################################################################
##var player_dictionary: Dictionary[String, Variant] = { ##Data is collected from the lobby node and then we do not communicate with lobby after

#dictionary of all players and their in game data (like resources)

## Each player has a dictionary of the following fields
## Accessed by the int value of their player id [br][br]
##[code] player_id[/code] :  [int] Assigned to all units owned by of player_id player, same as player_color  [br][br]
##[code] player_username[/code] :  [String] Username associated with the player established in the Menus, [br][br]
##[code] player_race[/code] :  [int] Player Race chosen in [Lobby], Race string is accessed from [constant GlobalConstants.RACES] [br][br]
##[code] player_team[/code] :  [int] value representing Team, used in win condition testing and for determining what is visible [br][br]
##[code] player_color[/code] :  [int] value same as player_id but used to determine color of units [br][br]
##[code] player_mineral[/code] :  [int] Amount of mineral resource, managed by [PlayerDataManager] [br][br]
##[code] player_gas[/code] :  [int] Amount of gas resource, managed by [PlayerDataManager] [br][br]
##[code] player_supply[/code] :  [Array] of Initialized Supply, [ [code]used[/code] ,  [code]capacity[/code] ] [br][br]
##[code] player_peer_id[/code] :  [String] Online Multiplayer Peer ID for the individual, used in RPC ID calls but game logic should rely on player_id [br][br]
##[code] player_playing[/code] :  [bool] for checking players still in game in win/loss conditionals [br][br]
##[code] player_is_cpu[/code] :  [bool] determines if player is a cpu or a player to RPC [br][br]
var player_dict: Dictionary[int, Dictionary] = {};
var player_object_dict: Dictionary[int, Object] = {};

var local_id: int ## This is the player color id number that is tied to local machine's player identity
const USERNAME_KEY: String = "player_username";
const GAS_KEY: String = "player_gas";
const RACE_KEY: String = "player_race";
const COLOR_KEY: String = "player_color"; ##the color will be the same as the player id!
const TEAM_KEY: String = "player_team";
const PEER_ID_KEY: String = "player_peer_id";
const SUPPLY_KEY: String = "player_supply";
const MINERAL_KEY: String = "player_mineral";
const PLAYING_KEY: String = "player_playing";
const IS_CPU_KEY: String = "player_is_cpu";


## Changes to mineral/gas resources are additive in request date
@rpc("any_peer", "call_local", "reliable")
func request_player_data_update(player_id: int, key: String, data: Variant) -> void:
	if (!is_multiplayer_authority()):
		return;
	if (!player_dict.has(player_id)):
		return;
	if(key == MINERAL_KEY || key == GAS_KEY):
		var val: int = player_dict[player_id][key];
		var new_val: int = val + data;
		if (val <= 0):
			val = 0;
		data = new_val;
	player_dict[player_id][key] = data;
	# Update is made to everyone when the push is sent out
	push_player_data_update.rpc(player_id,key,data); # Update signal (for other subscribed nodes) is sent here

##TODO
@rpc("any_peer", "call_local", "reliable")
func request_player_data_update_batch(_player_id: int, _new_dict: Dictionary[String,Variant]) ->void:
	#send a full local player dictionary to that player
	pass;

##TODO
@rpc("authority", "call_local", "reliable")
func push_player_data_update(updated_player: int, key: String, data: Variant) ->void:
	#if this is not a valid player return;
	if (!player_dict.has(updated_player)):
		push_error("not a valid player in dictionary");
		return;
	#update our player_dictionary

	player_dict[updated_player][key] = data;
	data_updated.emit(updated_player, player_dict[updated_player]);
	pass;

@rpc("authority", "call_local", "reliable")
func push_player_data_update_batch(updated_player:int, dict: Dictionary[int, Variant]) ->void:
	#if this is not a valid player return;
	if (!player_dict.has(updated_player)):
		push_error("not a valid player in dictionary");
		return;
		#if we are updating the local player's information
	#update our player_dictionary
	player_dict[updated_player] = dict;
	data_updated.emit(updated_player, player_dict[updated_player]);



# Called during the game initialization startup
@rpc("authority","call_local","reliable")
func push_game_data_batch(dict: Dictionary[int, Dictionary]) ->void:
	player_dict = dict;

func spend_resources(player_id: int, cost_arr: Array) -> bool:
	var mineral_cost: int = cost_arr[0];
	var gas_cost: int = cost_arr[1];
	# final check on resources
	if (mineral_cost > player_dict[player_id][MINERAL_KEY]):
		return false;
	if (gas_cost> player_dict[player_id][GAS_KEY]):
		return false;
	# cost array is converted to absolute values
	request_player_data_update.rpc(player_id, MINERAL_KEY, -1 * abs(mineral_cost));
	request_player_data_update.rpc(player_id, GAS_KEY, -1 * abs(gas_cost));
	return true;

#cost array is converted to absolute values
func refund_resources(player_id: int, cost_arr: Array) ->bool:
	var mineral_cost: int = cost_arr[0];
	var gas_cost: int = cost_arr[1];
	# max allowable minerals?
	if (mineral_cost > 99999):
		return false;
	# max allowable gas?
	if (gas_cost> 99999):
		return false;
	request_player_data_update.rpc(player_id, MINERAL_KEY, abs(mineral_cost));
	request_player_data_update.rpc(player_id, GAS_KEY, abs(gas_cost));
	return true;

# check which resource to supply in this scenario, different than spend s
func gain_resources(player_id: int, cost_arr: Array) -> bool:
	# slot 0 is amount, slot 1 is resource type
	match(cost_arr[1]):
		GlobalConstants.ResourceType.MINERAL:
			var mineral_cost: int = cost_arr[0];
			request_player_data_update.rpc(player_id, MINERAL_KEY, mineral_cost);
			return true;
		GlobalConstants.ResourceType.GAS:
			var gas_cost: int = cost_arr[0];
			request_player_data_update.rpc(player_id, GAS_KEY, gas_cost);
			return true;
		_:
			print("not valid resource type, returning false")
			return false;

@rpc("any_peer","call_local","reliable")
func defeat_player(player_id:int) -> void:
	if(!is_multiplayer_authority()):
		return;
	request_player_data_update(player_id,PLAYING_KEY,false); #sends player update to all players
	var team: int = player_dict[player_id][TEAM_KEY];
	var team_lost: bool = true;
	for player: int in player_dict.keys():
		if player == player_id:
			print('this happens once')
			continue;
		if(player_dict[player][TEAM_KEY] == team): #if we have teammates that are still in the game and havent lost
			if(player_dict[player][PLAYING_KEY] == true):
				team_lost = false;
	if (team_lost):#if this team lost, check other teams to see who won or if game continues
		#we should definitely get here in 1v1
		print('team lost')
		var teams_left: Array[int] = [];
		print(team, "is the team that lost")
		for player: int in player_dict.keys():
			print(player_dict[player])
			if (player_dict[player][TEAM_KEY] == team):
				continue;
			if (teams_left.has(player_dict[player][TEAM_KEY])):
				continue;
			if(player_dict[player][PLAYING_KEY] == true): #this is the issue
				teams_left.append(player_dict[player][TEAM_KEY]);
		if(teams_left.size() == 1):
			#We say which team won! goes to multiplayer authority and then rpc out
			team_won.emit(teams_left[0]);
		print(teams_left.size())
