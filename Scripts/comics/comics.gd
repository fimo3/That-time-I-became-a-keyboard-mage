extends CanvasLayer

@export var next_scene := "res://Scenes/main.tscn"
@export var chars_per_second := 45.0

@onready var label: RichTextLabel = $MarginContainer/HBoxContainer/Label
@onready var picture: AnimatedSprite2D = $picture

var page := 0
var shown := 0.0
var continue_label := Label.new()

var imageOptions := ["1", "1", "1", "1", "2", "2", "3", "3", "3", "4", "4", "5", "5", "5", "5", "5", "5", "5", "5", "5"]
var textOptions := ["I was a keyboard. Clickity clanked for 11 years until...", "Until one day a League of Legends player broke me!", "He broke me in half with his head\nafter going 0/10/0 against Vayne on top lane.", "Such a shame it was, for my life to end that way...",
"But something unexpected happened!\nA ray of light plucked me from the abyss.", "All of a sudden I was transported in a crib beneath\nthe beautiful beard of a great wizard.",
"Merlin his name was... at least I think so...", "I do not remember really, my mind has gotten\nworse and worse ever since the horde attacked.", "I just remember how he taught me everything I know.",
"[i]Battle horns tore through the air.[/i]\nThey are coming! Everybody to positions!", "Sage, go to your tower, [b]DO YOUR DUTY[/b]!\nProtect us, Quirt!",
"Finally things calmed down.\nThe silence after every horde reminds me of the good old times.","Back then the only thing I was hearing was\nthe chirping of the birds,\nit was ohh so soo peaceful.", "[i]Was it 10 years ago now?[/i]",
"I remember vividly how the news of the fall of Mitgan was delivered.", "The church bells were ringing.\nThe messenger was screaming of a great tragedy.", "After that day everything changed.",
"The tide now pushes these walls day and night.\nI have no idea how much longer we will be able to withstand them.\nDay by day, it seems like they are growing stronger and stronger...", "and I just get more and more tired...",
"No matter. The odds may be grim but we will win."]

func _ready() -> void:
	label.bbcode_enabled = true
	show_page(0)
	create_continue_label()

func create_continue_label() -> void:
	add_child(continue_label)
	continue_label.text = "Press # / ~ to continue"
	continue_label.add_theme_font_size_override("font_size", 16)
	continue_label.add_theme_color_override("font_color", Color.WHITE)
	continue_label.add_theme_color_override("font_outline_color", Color.BLACK)
	continue_label.add_theme_constant_override("outline_size", 4)
	continue_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	continue_label.offset_left = -600
	continue_label.offset_right = -20
	continue_label.offset_top = -60
	continue_label.offset_bottom = -20
	continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	continue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
func show_page(index: int) -> void:
	page = index
	shown = 0.0
	label.text = textOptions[page]
	label.visible_characters = 0
	var anim = imageOptions[page]
	if picture.sprite_frames != null and picture.sprite_frames.has_animation(anim):
		picture.play(anim)

func is_typing() -> bool:
	return label.visible_characters < label.get_total_character_count()

func pressed(action: String, fallback_key: Key) -> bool:
	if InputMap.has_action(action):
		return Input.is_action_just_pressed(action)
	return Input.is_key_pressed(fallback_key) and not _held.get(fallback_key, false)

var _held := {}

func _process(delta: float) -> void:
	if is_typing():
		shown += chars_per_second * delta
		label.visible_characters = int(shown)

	var left := pressed("left_page_comic", KEY_QUOTELEFT)
	var right := pressed("right_page_comic", KEY_BACKSLASH)
	_held[KEY_QUOTELEFT] = Input.is_key_pressed(KEY_QUOTELEFT)
	_held[KEY_BACKSLASH] = Input.is_key_pressed(KEY_BACKSLASH)

	if left and page > 0:
		show_page(page - 1)
	elif right:
		if is_typing():
			label.visible_characters = -1
			shown = label.get_total_character_count()
		elif page + 1 < textOptions.size():
			show_page(page + 1)
		else:
			get_tree().change_scene_to_file(next_scene)
