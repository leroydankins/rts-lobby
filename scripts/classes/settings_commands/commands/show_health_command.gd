class_name ShowHealthCommand
extends SettingsCommand

var toggled_on: bool = true;

# Include any initialization parameters
func _init(p_toggled_on: bool) -> void:
	toggled_on = p_toggled_on
	pass

func _execute() ->void:
	UserConfig.show_healthbars = toggled_on;

func _save() ->void:
	UserConfig.config.set_value("ui", "show_healthbars", toggled_on);

func _undo() ->void:
	UserConfig.show_healthbars = !toggled_on;
