extends CharacterBody2D
class_name Nemico
## Script comune a tutti i nemici (boss e ninja del tutorial): ogni scena imposta i propri
## parametri, gli sprite e il Behavior Tree.
## Azioni 11-13 (per il Maestro della katana): SCATTO (capriola verso il giocatore
## per chiudere la distanza), VORTICE (attacco rosso: l'attacco caricato del giocatore,
## più rapido e più lungo, parabile come l'assalto) e CATENA_SCATTI (2-3 capriole di
## fila che cambiano direzione per confondere il giocatore, poi un fendente).
## Attacco speciale (ASSALTO), rivisto: molto più veloce, annunciato da un
## indicatore rosso ("!", bagliore rosso intorno al nemico e sprite che lampeggia
## di rosso) durante la preparazione.
## Il giocatore può PARARLO col giusto tempismo: in quel caso il nemico resta
## stordito (sprite "colpito" fermo) per `durata_stordimento_parata` secondi.
##
## Questo script è il "CORPO" del nemico: sa ESEGUIRE le azioni, ma non decide
## quale eseguire. A decidere è il Behavior Tree (nodo BTPlayer), oppure,
## per le prove, i tasti numerici (vedi controllo_manuale, spento di base).
##
## Due tipi di azione:
##  - CONTINUE (Attendi, Insegui, Indietreggia, Aggira): restano attive finché
##    non ne viene scelta un'altra. Si possono cambiare in qualsiasi momento.
##  - A DURATA (Attacca, Schiva, Lancia, Ventaglio, Assalto): partono, durano il tempo necessario e
##    poi il nemico torna ad Attendi. Mentre sono in corso il nemico è "occupato"
##    e non accetta altre azioni (un attacco iniziato non si interrompe).
## Reazioni (non sono decisioni): "colpito" interrompe tutto; "morto" ferma il nemico.

## (le nuove azioni vanno aggiunte IN FONDO: gli alberi salvano l'azione come numero)
enum Azione { ATTENDI, INSEGUI, INDIETREGGIA, AGGIRA, ATTACCA, SCHIVA, LANCIA, VENTAGLIO, ASSALTO, KUNAI_ESPLOSIVO, RAFFICA_KUNAI, SCATTO, VORTICE, CATENA_SCATTI }
## Azioni A DURATA (le altre restano attive finché non se ne sceglie un'altra): tabella unica.
##   "ricarica" = parametro della scena con i secondi minimi tra due usi
##   "puo"      = variabile del blackboard: true se l'azione può partire adesso
## Per aggiungere un'azione a durata: una voce in fondo all'enum, una riga qui,
## la ricarica tra i parametri e la sua partenza in _inizia().
const AZIONI_A_DURATA := {
	Azione.ATTACCA: {"ricarica": &"ricarica_attacco", "puo": &"puo_attaccare"},
	Azione.SCHIVA: {"ricarica": &"ricarica_schivata", "puo": &"puo_schivare"},
	Azione.LANCIA: {"ricarica": &"ricarica_lancio", "puo": &"puo_lanciare"},
	Azione.VENTAGLIO: {"ricarica": &"ricarica_ventaglio", "puo": &"puo_ventaglio"},
	Azione.ASSALTO: {"ricarica": &"ricarica_assalto", "puo": &"puo_assalto"},
	Azione.KUNAI_ESPLOSIVO: {"ricarica": &"ricarica_kunai_esplosivo", "puo": &"puo_kunai_esplosivo"},
	Azione.RAFFICA_KUNAI: {"ricarica": &"ricarica_raffica_kunai", "puo": &"puo_raffica_kunai"},
	Azione.SCATTO: {"ricarica": &"ricarica_scatto", "puo": &"puo_scatto"},
	Azione.VORTICE: {"ricarica": &"ricarica_vortice", "puo": &"puo_vortice"},
	Azione.CATENA_SCATTI: {"ricarica": &"ricarica_catena_scatti", "puo": &"puo_catena_scatti"},
}
## attacchi rossi: con attacchi_rossi_inarrestabili li fermano solo parata, bombe e triboli
const ATTACCHI_ROSSI := [Azione.ASSALTO, Azione.VORTICE]
## un lanciabile del giocatore "sta arrivando" se è più vicino di così e vola verso il nemico
const RAGGIO_LANCI := 60.0
## Schemi della CATENA DI SCATTI: angolo di ogni capriola rispetto alla direzione del giocatore
## (0 = dritto verso di lui). Il lato (destra/sinistra) è scelto a caso per tutta la catena.
const SCHEMI_CATENA := [
	[45.0, 0.0],          # diagonale, poi dritto
	[90.0, 0.0],          # laterale, poi dritto
	[90.0, 45.0, 0.0],    # a "L": di lato, in avanti, poi addosso al giocatore
]
const SCENA_SHURIKEN := preload("res://oggetti/proiettili/shuriken.tscn")
const SCENA_KUNAI := preload("res://oggetti/proiettili/kunai.tscn")
const SCENA_KUNAI_ESPLOSIVO := preload("res://oggetti/proiettili/kunai_esplosivo.tscn")

signal azione_terminata(azione: Azione)  ## emesso alla fine di ogni azione a durata
signal azione_interrotta(azione: Azione) ## emesso se un'azione a durata viene interrotta (colpo, parata, stordimento)
signal morto

@export_group("Statistiche")
@export var max_health := 100
@export var danno_attacco := 10
@export var velocita_inseguimento := 37.0
@export var velocita_indietreggio := 27.0
@export var velocita_aggiramento := 32.0
@export var velocita_schivata := 87.0
@export var forza_contraccolpo := 50.0
@export var ricarica_attacco := 0.45  ## secondi minimi tra due attacchi
@export var velocita_animazione_attacco := 1.8  ## 1 = velocità originale; più alto = colpo più rapido
@export_range(0.0, 1.0, 0.05) var movimento_in_attacco := 0.0  ## durante il fendente avanza verso il giocatore: frazione della velocità di inseguimento (0 = fermo)
@export var ricarica_schivata := 1.5  ## secondi minimi tra due schivate
@export var distanza_minima := 13.0   ## sotto questa distanza Insegui si ferma

