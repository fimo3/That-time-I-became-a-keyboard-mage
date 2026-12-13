extends Control

func _ready():
	$AnimationPlayer.play("RESET");
	hide()

func resume():
	get_tree().paused=false;
	$AnimationPlayer.play_backwards("blur")
	hide()
	
func pause():
	get_tree().paused=true;
	$AnimationPlayer.play("blur")
	show();
	
func testEsc():
	if Input.is_action_just_pressed("escape")and get_tree().paused == false:
		pause();
	elif Input.is_action_just_pressed("escape") and get_tree().paused == true:
		resume();


func _on_resume_pressed():
	resume();


func _on_spellbook_pressed() -> void:
	pass # Replace with function body.


func _on_main_menu_pressed():
	get_tree().quit();


func _on_restart_pressed():
	resume();
	get_tree().reload_current_scene();
func _process(_delta):
	testEsc();
