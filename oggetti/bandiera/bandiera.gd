extends Node2D
## Bandierina di fine livello (stanza finale del tutorial).
## Quando il giocatore è vicino compare il suggerimento "Raccogli" con il tasto da premere;
## premendo "interagisci" (Croce / A / Invio) il giocatore si china, raccoglie la bandierina
## e la alza al cielo. Poi viene emesso il segnale `alzata`: il livello decide cosa fare
## (jingle di livello completato, ritorno al menu...).

signal alzata

var _giocatore: Node2D = null   ## il giocatore, quando è vicino alla bandierina
var _raccolta := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var zona: Area2D = $Zona
@onready var suggerimento: Node2D = $Suggerimento
@onready var icona: Sprite2D = $Suggerimento/Icona


func _ready() -> void:
	zona.body_entered.connect(_on_body_entered)
	zona.body_exited.connect(_on_body_exited)
	suggerimento.visible = false
	sprite.play("sventola")


func _unhandled_input(event: InputEvent) -> void:
	if _giocatore and not _raccolta and event.is_action_pressed("interagisci"):
		get_viewport().set_input_as_handled()
		_raccogli()


func _raccogli() -> void:
	_raccolta = true
	suggerimento.visible = false
	await _giocatore.raccogli_oggetto(global_position)
	sprite.visible = false   # ora ce l'ha in mano il giocatore
	$Ombra.visible = false
	Suoni.riproduci("cancello_aperto")
	_giocatore.alza_oggetto(sprite.sprite_frames, &"sventola")
	alzata.emit()


func _on_body_entered(corpo: Node2D) -> void:
	if corpo.has_method("raccogli_oggetto") and not _raccolta:
		_giocatore = corpo
		icona.texture = IconeTasti.icona("interagisci")
		suggerimento.visible = true


func _on_body_exited(corpo: Node2D) -> void:
	if corpo == _giocatore and not _raccolta:
		_giocatore = null
		suggerimento.visible = false

