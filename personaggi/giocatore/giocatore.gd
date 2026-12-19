extends CharacterBody2D
class_name Giocatore
## Giocatore: ninja nero (NinjaDark, Ninja Adventure, licenza CC0).
## Comandi (tastiera / controller PS5 / Xbox; schermata in ui/comandi/schema_comandi.gd):
## frecce / levetta sinistra = muovi,
## D / Quadrato / X = attacco con l'arma, S / Triangolo / Y = attacco caricato (scatto in avanti),
## E / L1 / LB = lancio leggero (anche camminando),
## A / L2 / LT = lancio pesante (da fermo),
## Spazio / R2 / RT = schivata (capriola), Q / R1 / RB = parata (para l'assalto dei nemici),
## F / croce direzionale giù = pozione (cura il 50% della vita, subito e senza animazione).
## Invio / Croce / A = conferma nei menu e interagisci (es. letto); Esc / Cerchio / B = indietro nei menu.
## Arma e oggetto da lancio si scelgono nel menu in game e stanno nell'Inventario
## (autoload): da lì il giocatore legge danno e velocità dell'arma in uso.
##
## Organizzazione analoga al nemico del progetto di prova:
##  - movimento libero (fermo / cammina), sempre interrompibile
##  - azioni A DURATA (attacco, lancio, schivata): finché durano il giocatore
##    è "occupato" e non accetta altri comandi. Durante l'attacco però si può
##    camminare; il lancio pesante invece è da fermo.
##  - REAZIONI: colpito (breve stordimento) e morte

signal vita_cambiata(vita: int, vita_max: int)
signal morto
signal danno_subito(quantita: int)   ## per la UI (numero del danno sopra il giocatore)
signal azione_iniziata(comando: String)   ## un'azione è partita davvero (nomi come in COMANDI)
signal pozioni_cambiate(rimaste: int)

const SCENA_SHURIKEN := preload("res://oggetti/proiettili/shuriken.tscn")
const SCENA_KUNAI := preload("res://oggetti/proiettili/kunai.tscn")
const SCENA_KUNAI_ESPLOSIVO := preload("res://oggetti/proiettili/kunai_esplosivo.tscn")
const SCENA_BOMBA := preload("res://oggetti/proiettili/bomba.tscn")
const SCENA_DINAMITE := preload("res://oggetti/proiettili/dinamite.tscn")
const SCENA_BOMBA_TRIBOLI := preload("res://oggetti/proiettili/bomba_triboli.tscn")

@export_group("Movimento")
@export var velocita := 80.0

@export_group("Reattività dei comandi")
@export var memoria_comandi := 0.25             ## un tasto premuto mentre si è occupati resta valido per questi secondi
@export var annulla_recuperi := true            ## true: la parte finale di schivata, attacco e lancio leggero si può saltare

@export_group("Attacco caricato")
@export var durata_carica := 0.35               ## secondi in cui lo sprite trema prima dello scatto
@export var durata_scatto := 0.6                ## secondi dello scatto in avanti (totale ≈ 1 s)
@export var velocita_scatto := 150.0
@export var intervallo_rotazione := 0.043       ## katana / ascia: ogni quanto cambia direzione la rotazione (≈ 3,5 giri)
@export var intervallo_frame_scatto := 0.06     ## lancia: ogni quanto si alternano i frame 2 e 3
@export var moltiplicatore_danno_caricato := 1.5   ## per ogni colpo
@export var colpi_rotazione := 3                ## katana / ascia: un colpo per giro, al massimo questi giri

@export_group("Schivata")
@export var velocita_schivata := 280.0
@export var velocita_animazione_schivata := 1.35  ## 1 = velocità originale della capriola

@export_group("Parata")
@export var finestra_parata := 0.3              ## secondi in cui la parata è attiva dopo aver premuto il tasto
@export var ricarica_parata := 0.6              ## secondi minimi tra due parate (evita di premere a caso)
@export var colore_parata := Color(1.7, 1.7, 1.7)  ## lo sprite diventa più chiaro (bianco) durante la parata
@export var ricarica_schivata := 0.5            ## secondi minimi tra due schivate

@export_group("Lancio")
@export var ricarica_lancio := 0.35             ## secondi minimi tra due lanci
@export var velocita_animazione_leggero := 1.0  ## lancio leggero: si fa camminando
@export var velocita_animazione_pesante := 0.8  ## lancio pesante: da fermo, un po' più lento
@export var angolo_ventaglio := 30.0            ## gradi tra il kunai centrale e quelli laterali
@export var velocita_shuriken := 200.0
@export var danno_shuriken := 8
@export var velocita_kunai := 220.0
@export var danno_kunai := 6
@export var velocita_kunai_esplosivo := 200.0
@export var danno_esplosione := 15
@export var tempo_esplosione := 1.0             ## secondi dalla pressione del tasto all'esplosione (in volo)

