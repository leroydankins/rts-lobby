class_name GlobalConstants
## Global Constants holds constant dictionaries, filepaths, and game data that is unchanging [br][br]
## The utilization of a global constants page allows a reduction in data transfer size by sending integer values which are keys to GlobalConstant dictionaries[br][br]
## Each command is currently in GlobalConstants with the assorted data structure required to function with [CommandController] and Entity Command Handling

### GAME DATA
#-------------------------
## Build limit accessed by [InputGUI] to construct the amount of [BuildSlot] UI objects used and by [UnitTrainerComponent] to limit amount trained at one time
const BUILD_LIMIT : int = 5

#-------------------------
### END GAME DATA

# Brother we should not have 1 2 3 4 be the team numbers but whatever
const TEAMS: Dictionary[int, String] = {0 : "1", 1: "2", 2: "3", 3: "4", 99: "neutral"}
const COLORS: Dictionary[int, Color] = {0 : Color.NAVY_BLUE, 1: Color.DARK_RED, 2: Color.DARK_GREEN, 3: Color.REBECCA_PURPLE}
const RACES: Dictionary[int, String] = {0 : "Dwarf", 1: "Orc"}
### LOBBY DICTIONARY KEYS
const USERNAME_KEY: String = "username"; ## [member Lobby.lobby_player_dictionary] Username [string] Access Key
const READY_KEY: String = "ready"; ## [member Lobby.lobby_player_dictionary] Ready [bool] Access Key
const TEAM_KEY: String = "team"; ## [member Lobby.lobby_player_dictionary] Team [int] Access Key
const COLOR_KEY: String = "color"; ## [member Lobby.lobby_player_dictionary] Color [int] Access Key
const RACE_KEY: String = "race"; ## [member Lobby.lobby_player_dictionary] Race [int] Access Key
const IS_CPU_KEY: String = "is_cpu"; ## [member Lobby.lobby_player_dictionary] Is_CPU [bool] Access Key
const SLOT_KEY: String = "slot"; ## [member Lobby.lobby_player_dictionary] Slot [bool] Access Key

const KEY_ARRAY: Array[String] = [USERNAME_KEY,READY_KEY,TEAM_KEY,COLOR_KEY,RACE_KEY,IS_CPU_KEY,SLOT_KEY];

# GAME PATHS
const GAME_PATH: String = "uid://dcrsb32jubfy7"; #3D GAME SCENE PLACEHOLDER

# ENTITY SCENE FILEPATHS
const DWARF_SETTLEMENT_FILEPATH: String = "uid://bif7vwlmrd4j0" #buildings/dwarf_settlement.tscn
const DWARF_WORKER_FILEPATH: String = "uid://bk5soe7dxxfcm" #units/dwarf/dwarf_worker
const DWARF_BLUNDERBUSS_FILEPATH: String = "";
const DWARF_BARRACKS_FILEPATH: String = "uid://sa4f355jrmcj"; #buildings/dwarf_barracks
const DWARF_BRAWLER_FILEPATH: String = "uid://b5v73hrqfe7wf" #units/dwarf/dwarf_brawler
const DWARF_SCOUT_FILEPATH: String = "uid://dw4osa4ddatr7" #units/dwarf/dwarf_scout

# ENTITY PRELOADED RESOURCES
const DWARF_WORKER_PRELOAD: PackedScene = preload(DWARF_WORKER_FILEPATH);
const DWARF_SETTLEMENT_PRELOAD: PackedScene = preload(DWARF_SETTLEMENT_FILEPATH);

# ENTITY PREVIEW FILEPATHS
const DWARF_SETTLEMENT_PREVIEW: String = "uid://cvv7t55e4dg88"
const DWARF_BARRACKS_PREVIEW: String = "uid://bsqyhy830548j"

# IMAGE FILEPATHS
const BUILDING_PLACEHOLDER_TEXTURE: String = "uid://drsrhq5glvf4f" #building_placeholder.png
const UNIT_PLACEHOLDER_TEXTURE: String = "uid://xdy8auqusfq" #unit_placeholder.png
const MINERAL_PLACEHOLDER_TEXTURE: String = "uid://hkqpxnf6hhsj" #minerals.png
const ATTACK_PLACEHOLDER_TEXTURE: String = "uid://cq7inrylelcos"
const MOVE_TO_PLACEHOLDER_TEXTURE: String = "uid://cvuy57vyaik8l"
const UPGRADE_PLACEHOLDER_TEXTURE: String = "uid://cokfc1ue0hkgq"
const CANCEL_PLACEHOLDER_TEXTURE: String = "uid://cvmj363eynq28"

