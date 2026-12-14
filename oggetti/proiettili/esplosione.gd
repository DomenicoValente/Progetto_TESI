extends Area2D
## Esplosione: fa danno UNA volta a ogni personaggio che si trova nel raggio nei primi
## istanti (`finestra_danno`), poi resta solo l'animazione, che a fine corsa si elimina.
## Con il fuoco amico attivo colpisce TUTTI (giocatore e nemici), chiunque l'abbia lanciata.

var danno := 15
var gruppo_bersaglio := "enemies"
var raggio := 18.0          ## raggio del danno; lo sprite viene ingrandito di conseguenza
var velocita_animazione := 1.0   ## > 1 per uno scoppio più rapido
var interrompe := false     ## true per bomba e dinamite: stordisce i nemici con durata_stordimento_bomba > 0

const RAGGIO_BASE := 18.0   ## raggio per cui è disegnato lo sprite (scala 1.25)

@export var finestra_danno := 0.25  ## secondi in cui l'esplosione può fare danno
@export var durata := 1.6           ## moltiplica la durata dell'animazione (1 = velocità originale dello sprite)
@export var fuoco_amico := true     ## true: danneggia giocatore e nemici; false: solo gruppo_bersaglio

var _colpiti: Array[Node] = []

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	var cerchio := CircleShape2D.new()   # forma propria: ogni esplosione può avere il suo raggio
	cerchio.radius = raggio
	$CollisionShape2D.shape = cerchio
	sprite.scale = Vector2.ONE * 1.25 * raggio / RAGGIO_BASE
	body_entered.connect(_on_body_entered)
	sprite.animation_finished.connect(queue_free)
	sprite.play("esplodi", velocita_animazione / durata)   # durata > 1 = esplosione più lunga
	if danno <= 0:
		Suoni.riproduci("scoppio_triboli")
	elif raggio >= 40.0:
		Suoni.riproduci("esplosione_grande")   # dinamite
	else:
		Suoni.riproduci("esplosione")
	if danno <= 0:
		monitoring = false   # esplosione solo scenica (es. bomba di triboli): nessun danno
		return
	get_tree().create_timer(finestra_danno, false).timeout.connect(_chiudi_finestra)


func _chiudi_finestra() -> void:
	set_deferred("monitoring", false)


func _on_body_entered(body: Node2D) -> void:
	var colpibile := body.is_in_group(gruppo_bersaglio) \
		or (fuoco_amico and (body.is_in_group("player") or body.is_in_group("enemies")))
	if colpibile and body.has_method("take_damage") and not body in _colpiti:
		_colpiti.append(body)
		body.take_damage(danno, global_position)
		if interrompe and body.has_method("stordisci") and "durata_stordimento_bomba" in body:
			body.stordisci(body.durata_stordimento_bomba, global_position)