@export_group("Shuriken")
@export var ricarica_lancio := 2.5    ## secondi minimi tra due lanci
@export var danno_shuriken := 8
@export var velocita_shuriken := 80.0

@export_group("Ventaglio di kunai")
@export var ricarica_ventaglio := 4.0  ## secondi minimi tra due ventagli
@export var danno_kunai := 6
@export var velocita_kunai := 87.0
@export var angolo_ventaglio := 30.0   ## gradi tra il kunai centrale e quelli laterali

@export_group("Raffica di kunai")
@export var kunai_per_raffica := 5            ## kunai lanciati uno dopo l'altro
@export var ricarica_raffica_kunai := 4.0     ## secondi minimi tra due raffiche
@export var velocita_animazione_raffica := 2.5  ## i lanci della raffica sono rapidi

@export_group("Kunai esplosivo")
@export var ricarica_kunai_esplosivo := 6.0  ## secondi minimi tra due kunai esplosivi
@export var danno_esplosione := 15
@export var velocita_kunai_esplosivo := 87.0
@export var tempo_esplosione := 2.0          ## secondi dal lancio all'esplosione

@export_group("Assalto")
@export var ricarica_assalto := 5.0          ## secondi minimi tra due assalti
@export var danno_assalto := 15
@export var velocita_arretramento := 170.0   ## fase 1: capriola all'indietro
@export var velocita_animazione_arretramento := 1.6  ## fase 1: capriola più rapida
@export var durata_preparazione := 0.5       ## fase 2: secondi di tremolio (con indicatore rosso) prima di lanciarsi
@export var ampiezza_tremolio := 1.0         ## fase 2: spostamento dello sprite a destra/sinistra, in pixel dello sprite
@export var velocita_assalto := 420.0        ## fase 3: carica verso il giocatore
@export var distanza_oltre := 17.0           ## quanto oltre il giocatore arriva la carica
@export var durata_max_carica := 1.0         ## sicurezza: la carica non dura mai più di così
@export var durata_recupero := 0.4           ## fase 5: pausa finale, dopo il fendente
@export var durata_stordimento_parata := 1.5 ## se il giocatore para l'assalto: secondi di stordimento

@export_group("Regole di combattimento")
@export var attacchi_rossi_inarrestabili := true  ## true: assalto e vortice NON si interrompono colpendo il nemico;
												  ## li fermano solo parata, bombe e triboli
@export var durata_stordimento_tribolo := 0.8 ## > 0: calpestare un tribolo stordisce per questi secondi (interrompe tutto)
@export var durata_stordimento_bomba := 0.6   ## > 0: bomba e dinamite stordiscono per questi secondi (interrompono tutto)
@export var max_schivate_in_serie := 0        ## 0 = nessun limite; es. 2: dopo 2 schivate di fila pausa di `pausa_dopo_serie`
@export var pausa_dopo_serie := 3.0           ## secondi senza schivate dopo una serie completa
@export var finestra_serie_schivate := 1.5    ## una schivata entro questi secondi dalla ricarica della precedente è "in serie"
@export var sempre_addosso := false           ## true: mai fermo in ATTENDI. Finita un'azione (o il barcollamento
											  ## di un colpo subito) riprende subito a inseguire
@export var colpi_per_resistenza := 0         ## 0 = spenta. Es. 3: dopo 3 colpi in `finestra_colpi` secondi
											  ## smette di barcollare e per `durata_resistenza` i colpi
											  ## (anche dei lanciabili) non lo interrompono: punisce lo spam
@export var finestra_colpi := 1.5
@export var durata_resistenza := 0.5
@export_group("")

@export_group("Scatto in avanti")
@export var ricarica_scatto := 1.2              ## secondi minimi tra due scatti
@export var velocita_scatto := 300.0            ## capriola VERSO il giocatore, per chiudere la distanza
@export var velocita_animazione_scatto := 1.0
@export var distanza_arresto_scatto := 14.0     ## lo scatto smette di avanzare quando è così vicino
@export var ricarica_catena_scatti := 3.0       ## secondi minimi tra due catene di scatti
@export var attacco_dopo_catena := true         ## a fine catena, se è vicino, attacca subito
@export var distanza_attacco_catena := 24.0

@export_group("Vortice (attacco rosso)")
@export var ricarica_vortice := 5.0             ## secondi minimi tra due vortici
@export var danno_vortice := 8                  ## danno di ogni colpo (uno per giro)
@export var colpi_vortice := 3                  ## colpi massimi per vortice
@export var durata_preparazione_vortice := 0.45 ## tremolio con indicatore rosso prima di girare
@export var durata_vortice := 0.9               ## rotazione: più lunga dell'attacco caricato del giocatore (0,6 s)
@export var intervallo_rotazione := 0.03        ## secondi per ogni quarto di giro (giocatore: 0,043)
@export var velocita_vortice := 150.0           ## avanza ruotando verso il giocatore
@export var sterzata_vortice := 120.0           ## gradi al secondo con cui insegue il giocatore mentre gira
@export var raggio_vortice := 20.0              ## hitbox circolare intorno al nemico
@export var durata_recupero_vortice := 0.5      ## pausa finale in cui è scoperto

@export_group("Attivazione")
@export var attivo_all_inizio := true  ## false: il Behavior Tree parte solo quando si chiama attiva()

@export_group("Debug")
@export var controllo_manuale := false  ## tasti 1-9 e 0 per comandare il nemico a mano (solo per le prove)
@export var mostra_debug := false   ## scritta sopra la testa: azione, vita e distanza

var current_health: int
var azione_corrente: Azione = Azione.ATTENDI
var occupato := false   ## true durante Attacca, Schiva, stordimento e morte
var stordito := false
var is_dead := false
var last_dir := "down"
var bersaglio: Node2D = null