@export_group("Raffica di shuriken")
@export var ondate_raffica := 3                 ## quante ondate di shuriken
@export var shuriken_per_ondata := 3            ## shuriken a ventaglio in ogni ondata
@export var angolo_raffica := 20.0              ## gradi tra uno shuriken e l'altro
@export var velocita_animazione_raffica := 1.6  ## velocità dell'animazione di ogni ondata

@export_group("Bombe")
@export var distanza_lancio := 80.0             ## dove atterrano bomba e dinamite (se non c'è un muro prima)
@export var danno_bomba := 20
@export var raggio_bomba := 28.0
@export var danno_dinamite := 35
@export var raggio_dinamite := 58.0             ## esplosione più ampia della bomba
@export var miccia_dinamite := 1.5              ## secondi tra l'atterraggio e l'esplosione

@export_group("Bomba di triboli")
@export var numero_triboli := 5
@export var danno_tribolo := 6                  ## danno al nemico che ci mette piede

@export_group("Vita")
@export var vita_max := 100
@export var pozioni := 8                        ## pozioni di cura in tutto: non si ricaricano
@export var cura_pozione := 0.5                 ## frazione della vita massima curata da una pozione
var _pozioni_iniziali := 8                      ## per il letto: quante pozioni ripristinare
@export var forza_contraccolpo := 120.0

## Hitbox di ogni arma (in pixel) e velocità di movimento durante l'attacco
## (moltiplica `velocita`). Danno e velocità dell'attacco invece stanno nell'Inventario.
##   katana, ascia: ARCO che segue il fendente dell'animazione, dall'alto verso il basso:
##                  nel frame 1 è attiva la parte alta dell'arco, nel frame 2 quella bassa.
##                  L'ascia ha un raggio più ampio della katana.
##   lancia:        rettangolo lungo e stretto davanti al giocatore (portata elevata)
const HITBOX_ARMI := {
	"katana": {"forma": "arco", "raggio": 20.0, "movimento": 1.0},
	"ascia": {"forma": "arco", "raggio": 26.0, "movimento": 1.0, "carica_extra": 0.07},   # carica dell'attacco caricato un po' più lunga
	"lancia": {"forma": "rettangolo", "lunghezza": 23.0, "larghezza": 6.0, "movimento": 1.0, "frame_attivi": [1, 2],
		"offset": {"down": Vector2(-2, 17.5), "up": Vector2(0, -15.5), "left": Vector2(-17.5, 4), "right": Vector2(17.5, 4)}},
}
## Archi del fendente: [angolo iniziale, angolo finale] in gradi rispetto alla direzione
## d'attacco. Frame 1 = parte alta del fendente, frame 2 = parte bassa.
const SPICCHI_FENDENTE := [[95.0, 10.0], [25.0, -45.0]]
## Da che lato parte il fendente negli sprite (verso destra lo sprite è specchiato)
const VERSO_FENDENTE := {"down": 1.0, "up": 1.0, "left": 1.0, "right": -1.0}
const CENTRO_ARCO := Vector2(0, 2)     ## centro dell'arco: più o meno il centro del corpo
const POSIZIONE_OGGETTO_ALZATO := Vector2(4, -14)   ## dove sta l'oggetto alzato sopra la testa

var vita: int
var direzione := "down"        ## ultima direzione verso cui guarda (per le animazioni)
var mira := Vector2.DOWN       ## ultima direzione di movimento, anche diagonale (per i lanci)
var occupato := false          ## true durante attacco, lancio, schivata, stordimento e morte
var in_schivata := false       ## durante la capriola è invulnerabile
var stordito := false
var in_parata := false         ## finestra di parata attiva: l'assalto di un nemico viene parato
var _tempo_parata := 0.0
var _attesa_parata := 0.0
var is_dead := false
var in_lancio_leggero := false ## lancio leggero in corso: si può camminare, ma non fare altre azioni
var in_cerimonia := false      ## fine livello (raccoglie e alza la bandierina): fermo e non colpibile

var _comando := ""             ## ultimo comando premuto, in attesa di poter partire ("" = nessuno)
var _tempo_comando := 0.0      ## secondi per cui resta ancora valido
var _arma := "katana"          ## arma usata nell'attacco in corso
var _direzione_schivata := Vector2.ZERO
var _attesa_schivata := 0.0
var _attesa_lancio := 0.0
var _oggetto_in_lancio := ""   ## id dell'oggetto che parte al frame 1 dell'animazione di lancio
var _tipo_in_lancio := ""     ## Inventario.LEGGERO o Inventario.PESANTE
var _ondate_rimaste := 0       ## raffica di shuriken: ondate ancora da lanciare
var _tempo_pressione := 0      ## ms in cui è stato premuto il tasto di lancio
var in_attacco := false        ## attacco in corso: ci si può muovere, la direzione resta quella dell'attacco
var _dir_attacco := "down"     ## direzione dell'attacco in corso (non cambia se intanto ci si muove)
var _fase_caricato := ""       ## attacco caricato: "" (nessuno), "carica" (trema) o "scatto"
var _tempo_caricato := 0.0
var _colpo_caricato := -1      ## numero del giro / affondo in corso (ognuno può colpire una volta)
var _layer_corpo := 1          ## layer di collisione del corpo, spento durante la schivata
var _contraccolpo := Vector2.ZERO
var _nemici_colpiti: Array[Node] = []   ## ogni nemico viene colpito una sola volta per colpo

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $HitboxArma
@onready var hitbox_shape: CollisionShape2D = $HitboxArma/CollisionShape2D


