extends Control
class_name TutorialToggle

static var enabled: bool = false;

@onready var anim = $AnimationPlayer

#WARRNING - mn slojen code ahead!

func _process(_delta: float) -> void:
	anim.play("default")
	
#I was gonna add a comment here, but screw it, that's self-explanatory enough.
func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/comics.tscn")
	pass # Replace with function body.


func _on_booklet_button_pressed() -> void:
	get_tree().change_scene_to_file("res://spellbook.tscn")
	pass # Replace with function body.

func _on_quit_button_pressed() -> void:
	get_tree().quit()
	pass
