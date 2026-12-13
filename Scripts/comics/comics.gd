extends CanvasLayer
@onready var label: RichTextLabel = $MarginContainer/HBoxContainer/Label
@onready var picture: AnimatedSprite2D = $picture

@export var num:=1
@export var max:=6
var cur:=0

var imageOptions := ["1", "1", "1", "1", "2", "2", "3", "3", "3", "4", "4", "5", "5", "5", "5", "5", "5", "5", "5", "5"]
var textOptions := ["I was a keyboard. Clickity clanked for 11 years until...", "Until one day a League of Legends player broke me!", "He broke me in half with his head\nafter going 0/10/0 against Vayne on top lane.", "Such a shame it was, for my life to end that way...",
"But something unexpected happened!\nA ray of light plucked me from the abyss.", "All of a sudden I was transported in a crib beneath\nthe beautiful beard of a great wizard.",
"Merlin his name was... at least I think so...", "I do not remember really, my mind has gotten\nworse and worse ever since the horde attacked.", "I just remember how he taught me everything I know.",
"[i]Battle horns tore through the air.[/i]\nThey are coming! Everybody to positions!", "Sage, go to your tower, [b]DO YOUR DUTY[/b]!\nProtect us, Quirt!",
"Finally things calmed down.\nThe silence after every horde reminds me of the good old times.","Back then the only thing I was hearing was\nthe chirping of the birds,\nit was ohh so soo peaceful.", "[i]Was it 10 years ago now?[/i]",
"I remember vividly how the news of the fall of Mitgan was delivered.", "The church bells were ringing.\nThe messenger was screaming of a great tragedy.", "After that day everything changed.",
"The tide now pushes these walls day and night.\nI have no idea how much longer we will be able to withstand them.\nDay by day, it seems like they are growing stronger and stronger...", "and I just get more and more tired...",
"No matter. The odds may be grim but we will win."]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	picture.play(str(5 if num>5 else num))

func write() -> String:
	if cur>=textOptions[num].length():
		return textOptions[num]
	cur+=1
	return textOptions[num].left(cur) + "_"

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	label.text=write()
	if Input.is_action_just_pressed("left_page_comic") && num != 1:
		cur = 0
		num -= 1
		picture.play(imageOptions[num])
	if Input.is_action_just_pressed("right_page_comic") && num + 1 < textOptions.size() && imageOptions[num + 1] != str(max):
		print(textOptions.size())
		print(imageOptions.size())
		cur = 0
		num += 1
		picture.play(imageOptions[num])
