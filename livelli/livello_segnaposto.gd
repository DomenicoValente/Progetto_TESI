extends Node2D
## Livello segnaposto: mostra solo il nome del livello.
## Esc riporta al menu principale. Verrà sostituito dal livello vero.

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"

@export var nome_livello := "Livello"


func _ready() -> void:
	$CanvasLayer/Label.text = "%s\n\n(da realizzare)\n\nEsc = torna al menu" % nome_livello


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(MENU_PRINCIPALE)
