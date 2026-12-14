extends Node2D
## Bomba e dinamite: vengono lanciate AD ARCO (volano sopra i nemici, senza colpirli)
## e atterrano a `distanza` pixel, o prima se c'è un muro in mezzo.
##   - bomba:    miccia = 0 → esplode appena tocca terra
##   - dinamite: miccia > 0 → resta a terra, lampeggia e poi esplode, più forte e più ampia
##   - bomba di triboli: triboli > 0 → piccola esplosione SENZA danno che sparge
##     i triboli a ventaglio davanti al punto di arrivo (vedi tribolo.gd)
## Se la colpisce un lanciabile avversario (in volo o a terra) esplode subito.
## direzione, distanza, danno, raggio_esplosione, miccia e gruppo_bersaglio
## li imposta chi la lancia.

const SCENA_ESPLOSIONE := preload("res://oggetti/proiettili/esplosione.tscn")
const SCENA_TRIBOLO := preload("res://oggetti/proiettili/tribolo.tscn")

var direzione := Vector2.RIGHT
var distanza := 80.0
var danno := 20
var raggio_esplosione := 18.0
var miccia := 0.0
var gruppo_bersaglio := "enemies"
var triboli := 0                ## > 0 solo per la bomba di triboli
var danno_tribolo := 6

@export var durata_volo := 0.55       ## secondi in aria
@export var altezza_arco := 22.0      ## pixel: quanto sale a metà volo
@export var rotazione_in_volo := 0.0  ## giri su sé stessa in volo (radianti al secondo)
@export var durata_avviso := 0.4      ## secondi finali della miccia in cui lampeggia
@export var apertura_triboli := 150.0 ## gradi del ventaglio in cui cadono i triboli
@export var distanza_triboli := Vector2(24, 44)  ## distanza minima e massima dei triboli dal centro

var _partenza := Vector2.ZERO
var _arrivo := Vector2.ZERO
var _tempo := 0.0
var _a_terra := false
var _esplosa := false

@onready var grafica: Sprite2D = $Grafica


func _ready() -> void:
	add_to_group(Lanciabili.GRUPPO)
	# area che può essere colpita dagli shuriken e dai kunai avversari
	var area := Area2D.new()
	var forma := CollisionShape2D.new()
	var cerchio := CircleShape2D.new()
	cerchio.radius = 6.0
	forma.shape = cerchio
	area.add_child(forma)
	add_child(area)
	area.area_entered.connect(_on_area_entered)
	_partenza = global_position
	_arrivo = _partenza + direzione * distanza
	# se c'è un muro sulla traiettoria, atterra poco prima del muro
	# (i personaggi lungo la traiettoria vengono ignorati: la bomba ci passa sopra)
	var raggio := PhysicsRayQueryParameters2D.create(_partenza, _arrivo)
	for i in 5:
		var urto := get_world_2d().direct_space_state.intersect_ray(raggio)
		if urto.is_empty():
			break
		if urto.collider is StaticBody2D or urto.collider is TileMapLayer:
			_arrivo = urto.position - direzione * 6.0
			break
		raggio.exclude = raggio.exclude + [urto.rid]


func _physics_process(delta: float) -> void:
	_tempo += delta
	if not _a_terra:
		var p := minf(_tempo / durata_volo, 1.0)
		global_position = _partenza.lerp(_arrivo, p)
		grafica.position.y = -4.0 * altezza_arco * p * (1.0 - p)   # parabola
		grafica.rotation += rotazione_in_volo * delta
		queue_redraw()
		if p >= 1.0:
			_a_terra = true
			_tempo = 0.0
			grafica.rotation = 0.0
			if miccia <= 0.0:
				_esplodi()
		return
	# a terra: aspetta la fine della miccia, lampeggiando nell'ultimo tratto
	if _tempo >= miccia - durata_avviso:
		var acceso := int(_tempo / 0.06) % 2 == 0
		grafica.modulate = Color(1, 0.3, 0.3) if acceso else Color.WHITE
	if _tempo >= miccia:
		_esplodi()


func _on_area_entered(area: Area2D) -> void:
	if Lanciabili.avversario(self, area) != null:
		esplodi_subito()


## Chiamata anche dai lanciabili avversari che la colpiscono
func esplodi_subito() -> void:
	_esplodi()


## ombra a terra, per capire dove atterrerà
func _draw() -> void:
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.35))


func _esplodi() -> void:
	if _esplosa:
		return
	_esplosa = true
	var esplosione := SCENA_ESPLOSIONE.instantiate()
	esplosione.global_position = global_position
	esplosione.danno = danno
	esplosione.raggio = raggio_esplosione
	esplosione.gruppo_bersaglio = gruppo_bersaglio
	esplosione.interrompe = true   # bomba, dinamite: possono interrompere anche gli attacchi rossi
	if triboli > 0:
		esplosione.velocita_animazione = 1.8   # scoppio piccolo e rapido, senza danno (danno = 0)
	get_parent().call_deferred("add_child", esplosione)
	if triboli > 0:
		_spargi_triboli()
	queue_free()


## I triboli partono dal punto di arrivo e cadono a ventaglio in avanti,
## a distanze un po' diverse (mai oltre un muro)
func _spargi_triboli() -> void:
	var spazio := get_world_2d().direct_space_state
	for i in triboli:
		var frazione := 0.5 if triboli == 1 else float(i) / (triboli - 1)
		var angolo := deg_to_rad(lerpf(-apertura_triboli / 2.0, apertura_triboli / 2.0, frazione) + randf_range(-8.0, 8.0))
		var dir := direzione.rotated(angolo)
		var arrivo := global_position + dir * randf_range(distanza_triboli.x, distanza_triboli.y)
		var raggio := PhysicsRayQueryParameters2D.create(global_position, arrivo)
		raggio.collide_with_areas = false
		var urto := spazio.intersect_ray(raggio)
		if urto and (urto.collider is StaticBody2D or urto.collider is TileMapLayer):
			arrivo = urto.position - dir * 5.0
		var tribolo := SCENA_TRIBOLO.instantiate()
		tribolo.global_position = global_position
		tribolo.destinazione = arrivo
		tribolo.danno = danno_tribolo
		tribolo.gruppo_bersaglio = gruppo_bersaglio
		get_parent().call_deferred("add_child", tribolo)
