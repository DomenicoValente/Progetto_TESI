class_name ChiComanda
extends Node
## Chi usa quale dispositivo nell'addestramento: uno combatte (il giocatore), l'altro sceglie
## le tattiche del boss.
##   due controller  → il primo combatte, il secondo sceglie le tattiche
##   uno o nessuno   → le tattiche si scelgono sempre da tastiera
## Si cambia nella schermata SceltaBoss. Se un controller si collega o si scollega durante la
## partita, i dispositivi si riassegnano da soli.
## Nella Mappa input ogni comando vale per tutti i dispositivi: qui i comandi del giocatore
## vengono limitati al suo, e all'uscita dalla scena tornano come prima.

signal cambiati

const COMANDI_GIOCATORE: Array[StringName] = [&"up", &"down", &"left", &"right", &"attack",
	&"attacco_caricato", &"lancia_leggero", &"lancia_pesante", &"schivata", &"parata", &"cura",
	&"menu", &"interagisci"]
const TASTIERA := -10
const DA_DECIDERE := -20

## Le scelte fatte nel menu: statiche, così restano valide quando la partita ricomincia
static var _scelto_giocatore := DA_DECIDERE
static var _scelto_boss := DA_DECIDERE

var giocatore := TASTIERA            ## dispositivo di chi combatte: numero del controller o TASTIERA
var boss := TASTIERA                 ## dispositivo di chi sceglie le tattiche

var _collegati: Array = []           ## controller collegati
var _originali := {}                 ## comando → eventi della Mappa input


func _ready() -> void:
	for comando in COMANDI_GIOCATORE:
		_originali[comando] = InputMap.action_get_events(comando)
	Input.joy_connection_changed.connect(_on_controller_cambiato)
	aggiorna(Input.get_connected_joypads())


func _exit_tree() -> void:
	for comando in _originali:
		_imposta(comando, _originali[comando])


func _on_controller_cambiato(_id: int, _collegato: bool) -> void:
	aggiorna(Input.get_connected_joypads())


## Assegna i dispositivi: le scelte fatte, se sono ancora valide, altrimenti quelle automatiche
func aggiorna(collegati: Array) -> void:
	_collegati = collegati
	var possibili := _possibili()
	giocatore = _scelto_giocatore if _scelto_giocatore in possibili else possibili[0]
	var altri := possibili.filter(func(d): return d != giocatore) if due_controller() else [TASTIERA]
	boss = _scelto_boss if _scelto_boss in altri else altri[0]
	for comando in _originali:
		_imposta(comando, _originali[comando].filter(_del_tipo_giusto).map(_solo_giocatore))
	cambiati.emit()


## Passa al prossimo dispositivo libero per chi combatte / per chi sceglie le tattiche.
## Se non ce ne sono di liberi (un controller e la tastiera), i due se li scambiano.
func cambia_giocatore() -> void:
	var nuovo := _prossimo_libero(giocatore)
	_decidi(nuovo, giocatore if nuovo == boss else boss)


func cambia_boss() -> void:
	var nuovo := _prossimo_libero(boss)
	_decidi(boss if nuovo == giocatore else giocatore, nuovo)


## true se l'evento può comandare i menu del boss: arriva dal dispositivo di chi sceglie le
## tattiche, oppure dalla tastiera. I suoi tasti (T, C e i numeri) non servono per combattere,
## quindi valgono sempre, anche quando le tattiche sono assegnate a un controller.
func del_boss(evento: InputEvent) -> bool:
	if evento is InputEventKey:
		return true
	return (evento is InputEventJoypadButton or evento is InputEventJoypadMotion) and evento.device == boss


func nome(dispositivo: int) -> String:
	return "Tastiera" if dispositivo == TASTIERA else "Controller %d" % (_collegati.find(dispositivo) + 1)


## false se c'è solo la tastiera: non c'è niente da scegliere
func si_puo_cambiare() -> bool:
	return not _collegati.is_empty()


## Solo con due controller uno può servire per le tattiche
func due_controller() -> bool:
	return _collegati.size() >= 2


func _possibili() -> Array:
	return _collegati + [TASTIERA]


func _prossimo_libero(dispositivo: int) -> int:
	var possibili := _possibili()
	var posto := possibili.find(dispositivo)
	for passo in range(1, possibili.size()):
		var candidato: int = possibili[(posto + passo) % possibili.size()]
		if candidato != giocatore and candidato != boss:
			return candidato
	return boss if dispositivo == giocatore else giocatore


func _decidi(nuovo_giocatore: int, nuovo_boss: int) -> void:
	_scelto_giocatore = nuovo_giocatore
	_scelto_boss = nuovo_boss
	aggiorna(_collegati)


func _del_tipo_giusto(evento: InputEvent) -> bool:
	return (evento is InputEventKey) == (giocatore == TASTIERA)


func _solo_giocatore(evento: InputEvent) -> InputEvent:
	if evento is InputEventKey:
		return evento
	var copia: InputEvent = evento.duplicate()
	copia.device = giocatore
	return copia


func _imposta(comando: StringName, eventi: Array) -> void:
	InputMap.action_erase_events(comando)
	for evento in eventi:
		InputMap.action_add_event(comando, evento)
