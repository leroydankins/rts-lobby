class_name MainMenu
extends Control
signal play_online_pressed();
signal settings_pressed();
signal tutorial_pressed();
## Reworking play online button to create game, lobby_gui will be agnostic to online or offline
signal create_game_pressed();
## This will be used to join an online game [br][br]
## Search tree will show up for searching for a lobby already created
signal join_game_pressed();
## Susbcribers [Main]
signal quit_pressed();

@onready var create_game_button: Button = $Panel/VBoxContainer/CGContainer/CreateGameButton
@onready var join_game_button: Button = $Panel/VBoxContainer/JGContainer/JoinGameButton
@onready var play_online_button: Button = $Panel/VBoxContainer/PlayContainer/PlayOnlineButton
@onready var tutorial_button: Button = $Panel/VBoxContainer/TutContainer/TutorialButton
@onready var settings_button: Button = $Panel/VBoxContainer/OpContainer/SettingsButton
@onready var quit_button: Button = $Panel/VBoxContainer/QGContainer/QuitButton
var _null_var : int

func _ready() ->void:
	_null_var = play_online_button.pressed.connect(on_play_online);
	_null_var = settings_button.pressed.connect(on_settings);
	_null_var = tutorial_button.pressed.connect(on_tutorial);
	_null_var = create_game_button.pressed.connect(on_create_game)
	_null_var = join_game_button.pressed.connect(on_join_game);
	_null_var = quit_button.pressed.connect(on_quit);


func on_play_online()->void:
	play_online_pressed.emit();

func on_settings()->void:
	settings_pressed.emit();

func on_tutorial()->void:
	tutorial_pressed.emit();

func on_create_game()->void:
	create_game_pressed.emit();

func on_join_game() ->void:
	join_game_pressed.emit();

func on_quit() ->void:
	quit_pressed.emit();