func _ready() -> void:
	add_to_group("player")
	vita = vita_max
	_pozioni_iniziali = pozioni
	_layer_corpo = collision_layer
	hitbox_shape.disabled = true
	anim.animation_finished.connect(_on_animation_finished)
	anim.frame_changed.connect(_on_frame_changed)
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	anim.play("idle_down")


# =====================================================================
#  CICLO DI GIOCO
# =====================================================================

func _physics_process(delta: float) -> void:
	_attesa_schivata = maxf(0.0, _attesa_schivata - delta)
	_attesa_lancio = maxf(0.0, _attesa_lancio - delta)
	_attesa_parata = maxf(0.0, _attesa_parata - delta)
	if is_dead:
		return
	if in_cerimonia:
		_comando = ""
		velocity = Vector2.ZERO
		return   # le animazioni della cerimonia partono da raccogli_oggetto() e alza_oggetto()
	# la pozione si usa in qualsiasi momento (anche mentre si attacca o si schiva)
	if Input.is_action_just_pressed("cura"):
		usa_pozione()

	var input := Input.get_vector("left", "right", "up", "down")
	_leggi_comando(delta)
	if annulla_recuperi and _comando != "" and _comando_pronto() and _in_recupero():
		_salta_recupero()

	if _fase_caricato != "":
		_aggiorna_attacco_caricato(delta)
	elif stordito:
		velocity = _contraccolpo
		_contraccolpo = _contraccolpo.move_toward(Vector2.ZERO, 500.0 * delta)
	elif in_parata:
		velocity = Vector2.ZERO
		_aggiorna_parata(delta)
	elif in_schivata:
		velocity = _direzione_schivata * velocita_schivata
	elif in_attacco:
		velocity = input * velocita * float(HITBOX_ARMI[_arma]["movimento"])   # si cammina attaccando
		if input != Vector2.ZERO:
			mira = input.normalized()
	elif occupato:
		velocity = Vector2.ZERO           # lancio pesante: da fermo
	else:
		velocity = input * velocita
		if input != Vector2.ZERO:
			direzione = Direzioni.da_vettore(input)
			mira = input.normalized()
		if not in_lancio_leggero:                 # durante il lancio leggero si cammina e basta
			_esegui_comando(input)

	move_and_slide()
	_aggiorna_animazione()


# =====================================================================
#  COMANDI: un tasto premuto mentre il giocatore è occupato non va perso.
#  Resta in memoria per `memoria_comandi` secondi e parte appena possibile;
#  conta solo l'ultimo tasto premuto. Inoltre la parte finale di alcune azioni
#  (quando il colpo o il lancio è già partito) si può saltare:
#    schivata (ultimo fotogramma)         → qualsiasi altra azione
#    attacco (ultimo fotogramma)          → schivata o parata
#    lancio leggero (dopo il lancio)      → attacchi, schivata o parata
# =====================================================================

const COMANDI := ["attack", "attacco_caricato", "lancia_leggero", "lancia_pesante", "parata", "schivata"]


func _leggi_comando(delta: float) -> void:
	_tempo_comando -= delta
	if _tempo_comando <= 0.0:
		_comando = ""
	for comando in COMANDI:
		if Input.is_action_just_pressed(comando):
			_comando = comando
			_tempo_comando = memoria_comandi
			return


## false se l'azione è ancora in ricarica: il comando aspetta
func _comando_pronto() -> bool:
	match _comando:
		"schivata": return _attesa_schivata <= 0.0
		"parata": return _attesa_parata <= 0.0
		"lancia_leggero", "lancia_pesante": return _attesa_lancio <= 0.0
	return true


func _esegui_comando(input: Vector2) -> void:
	if _comando == "" or not _comando_pronto():
		return
	var comando := _comando
	_comando = ""
	match comando:
		"attack": _inizia_attacco()
		"attacco_caricato": _inizia_attacco_caricato()
		"lancia_leggero": _inizia_lancio(Inventario.LEGGERO)
		"lancia_pesante": _inizia_lancio(Inventario.PESANTE)
		"parata": _inizia_parata()
		"schivata": _inizia_schivata(input)


## true se l'azione in corso è nella parte finale e il comando in attesa può saltarla
func _in_recupero() -> bool:
	if stordito:
		return false
	if in_schivata:
		return _comando != "schivata" and anim.frame >= 2
	if in_attacco:
		return _comando in ["schivata", "parata"] and anim.frame >= 3
	if in_lancio_leggero:
		return not _comando.begins_with("lancia") and _oggetto_in_lancio == "" and anim.frame >= 2
	return false


