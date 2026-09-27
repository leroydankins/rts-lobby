class_name Unit
extends Entity
const UNIT_COLLISION_MASK: int = 3;
## Indicates the specific unit for quick access by player data
@export var ENTITY_NUMBER: EntityConstants.Units = EntityConstants.Units.DWARF_WORKER;
@export var ENTITY_HEIGHT_OFFSET: float = .5;

@onready var health_component: HealthComponent = get_node("HealthComponent")

@export_group("Unit Configuration")
@export var UNIT_TYPE: Array[GlobalConstants.UnitType];
@export_subgroup("Base Stats")
@export var base_armor: int;
@export var base_attack: int;
@export var base_speed: float;
@export var base_health: int;
## @experimental: Does not do anything yet [br]
var attack_modifier: int;
## @experimental: Does not do anything yet [br]
var armor_modifier: int;
var health_modifier: int;
var speed_modifier: float;
var temp_health: int;
## @experimental: Does not do anything yet [br]
## Think D&D, damage below threshold doesnt do damage
var armor_class: int;
## Base Armor + Armor Modifier
var armor: int:
	get:
		return base_armor + armor_modifier
## Base Attack + Attack Modifier
var attack: int:
	get:
		return base_attack + attack_modifier;
## Initially max_health on_ready but will be updated live in game
@onready var health: int = max_health;
var max_health: int:
	get:
		return base_health + health_modifier;
var speed: float:
	get:
		return base_speed + speed_modifier



## CLASS FUNCTIONS
## Does not have a bool for being selected, waiting until it needs to
func set_selected() -> void:
	highlight_mesh.set_deferred("visible", true);
	health_component.show_health();

## Does not have a bool for being selected, waiting until it needs to
func unset_selected() -> void:
	highlight_mesh.set_deferred("visible", false);
	health_component.hide_health();

## @experimental: This is an uncreated method [br]
## Checks state_manager for valid game and returns with no additional modifiers if we do not have an associated player/allegiance
func get_modified_armor() -> int:
	## If not in valid game we will return with basically no added modifier
	return 0;

## @experimental: This is an uncreated method [br]
## Checks state_manager for valid game and returns with no additional modifiers if we do not have an associated player/allegiance
func get_attack_modifier() -> int:
	## If not in valid game we will return with basically no added modifier
	return 0;

func take_damage(damage_int: int, attacking_team: int) -> bool:
	var died: bool = false;
	#placeholder for when armor is in the game
	var dmg_reduction: int = 0;
	var dmg_taken: int = damage_int - dmg_reduction;
	health -= dmg_taken;
	# call down to health component?
	#health_bar.value = health;
	if (health <= 0):
		health = 0;
		#is_alive = false;
		died = true;
		#die()
	return died;

func heal(heal_int: int, healing_node: Entity) -> void:
	if(health >= max_health):
		return;
	health += heal_int;
	if (health >= max_health):
		health = max_health;
	return;

func die() ->void:
	#override this
	pass;