var _verso_aggiramento := 1.0
var _direzione_schivata := Vector2.ZERO
var _invulnerabile := false
var _attese: Dictionary[Azione, float] = {}   ## secondi di ricarica rimasti, per ogni azione a durata
var _schivate_in_serie := 0        # quante schivate di fila (per max_schivate_in_serie)
var _tempo_da_schivata := 999.0    # secondi dall'ultima schivata
var _etichetta_stordito := "PARATO"   # cosa mostra l'etichetta di debug durante lo stordimento
var _tempo_da_colpo := 99.0      ## secondi dall'ultimo colpo subito
var _proiettile_lanciato := false
var _kunai_rimasti := 0          ## raffica di kunai: lanci ancora da fare
var _fase_assalto := ""          ## "arretra", "preparazione", "carica", "fendente" o "recupero"
var _tempo_fase := 0.0
var _direzione_carica := Vector2.ZERO
var _arrivo_carica := Vector2.ZERO
var _contraccolpo := Vector2.ZERO
var _colpo_andato_a_segno := false
var _parato := false             ## stordito dopo che il giocatore ha parato l'assalto o il vortice
var _scatti_catena: Array = []   ## angoli delle capriole ancora da fare nella catena
var _fase_vortice := ""          ## "preparazione", "rotazione" o "recupero"
var _giro_vortice := -1          ## giro completo in corso (un colpo per giro)
var _colpi_messi := 0            ## colpi del vortice andati a segno
var _forma_attacco: Shape2D      ## forma normale della hitbox (il vortice la sostituisce con un cerchio)
var _tempo_parato := 0.0
var _colpi_recenti: Array[float] = []   ## da quanti secondi è arrivato ogni colpo recente (resistenza ai colpi)
var _resistenza := 0.0                  ## secondi di resistenza ai colpi rimasti

## posizione della hitbox d'attacco rispetto al centro, per direzione
const OFFSET_HITBOX := {
	"down": Vector2(0, 8), "up": Vector2(0, -9),
	"left": Vector2(-8, -1), "right": Vector2(8, -1),
}
const FRAME_ATTIVI_ATTACCO := [1, 2]  ## frame dell'animazione in cui il colpo fa danno

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var hitbox_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var health_bar: ProgressBar = $HealthBar
@onready var debug_label: Label = $DebugLabel
@onready var bt_player: BTPlayer = get_node_or_null("BTPlayer")
@onready var indicatore: Label = $Indicatore
@onready var bagliore: Sprite2D = $Bagliore


func _ready() -> void:
	add_to_group("enemies")
	for azione in AZIONI_A_DURATA:
		_attese[azione] = 0.0
	current_health = max_health
	health_bar.max_value = max_health
	health_bar.value = current_health
	hitbox_shape.disabled = true
	_forma_attacco = hitbox_shape.shape
	anim.animation_finished.connect(_on_animation_finished)
	anim.frame_changed.connect(_on_frame_changed)
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	anim.play("idle_down")
	if not attivo_all_inizio and bt_player:
		bt_player.active = false


## Fa partire il Behavior Tree (es. quando il giocatore entra nella stanza del nemico)
func attiva() -> void:
	if bt_player and not is_dead:
		bt_player.active = true


# =====================================================================
#  AZIONI: l'interfaccia che useranno il BT e i tasti di debug
# =====================================================================

## Punto di ingresso unico. Restituisce false se l'azione non può partire
## (nemico occupato, morto, o azione ancora in ricarica).
func esegui(azione: Azione) -> bool:
	if is_dead or occupato:
		return false
	if azione in AZIONI_A_DURATA:
		return _attese[azione] <= 0.0 and _inizia(azione)
	if azione == Azione.AGGIRA and azione_corrente != Azione.AGGIRA:
		_verso_aggiramento = [-1.0, 1.0].pick_random()  # gira a destra o a sinistra
	azione_corrente = azione
	return true


## Fa partire un'azione a durata (la ricarica l'ha già controllata esegui)
func _inizia(azione: Azione) -> bool:
	match azione:
		Azione.ATTACCA: return _inizia_attacco()
		Azione.SCHIVA: return _inizia_schivata()
		Azione.LANCIA, Azione.VENTAGLIO, Azione.KUNAI_ESPLOSIVO, Azione.RAFFICA_KUNAI: return _inizia_lancio(azione)
		Azione.ASSALTO: return _inizia_assalto()
		Azione.SCATTO: return _inizia_scatto()
		Azione.VORTICE: return _inizia_vortice()
		Azione.CATENA_SCATTI: return _inizia_catena_scatti()
	return false


## true se l'azione a durata può partire adesso (nemico libero e ricarica finita)
func puo(azione: Azione) -> bool:
	return not occupato and not is_dead and _attese[azione] <= 0.0


## Secondi di ricarica rimasti per un'azione a durata (0 = pronta)
func attesa(azione: Azione) -> float:
	return _attese[azione]


func _avvia_ricarica(azione: Azione) -> void:
	_attese[azione] = get(AZIONI_A_DURATA[azione]["ricarica"])


func distanza_bersaglio() -> float:
	return global_position.distance_to(bersaglio.global_position) if is_instance_valid(bersaglio) else INF


func _inizia_attacco() -> bool:
	azione_corrente = Azione.ATTACCA
	occupato = true
	_colpo_andato_a_segno = false
	_avvia_ricarica(Azione.ATTACCA)
	_guarda_bersaglio()
	attack_hitbox.position = OFFSET_HITBOX[last_dir]
	anim.play("attack_" + last_dir, velocita_animazione_attacco)
	Suoni.riproduci("nemico_attacco")
	return true


## SCHIVA: capriola indietro e di lato (a caso a destra o a sinistra).
func _inizia_schivata() -> bool:
	var dir := Vector2.DOWN
	if is_instance_valid(bersaglio):
		var via := (global_position - bersaglio.global_position).normalized()
		dir = via.rotated(deg_to_rad([-60.0, 60.0].pick_random()))  # indietro e di lato
	_direzione_schivata = dir
	last_dir = Direzioni.da_vettore(dir)
	azione_corrente = Azione.SCHIVA
	occupato = true
	_invulnerabile = true
	_avvia_ricarica(Azione.SCHIVA)
	if max_schivate_in_serie > 0:
		# limite alle schivate di fila: dopo la serie, pausa più lunga
		if _tempo_da_schivata > ricarica_schivata + finestra_serie_schivate:
			_schivate_in_serie = 0
		_schivate_in_serie += 1
		_tempo_da_schivata = 0.0
		if _schivate_in_serie >= max_schivate_in_serie:
			_attese[Azione.SCHIVA] = pausa_dopo_serie
			_schivate_in_serie = 0
	anim.play("roll_" + last_dir)
	return true


