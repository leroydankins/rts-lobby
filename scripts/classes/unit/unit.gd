class_name Unit
extends Entity
const UNIT_COLLISION_MASK: int = 3;
## Indicates the specific unit for quick access by player data
@export var ENTITY_NUMBER: EntityConstants.Units = EntityConstants.Units.DWARF_WORKER;
@export var ENTITY_HEIGHT_OFFSET: float = .5;

@onready var health_component: HealthComponent = get_node("HealthComponent")

@export_group("Unit Configuration")
@export var UNIT_TYPE: Array[GlobalConstants.UnitType];
@export var supply_cost: int;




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

func take_damage(damage_int: int, attacking_team: int) -> void:
	if(attacking_team == team):
		# Do we care if the attack came from an enemy or teammate?
		return;
	#later we will play death animations!!
	var is_died: bool = health_component.take_damage(damage_int);
	if(is_died):
		# Call death animation play across network?
		#anim.play("RESET");
		# Set up dying state
		if(!is_multiplayer_authority()):
			#refund command queue
			#command_component.flush_command_queue();
			# We should call the die method here
			var entity_path: String = get_path();
			# Should this be done via RPC?
			get_tree().call_group("entity_holder","request_remove_entity", entity_path) # Called by authority
		return;
	return;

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