func _salta_recupero() -> void:
	if in_schivata:
		in_schivata = false
		collision_layer = _layer_corpo   # hitbox del corpo di nuovo attiva
	if in_attacco:
		in_attacco = false
		hitbox_shape.set_deferred("disabled", true)
	in_lancio_leggero = false
	occupato = false


func _aggiorna_animazione() -> void:
	if occupato or in_lancio_leggero:
		return  # attack_ / throw_ / roll_ / hit_ / dead sono già partite e finiscono da sole
	var nome := ("walk_" if velocity.length() > 1.0 else "idle_") + direzione
	if anim.animation != nome:
		anim.play(nome)


# =====================================================================
#  ATTACCO CON L'ARMA EQUIPAGGIATA
# =====================================================================

func _inizia_attacco() -> void:
	var arma: Dictionary = Inventario.arma_equipaggiata()
	_arma = arma["id"]
	_dir_attacco = direzione
	occupato = true
	in_attacco = true
	azione_iniziata.emit("attack")
	_nemici_colpiti.clear()
	var dati: Dictionary = HITBOX_ARMI[_arma]
	if dati["forma"] == "rettangolo":
		_prepara_rettangolo(dati, direzione)
	anim.play("attack_%s_%s" % [_arma, direzione], arma["velocita_attacco"])
	Suoni.riproduci("attacco_" + _arma)


## Lancia: rettangolo lungo nella direzione dell'attacco
func _prepara_rettangolo(dati: Dictionary, dir: String) -> void:
	hitbox.position = dati["offset"][dir]
	var rettangolo := RectangleShape2D.new()
	var verticale := dir == "down" or dir == "up"
	rettangolo.size = Vector2(dati["larghezza"], dati["lunghezza"]) if verticale \
		else Vector2(dati["lunghezza"], dati["larghezza"])
	hitbox_shape.shape = rettangolo


## Katana e ascia: spicchio di cerchio (frame 1 = parte alta del fendente, frame 2 = parte bassa)
func _prepara_arco(dati: Dictionary, dir: String, spicchio: int) -> void:
	var base := rad_to_deg(Direzioni.in_vettore(dir).angle())
	var verso: float = VERSO_FENDENTE[dir]
	var da: float = base + verso * SPICCHI_FENDENTE[spicchio][0]
	var a: float = base + verso * SPICCHI_FENDENTE[spicchio][1]
	var punti := PackedVector2Array([Vector2.ZERO])
	for i in 9:
		var angolo := deg_to_rad(lerpf(da, a, i / 8.0))
		punti.append(Vector2.from_angle(angolo) * float(dati["raggio"]))
	var forma := ConvexPolygonShape2D.new()
	forma.points = punti
	hitbox.position = CENTRO_ARCO
	hitbox_shape.shape = forma


# =====================================================================
#  ATTACCO CARICATO (schizzo): non c'è un'animazione apposita, quindi si
#  usano i frame dell'attacco normale.
#   1. CARICA:  il giocatore è fermo e lo sprite trema (durata_carica)
#   2. SCATTO:  si lancia in avanti nella direzione in cui guarda (durata_scatto)
#        - katana / ascia: gira su sé stesso mostrando il frame 2 dell'attacco
#          in tutte le direzioni, in senso antiorario a partire da quella in cui
#          guarda (verso destra: destra, su, sinistra, giù, e ripete);
#          la hitbox è un cerchio tutto intorno al giocatore
#        - lancia: alterna i frame 2 e 3 dell'attacco nella sua direzione;
#          la hitbox è il solito rettangolo lungo davanti
#  È MULTI-COLPO: katana / ascia colpiscono una volta per ogni giro (al massimo
#  `colpi_rotazione` giri), la lancia una volta per ogni affondo (frame 2 → 3).
#  Ogni colpo fa il danno dell'arma moltiplicato.
# =====================================================================

func _inizia_attacco_caricato() -> void:
	Suoni.riproduci("carica")
	_arma = Inventario.arma_equipaggiata()["id"]
	_dir_attacco = direzione
	occupato = true
	_fase_caricato = "carica"
	azione_iniziata.emit("attacco_caricato")
	_tempo_caricato = 0.0
	_nemici_colpiti.clear()
	anim.play("idle_" + direzione)
	anim.pause()