const ACTION_LOG_PATH: String = "uid://wgm62a18h2ce"

## ENUMS
## ENTIY_TYPE
enum EntityType{
	UNIT,
	BUILDING,
	RESOURCE
}
enum EntityAttribute{
	BIOLOGICAL,
	CONSTRUCT,
	DEPOT,
}
## Unit Type Enum currently unused
enum UnitType{
	NONE,
	LAND,
	AIR,
	SEA,
	COMBAT,
	BUILDER,
	COLLECTOR,
}
## BUILDING TYPE ENUM currently unused
enum BuildingType{
	NONE,
	TOWNHALL,
	DEPOT,
	MONUMENT,
	RESEARCH,
	TRAINING,
}
## RESOURCE TYPE
enum ResourceType{
	NONE,
	MINERAL,
	GAS
}
##
## @deprecated: Currently unused due to usage of bools in initial test buildings [br]
## Enum determining the state a Building can be in [br]
## [code] IDLE[/code] : Unused In Game
enum BuildingState{
	IDLE,
	ACTIVE,
	UNCONSTRUCTED,
}
var state: int = BuildingState.IDLE
## Commands drive the actions of each [Entity] [br]
## The Command and the associated argument information is used by receiving Entities to perform their actions
enum Commands
{
	CANCEL,
	MOVE,
	HOLD,
	TARGET,
	ATTACK,
	FOLLOW,
	GET_RESOURCE,
	PLACE_BUILDING,
	BUILD,
	## Used by buildings to train units or research
	TRAIN,
	ATTACK_MOVE,
	RETURN_RESOURCE,
	GO_TO,
	UNIQUE
}
## @deprecated
enum Dwarf_Research
{

}
## @deprecated
enum Upgrades
{
	ARMOR_1,
	ARMOR_2,
	WEAPON_1,
	WEAPON_2,
}
### END ENUMS

#command dictionaries in GlobalConstants otherwise it will be empty
##[center] This section details out Command Dictionaries  [/center] [br][br][br]
##  Command Dictionaries are constant predefined Dictionaries held in a [Dictionary] by each [Entity]. The dictionary data is used to populate the
##  in-game action UI for commanding selected units. Each constant dictionary held by the Entity is duplicated and used by [CommandController]
##  to send commands to the selected unit [br][br]
##
##
## They contain the following Required and Optional Information [br][br]
## [code]mnemonic[/code]   :     [String] checked by receiving [Entity] to determine individual actions, somewhat deprecated due to [enum Commands] [br][br]
## [code]command[/code]   :     [enum Commands] enum used in Command Processing and State Machine of receiving Entity [br][br]
## [code]hotkey[/code]   :      [String] used in [CmdGUI] with [method InputEvent.is_action_pressed] to determine if command was pressed without mouse input, the key MUST be in InputMap as a created string [br][br]
## [code]is_group[/code]   :
## [code]can_queue[/code]   : [br][br]
## Optional [br][br]
## [code]argument[/code] : value will be string keys that get added to command when they require additional data, like location or target
## Command Metadata [br][br]
## [code] hotkey [/code]
## [code] mnemonic [/code]
## [code] mnemonic [/code]
## [code] mnemonic [/code]
## [code] mnemonic [/code]
## In-Game Entities that can accept and act on commands contain a Command List currently called cmd_dict
## The InGame UI and Command
const COMMAND_DICTIONARY : Dictionary[String, Dictionary] = {}
const TARGET_UNIT_DICTIONARY : Dictionary[String, Variant] = {
	#Required command data
	"mnemonic" : "GC001",
	"command" : Commands.TARGET,
	"hotkey" : "T",
	"is_group" : true,
	"can_queue" : true,
	"queue" : false,
	#command specific data
	"argument" : "target_node_path",

	#command metadata
	"name" : "Target Unit",
	"description" : "Targets object",
	"sprite_path" : "",
}
const CANCEL_ACTION_DICTIONARY: Dictionary[String, Variant] = {
	#Required command data
	"mnemonic" : "GC002",
	"command" : Commands.CANCEL,
	"hotkey" : "X",
	"is_group" : true,
	"can_queue" : false,
	"queue" : false,

	#command specific data

	#Command Metadata
	"name" : "Cancel",
	"description" : "Cancels the current action",
	"sprite_path" : CANCEL_PLACEHOLDER_TEXTURE, #cancel_placeholder.png
}

