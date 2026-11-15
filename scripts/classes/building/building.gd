class_name Building
extends Entity
## Base class for all buildings. Inherits [Entity]
@export_group("Class Components")
## Every selectable entity will have a mesh that shows it is clicked, often a circle that [br]
## changes color locally based on if it is an enemy, friend, or neutral
@export var anim: AnimationPlayer
@export var health_component: HealthComponent;

@export_group("Unit Configuration")
## I may put this back into the code itself later
@export var building_type: Array[GlobalConstants.BuildingType];
@export var added_supply: int;

@export var construction_value: float = 0;
@export var is_constructed: bool = false;
@export var time_to_construct: int;


## Does not have a bool for being selected, waiting until it needs to
func set_selected() -> void:
	highlight_mesh.set_deferred("visible", true);
	health_component.show_health();

## Does not have a bool for being selected, waiting until it needs to
func unset_selected() -> void:
	highlight_mesh.set_deferred("visible", false);
	health_component.hide_health();
