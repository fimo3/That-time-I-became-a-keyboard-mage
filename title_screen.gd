extends Control
class_name TutorialToggle

static var enabled: bool = false;

#WARRNING - mn slojen code ahead!

#I was gonna add a comment here, but screw it, that's self-explanatory enough.
func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("res://main.tscn")
	pass # Replace with function body.


func _on_booklet_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Booklet.tscn")
	pass # Replace with function body.

func _on_tutorial_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Tutorial.tscn")
	pass # Replace with function body.


func _on_quit_button_pressed() -> void:
	get_tree().quit()
	pass # Replace with function body.