func _inizia_lancio(azione: Azione) -> bool:
	# Lancia (1 shuriken), Ventaglio (3 kunai) e Kunai esplosivo usano la stessa animazione;
	# i proiettili partono al frame 1 (vedi _on_frame_changed)
	azione_corrente = azione
	occupato = true
	_proiettile_lanciato = false
	_avvia_ricarica(azione)
	if azione == Azione.RAFFICA_KUNAI:
		_kunai_rimasti = kunai_per_raffica
	_guarda_bersaglio()
	# posa d'attacco senza katana: i proiettili partono dalla mano
	anim.play("throw_" + last_dir, velocita_animazione_raffica if azione == Azione.RAFFICA_KUNAI else 1.0)
	return true


## Fa partire i proiettili verso il punto in cui si trova ORA il giocatore
func _scaglia_proiettili() -> void:
	_proiettile_lanciato = true
	if not is_instance_valid(bersaglio):
		return
	Suoni.riproduci("lancio_leggero")
	var dir := (bersaglio.global_position - global_position).normalized()
	if azione_corrente == Azione.VENTAGLIO:
		for angolo in [-angolo_ventaglio, 0.0, angolo_ventaglio]:
			_crea_proiettile(SCENA_KUNAI, dir.rotated(deg_to_rad(angolo)), velocita_kunai, danno_kunai)
	elif azione_corrente == Azione.RAFFICA_KUNAI:
		_crea_proiettile(SCENA_KUNAI, dir, velocita_kunai, danno_kunai)   # uno per lancio
		_kunai_rimasti -= 1
	elif azione_corrente == Azione.KUNAI_ESPLOSIVO:
		var k := _crea_proiettile(SCENA_KUNAI_ESPLOSIVO, dir, velocita_kunai_esplosivo, danno_esplosione)
		k.tempo_esplosione = tempo_esplosione
	else:
		_crea_proiettile(SCENA_SHURIKEN, dir, velocita_shuriken, danno_shuriken)


func _crea_proiettile(scena: PackedScene, dir: Vector2, vel: float, danno: int) -> Node2D:
	# i proiettili del nemico colpiscono il giocatore
	return Lanciabili.scaglia(scena, self, "player", dir, 7.0, vel, danno)


## ASSALTO, in cinque fasi:
##  1. "arretra":      capriola all'indietro (invulnerabile), dura quanto l'animazione roll
##  2. "preparazione": fermo in idle, lo sprite trema a destra e sinistra per `durata_preparazione` s
##  3. "carica":       corsa in linea retta fino a `distanza_oltre` px dietro al giocatore;
##                     lo sprite resta fermo sul 2° frame dell'attacco, la hitbox è attiva
##                     e il nemico attraversa il giocatore
##  4. "fendente":     arrivato, l'animazione d'attacco riprende e va fino all'ultimo frame
##  5. "recupero":     breve pausa da fermo, poi l'azione termina
func _inizia_assalto() -> bool:
	if not is_instance_valid(bersaglio):
		return false
	azione_corrente = Azione.ASSALTO
	occupato = true
	_avvia_ricarica(Azione.ASSALTO)
	_colpo_andato_a_segno = false
	_fase_assalto = "arretra"
	_tempo_fase = 0.0
	_invulnerabile = true
	_direzione_schivata = (global_position - bersaglio.global_position).normalized()
	last_dir = Direzioni.da_vettore(_direzione_schivata)
	anim.play("roll_" + last_dir, velocita_animazione_arretramento)
	return true


func _inizia_preparazione() -> void:
	_fase_assalto = "preparazione"
	Suoni.riproduci("allarme_assalto")
	_tempo_fase = 0.0
	_invulnerabile = false
	_guarda_bersaglio()
	anim.play("idle_" + last_dir)


func _inizia_carica() -> void:
	_fase_assalto = "carica"
	Suoni.riproduci("assalto_carica")
	_tempo_fase = 0.0
	_spegni_effetti_rossi()
	var verso := bersaglio.global_position - global_position if is_instance_valid(bersaglio) else -_direzione_schivata
	_direzione_carica = verso.normalized()
	_arrivo_carica = global_position + verso + _direzione_carica * distanza_oltre
	last_dir = Direzioni.da_vettore(_direzione_carica)
	if is_instance_valid(bersaglio):
		add_collision_exception_with(bersaglio)  # durante la carica passa attraverso il giocatore
	attack_hitbox.position = OFFSET_HITBOX[last_dir]
	hitbox_shape.set_deferred("disabled", false)
	# 2° frame dell'attacco (indice 1), tenuto fermo per tutta la corsa
	anim.play("attack_" + last_dir)
	anim.set_frame_and_progress(1, 0.0)
	anim.pause()


func _inizia_fendente() -> void:
	_fase_assalto = "fendente"
	_tempo_fase = 0.0
	_pulisci_assalto()
	anim.play()   # riprende l'animazione d'attacco dal 2° frame fino all'ultimo


func _inizia_recupero() -> void:
	_fase_assalto = "recupero"
	_tempo_fase = 0.0
	anim.play("idle_" + last_dir)


## Riporta il nemico allo stato normale (fine dell'assalto o interruzione)
func _pulisci_assalto() -> void:
	hitbox_shape.set_deferred("disabled", true)
	_spegni_effetti_rossi()
	_invulnerabile = false
	if is_instance_valid(bersaglio):
		remove_collision_exception_with(bersaglio)


# =====================================================================
#  REAZIONI: colpito e morte
# =====================================================================

