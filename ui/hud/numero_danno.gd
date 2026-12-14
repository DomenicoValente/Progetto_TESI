extends Node2D
## Numero del danno subito: compare sopra il personaggio, sale e svanisce.
## Creato dalla UI (hud.gd) quando il giocatore viene colpito.
## Con `testo` (es. "Parata!") mostra una scritta al posto del numero.

var quantita := 0
var testo := ""
var colore := Color(1, 0.25, 0.2)
@export var salita := 14.0
@export var durata := 0.7


func _ready() -> void:
	z_index = 60
	var etichetta := Label.new()
	etichetta.text = testo if testo != "" else "-%d" % quantita
	etichetta.add_theme_font_size_override("font_size", 9)
	etichetta.add_theme_color_override("font_color", colore)
	etichetta.add_theme_color_override("font_outline_color", Color.BLACK)
	etichetta.add_theme_constant_override("outline_size", 3)
	etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etichetta.size = Vector2(60, 12)
	etichetta.position = Vector2(-30, -24)
	add_child(etichetta)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - salita, durata).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, durata).set_delay(durata * 0.4)
	tween.chain().tween_callback(queue_free)
