extends Area2D
## Kunai esplosivo: vola come un kunai normale e dopo `tempo_esplosione` secondi esplode
## A MEZZ'ARIA, mentre è ancora in volo.
##  - se colpisce un bersaglio esplode subito (colpo diretto)
##  - se colpisce un muro esplode subito contro il muro
##  - se lo tocca un lanciabile avversario esplode subito (vedi lanciabili.gd)
##  - nell'ultimo tratto (`durata_avviso`) lampeggia di rosso, come avviso
## direzione, velocita, danno, tempo_esplosione e gruppo_bersaglio li imposta chi lo lancia.

const SCENA_ESPLOSIONE := preload("res://oggetti/proiettili/esplosione.tscn")

var direzione := Vector2.RIGHT
var velocita := 200.0
var danno := 15                 ## danno dell'esplosione
var raggio_esplosione := 28.0   ## raggio dell'esplosione (prima era quello predefinito, 18)
var tempo_esplosione := 1.0
var gruppo_bersaglio := "enemies"

@export var durata_avviso := 0.25   ## secondi finali in cui lampeggia di rosso

var _tempo := 0.0
var _esploso := false
var _colore_base := Color.WHITE

@onready var grafica: Node2D = $Grafica


func _ready() -> void:
	add_to_group(Lanciabili.GRUPPO)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	grafica.rotation = direzione.angle()
	_colore_base = grafica.modulate


func _physics_process(delta: float) -> void:
	_tempo += delta
	position += direzione * velocita * delta
	if _tempo >= tempo_esplosione - durata_avviso:
		var acceso := int(_tempo / 0.06) % 2 == 0
		grafica.modulate = Color(1, 0.3, 0.3) if acceso else _colore_base
	if _tempo >= tempo_esplosione:
		_esplodi()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(gruppo_bersaglio):
		_esplodi()          # colpo diretto: esplode subito
	elif body is StaticBody2D or body is TileMapLayer:
		_esplodi()          # muro: esplode contro il muro


func _on_area_entered(area: Area2D) -> void:
	if Lanciabili.avversario(self, area) != null:
		esplodi_subito()


## Chiamata anche dai lanciabili avversari che lo colpiscono
func esplodi_subito() -> void:
	_esplodi()


func _esplodi() -> void:
	if _esploso:
		return
	_esploso = true
	var esplosione := SCENA_ESPLOSIONE.instantiate()
	esplosione.global_position = global_position
	esplosione.danno = danno
	esplosione.raggio = raggio_esplosione
	esplosione.gruppo_bersaglio = gruppo_bersaglio
	# aggiunta "differita": siamo dentro un evento di fisica, dove non si possono creare aree
	get_parent().call_deferred("add_child", esplosione)
	queue_free()