## da_posizione non serve al nemico, ma c'è per poter essere colpito da tutto
## (armi, proiettili, esplosioni) con la stessa chiamata usata per il giocatore
func take_damage(amount: int, _da_posizione: Vector2 = Vector2.INF) -> void:
	if is_dead or _invulnerabile:
		return
	current_health = clamp(current_health - amount, 0, max_health)
	health_bar.value = current_health
	_tempo_da_colpo = 0.0
	if current_health <= 0:
		Suoni.riproduci("nemico_morto")
		_muori()
		return
	Suoni.riproduci("nemico_colpito")
	if _parato:
		return   # stordito dalla parata: incassa i colpi senza uscire dallo stordimento
	if attacchi_rossi_inarrestabili and azione_corrente in ATTACCHI_ROSSI:
		_lampeggia()   # assalto e vortice incassano il colpo senza fermarsi
		return
	if azione_corrente == Azione.VORTICE and _fase_vortice == "rotazione":
		return   # mentre gira incassa i colpi senza fermarsi: va parato o schivato
	if _resiste_al_colpo():
		return
	# il colpo interrompe qualsiasi azione, anche un attacco già iniziato
	hitbox_shape.set_deferred("disabled", true)
	_interrompi_attacco_rosso()
	if azione_corrente in AZIONI_A_DURATA:
		azione_interrotta.emit(azione_corrente)
		azione_terminata.emit(azione_corrente)
	_scatti_catena.clear()
	azione_corrente = Azione.ATTENDI
	stordito = true
	occupato = true
	if is_instance_valid(bersaglio):
		_contraccolpo = (global_position - bersaglio.global_position).normalized() * forza_contraccolpo
	anim.play("hit_" + last_dir)


## Resistenza ai colpi: troppi colpi in poco tempo → smette di barcollare e per un attimo
## incassa senza interrompersi, così può rispondere. Il lampo bianco lo segnala.
func _resiste_al_colpo() -> bool:
	if colpi_per_resistenza <= 0:
		return false
	if _resistenza > 0.0:
		_lampeggia()
		return true
	_colpi_recenti = _colpi_recenti.filter(func(t): return t <= finestra_colpi)
	_colpi_recenti.append(0.0)
	if _colpi_recenti.size() < colpi_per_resistenza:
		return false
	_colpi_recenti.clear()
	_resistenza = durata_resistenza
	_lampeggia()
	if stordito and not _parato:   # esce subito dal barcollamento del colpo precedente
		stordito = false
		occupato = false
		_contraccolpo = Vector2.ZERO
		azione_corrente = Azione.INSEGUI if sempre_addosso else Azione.ATTENDI
		anim.play("idle_" + last_dir)
	return true


func _muori() -> void:
	if azione_corrente == Azione.VORTICE:
		_pulisci_vortice()
	is_dead = true
	occupato = true
	velocity = Vector2.ZERO
	hitbox_shape.set_deferred("disabled", true)
	$CollisionShape2D.set_deferred("disabled", true)
	health_bar.visible = false
	indicatore.visible = false
	bagliore.visible = false
	anim.modulate = Color.WHITE
	_parato = false
	var bt := get_node_or_null("BTPlayer")  # se c'è un Behavior Tree, lo fermiamo
	if bt:
		bt.set("active", false)
	anim.play("dead")
	dissolvi(self)
	morto.emit()


## Dopo la morte il corpo resta a terra per `attesa` secondi, poi svanisce.
## Il nodo non viene eliminato (lo leggono ancora livello e registratore): diventa solo invisibile.
static func dissolvi(corpo: CanvasItem, attesa := 0.8, durata := 0.7) -> void:
	var t := corpo.create_tween()
	t.tween_interval(attesa)
	t.tween_property(corpo, "modulate:a", 0.0, durata)
	t.tween_callback(corpo.hide)


# =====================================================================
#  PERCEZIONE: scrive nel blackboard quello che il nemico "vede"
# =====================================================================

func _aggiorna_percezione() -> void:
	if bt_player == null:
		return
	var bb: Blackboard = bt_player.blackboard
	bb.set_var(&"dist_giocatore", distanza_bersaglio())
	bb.set_var(&"hp_self", float(current_health) / max_health)
	bb.set_var(&"tempo_da_colpo", _tempo_da_colpo)
	bb.set_var(&"giocatore_attacca", is_instance_valid(bersaglio) and bersaglio.get("in_attacco") == true)
	bb.set_var(&"lancio_in_arrivo", lancio_in_arrivo())
	for azione in AZIONI_A_DURATA:
		bb.set_var(AZIONI_A_DURATA[azione]["puo"], puo(azione))


## Un valore della percezione, come lo vede il Behavior Tree (lo usano anche le tattiche
## dell'addestramento e il registratore, così tutti vedono la stessa cosa)
func percepito(nome: StringName, predefinito: Variant = null) -> Variant:
	return bt_player.blackboard.get_var(nome, predefinito) if bt_player else predefinito


## true se un lanciabile del giocatore è vicino e vola verso il nemico
func lancio_in_arrivo() -> bool:
	for lanciabile in get_tree().get_nodes_in_group(Lanciabili.GRUPPO):
		if lanciabile.get("gruppo_bersaglio") != "enemies":
			continue
		var verso: Vector2 = global_position - lanciabile.global_position
		if verso.length() < RAGGIO_LANCI and verso.normalized().dot(lanciabile.direzione) > 0.8:
			return true
	return false


# =====================================================================
#  CICLO DI GIOCO
# =====================================================================