func _aggiorna_attacco_caricato(delta: float) -> void:
	_tempo_caricato += delta
	if _fase_caricato == "carica":
		velocity = Vector2.ZERO
		anim.offset.x = 1.0 if int(_tempo_caricato / 0.04) % 2 == 0 else -1.0   # tremolio
		if _tempo_caricato >= durata_carica + float(HITBOX_ARMI[_arma].get("carica_extra", 0.0)):
			_inizia_scatto()
		return
	# scatto
	if _tempo_caricato >= durata_scatto:
		_fine_attacco_caricato()
		return
	velocity = Direzioni.in_vettore(_dir_attacco) * velocita_scatto
	var colpo := 0
	if HITBOX_ARMI[_arma]["forma"] == "arco":
		var passo := int(_tempo_caricato / intervallo_rotazione)
		var partenza := Direzioni.GIRO.find(_dir_attacco)
		var dir: String = Direzioni.GIRO[(partenza + passo) % Direzioni.GIRO.size()]
		_mostra_frame("attack_%s_%s" % [_arma, dir], 2)
		colpo = passo / Direzioni.GIRO.size()                 # un colpo per ogni giro completo
		if colpo >= colpi_rotazione:
			hitbox_shape.set_deferred("disabled", true)   # giri oltre il massimo: niente colpi
	else:
		var passo := int(_tempo_caricato / intervallo_frame_scatto)
		_mostra_frame("attack_%s_%s" % [_arma, _dir_attacco], 1 + passo % 2)   # frame 2 e 3
		colpo = passo / 2                           # un colpo per ogni affondo
	if colpo != _colpo_caricato:
		_nuovo_colpo_caricato(colpo)


func _inizia_scatto() -> void:
	Suoni.riproduci("scatto_caricato")
	_fase_caricato = "scatto"
	_tempo_caricato = 0.0
	_colpo_caricato = 0            # primo giro / affondo (la lista dei colpiti è già vuota)
	anim.offset = Vector2.ZERO
	var dati: Dictionary = HITBOX_ARMI[_arma]
	if dati["forma"] == "arco":
		var cerchio := CircleShape2D.new()       # rotazione: colpisce tutto intorno
		cerchio.radius = dati["raggio"]
		hitbox.position = CENTRO_ARCO
		hitbox_shape.shape = cerchio
	else:
		_prepara_rettangolo(dati, _dir_attacco)
	hitbox_shape.set_deferred("disabled", false)


## Inizio di un nuovo giro / affondo: ogni nemico può essere colpito di nuovo.
## Chi è già dentro la hitbox viene colpito subito (body_entered scatta solo
## per chi entra, non per chi c'è già).
func _nuovo_colpo_caricato(colpo: int) -> void:
	_colpo_caricato = colpo
	if HITBOX_ARMI[_arma]["forma"] == "arco" and colpo >= colpi_rotazione:
		return   # giri oltre il massimo: nessun nuovo colpo
	Suoni.riproduci("rotazione")
	_nemici_colpiti.clear()
	for corpo in hitbox.get_overlapping_bodies():
		_on_hitbox_body_entered(corpo)


## Mostra un frame fisso di un'animazione (senza farla scorrere)
func _mostra_frame(nome: String, frame: int) -> void:
	if anim.animation != nome:
		anim.play(nome)
		anim.pause()
	if anim.frame != frame:
		anim.frame = frame


func _fine_attacco_caricato() -> void:
	_fase_caricato = ""
	anim.offset = Vector2.ZERO
	hitbox_shape.set_deferred("disabled", true)
	occupato = false
	anim.play("idle_" + direzione)


# =====================================================================
#  LANCIO DELL'OGGETTO SELEZIONATO
# =====================================================================
# Come per il nemico del progetto di prova: parte l'animazione di attacco
# senza arma e al frame 1 (braccio teso) partono i proiettili.
# Due gruppi di lanciabili (vedi Inventario), ognuno con il suo tasto:
#   LEGGERI: il giocatore continua a camminare mentre lancia
#   PESANTI: il giocatore si ferma (occupato) e il lancio è un po' più lento

func _inizia_lancio(tipo: String) -> void:
	if _attesa_lancio > 0.0:
		return
	var oggetto: Dictionary = Inventario.lanciabile_selezionato(tipo)
	if not oggetto.get("attivo", true):
		return                                   # opzione non ancora implementata
	if not Inventario.consuma_lanciabile(tipo):
		return                                   # oggetto finito
	_oggetto_in_lancio = oggetto["id"]
	_tipo_in_lancio = tipo
	azione_iniziata.emit("lancia_leggero" if tipo == Inventario.LEGGERO else "lancia_pesante")
	_tempo_pressione = Time.get_ticks_msec()
	var veloce: float = oggetto.get("velocita_lancio", 1.0)   # alcuni oggetti si lanciano più in fretta
	_attesa_lancio = ricarica_lancio / veloce
	if tipo == Inventario.LEGGERO:
		in_lancio_leggero = true
		anim.play("throw_" + direzione, velocita_animazione_leggero * veloce)
	elif _oggetto_in_lancio == "raffica_shuriken":
		occupato = true
		_ondate_rimaste = ondate_raffica          # da fermo: più ondate una dopo l'altra
		anim.play("throw_" + direzione, velocita_animazione_raffica)
	else:
		occupato = true
		anim.play("throw_" + direzione, velocita_animazione_pesante)


