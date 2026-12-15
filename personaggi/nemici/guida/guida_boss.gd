class_name GuidaBoss
extends Node
## Fa comandare un boss a una persona con il controller, al posto del Behavior Tree.
## Sostituisce SOLO la decisione: percezione ed esecuzione restano quelle di nemico.gd
## (stesse ricariche, stessa mira automatica), così quello che fa la persona lo può
## rifare anche un albero. I tasti stanno in comandi_boss.gd.
##
##  - Levetta: il boss si muove liberamente; il movimento vale come INSEGUI, AGGIRA o
##    INDIETREGGIA a seconda dell'angolo rispetto al bersaglio (con la rispettiva velocità).
##  - Tasto: l'azione parte se la ricarica è finita. Se il boss è occupato, il comando
##    resta prenotato per un attimo (TEMPO_PRENOTAZIONE).
##  - Catena: ha una ricarica propria (parametri qui sotto), che comincia a scendere quando
##    la catena finisce. Le azioni dentro la catena non guardano né consumano la propria
##    ricarica. Se il boss viene interrotto, il resto della catena si annulla.

const ZONA_MORTA := 0.25
const SOGLIA_GRILLETTO := 0.5
const TEMPO_PRENOTAZIONE := 0.25   ## secondi in cui un comando dato troppo presto resta valido
const ANGOLO_INSEGUI := 45.0       ## gradi: entro questo angolo dal bersaglio il movimento è INSEGUI
const ANGOLO_INDIETREGGIA := 135.0 ## oltre questo angolo è INDIETREGGIA; in mezzo è AGGIRA

@export_group("Ricarica catene: Maestro della katana", "ricarica_katana_")
@export var ricarica_katana_1 := 3.0   ## su: scatto + attacco
@export var ricarica_katana_2 := 3.0   ## destra: catena di 3 scatti
@export var ricarica_katana_3 := 3.0   ## sinistra: shuriken + schivata indietro + assalto
@export var ricarica_katana_4 := 3.0   ## giù: shuriken + schivata indietro + vortice

@export_group("Ricarica catene: Maestro Ninja", "ricarica_ninja_")
@export var ricarica_ninja_1 := 3.0    ## su: schivata indietro + kunai esplosivo + ventaglio
@export var ricarica_ninja_2 := 3.0    ## destra: shuriken + ventaglio + assalto
@export var ricarica_ninja_3 := 3.0    ## sinistra: raffica di kunai + ventaglio + assalto
@export var ricarica_ninja_4 := 3.0    ## giù: schivata indietro + assalto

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
	if _catena.is_empty():
		_in_catena = false
		if _prenotato != "" and _avvia(_prenotato):
			_prenotato = ""
			return
	elif boss.esegui_in_catena(_catena.pop_front()):
		return
	else:
		_annulla()
	boss.esegui(_movimento(boss.direzione_guida))


## Fa partire l'azione singola o la catena di un tasto; false se è ancora in ricarica
func _avvia(tasto: String) -> bool:
	var dati: Dictionary = ComandiBoss.BOSS[id_boss]
	if dati["comandi"].has(tasto):
		return boss.esegui(dati["comandi"][tasto])
	if _attese_catene.get(tasto, 0.0) > 0.0:
		return false
	_catena = dati["catene"][tasto].duplicate()
	if not boss.esegui_in_catena(_catena.pop_front()):
		_annulla()
		return false
	_in_catena = true
	_attese_catene[tasto] = get("ricarica_%s_%d" % [id_boss, ComandiBoss.NUMERO_CATENA[tasto]])
	return true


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
