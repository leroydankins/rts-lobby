extends Resource
## Defines a type of resource for the State Manager class [br][br]
## Allows people to create a local reference to the resource and make changes without hard coded reference  to the State Manager


var _is_in_menu: bool = false;

func set_in_menu(value: bool) ->void:
	_is_in_menu = value;

func is_in_menu() -> bool:
	return _is_in_menu;
