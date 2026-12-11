
extends Control

@onready var dialogue_text: Label = $DialoguePanel/DialogueText

var dialogue_lines = [
	"What was that... [Space]",
	"Where am I? [Space]",
    "I need to get home. [Space]"
]

var typing_speed = 0.065

func _ready():
	hide()

func play_intro():
	show()

	for line in dialogue_lines:
		dialogue_text.text = ""

		for character in line:
			dialogue_text.text += character
			await get_tree().create_timer(typing_speed).timeout

		# Wait for Space or Enter
		while not Input.is_action_just_pressed("ui_accept"):
			await get_tree().process_frame

	hide()
