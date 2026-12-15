class_name ScrittaVolante
extends Node2D
## Scritta che compare sopra un personaggio, sale e svanisce: il numero del danno
## subito (creato da hud.gd) oppure un messaggio (es. "Parata!", "Riposato!").
## Uso nel codice:  ScrittaVolante.mostra(giocatore, "Parata!", Color.YELLOW)

var testo := ""
var colore := Color.WHITE
@export var salita := 14.0
@export var durata := 0.7


func _ready() -> void:
	z_index = 60
	var etichetta := Label.new()
	etichetta.text = testo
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


## Crea la scritta accanto a `chi`, nello stesso livello (resta lì anche se lui si sposta)
static func mostra(chi: Node2D, messaggio: String, tinta: Color) -> void:
	var scritta := ScrittaVolante.new()
	scritta.testo = messaggio
	scritta.colore = tinta
	scritta.position = chi.global_position
	chi.get_parent().add_child(scritta)