func _physics_process(delta: float) -> void:
	for azione in _attese:
		_attese[azione] = maxf(0.0, _attese[azione] - delta)
	_tempo_da_schivata += delta
	_tempo_da_colpo = minf(_tempo_da_colpo + delta, 99.0)
	_resistenza = maxf(0.0, _resistenza - delta)
	for i in _colpi_recenti.size():
		_colpi_recenti[i] += delta
	if not is_instance_valid(bersaglio):
		bersaglio = get_tree().get_first_node_in_group("player") as Node2D
	_aggiorna_percezione()
	if is_dead:
		_aggiorna_debug()
		return

	var verso := Vector2.ZERO
	if is_instance_valid(bersaglio):
		verso = bersaglio.global_position - global_position

	if _parato:
		_tempo_parato -= delta
		if _tempo_parato <= 0.0:
			_parato = false
			stordito = false
			occupato = false
			if sempre_addosso:
				azione_corrente = Azione.INSEGUI
			anim.play("idle_" + last_dir)
	if stordito:
		velocity = _contraccolpo
		_contraccolpo = _contraccolpo.move_toward(Vector2.ZERO, 200.0 * delta)
	else:
		match azione_corrente:
			Azione.ATTACCA:   # come il giocatore: si può camminare mentre si colpisce
				velocity = verso.normalized() * velocita_inseguimento * movimento_in_attacco if verso.length() > distanza_minima else Vector2.ZERO
			Azione.ATTENDI, Azione.LANCIA, Azione.VENTAGLIO, Azione.KUNAI_ESPLOSIVO, Azione.RAFFICA_KUNAI:
				velocity = Vector2.ZERO
			Azione.INSEGUI:
				velocity = verso.normalized() * velocita_inseguimento if verso.length() > distanza_minima else Vector2.ZERO
			Azione.INDIETREGGIA:
				velocity = -verso.normalized() * velocita_indietreggio
			Azione.AGGIRA:
				velocity = verso.normalized().orthogonal() * _verso_aggiramento * velocita_aggiramento
			Azione.SCHIVA:
				velocity = _direzione_schivata * velocita_schivata
			Azione.ASSALTO:
				velocity = _aggiorna_assalto(delta)
			Azione.SCATTO, Azione.CATENA_SCATTI:
				var vicino := is_instance_valid(bersaglio) and verso.length() <= distanza_arresto_scatto
				velocity = Vector2.ZERO if vicino else _direzione_schivata * velocita_scatto
			Azione.VORTICE:
				velocity = _aggiorna_vortice(delta)
	move_and_slide()
	# la carica si ferma anche se il nemico sbatte contro un muro DAVANTI a sé.
	# Un muro alle spalle (dopo la capriola all'indietro) o di lato non conta:
	# prima bastava toccare un muro qualsiasi e la carica finiva al primo frame.
	if azione_corrente == Azione.ASSALTO and _fase_assalto == "carica":
		for i in get_slide_collision_count():
			if get_slide_collision(i).get_normal().dot(_direzione_carica) < -0.7:
				_inizia_fendente()
				break

	# Il nemico guarda sempre il bersaglio, tranne mentre attacca, schiva o è colpito
	if not occupato and verso != Vector2.ZERO:
		last_dir = Direzioni.da_vettore(verso)
	_aggiorna_animazione()
	_aggiorna_debug()


## Movimento dell'assalto a seconda della fase; gestisce anche i passaggi di fase a tempo
## (i passaggi legati alle animazioni sono in _on_animation_finished)
func _aggiorna_assalto(delta: float) -> Vector2:
	_tempo_fase += delta
	match _fase_assalto:
		"arretra":
			return _direzione_schivata * velocita_arretramento
		"preparazione":
			_aggiorna_preparazione(durata_preparazione)
			if _tempo_fase >= durata_preparazione:
				_inizia_carica()
		"carica":
			var passo := velocita_assalto * delta
			if global_position.distance_to(_arrivo_carica) <= passo or _tempo_fase >= durata_max_carica:
				_inizia_fendente()
				return Vector2.ZERO
			return _direzione_carica * velocita_assalto
		"recupero":
			if _tempo_fase >= durata_recupero:
				_fase_assalto = ""
				_termina(Azione.ASSALTO)
	return Vector2.ZERO


func _aggiorna_animazione() -> void:
	if occupato:
		return  # attack_ / throw_ / roll_ / hit_ / dead sono già partite e finiscono da sole
	var nome := ("walk_" if velocity.length() > 1.0 else "idle_") + last_dir
	if anim.animation != nome:
		anim.play(nome)


func _on_frame_changed() -> void:
	if anim.animation.begins_with("throw_") and anim.frame == 1 and not _proiettile_lanciato:
		_scaglia_proiettili()
	if anim.animation.begins_with("attack_") and azione_corrente == Azione.ATTACCA:
		var attivo := anim.frame in FRAME_ATTIVI_ATTACCO and not _colpo_andato_a_segno
		hitbox_shape.set_deferred("disabled", not attivo)


func _on_animation_finished() -> void:
	var nome := String(anim.animation)
	if nome.begins_with("attack_") and azione_corrente == Azione.VORTICE:
		return   # il vortice imposta i frame a mano: niente da fare a fine animazione
	if nome.begins_with("attack_"):
		hitbox_shape.set_deferred("disabled", true)
		if azione_corrente == Azione.ASSALTO:
			_inizia_recupero()       # fine del fendente dell'assalto
		else:
			_termina(Azione.ATTACCA)
	elif nome.begins_with("throw_"):
		if azione_corrente == Azione.RAFFICA_KUNAI and _kunai_rimasti > 0:
			# raffica: un altro lancio, sempre verso il giocatore
			_proiettile_lanciato = false
			_guarda_bersaglio()
			anim.play("throw_" + last_dir, velocita_animazione_raffica)
			anim.frame = 0
		else:
			_termina(azione_corrente)   # LANCIA, VENTAGLIO, KUNAI_ESPLOSIVO o RAFFICA_KUNAI
	elif nome.begins_with("roll_"):
		if azione_corrente == Azione.ASSALTO:
			_inizia_preparazione()    # fine della capriola: si prepara a lanciarsi
		elif azione_corrente == Azione.CATENA_SCATTI:
			_fine_scatto_catena()
		else:
			_invulnerabile = false
			_termina(azione_corrente)   # SCHIVA o SCATTO
	elif nome.begins_with("hit_"):
		stordito = false
		occupato = false
		_contraccolpo = Vector2.ZERO
		azione_corrente = Azione.INSEGUI if sempre_addosso else Azione.ATTENDI


func _termina(azione: Azione) -> void:
	occupato = false
	azione_corrente = Azione.INSEGUI if sempre_addosso else Azione.ATTENDI
	azione_terminata.emit(azione)


## L'assalto parato: niente danno, il nemico resta stordito con lo sprite "colpito"
func _stordisci_per_parata() -> void:
	_colpo_andato_a_segno = true
	_interrompi_attacco_rosso()
	azione_interrotta.emit(azione_corrente)
	azione_terminata.emit(azione_corrente)
	azione_corrente = Azione.ATTENDI
	stordito = true
	occupato = true
	_parato = true
	_etichetta_stordito = "PARATO"
	_tempo_parato = durata_stordimento_parata
	_contraccolpo = -_direzione_carica * forza_contraccolpo   # rimbalza indietro
	anim.play("hit_" + last_dir)
	anim.pause()   # resta fermo sullo sprite "colpito"


