class_name ControllerSeparati
extends Node
## Divide i controller tra le due persone, solo finché questa scena è aperta:
##   2 controller → il primo comanda il giocatore, il secondo sceglie per il boss
##                  (scambia() li inverte)
##   1 controller → sceglie per il boss; il giocatore usa la tastiera
##   0 controller → tutto da tastiera
## Nella Mappa input ogni comando vale per tutti i controller: qui i comandi del giocatore
## vengono limitati al suo, e all'uscita dalla scena tornano come prima.

signal cambiati

const COMANDI_GIOCATORE: Array[StringName] = [&"up", &"down", &"left", &"right", &"attack",
	&"attacco_caricato", &"lancia_leggero", &"lancia_pesante", &"schivata", &"parata", &"cura",
	&"menu", &"interagisci"]
const NESSUNO := -10

static var scambiati := false        ## resta valido anche quando la partita ricomincia

var giocatore := NESSUNO             ## controller di chi combatte
var boss := NESSUNO                  ## controller di chi sceglie per il boss

var _originali := {}                 ## comando → eventi della Mappa input


func _ready() -> void:
	for comando in COMANDI_GIOCATORE:
		_originali[comando] = InputMap.action_get_events(comando)
	Input.joy_connection_changed.connect(func(_id, _collegato): assegna(Input.get_connected_joypads()))
	assegna(Input.get_connected_joypads())


func _exit_tree() -> void:
	for comando in _originali:
		_imposta(comando, _originali[comando])


func scambia() -> void:
	scambiati = not scambiati
	assegna(Input.get_connected_joypads())


func assegna(collegati: Array) -> void:
	giocatore = NESSUNO
	boss = NESSUNO
	if collegati.size() == 1:
		boss = collegati[0]
	elif collegati.size() >= 2:
		giocatore = collegati[1 if scambiati else 0]
		boss = collegati[0 if scambiati else 1]
	for comando in _originali:
		var eventi := []
		for evento: InputEvent in _originali[comando]:
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				if giocatore == NESSUNO:
					continue
				evento = evento.duplicate()
				evento.device = giocatore
			eventi.append(evento)
		_imposta(comando, eventi)
	cambiati.emit()


## true se l'evento arriva dal controller di chi sceglie per il boss
func del_boss(evento: InputEvent) -> bool:
	return (evento is InputEventJoypadButton or evento is InputEventJoypadMotion) and evento.device == boss


func descrizione() -> String:
	if boss == NESSUNO:
		return "Nessun controller: giocatore e boss da tastiera (T apre le tattiche)"
	if giocatore == NESSUNO:
		return "Un controller: sceglie per il boss. Il giocatore usa la tastiera"
	return "Giocatore: controller %d   Boss: controller %d" % [2 if scambiati else 1, 1 if scambiati else 2]


func _imposta(comando: StringName, eventi: Array) -> void:
	InputMap.action_erase_events(comando)
	for evento in eventi:
		InputMap.action_add_event(comando, evento)
