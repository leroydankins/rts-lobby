class_name PlayerData
extends Resource
## EXPLANATION OF RESOURCE TYPE [br][br]
## player_id:  [int] Assigned to all units owned by of player_id player, same as player_color  [br][br]
## username:  [String] Username associated with the player established in the Menus, [br][br]
## race:  [int] Player Race chosen in [Lobby], Race string is accessed from [constant GlobalConstants.RACES] [br][br]
## team:  [int] value representing Team, used in win condition testing and for determining what is visible [br][br]
## color:  [int] value same as player_id but used to determine color of units [br][br]
## mineral:  [int] Amount of mineral resource, managed by [PlayerDataManager] [br][br]
## gas :  [int] Amount of gas resource, managed by [PlayerDataManager] [br][br]
## used_supply:  [int] of Current Supply, managed by [PlayerDataManager] [br][br]
## max_supply :  [int] of Max Supply, managed by [PlayerDataManager] [br][br]
## peer_id :  [String] Online Multiplayer Peer ID for the individual, used in RPC ID calls but game logic should rely on player_id [br][br]
## playing :  [bool] for checking players still in game in win/loss conditionals [br][br]
## is_cpu :  [bool] determines if player is a cpu or a player to RPC [br][br]

## Subcribers: [ResourceBox]
## This is the only one that gets emitted directly from PlayerData and not from the PlayerDataManager at the moment, supply is calculated when units/buildings change
signal supply_updated(p_supply: int, p_max_supply: int);
## Subcribers: [ResourceBox]
signal mineral_updated(mineral: int);
## Subcribers: [ResourceBox]
signal gas_updated(gas: int);
## Subscribers: None?
signal team_updated(new_team:int)
## Subscribers: Not sure yet?
signal units_updated(unit_array: Array[Unit])
## Subscribers: Not sure yet?
signal buildings_updated(building_array: Array[Building]);

## Used in serialization and deserialization of player information
enum Properties{
	PLAYER_ID,
	USERNAME,
	RACE,
	COLOR,
	TEAM,
	PEER_ID,
	IS_CPU,
	USED_SUPPLY,
	MAX_SUPPLY,
	MINERAL,
	GAS,
	PLAYING,
	UPGRADES,
	UNIT_ARR,
	BUILDING_ARR,
}


# Player static information (created at creation)
## Same as Color
var player_id: int
var username: String
var race: int
var color: int
var team: int
## Multiplayer Peer ID
var peer_id: String
var is_cpu: bool
# Variable information based on gameplay
## Each time this is gotten (get), iterates through unit_arr and calculates what used supply is [br]
## In order to ensure all references to this data get updated, we emit a signal [signal supply_updated] when units are added or removed
var used_supply: int:
	get:
		var s: int = 0;
		for u: Unit in unit_arr:
			s += u.supply_cost;
		return s;
## Each time this is gotten (get), iterates through building_arr and calculates max_supply [br]
## In order to ensure all references to this data get updated, we emit a signal [signal supply_updated] when buildings are added or removed
var max_supply: int:
	get:
		var max_s: int = 0;
		for b: Building in building_arr:
			max_s += b.added_supply;
		if (max_s >= GlobalVariables.max_supply):
			max_s = GlobalVariables.max_supply
		return max_s;
var mineral: int
var gas: int
var is_playing: bool = true
var upgrades: Array[int]
## Will need to figure this out
var unit_arr: Array[Unit]
## Will need to figure this out
var building_arr: Array[Building]

## is_playing auto starts as true
func _init(id: int, u: String, r: int, t: int, peer: String,cpu: bool, m: int, g: int) ->void:
	player_id = id;
	username = u;
	race = r;
	team = t;
	color = id;
	peer_id = peer;
	is_cpu = cpu;
	mineral = m;
	gas = g;
	# Supply starts off at 0 until we have buildings


## Cannot access nodes in the scene as a resource! Must do it in manager RPC wont work here
func add_building(building: Building) ->void:
	# update supply
	building_arr.append(building);
	supply_updated.emit(used_supply, max_supply)
	print("adding building for ", player_id);
	pass;

## Cannot access nodes in the scene as a resource! Must do it in manager
func add_unit(unit: Unit) ->void:
	# update supply
	unit_arr.append(unit);
	supply_updated.emit(used_supply, max_supply)
	print("unit cost %s" % unit.supply_cost);
	print(used_supply)
	pass;

func deserialize_player_data(data: Dictionary) ->void:
	#put all the data in the right spot here!
	pass;

func has_supply_for(supply_cost: int) ->bool:
	if (supply_cost <= (max_supply - used_supply)):
		return true;
	else:
		return false;

func can_afford(mineral_cost: int, gas_cost: int) ->bool:
	return (mineral_cost <= mineral && gas_cost <= gas)

func get_property() -> Variant:
	return null;

func get_resources() -> Array:
	return [mineral, gas, used_supply, max_supply]

func get_upgrades() -> Dictionary:
	return {};

## Cannot access nodes in the scene as a resource! Must do it in manager
func remove_unit(unit: Unit) ->void:
	for i:int in range(unit_arr.size()-1,-1,-1):
		if(unit == unit_arr[i]):
			unit_arr.remove_at(i);
			break;
	supply_updated.emit(used_supply, max_supply)

func remove_building(building: Building) ->void:
	for i:int in range(unit_arr.size()-1,-1,-1):
		if(building == building_arr[i]):
			building_arr.remove_at(i);
			break;
	supply_updated.emit(used_supply, max_supply)

func serialize_player_data() -> Dictionary:
	#serialize all of the data as the dictionary or array?
	return {};
