class_name Entity
extends Area3D
## Base entity class used by all entities in game. [br]
## Inherits Area3D to be clickable and accessible by [CommandComponent] [br] [br]
## Holds common properties and references required nodes that each entity needs to function [br]
## Optional nodes are included but require configurating to use functionality [br]
const UNIT_COLLISION_MASK: int = 3;
@export_category("Entity Properties")
@export var ENTITY_NAME: String = ""
@export var ENTITY_NUMBER: EntityConstants.Units
@export var ENTITY_HEIGHT_OFFSET: float = .5;
@export var UNIT_TYPE: Array[GlobalConstants.UnitType];
@export var building_type: Array[GlobalConstants.BuildingType];
@export var entity_type: GlobalConstants.EntityType;
@export var entity_attributes: Array[GlobalConstants.EntityAttribute];
@export var PREVIEW: Texture2D;
@export_group("Synced Properties")
## Export values so that we can sync
@export var team: int = 0;
## Export values so that we can sync
@export var color: int = 0;
@export_group("Entity Configuration")
@export_subgroup("Base Stats")
@export var base_armor: int;
@export var base_attack: int;
@export var base_speed: float = 0
@export var base_health: int;
## @experimental: Does not do anything yet [br]
var attack_modifier: int;
## @experimental: Does not do anything yet [br]
var armor_modifier: int;
var health_modifier: int;
var speed_modifier: float = 0
var temp_health: int;
## Base Armor + Armor Modifier
var armor: int:
	get:
		return base_armor + armor_modifier
## Base Attack + Attack Modifier
var attack: int:
	get:
		return base_attack + attack_modifier;
@export var max_health: int:
	get:
		return base_health + health_modifier;
@export var health: int = max_health;
var speed: float:
	get:
		return base_speed + speed_modifier
@export var is_alive: bool = true;
## Must be defined in implemented entity's [method Node._ready] function
var cmd_dict: Dictionary[int, Dictionary] = {
	0: {},
	1: {},
	2: {},
	3: {},
	4: {},
	5: {},
	6: {},
	7: {},
	8: {},
	9: {},
	10:{},
	11:{},
	}
## "Singleton" references to game objects, probably need to decouple this
var game: GameScene;
var entity_holder: EntityHolder;
var player_data_manager: PlayerDataManager;
var map_grid: MapGrid;

@export_group("Unit Configuration")
## Unit specific
@export var supply_cost: int;

@export_group("Building Configuration")
## I may put this back into the code itself later
@export var added_supply: int;
@export var construction_value: float = 0;
@export var is_constructed: bool = false;
@export var time_to_construct: int;

var resource_depot: Building;
@export_category("Required Components")
@export_group("Class Components")
## Every selectable entity will have a mesh that shows it is clicked, often a circle that [br]
## changes color locally based on if it is an enemy, friend, or neutral
@export var highlight_mesh: MeshInstance3D
@export var entity_mesh: MeshInstance3D
@export var anim: AnimationPlayer
@export var resource_mesh: MeshInstance3D
@export var interact_component: Area3D
@export var sync_component: SyncComponent
@export var health_component: HealthComponent
@export var aggro_component: AggroComponent
@export var command_component: CommandComponent
@export var nav_component: NavComponent
@export var unit_trainer_component: UnitTrainerComponent
# LOCAL VARIABLE, DO NOT SYNC ACROSS PLAYERS
## Bool to track if this unit is currently selected [br]
## This boolean is local because it is specific to the player selecting the unit
var is_selected: bool = false;
#LOCAL VARIABLE, DO NOT SYNC ACROSS PLAYERS
var interactable_array: Array = [];
# Export functions to allow for property syncing
@export var target_pos: Vector3;
@export var target: Entity;
#@export var cmd_queue: Array[Dictionary] = [];
#@export var cmd_history: Array[Dictionary] = [];
## Slot 0 is amount, slot 1 is Resource Type (GlobalConstants.ResourceType)
@export var held_resource: Array = [0,0];

## Does not have a bool for being selected, waiting until it needs to
func set_selected() -> void:
	if(highlight_mesh):
		highlight_mesh.set_deferred("visible", true);
	if(health_component):
		health_component.show_health();
	is_selected = true;

## Does not have a bool for being selected, waiting until it needs to
func unset_selected() -> void:
	if(highlight_mesh):
		highlight_mesh.set_deferred("visible", false);
	if(health_component && !UserConfig.show_healthbars):
		health_component.hide_health();
	is_selected = false;

## override this
func take_damage(damage_int: int, attacking_team: int) -> void:
	# Not actually doing anything right now
	var dmg_taken: int = damage_int - armor;
	if(attacking_team == team):
		# Do we care if the attack came from an enemy or teammate?
		return;
	#later we will play death animations!!
	#placeholder for when armor is in the game
	health -= dmg_taken;
	#health_bar.value = health;
	if (health <= 0):
		health = 0;
		is_alive = false;
		# Call death animation play across network?
		#anim.play("RESET");
		# Set up dying state
		if(is_multiplayer_authority()):
			#refund command queue
			command_component.flush_command_queue();
			# We should call the die method here
			var entity_path: String = get_path();
			# Should this be done via RPC?
			get_tree().call_group("entity_holder","request_remove_entity", entity_path) # Called by authority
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
	return;

## override this
func die() ->void:
	pass;
