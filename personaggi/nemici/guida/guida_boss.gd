class_name GuidaBoss
extends Node
## Fa comandare un boss a una persona con il controller, al posto del Behavior Tree.
## Sostituisce SOLO la decisione: percezione ed esecuzione restano quelle di nemico.gd
## (stessa mira automatica), ma senza ricariche: i Behavior Tree dei boss invece le hanno.
## I tasti stanno in comandi_boss.gd.
##
##  - Levetta: il boss si muove liberamente; il movimento vale come INSEGUI, AGGIRA o
##    INDIETREGGIA a seconda dell'angolo rispetto al bersaglio, sempre alla stessa velocità.
##  - Schivata: nella direzione della levetta; a levetta ferma è SCHIVA_INDIETRO.
##  - Tasto: l'azione parte subito. Se il boss è occupato, il comando
##    resta prenotato per un attimo (TEMPO_PRENOTAZIONE).
##  - Catena: le azioni partono una dopo l'altra. Se il boss viene interrotto, il resto
##    della catena si annulla.

const ZONA_MORTA := 0.25
const SOGLIA_GRILLETTO := 0.5
const TEMPO_PRENOTAZIONE := 0.25   ## secondi in cui un comando dato troppo presto resta valido
const ANGOLO_INSEGUI := 45.0       ## gradi: entro questo angolo dal bersaglio il movimento è INSEGUI
const ANGOLO_INDIETREGGIA := 135.0 ## oltre questo angolo è INDIETREGGIA; in mezzo è AGGIRA

@export var velocita_movimento := 80.0   ## velocità del boss guidato (80 = come il giocatore)

var dispositivo := -1              ## controller da ascoltare (-1 = tutti)
var boss: Nemico
var id_boss := ""                  ## "katana" o "ninja" (chiavi di ComandiBoss.BOSS)

var _catena: Array = []            ## azioni ancora da fare della catena in corso
var _prenotato := ""               ## tasto appena premuto, in attesa di partire
var _tempo_prenotato := 0.0
var _grilletti_premuti := {}


func _ready() -> void:
	process_physics_priority = -1   # decide prima che il boss si muova


## Prende il comando di `nuovo_boss`: il suo Behavior Tree resta spento
func guida(nuovo_boss: Nemico, id: String) -> void:
	boss = nuovo_boss
	id_boss = id
	_annulla()
	boss.guidato = true
	if boss.bt_player:
		boss.bt_player.active = false
	boss.azione_interrotta.connect(func(_azione): _annulla())


func _annulla() -> void:
	_catena = []
	_prenotato = ""


func _unhandled_input(event: InputEvent) -> void:
	if dispositivo >= 0 and event.device != dispositivo:
		return
	if event is InputEventJoypadButton and event.pressed:
		premi(ComandiBoss.PULSANTI.get(event.button_index, ""))
	elif event is InputEventJoypadMotion and event.axis in ComandiBoss.GRILLETTI:
		var chiave := [event.device, event.axis]
		var premuto: bool = event.axis_value > SOGLIA_GRILLETTO
		if premuto and not _grilletti_premuti.get(chiave, false):
			premi(ComandiBoss.GRILLETTI[event.axis])
		_grilletti_premuti[chiave] = premuto


## Comando dato con un tasto (nomi di ComandiBoss). I tasti non assegnati non fanno nulla.
func premi(tasto: String) -> void:
	var dati: Dictionary = ComandiBoss.BOSS.get(id_boss, {})
	if dati and (dati["comandi"].has(tasto) or dati["catene"].has(tasto)):
		_prenotato = tasto
		_tempo_prenotato = TEMPO_PRENOTAZIONE


func _physics_process(delta: float) -> void:
	if not is_instance_valid(boss) or boss.is_dead:
		return
	boss.direzione_guida = _levetta()
	boss.velocita_guida = velocita_movimento
	_tempo_prenotato -= delta
	if _tempo_prenotato <= 0.0:
		_prenotato = ""
	if boss.occupato:
		return
	if _catena.is_empty() and _prenotato != "":
		_catena = _azioni(_prenotato)
		_prenotato = ""
	if not _catena.is_empty():
		if boss.esegui_senza_ricarica(_catena.pop_front()):
			return
		_annulla()
	boss.esegui(_movimento(boss.direzione_guida))


## Le azioni di un tasto: una sola, oppure quelle della catena
func _azioni(tasto: String) -> Array:
	var dati: Dictionary = ComandiBoss.BOSS[id_boss]
	if dati["catene"].has(tasto):
		return dati["catene"][tasto].duplicate()
	var azione: Nemico.Azione = dati["comandi"][tasto]
	if azione == Nemico.Azione.SCHIVA and boss.direzione_guida == Vector2.ZERO:
		azione = Nemico.Azione.SCHIVA_INDIETRO
	return [azione]


## A quale azione continua corrisponde il movimento della levetta
func _movimento(direzione: Vector2) -> Nemico.Azione:
	if direzione == Vector2.ZERO:
		return Nemico.Azione.ATTENDI
	if not is_instance_valid(boss.bersaglio):
		return Nemico.Azione.INSEGUI
	var verso := boss.bersaglio.global_position - boss.global_position
	var angolo := absf(rad_to_deg(direzione.angle_to(verso)))
	if angolo <= ANGOLO_INSEGUI:
		return Nemico.Azione.INSEGUI
	return Nemico.Azione.INDIETREGGIA if angolo >= ANGOLO_INDIETREGGIA else Nemico.Azione.AGGIRA


func _levetta() -> Vector2:
	for id in ([dispositivo] if dispositivo >= 0 else Input.get_connected_joypads()):
		var v := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		if v.length() > ZONA_MORTA:
			return v.limit_length(1.0)
	return Vector2.ZERO
