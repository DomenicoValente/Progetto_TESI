class_name GuidaBoss
extends Node
## Fa comandare un boss a una persona con il controller, al posto del Behavior Tree.
## Sostituisce SOLO la decisione: percezione ed esecuzione restano quelle di nemico.gd
## (stessa mira automatica). I tasti stanno in comandi_boss.gd.
## Tre opzioni decidono le regole: spente tutte e tre, il boss guidato ha le ricariche,
## le velocità e la lunghezza della schivata dei boss comandati dal Behavior Tree.
##
##  - Levetta: il boss si muove liberamente; il movimento vale come INSEGUI, AGGIRA o
##    INDIETREGGIA a seconda dell'angolo rispetto al bersaglio.
##  - Schivata: nella direzione della levetta; a levetta ferma è SCHIVA_INDIETRO.
##  - Tasto: l'azione parte subito. Se il boss è occupato (o in ricarica), il comando
##    resta prenotato per un attimo (TEMPO_PRENOTAZIONE).
##  - Catena: le azioni partono una dopo l'altra. Se il boss viene interrotto, il resto
##    della catena si annulla.

const ZONA_MORTA := 0.25
const SOGLIA_GRILLETTO := 0.5
const TEMPO_PRENOTAZIONE := 0.25   ## secondi in cui un comando dato troppo presto resta valido
const ANGOLO_INSEGUI := 45.0       ## gradi: entro questo angolo dal bersaglio il movimento è INSEGUI
const ANGOLO_INDIETREGGIA := 135.0 ## oltre questo angolo è INDIETREGGIA; in mezzo è AGGIRA

@export_group("Ricariche")
@export var senza_ricariche := true          ## false: valgono le ricariche dei boss
@export var ricarica_catene := 3.0           ## con le ricariche attive: secondi dalla fine di una catena a quando si può rifare.
											 ## Ogni catena ha il suo conto, separato da quelli delle azioni

@export_group("Movimento")
@export var velocita_come_giocatore := true  ## false: velocità del boss (insegui, aggira e indietreggia sono diverse)
@export var velocita_movimento := 80.0       ## con velocita_come_giocatore (80 = quella del giocatore)
@export var schivata_come_giocatore := true  ## false: lunghezza della schivata del boss

var dispositivo := -1              ## controller da ascoltare (-1 = tutti)
var boss: Nemico
var id_boss := ""                  ## "katana" o "ninja" (chiavi di ComandiBoss.BOSS)

var _catena: Array = []            ## azioni ancora da fare della catena in corso
var _in_catena := false            ## true finché la catena non è finita
var _attese_catene := {}           ## tasto della catena → secondi di ricarica rimasti
var _prenotato := ""               ## tasto appena premuto, in attesa di partire
var _tempo_prenotato := 0.0
var _grilletti_premuti := {}


func _ready() -> void:
	process_physics_priority = -1   # decide prima che il boss si muova


## Prende il comando di `nuovo_boss`: il suo Behavior Tree resta spento
func guida(nuovo_boss: Nemico, id: String) -> void:
	boss = nuovo_boss
	id_boss = id
	_attese_catene = {}
	_annulla()
	boss.guidato = true
	if schivata_come_giocatore:
		for parametro in ComandiBoss.SCHIVATA_GIOCATORE:
			boss.set(parametro, ComandiBoss.SCHIVATA_GIOCATORE[parametro])
	if boss.bt_player:
		boss.bt_player.active = false
	boss.azione_interrotta.connect(func(_azione): _annulla())


func _annulla() -> void:
	_catena = []
	_in_catena = false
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
	_tempo_prenotato -= delta
	if _tempo_prenotato <= 0.0:
		_prenotato = ""
	if not _in_catena:
		for tasto in _attese_catene:
			_attese_catene[tasto] = maxf(0.0, _attese_catene[tasto] - delta)
	if boss.occupato:
		return
	if not _catena.is_empty():
		if boss.esegui_senza_ricarica(_catena.pop_front()):
			return
		_annulla()
	_in_catena = false
	if _prenotato != "" and _avvia(_prenotato):
		_prenotato = ""
		return
	var movimento := _movimento(boss.direzione_guida)
	boss.velocita_guida = velocita_movimento if velocita_come_giocatore else _velocita_boss(movimento)
	boss.esegui(movimento)


## Fa partire l'azione o la catena di un tasto; false se è ancora in ricarica
func _avvia(tasto: String) -> bool:
	var dati: Dictionary = ComandiBoss.BOSS[id_boss]
	if dati["comandi"].has(tasto):
		var azione: Nemico.Azione = dati["comandi"][tasto]
		if azione == Nemico.Azione.SCHIVA and boss.direzione_guida == Vector2.ZERO:
			azione = Nemico.Azione.SCHIVA_INDIETRO
		return boss.esegui_senza_ricarica(azione) if senza_ricariche else boss.esegui(azione)
	if not senza_ricariche and _attese_catene.get(tasto, 0.0) > 0.0:
		return false
	_catena = dati["catene"][tasto].duplicate()
	if not boss.esegui_senza_ricarica(_catena.pop_front()):
		_annulla()
		return false
	_in_catena = true
	_attese_catene[tasto] = ricarica_catene
	return true


func _velocita_boss(movimento: Nemico.Azione) -> float:
	match movimento:
		Nemico.Azione.INSEGUI: return boss.velocita_inseguimento
		Nemico.Azione.INDIETREGGIA: return boss.velocita_indietreggio
		Nemico.Azione.AGGIRA: return boss.velocita_aggiramento
	return 0.0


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
