class_name GuidaBoss
extends Node
## Fa comandare un boss a una persona con il controller, al posto del Behavior Tree.
## Sostituisce SOLO la decisione: percezione ed esecuzione restano quelle di nemico.gd
## (stessa mira automatica). I tasti stanno in comandi_boss.gd.
##
## Due modalità (modalita_sessione):
##  - SESSIONE, per registrare: il boss ha le stesse regole di quando lo comanda il Behavior
##    Tree scritto a mano. Le azioni passano da esegui(), con ricariche, velocità e schivata
##    del boss. Una catena parte solo se tutte le sue azioni sono pronte, e le consuma.
##  - ALLENAMENTO, per fare pratica: valgono le opzioni del gruppo "Allenamento".
##
##  - Levetta: il movimento vale come INSEGUI, AGGIRA o INDIETREGGIA a seconda dell'angolo
##    rispetto al bersaglio (ATTENDI a levetta ferma).
##  - Schivata: in sessione è quella del boss (indietro e di lato, a caso); in allenamento
##    segue la levetta, e a levetta ferma è SCHIVA_INDIETRO.
##  - Tasto: se il boss è occupato (o in ricarica), il comando resta prenotato per un
##    attimo (TEMPO_PRENOTAZIONE).
##  - Catena: le azioni partono una dopo l'altra. Se il boss viene interrotto, il resto
##    della catena si annulla.

const ZONA_MORTA := 0.25
const SOGLIA_GRILLETTO := 0.5
const TEMPO_PRENOTAZIONE := 0.25   ## secondi in cui un comando dato troppo presto resta valido
const ANGOLO_INSEGUI := 45.0       ## gradi: entro questo angolo dal bersaglio il movimento è INSEGUI
const ANGOLO_INDIETREGGIA := 135.0 ## oltre questo angolo è INDIETREGGIA; in mezzo è AGGIRA

@export var modalita_sessione := true        ## true: regole del Behavior Tree; le opzioni qui sotto non contano

@export_group("Allenamento")
@export var senza_ricariche := true          ## false: valgono le ricariche dei boss
@export var ricarica_catene := 3.0           ## con le ricariche attive: secondi dalla fine di una catena a quando si può rifare.
											 ## Ogni catena ha il suo conto, separato da quelli delle azioni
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
	if not modalita_sessione:
		boss.schivata_con_levetta = true
		_imposta(ComandiBoss.BOSS[id]["allenamento"])
		if schivata_come_giocatore:
			_imposta(ComandiBoss.SCHIVATA_GIOCATORE)
	if boss.bt_player:
		boss.bt_player.active = false
	boss.azione_interrotta.connect(func(_azione): _annulla())


func _imposta(parametri: Dictionary) -> void:
	for parametro in parametri:
		boss.set(parametro, parametri[parametro])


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
		if _esegui(_catena.pop_front()):
			return
		_annulla()
	_in_catena = false
	if _prenotato != "" and _avvia(_prenotato):
		_prenotato = ""
		return
	var movimento := _movimento(boss.direzione_guida)
	boss.velocita_guida = velocita_movimento if velocita_come_giocatore and not modalita_sessione else _velocita_boss(movimento)
	boss.esegui(movimento)


## Fa partire l'azione o la catena di un tasto; false se è ancora in ricarica
func _avvia(tasto: String) -> bool:
	if attesa(tasto) > 0.0:
		return false
	var azioni := ComandiBoss.azioni(id_boss, tasto, modalita_sessione)
	if not _e_catena(tasto):
		if not modalita_sessione and azioni[0] == Nemico.Azione.SCHIVA and boss.direzione_guida == Vector2.ZERO:
			azioni[0] = Nemico.Azione.SCHIVA_INDIETRO
		return _esegui(azioni[0])
	_in_catena = true
	if not _esegui(azioni.pop_front()):
		_annulla()
		return false
	_catena = azioni
	_attese_catene[tasto] = ricarica_catene
	return true


## In sessione sempre esegui(), come il Behavior Tree. In allenamento le ricariche delle
## azioni non contano se sono tolte, né dentro una catena (che ha la sua).
func _esegui(azione: Nemico.Azione) -> bool:
	if not modalita_sessione and (senza_ricariche or _in_catena):
		return boss.esegui_senza_ricarica(azione)
	return boss.esegui(azione)


## Secondi che mancano prima di poter usare un tasto (0 = pronto). Per una catena, in
## sessione, conta l'azione che ci mette di più.
func attesa(tasto: String) -> float:
	if not modalita_sessione:
		if senza_ricariche:
			return 0.0
		if _e_catena(tasto):
			return _attese_catene.get(tasto, 0.0)
	var massima := 0.0
	for azione in ComandiBoss.azioni(id_boss, tasto, modalita_sessione):
		massima = maxf(massima, boss.attesa(azione))
	return massima


func _e_catena(tasto: String) -> bool:
	return ComandiBoss.BOSS[id_boss]["catene"].has(tasto)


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
