class_name InGameMenu
extends Control
### Signals in game menu are connected to by the [GameScene] which is connected to by Main. Since game scenes can be added or closed, we do not subscribe directly to this from [Main]
signal resume_pressed();
signal score_screen_pressed();
signal return_to_game_pressed();
signal quit_pressed();
signal settings_pressed();

var state_manager: StateManager

#constant
@onready var settings: Button = $MenuContainer/VBoxContainer/SettingsContainer/Settings
#end game buttons
@onready var return_to_game: Button = $MenuContainer/VBoxContainer/ReturnContainer/ReturnToGame
@onready var score_screen: Button = $MenuContainer/VBoxContainer/ScoreContainer/ScoreScreen
#pause buttons
@onready var resume_game: Button = $MenuContainer/VBoxContainer/ResumeContainer/ResumeGame
@onready var quit_game: Button = $MenuContainer/VBoxContainer/QuitContainer/QuitGame
@onready var result_label: Label = $MenuContainer/VBoxContainer/ResultLabel
@onready var quit_to_desk_button: Button = $MenuContainer/VBoxContainer/QuitToDeskContainer/QuitToDeskButton



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	state_manager = get_tree().get_first_node_in_group("state_manager")
	hide();
	#To discard the returned int rn 3/20
	var _null_var: int;
	_null_var = return_to_game.pressed.connect(on_return);
	_null_var = score_screen.pressed.connect(on_score);
	_null_var = settings.pressed.connect(on_settings);
	_null_var = resume_game.pressed.connect(on_resume);
	_null_var = quit_game.pressed.connect(on_quit);
	_null_var = quit_to_desk_button.pressed.connect(on_quit_to_desk);
	resume_game.show();
	quit_game.show();
	settings.show();
	return_to_game.hide();
	score_screen.hide();
	result_label.hide()

func _input(event: InputEvent) -> void:
	if(event.is_action_pressed("escape")):
		toggle_menu();

func on_return() -> void:
	return_to_game_pressed.emit();
	print("return pressed")


func on_score() -> void:
	score_screen_pressed.emit();
	print("score pressed")


func on_settings() -> void:
	settings_pressed.emit();
	print("settings pressed")

func on_resume() -> void:
	resume_pressed.emit();
	print("resume pressed");

func on_quit() -> void:
	quit_pressed.emit();
	print("quit pressed")

func on_quit_to_desk() -> void:
	var exit_err: Error = Lobby.remove_multiplayer_peer();
	print(exit_err);
	get_tree().quit();


## Gets called externally by game scene
func show_victory() -> void:
	result_label.show();
	result_label.text = "Victory!";
	return_to_game.show()
	score_screen.show();
	result_label.show()
	#hide pause menu buttons
	resume_game.hide();
	quit_game.hide();
	visible = true;

## Gets called externally by game scene
func show_defeat() -> void:
	result_label.show();
	result_label.text = "Defeat!"
	return_to_game.show();
	score_screen.show();
	result_label.show()
	#hide pause menu buttons
	resume_game.hide();
	quit_game.hide();
	visible = true;
	#show finished game buttons

## Gets called externally by game scene
func toggle_menu() -> void:
	if(is_visible()):
		visible = false;
		state_manager.set_in_menu(false)
	else:
		state_manager.set_in_menu(true);
		visible = true;
	# if solo game, we are also pausing the world but it will be handled in game script?
	# we dont pause if its multiplayer (most of this game is about multiplayer so
	pass;
