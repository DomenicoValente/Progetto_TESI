extends Area2D
## Proiettile generico (shuriken, kunai, ...), usato sia dal giocatore sia,
## più avanti, dai nemici. Vola dritto nella direzione ricevuta, fa danno al
## primo corpo del gruppo "gruppo_bersaglio" che tocca e sparisce quando colpisce
## qualcosa (bersaglio o muro) o dopo `durata` secondi.
## direzione, velocita, danno e gruppo_bersaglio li imposta chi lo lancia.
## Il nodo figlio "Grafica" può essere uno Sprite2D o un AnimatedSprite2D.
## Se tocca un lanciabile avversario lo fa sparire (o esplodere, se è esplosivo):
## vedi lanciabili.gd.

var direzione := Vector2.RIGHT
var velocita := 200.0
var danno := 8
var gruppo_bersaglio := "enemies"   ## "enemies" se lo lancia il giocatore, "player" se lo lancia un nemico

@export var durata := 2.0                     ## secondi prima di sparire da solo
@export var rotazione_al_secondo := 0.0       ## > 0 per farlo girare (shuriken)
@export var orienta_verso_direzione := false  ## true per puntarlo dove vola (kunai)

@onready var grafica: Node2D = $Grafica


func _ready() -> void:
	add_to_group(Lanciabili.GRUPPO)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if grafica is AnimatedSprite2D:
		grafica.play()
	if orienta_verso_direzione:
		grafica.rotation = direzione.angle()
	get_tree().create_timer(durata, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direzione * velocita * delta
	grafica.rotation += rotazione_al_secondo * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(gruppo_bersaglio):
		if body.has_method("take_damage"):
			body.take_damage(danno)
		queue_free()
	elif body is StaticBody2D or body is TileMapLayer:
		queue_free()   # muro: il proiettile si ferma
	# altri corpi (chi l'ha lanciato, altri personaggi): ci passa attraverso


func _on_area_entered(area: Area2D) -> void:
	var altro := Lanciabili.avversario(self, area)
	if altro == null:
		return
	if altro.has_method("esplodi_subito"):
		altro.esplodi_subito()   # esplosivo avversario: esplode all'istante
	else:
		altro.queue_free()       # shuriken / kunai avversario: spariscono entrambi
		if gruppo_bersaglio == "enemies":
			Suoni.riproduci("scontro_lanciabili")   # uno solo dei due proiettili fa il suono
	queue_free()
