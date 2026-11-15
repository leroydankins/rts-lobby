class_name GameResourcePanel
extends PanelContainer

const MAX_PLAYERS: int = 4;

###THIS IS JUST INFORMATION DURING DEVELOPMENT
###This will not be visible option in gameplay :/
@onready var p1_box: HBoxContainer = $VBoxContainer/HBoxContainer
@onready var p1_color: ColorRect = $VBoxContainer/HBoxContainer/ColorRect
@onready var p1_label: Label = $VBoxContainer/HBoxContainer/Label
@onready var p2_box: HBoxContainer = $VBoxContainer/HBoxContainer2
@onready var p2_color: ColorRect = $VBoxContainer/HBoxContainer2/ColorRect
@onready var p2_label: Label = $VBoxContainer/HBoxContainer2/Label
@onready var p3_box: HBoxContainer = $VBoxContainer/HBoxContainer3
@onready var p3_color: ColorRect = $VBoxContainer/HBoxContainer3/ColorRect
@onready var p3_label: Label = $VBoxContainer/HBoxContainer3/Label
@onready var p4_box: HBoxContainer = $VBoxContainer/HBoxContainer4
@onready var p4_color: ColorRect = $VBoxContainer/HBoxContainer4/ColorRect
@onready var p4_label: Label = $VBoxContainer/HBoxContainer4/Label

var p1_username: String = "";
var p2_username: String = "";
var p3_username: String = "";
var p4_username: String = "";


var player_data_manager: PlayerDataManager
@onready var text_arr : Array[Label] = [p1_label, p2_label, p3_label, p4_label];
@onready var box_arr : Array[Control] = [p1_box, p2_box, p3_box, p4_box]
@onready var username_arr : Array[String] = [p1_username,  p2_username, p3_username, p4_username];
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player_data_manager = get_tree().get_first_node_in_group("player_data_manager")
	set_up.call_deferred();
	pass # Replace with function body.


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("tab"):
		if(!visible):
			show();
		else:
			hide();

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if(!visible):
		return;
	var i: int = 0;
	var player_dict: Dictionary = player_data_manager.player_data_dict;
	var player_data: PlayerData;
	for key: int in player_dict:
		if(i >= player_dict.size()):
			return;
		player_data = player_dict[i];
		# Later I can have this just like, tween to the right number and be more aesthetic
		text_arr[i].text = "%s: min: %s gas: %s" % [username_arr[i], player_data.mineral, player_data.gas]
		i += 1;

func set_up()->void:
	var i: int = 0;
	var player_dict: Dictionary = player_data_manager.player_data_dict;
	var player_data: PlayerData;
	for key: int in player_dict:
		player_data = player_dict[i];
		if(i >= MAX_PLAYERS):
			return;
		username_arr[i] = player_data.username;
		box_arr[i].show();
		text_arr[i].text = "%s: min: %s gas: %s" % [username_arr[i], player_data.mineral, player_data.gas]
		i += 1;
	while (i < MAX_PLAYERS):
		box_arr[i].hide();
		i += 1;