## Stordimento da tribolo o bomba: interrompe QUALSIASI azione (anche assalto e vortice)
## e lascia il nemico fermo sullo sprite "colpito" per `durata` secondi.
## Con durata <= 0 non fa nulla (regola spenta). Non ha effetto durante una capriola.
func stordisci(durata: float, da_posizione: Vector2 = Vector2.INF) -> void:
	if durata <= 0.0 or is_dead or _invulnerabile:
		return
	hitbox_shape.set_deferred("disabled", true)
	_interrompi_attacco_rosso()
	_scatti_catena.clear()
	if azione_corrente in AZIONI_A_DURATA:
		azione_interrotta.emit(azione_corrente)
		azione_terminata.emit(azione_corrente)
	azione_corrente = Azione.ATTENDI
	stordito = true
	occupato = true
	_tempo_parato = maxf(durata, _tempo_parato) if _parato else durata
	_parato = true
	_etichetta_stordito = "STORDITO"
	anim.modulate = Color.WHITE
	if da_posizione != Vector2.INF:
		_contraccolpo = (global_position - da_posizione).normalized() * forza_contraccolpo
	anim.play("hit_" + last_dir)
	anim.pause()


## Lampo bianco: il colpo è andato a segno ma il nemico non si ferma
func _lampeggia() -> void:
	anim.modulate = Color(1.6, 1.6, 1.6)
	get_tree().create_timer(0.06, false).timeout.connect(func(): if not _parato and not is_dead: anim.modulate = Color.WHITE)


func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if azione_corrente in ATTACCHI_ROSSI and body.has_method("prova_parata") and body.prova_parata():
		_stordisci_per_parata()
		return
	if azione_corrente == Azione.VORTICE:
		# multi-colpo: un colpo per giro, al massimo colpi_vortice; la hitbox resta accesa
		if body.is_in_group("player") and body.has_method("take_damage") and not _colpo_andato_a_segno and _colpi_messi < colpi_vortice:
			_colpo_andato_a_segno = true
			_colpi_messi += 1
			body.take_damage(danno_vortice, global_position)
		return
	if body.is_in_group("player") and body.has_method("take_damage") and not _colpo_andato_a_segno:
		_colpo_andato_a_segno = true  # un solo colpo per attacco
		body.take_damage(danno_assalto if azione_corrente == Azione.ASSALTO else danno_attacco, global_position)
		hitbox_shape.set_deferred("disabled", true)


## Gira il nemico verso il giocatore (se c'è)
func _guarda_bersaglio() -> void:
	if is_instance_valid(bersaglio):
		last_dir = Direzioni.da_vettore(bersaglio.global_position - global_position)


# =====================================================================
#  DEBUG: tasti 1-9 e 0, etichetta sopra la testa
# =====================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not controllo_manuale or is_dead:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: esegui(Azione.ATTENDI)
			KEY_2: esegui(Azione.INSEGUI)
			KEY_3: esegui(Azione.INDIETREGGIA)
			KEY_4: esegui(Azione.AGGIRA)
			KEY_5: esegui(Azione.ATTACCA)
			KEY_6: esegui(Azione.SCHIVA)
			KEY_7: esegui(Azione.LANCIA)
			KEY_8: esegui(Azione.VENTAGLIO)
			KEY_9: esegui(Azione.ASSALTO)
			KEY_0: esegui(Azione.KUNAI_ESPLOSIVO)


func _aggiorna_debug() -> void:
	debug_label.visible = mostra_debug
	if not mostra_debug:
		return
	var stato: String = "MORTO" if is_dead else (_etichetta_stordito if _parato else ("COLPITO" if stordito else Azione.keys()[azione_corrente]))
	debug_label.text = "%s\nHP %d | dist %d" % [stato, current_health, int(distanza_bersaglio()) if is_instance_valid(bersaglio) else -1]


# =====================================================================
#  ATTACCHI ROSSI: parti comuni ad assalto e vortice
# =====================================================================

## Preparazione: guarda sempre il giocatore e mostra gli effetti di avviso
func _aggiorna_preparazione(durata: float) -> void:
	var dir_precedente := last_dir
	_guarda_bersaglio()
	if last_dir != dir_precedente:
		anim.play("idle_" + last_dir)
	_effetti_attacco_rosso(durata)


## Ferma l'attacco rosso in corso (se c'è): colpo subito, parata o stordimento
func _interrompi_attacco_rosso() -> void:
	if azione_corrente == Azione.VORTICE:
		_pulisci_vortice()
	elif azione_corrente == Azione.ASSALTO:
		_pulisci_assalto()
		_fase_assalto = ""


## Fine della preparazione o interruzione: via tremolio, lampeggio, "!" e bagliore
func _spegni_effetti_rossi() -> void:
	anim.offset = Vector2.ZERO
	anim.modulate = Color.WHITE
	indicatore.visible = false
	bagliore.visible = false


## Effetti della preparazione di un ATTACCO ROSSO (assalto e vortice): lo sprite trema,
## "!" sopra la testa, sprite che lampeggia di rosso e bagliore rosso che pulsa e cresce
func _effetti_attacco_rosso(durata: float) -> void:
	var lato := 1.0 if int(_tempo_fase / 0.04) % 2 == 0 else -1.0
	anim.offset = Vector2(lato * ampiezza_tremolio, 0)
	var acceso := int(_tempo_fase / 0.08) % 2 == 0
	indicatore.visible = true
	anim.modulate = Color(1.0, 0.35, 0.35) if acceso else Color.WHITE
	bagliore.visible = true
	var p := clampf(_tempo_fase / durata, 0.0, 1.0)
	bagliore.scale = Vector2.ONE * lerpf(0.35, 0.7, p)
	bagliore.modulate.a = 0.55 + 0.35 * sin(_tempo_fase * 30.0)


# =====================================================================
#  SCATTO: capriola VERSO il giocatore per chiudere la distanza
# =====================================================================

func _inizia_scatto() -> bool:
	if not is_instance_valid(bersaglio):
		return false
	var dir := (bersaglio.global_position - global_position).normalized()
	_direzione_schivata = dir.rotated(deg_to_rad(randf_range(-15.0, 15.0)))  # quasi dritto verso di lui
	last_dir = Direzioni.da_vettore(_direzione_schivata)
	azione_corrente = Azione.SCATTO
	occupato = true
	_invulnerabile = true          # come la schivata: durante la capriola non si può colpire
	_avvia_ricarica(Azione.SCATTO)
	Suoni.riproduci("schivata")
	anim.play("roll_" + last_dir, velocita_animazione_scatto)
	return true