const MOVE_TO_DICTIONARY: Dictionary[String, Variant] = {
	#Required command data
	"mnemonic" : "GC003",
	"command" : Commands.MOVE,
	"hotkey" : "M",
	"is_group" : true,
	"can_queue" : true,
	"queue" : false,

	#Command specific data
	"argument" : "location",

	#command metadata
	"name" : "Move To",
	"description" : "Targets location",
	"sprite_path" : MOVE_TO_PLACEHOLDER_TEXTURE,
}
const CANCEL_BUILD_DICTIONARY: Dictionary [String, Variant] = {
	#Required command data
	"mnemonic" : "GC004",
	"command" : Commands.CANCEL,
	"hotkey" : "X",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	#command specific data
	"int": 0,

	#Command Metadata
	"name" : "Cancel",
	"description" : "Cancels building specific unit", #only called from clicking on queue icon in UI
	"sprite_path" : CANCEL_PLACEHOLDER_TEXTURE, #cancel_placeholder.png
}
## I dont think we ever use this directly, but attack move can be converted to this if it targets a unit
const ATTACK_TARGET_DICTIONARY: Dictionary [String, Variant] = {
	#Required command data
	"mnemonic" : "GC005",
	"command" : Commands.ATTACK,
	"hotkey" : "", #Not used in direct hot key
	"is_group" : true,
	"can_queue" : true,
	"queue" : false,

	#command specific data
	"argument" : "target_node_path",

	#Command Metadata
	"name" : "Attack Target",
	"description" : "Direct selected units to attack a specific target",
	"sprite_path" : ATTACK_PLACEHOLDER_TEXTURE
}
const ATTACK_MOVE_DICTIONARY: Dictionary [String, Variant] = {
	#Required command data
	"mnemonic" : "GC006",
	"command" : Commands.ATTACK_MOVE,
	"hotkey" : "A",
	"is_group" : true,
	"can_queue" : true,
	"queue" : false,

	#command specific data
	"argument" : "location",

	#Command Metadata
	"name" : "Attack Move",
	"description" : "Move to location, attacking anything it sees",
	"sprite_path" : ATTACK_PLACEHOLDER_TEXTURE
}
const TRAIN_DWARF_WORKER_DICTIONARY: Dictionary[String, Variant] = {
	# Required command data
	"mnemonic" : "DS001",
	"command" : Commands.TRAIN,
	"hotkey" : "E",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	# command specific data
	"supply" : 1,
	"cost" : [50,0], # Cost [minerals, gas]
	"file_path" : DWARF_WORKER_FILEPATH,
	"build_time" : 5,

	# Command Metadata
	"name" : "Dwarf Worker",
	"description" : "Builds a dwarf worker",
	"sprite_path" : "uid://xdy8auqusfq", #unit_placeholder.png
}
const TRAIN_DWARF_BRAWLER_DICTIONARY: Dictionary[String, Variant] = {
	#Required command data
	"mnemonic" : "DB001",
	"command" : Commands.TRAIN,
	"hotkey" : "K",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	# command specific data
	"supply" : 1,
	"cost" : [75,0], # Cost [minerals, gas]
	"file_path" : DWARF_BRAWLER_FILEPATH,
	"build_time" : 8,

	#Command Metadata
	"name" : "Dwarf Brawler",
	"description" : "Builds a dwarf brawler",
	"sprite_path" : "uid://xdy8auqusfq", # unit_placeholder.png
}
const TRAIN_DWARF_SCOUT_DICTIONARY: Dictionary[String, Variant] = {
	#Required command data
	"mnemonic" : "DB002",
	"command" : Commands.TRAIN,
	"hotkey" : "K",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	# command specific data
	"supply" : 1,
	"cost" : [75,0], # Cost [minerals, gas]
	"file_path" : DWARF_SCOUT_FILEPATH,
	"build_time" : 5,

	#Command Metadata
	"name" : "Dwarf Scout",
	"description" : "Nimble, weak units that can move quickly and outrun most enemies",
	"sprite_path" : "uid://xdy8auqusfq", # unit_placeholder.png
}
const BUILD_DWARF_SETTLEMENT_DICTIONARY  : Dictionary = {
	#required command data
	"mnemonic" : "DW001",
	"command" : Commands.PLACE_BUILDING,
	"hotkey" : "E",
	"is_group" : false,
	"can_queue" : true,
	"queue" : false,

	#command specific data
	"cost" : [400,0], # Cost [minerals, gas]
	"argument" : ["grid_location"],
	"tile_size": [4,4],
	"building_properties": [BuildingType.TOWNHALL, BuildingType.DEPOT],
	"file_path" : DWARF_SETTLEMENT_FILEPATH,
	"entity_preview" : DWARF_SETTLEMENT_PREVIEW,

	#command metadata
	"name" : "Build Townhall",
	"description" : "Builds Dwarven Settlement",
	"sprite_path" : "uid://drsrhq5glvf4f" #building_placeholder.png
}
const BUILD_DWARF_BARRACKS_DICTIONARY: Dictionary = {
	# required command data
	"mnemonic" : "DW003",
	"command" : Commands.PLACE_BUILDING,
	"hotkey" : "B",
	"is_group" : false,
	"can_queue" : true,
	"queue" : false,

	# command specific data
	"cost" : [150,0], # Cost [minerals, gas]
	"argument" : ["grid_location"],
	"tile_size": [2,2],
	"building_properties": [],
	"file_path" : DWARF_BARRACKS_FILEPATH,
	"entity_preview" : DWARF_BARRACKS_PREVIEW,

	# command metadata
	"name" : "Dwarf Barracks",
	"description" : "Build dwarven barracks, can create warriors",
	"sprite_path" : "uid://drsrhq5glvf4f" # building_placeholder.png
}
## Internal command, does not exist in command dictionaries of units or is visible in UI
const SET_DEPOT_DICTIONARY : Dictionary[String, Variant] = {
	#Required command data
	"mnemonic" : "GC007",
	"command" : Commands.UNIQUE,
	"hotkey" : "T",
	"is_group" : true,
	"can_queue" : false,
	"queue" : false,

	#command specific data
	"argument" : "target_node_path",

	#command metadata
	"name" : "Set Depot",
	"description" : "Sets the target unit as a depot",
	"sprite_path" : "",
}
##TODO INCOMPLETE
const BUILD_DWARF_FORGE_DICTIONARY : Dictionary = {
	#Required command data
	"mnemonic" : "DW002",
	"command" : Commands.PLACE_BUILDING,
	"hotkey" : "F",
	"is_group" : false,
	"can_queue" : true,
	"queue" : false,

	#command specific data
	"cost" : [200,0],
	"argument" : "location",
	"file_path" : null,

	#command metadata
	"name" : "Dwarf Forge",
	"description" : "Build dwarven forge for weapon research",
	"sprite_path" : "uid://drsrhq5glvf4f" # building_placeholder.png
}
const RESEARCH_DWARF_BLUNDERBUSS_DICTIONARY : Dictionary = {
	#Required command data
	"mnemonic" : "F003",
	"command" : Commands.TRAIN,
	"hotkey" : "B",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	#command specific data
	"cost" : [350,200],
	"file_path" : DWARF_BLUNDERBUSS_FILEPATH,

	#command metadata
	"name" : "Research Blunderbusses",
	"description" : "Researches Armor Upgrade Level 1",
	"sprite_path" : "uid://cokfc1ue0hkgq" #upgrade_placeholder.png
}
const UPGRADE_ARMOR_1_DICTIONARY : Dictionary = {
	#Required Command Data
	"mnemonic" : "F003",
	"command" : Commands.TRAIN,
	"hotkey" : "G",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	#Command specific data
	"cost" : [350,200],
	"research" : Upgrades.ARMOR_1,

	#command metadata
	"name" : "Upgrade Armor Level 1",
	"description" : "Researches Armor Upgrade Level 1",
	"sprite_path" : "uid://cokfc1ue0hkgq" #upgrade_placeholder.png
}
const UPGRADE_ARMOR_2_DICTIONARY : Dictionary = {
	#Required Command Data
	"mnemonic" : "F004",
	"command" : Commands.TRAIN,
	"hotkey" : "G",
	"is_group" : false,
	"can_queue" : false,
	"queue" : false,

	#Command specific data
	"cost" : [350,200],
	"upgrade" : Upgrades.ARMOR_2,
	#command metadata
	"name" : "Upgrade Armor Level 2",
	"description" : "Researches Armor Upgrade Level 2",
	"sprite_path" : "uid://cokfc1ue0hkgq" #upgrade_placeholder.png
}