func _scaglia(id_oggetto: String) -> void:
	Suoni.riproduci("lancio_pesante" if _tipo_in_lancio == Inventario.PESANTE and id_oggetto != "raffica_shuriken" else "lancio_leggero")
	match id_oggetto:
		"shuriken":
			_crea_proiettile(SCENA_SHURIKEN, mira, velocita_shuriken, danno_shuriken)
		"kunai":
			_crea_proiettile(SCENA_KUNAI, mira, velocita_kunai, danno_kunai)
		"kunai_ventaglio":
			for angolo in [-angolo_ventaglio, 0.0, angolo_ventaglio]:
				_crea_proiettile(SCENA_KUNAI, mira.rotated(deg_to_rad(angolo)), velocita_kunai, danno_kunai)
		"kunai_esplosivo":
			var k := _crea_proiettile(SCENA_KUNAI_ESPLOSIVO, mira, velocita_kunai_esplosivo, danno_esplosione)
			# il tempo si conta dalla pressione del tasto, non da quando il kunai parte
			var gia_passati := (Time.get_ticks_msec() - _tempo_pressione) / 1000.0
			k.tempo_esplosione = maxf(0.1, tempo_esplosione - gia_passati)
		"raffica_shuriken":
			# un'ondata: ventaglio di shuriken centrato sulla direzione di mira
			var meta := (shuriken_per_ondata - 1) / 2.0
			for i in shuriken_per_ondata:
				var angolo := (i - meta) * angolo_raffica
				_crea_proiettile(SCENA_SHURIKEN, mira.rotated(deg_to_rad(angolo)), velocita_shuriken, danno_shuriken)
			_ondate_rimaste -= 1
		"bomba":
			_lancia_ad_arco(SCENA_BOMBA, danno_bomba, raggio_bomba, 0.0)
		"dinamite":
			_lancia_ad_arco(SCENA_DINAMITE, danno_dinamite, raggio_dinamite, miccia_dinamite)
		"bomba_triboli":
			var b := _lancia_ad_arco(SCENA_BOMBA_TRIBOLI, 0, 8.0, 0.0)
			b.triboli = numero_triboli
			b.danno_tribolo = danno_tribolo


## Bomba, dinamite e bomba di triboli: volano ad arco fino a `distanza_lancio`
## (o fino al muro, se è più vicino)
func _lancia_ad_arco(scena: PackedScene, danno: int, raggio: float, miccia: float) -> Node2D:
	var b := scena.instantiate()
	b.global_position = global_position + mira * 6.0
	b.direzione = mira
	b.distanza = distanza_lancio
	b.danno = danno
	b.raggio_esplosione = raggio
	b.miccia = miccia
	b.gruppo_bersaglio = "enemies"
	get_parent().add_child(b)
	return b


func _crea_proiettile(scena: PackedScene, dir: Vector2, vel: float, danno: int) -> Node2D:
	# i proiettili del giocatore colpiscono i nemici
	return Lanciabili.scaglia(scena, self, "enemies", dir, 10.0, vel, danno)


# =====================================================================
#  SCHIVATA
# =====================================================================

## Capriola nella direzione in cui si sta andando (o verso cui si guarda, se fermi)
func _inizia_schivata(input: Vector2) -> void:
	if _attesa_schivata > 0.0:
		return
	_direzione_schivata = input.normalized() if input != Vector2.ZERO else Direzioni.in_vettore(direzione)
	direzione = Direzioni.da_vettore(_direzione_schivata)
	_attesa_schivata = ricarica_schivata
	occupato = true
	in_schivata = true
	azione_iniziata.emit("schivata")
	collision_layer = 0          # hitbox del corpo spenta: armi e proiettili non lo "vedono"
	                             # (i muri lo bloccano ancora: dipende dalla maschera, non dal layer)
	anim.play("roll_" + direzione, velocita_animazione_schivata)
	Suoni.riproduci("schivata")


# =====================================================================
#  PARATA: premendo il tasto al momento giusto si para l'ASSALTO dei nemici.
#  Per `finestra_parata` secondi il giocatore è fermo, lo sprite diventa più
#  chiaro e trema. Se in quel momento l'assalto lo colpisce, il nemico chiama
#  prova_parata(): niente danno per il giocatore e il nemico resta stordito.
# =====================================================================

func _inizia_parata() -> void:
	if _attesa_parata > 0.0:
		return
	Suoni.riproduci("parata")
	in_parata = true
	azione_iniziata.emit("parata")
	occupato = true
	_tempo_parata = 0.0
	_attesa_parata = ricarica_parata
	anim.play("idle_" + direzione)
	anim.pause()
	anim.modulate = colore_parata


func _aggiorna_parata(delta: float) -> void:
	_tempo_parata += delta
	anim.offset.x = 1.0 if int(_tempo_parata / 0.04) % 2 == 0 else -1.0   # tremolio
	if _tempo_parata >= finestra_parata:
		_fine_parata()


func _fine_parata() -> void:
	in_parata = false
	occupato = false
	anim.offset = Vector2.ZERO
	anim.modulate = Color.WHITE
	anim.play("idle_" + direzione)


