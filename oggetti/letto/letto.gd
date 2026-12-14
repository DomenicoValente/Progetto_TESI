extends StaticBody2D
## Letto della stanza di riposo: quando il giocatore è vicino compare il suggerimento
## "Riposa" con il tasto da premere; premendo "interagisci" (Croce / A / Invio)
## il giocatore recupera tutta la vita, tutte le pozioni e tutti gli oggetti da lancio.
## Si può usare quante volte si vuole.

var _giocatore: Node2D = null   ## il giocatore, quando è nella zona del letto

@onready var zona: Area2D = $ZonaRiposo
@onready var suggerimento: Node2D = $Suggerimento
@onready var icona: Sprite2D = $Suggerimento/Icona


func _ready() -> void:
	zona.body_entered.connect(_on_body_entered)
	zona.body_exited.connect(_on_body_exited)
	suggerimento.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _giocatore and event.is_action_pressed("interagisci"):
		get_viewport().set_input_as_handled()
		_giocatore.riposa()


func _on_body_entered(corpo: Node2D) -> void:
	if corpo.has_method("riposa"):
		_giocatore = corpo
		icona.texture = IconeTasti.icona("interagisci")
		suggerimento.visible = true


func _on_body_exited(corpo: Node2D) -> void:
	if corpo == _giocatore:
		_giocatore = null
		suggerimento.visible = false