# =====================================================================
#  VORTICE (attacco rosso): l'attacco caricato del giocatore, più rapido e più lungo
#   1. preparazione: fermo, tremolio + indicatore rosso (durata_preparazione_vortice)
#   2. rotazione: gira su sé stesso (attack_<dir>, 3° frame) e avanza verso il giocatore,
#      inseguendolo; un colpo per giro (al massimo colpi_vortice). Non si interrompe
#      colpendolo: va SCHIVATO o PARATO (parata = stordimento come per l'assalto)
#   3. recupero: fermo e scoperto (durata_recupero_vortice)
# =====================================================================

func _inizia_vortice() -> bool:
	if not is_instance_valid(bersaglio):
		return false
	azione_corrente = Azione.VORTICE
	occupato = true
	_avvia_ricarica(Azione.VORTICE)
	_fase_vortice = "preparazione"
	_tempo_fase = 0.0
	last_dir = Direzioni.da_vettore(bersaglio.global_position - global_position)
	anim.play("idle_" + last_dir)
	Suoni.riproduci("allarme_assalto")
	return true


func _aggiorna_vortice(delta: float) -> Vector2:
	_tempo_fase += delta
	match _fase_vortice:
		"preparazione":
			_aggiorna_preparazione(durata_preparazione_vortice)
			if _tempo_fase >= durata_preparazione_vortice:
				_inizia_rotazione()
		"rotazione":
			if is_instance_valid(bersaglio):   # insegue il giocatore mentre gira
				var voluto := (bersaglio.global_position - global_position).normalized()
				var angolo := clampf(_direzione_carica.angle_to(voluto), -deg_to_rad(sterzata_vortice) * delta, deg_to_rad(sterzata_vortice) * delta)
				_direzione_carica = _direzione_carica.rotated(angolo)
			var quarto := int(_tempo_fase / intervallo_rotazione)
			var dir: String = Direzioni.GIRO[quarto % 4]
			if anim.animation != "attack_" + dir:
				anim.play("attack_" + dir)
				anim.set_frame_and_progress(2, 0.0)
				anim.pause()
			var giro := quarto / 4
			if giro != _giro_vortice:          # nuovo giro: può colpire di nuovo
				_giro_vortice = giro
				_colpo_andato_a_segno = false
				for corpo in attack_hitbox.get_overlapping_bodies():
					_on_attack_hitbox_body_entered(corpo)
				if giro > 0 and giro % 2 == 0:
					Suoni.riproduci("rotazione")
			if _tempo_fase >= durata_vortice:
				_inizia_recupero_vortice()
				return Vector2.ZERO
			return _direzione_carica * velocita_vortice
		"recupero":
			if _tempo_fase >= durata_recupero_vortice:
				_fase_vortice = ""
				_termina(Azione.VORTICE)
	return Vector2.ZERO


func _inizia_rotazione() -> void:
	_fase_vortice = "rotazione"
	_tempo_fase = 0.0
	_giro_vortice = -1
	_colpi_messi = 0
	_spegni_effetti_rossi()
	_direzione_carica = (bersaglio.global_position - global_position).normalized() if is_instance_valid(bersaglio) else Vector2.DOWN
	if is_instance_valid(bersaglio):
		add_collision_exception_with(bersaglio)   # gira attraverso il giocatore
	var cerchio := CircleShape2D.new()
	cerchio.radius = raggio_vortice
	hitbox_shape.shape = cerchio
	attack_hitbox.position = Vector2(0, 2)
	hitbox_shape.set_deferred("disabled", false)
	Suoni.riproduci("rotazione")


func _inizia_recupero_vortice() -> void:
	_pulisci_vortice()
	_fase_vortice = "recupero"
	_tempo_fase = 0.0
	anim.play("idle_" + last_dir)


## Rimette a posto hitbox, effetti e collisioni dopo il vortice (finito, interrotto o parato)
func _pulisci_vortice() -> void:
	hitbox_shape.set_deferred("disabled", true)
	hitbox_shape.set_deferred("shape", _forma_attacco)
	_spegni_effetti_rossi()
	_fase_vortice = ""
	if is_instance_valid(bersaglio):
		remove_collision_exception_with(bersaglio)


# =====================================================================
#  CATENA DI SCATTI: 2-3 capriole consecutive con cambi di direzione
#  (uno degli SCHEMI_CATENA), l'ultima dritta sul giocatore; se alla fine è
#  abbastanza vicino attacca subito con la katana. Invulnerabile per tutta la catena.
# =====================================================================

func _inizia_catena_scatti() -> bool:
	if not is_instance_valid(bersaglio):
		return false
	var lato: float = [-1.0, 1.0].pick_random()
	_scatti_catena = []
	for angolo in SCHEMI_CATENA.pick_random():
		_scatti_catena.append(angolo * lato)
	azione_corrente = Azione.CATENA_SCATTI
	occupato = true
	_invulnerabile = true
	_avvia_ricarica(Azione.CATENA_SCATTI)
	_prossimo_scatto_catena()
	return true


## Prossima capriola della catena: la direzione si calcola ADESSO, rispetto a dove si trova il giocatore
func _prossimo_scatto_catena() -> void:
	var angolo: float = _scatti_catena.pop_front()
	var verso_giocatore := (bersaglio.global_position - global_position).normalized() if is_instance_valid(bersaglio) else Vector2.DOWN
	_direzione_schivata = verso_giocatore.rotated(deg_to_rad(angolo))
	last_dir = Direzioni.da_vettore(_direzione_schivata)
	Suoni.riproduci("schivata")
	anim.play("roll_" + last_dir, velocita_animazione_scatto)
	anim.set_frame_and_progress(0, 0.0)   # riparte da capo anche se la direzione è la stessa


func _fine_scatto_catena() -> void:
	if not _scatti_catena.is_empty():
		_prossimo_scatto_catena()
		return
	_invulnerabile = false
	_termina(Azione.CATENA_SCATTI)
	if attacco_dopo_catena and distanza_bersaglio() <= distanza_attacco_catena:
		_inizia_attacco()   # fendente subito dopo l'ultima capriola