## Chiamata dal nemico quando il suo assalto colpisce il giocatore.
## Restituisce true se il colpo è stato parato.
func prova_parata() -> bool:
	if not in_parata or is_dead:
		return false
	_fine_parata()          # parata riuscita: il giocatore può subito contrattaccare
	Suoni.riproduci("parata_riuscita")
	Hitstop.ferma(Hitstop.PARATA)
	ScrittaVolante.mostra(self, "Parata!", Color(1, 0.9, 0.4))
	return true


# =====================================================================
#  REAZIONI: colpito e morte
# =====================================================================

## Chiamata da nemici e proiettili. da_posizione (facoltativa) serve per il contraccolpo.
func take_damage(amount: int, da_posizione: Vector2 = Vector2.INF) -> void:
	if is_dead or in_schivata or in_cerimonia:
		return   # durante la capriola il giocatore è invulnerabile
	vita = clampi(vita - amount, 0, vita_max)
	vita_cambiata.emit(vita, vita_max)
	danno_subito.emit(amount)
	if vita <= 0:
		Suoni.riproduci("giocatore_morto")
		_muori()
		return
	Suoni.riproduci("giocatore_colpito")
	Hitstop.ferma(Hitstop.GIOCATORE_COLPITO)
	hitbox_shape.set_deferred("disabled", true)   # il colpo interrompe l'attacco
	_oggetto_in_lancio = ""                        # e il lancio
	in_lancio_leggero = false
	in_attacco = false
	_ondate_rimaste = 0
	if in_parata:                                  # e la parata (se il colpo non era parabile)
		in_parata = false
		anim.modulate = Color.WHITE
		anim.offset = Vector2.ZERO
	if _fase_caricato != "":                       # e l'attacco caricato
		_fase_caricato = ""
		anim.offset = Vector2.ZERO
	stordito = true
	occupato = true
	_contraccolpo = Vector2.ZERO
	if da_posizione != Vector2.INF:
		_contraccolpo = (global_position - da_posizione).normalized() * forza_contraccolpo
	anim.play("hit_" + direzione)


## Sistema di cura (schizzo): la pozione cura subito, senza animazione, il 50%
## della vita massima. Non è un oggetto dell'inventario: il giocatore ne ha
## `pozioni` in tutto e non si ricaricano. Non si spreca se la vita è già piena.
func usa_pozione() -> void:
	if pozioni <= 0 or is_dead or vita >= vita_max:
		return
	pozioni -= 1
	pozioni_cambiate.emit(pozioni)
	heal(roundi(vita_max * cura_pozione))
	Suoni.riproduci("pozione")
	_mostra_bagliore_cura()


## Letto della stanza di riposo: vita piena e tutte le pozioni di nuovo disponibili.
## Restituisce false se non c'era niente da ripristinare.
func riposa() -> bool:
	if is_dead:
		return false
	var lanciabili_ricaricati := Inventario.ricarica_tutto()   # tutti gli oggetti da lancio al massimo
	if vita >= vita_max and pozioni >= _pozioni_iniziali and not lanciabili_ricaricati:
		return false
	pozioni = _pozioni_iniziali
	pozioni_cambiate.emit(pozioni)
	heal(vita_max)
	Suoni.riproduci("vita_ripristinata")
	_mostra_bagliore_cura()
	ScrittaVolante.mostra(self, "Riposato!", Color(0.5, 1, 0.55))
	return true


# =====================================================================
#  FINE LIVELLO: RACCOGLIE UN OGGETTO E LO ALZA AL CIELO (bandierina del tutorial)
# =====================================================================

## Si china a raccogliere l'oggetto che si trova in `posizione` (animazione "raccogli").
## Da qui in poi il giocatore resta fermo e non può essere colpito.
func raccogli_oggetto(posizione: Vector2) -> void:
	in_cerimonia = true
	occupato = true
	in_attacco = false
	in_parata = false
	in_lancio_leggero = false
	stordito = false
	_fase_caricato = ""
	hitbox_shape.set_deferred("disabled", true)
	if in_schivata:
		in_schivata = false
		collision_layer = _layer_corpo
	velocity = Vector2.ZERO
	anim.flip_h = posizione.x < global_position.x   # lo sprite "raccogli" guarda a destra
	anim.play("raccogli")
	await anim.animation_finished
	anim.flip_h = false


## Alza l'oggetto sopra la testa (animazione "alza_oggetto") con un bagliore dorato.
## `fotogrammi` / `animazione`: lo sprite animato dell'oggetto (es. la bandierina che sventola).
func alza_oggetto(fotogrammi: SpriteFrames, animazione: StringName) -> void:
	direzione = "down"
	anim.play("alza_oggetto")
	var oggetto := AnimatedSprite2D.new()
	oggetto.sprite_frames = fotogrammi
	oggetto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	oggetto.z_index = 1
	oggetto.position = POSIZIONE_OGGETTO_ALZATO + Vector2(0, 6)
	add_child(oggetto)
	oggetto.play(animazione)
	var sfumatura := Gradient.new()
	sfumatura.colors = PackedColorArray([Color(1, 0.88, 0.35, 0.9), Color(1, 0.8, 0.2, 0)])
	var luce := GradientTexture2D.new()
	luce.gradient = sfumatura
	luce.width = 64
	luce.height = 64
	luce.fill = GradientTexture2D.FILL_RADIAL
	luce.fill_from = Vector2(0.5, 0.5)
	luce.fill_to = Vector2(1, 0.5)
	var bagliore := Sprite2D.new()   # bagliore dorato dietro al giocatore
	bagliore.texture = luce
	bagliore.modulate.a = 0.0
	bagliore.position = POSIZIONE_OGGETTO_ALZATO
	bagliore.scale = Vector2.ONE * 0.3
	add_child(bagliore)
	move_child(bagliore, 0)
	var effetto := create_tween().set_parallel()
	effetto.tween_property(oggetto, "position", POSIZIONE_OGGETTO_ALZATO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	effetto.tween_property(bagliore, "modulate:a", 0.8, 0.35)
	effetto.tween_property(bagliore, "scale", Vector2.ONE * 0.7, 0.35)
	await effetto.finished
	# il bagliore pulsa piano finché la scena non cambia
	var pulsa := create_tween().set_loops()
	pulsa.tween_property(bagliore, "modulate:a", 0.35, 0.6)
	pulsa.tween_property(bagliore, "modulate:a", 0.8, 0.6)


## Piccolo bagliore verde intorno al giocatore (pozione e letto)
func _mostra_bagliore_cura() -> void:
	var bagliore: Sprite2D = $BaglioreCura
	bagliore.visible = true
	bagliore.modulate.a = 1.0
	bagliore.scale = Vector2.ONE * 0.4
	var effetto := create_tween().set_parallel()
	effetto.tween_property(bagliore, "scale", Vector2.ONE * 0.8, 0.45)
	effetto.tween_property(bagliore, "modulate:a", 0.0, 0.45)
	effetto.chain().tween_callback(bagliore.hide)


func heal(amount: int) -> void:
	if is_dead:
		return
	vita = clampi(vita + amount, 0, vita_max)
	vita_cambiata.emit(vita, vita_max)


func _muori() -> void:
	is_dead = true
	_fase_caricato = ""
	in_parata = false
	anim.offset = Vector2.ZERO
	anim.modulate = Color.WHITE
	occupato = true
	velocity = Vector2.ZERO
	hitbox_shape.set_deferred("disabled", true)
	anim.play("dead")
	morto.emit()


# =====================================================================
#  ANIMAZIONI E COLPI
# =====================================================================

func _on_frame_changed() -> void:
	if _fase_caricato != "":
		return   # nell'attacco caricato i frame e la hitbox li gestisce _aggiorna_attacco_caricato
	if anim.animation.begins_with("attack_"):
		var dati: Dictionary = HITBOX_ARMI[_arma]
		if dati["forma"] == "arco":
			var attivo := anim.frame == 1 or anim.frame == 2
			if attivo:
				_prepara_arco(dati, _dir_attacco, anim.frame - 1)
			hitbox_shape.set_deferred("disabled", not attivo)
		else:
			hitbox_shape.set_deferred("disabled", not anim.frame in dati["frame_attivi"])
	elif anim.animation.begins_with("throw_") and anim.frame == 1 and _oggetto_in_lancio != "":
		_scaglia(_oggetto_in_lancio)
		if _ondate_rimaste <= 0:
			_oggetto_in_lancio = ""


func _on_animation_finished() -> void:
	var nome := String(anim.animation)
	if nome.begins_with("attack_"):
		hitbox_shape.set_deferred("disabled", true)
		in_attacco = false
		occupato = false
	elif nome.begins_with("throw_") and _tipo_in_lancio == Inventario.LEGGERO:
		in_lancio_leggero = false
		_oggetto_in_lancio = ""
	elif nome.begins_with("throw_"):
		if _ondate_rimaste > 0 and _oggetto_in_lancio != "":
			anim.play("throw_" + direzione, velocita_animazione_raffica)   # prossima ondata
			anim.frame = 0
		else:
			_ondate_rimaste = 0
			occupato = false
	elif nome.begins_with("roll_"):
		in_schivata = false
		collision_layer = _layer_corpo   # hitbox del corpo di nuovo attiva
		occupato = false
	elif nome.begins_with("hit_"):
		stordito = false
		occupato = false
		_contraccolpo = Vector2.ZERO


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and body.has_method("take_damage") and not body in _nemici_colpiti:
		_nemici_colpiti.append(body)
		var danno: float = Inventario.arma_equipaggiata()["danno"]
		if _fase_caricato == "scatto":
			danno *= moltiplicatore_danno_caricato
		body.take_damage(roundi(danno))
		# hitstop: il gioco si ferma un attimo per far "sentire" il colpo
		if _fase_caricato == "scatto":
			Hitstop.ferma(Hitstop.COLPO_CARICATO)
		elif _arma == "ascia":
			Hitstop.ferma(Hitstop.COLPO_PESANTE)
		else:
			Hitstop.ferma(Hitstop.COLPO)
