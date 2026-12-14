extends Node
## Musica di sottofondo (autoload "Musica"). Sceglie da sola la traccia giusta:
##   "esplorazione"  → nessun nemico attivo vicino al giocatore
##   "combattimento" → almeno un nemico attivo (Behavior Tree acceso) entro RAGGIO_COMBATTIMENTO
## Una scena può imporre sempre la stessa traccia con una variabile nello script principale:
##   var musica_fissa := "combattimento"     (tutorial, stanze dei boss)
## oppure da codice, fino al cambio di scena:  Musica.forza("combattimento")  /  Musica.forza("")
## Il passaggio tra le tracce è una dissolvenza; tornando a una traccia questa riprende
## da dove si era fermata. Mentre il gioco è in pausa la traccia non cambia.
## Volume più basso (menu aperto, finestre del tutorial):  Musica.attenua("menu", true/false)
## Fine livello:  Musica.livello_completato()  → sfuma la musica e suona il jingle;
## restituisce la durata del jingle (per aspettarlo prima di cambiare scena).
## Nelle scene senza giocatore (es. menu principale) questo autoload resta in silenzio:
## il menu principale ha la sua musica.
## Tutte le tracce passano dal bus "Musica" (volume in Opzioni → Suono).
## Per cambiare una traccia basta cambiare il file nella tabella TRACCE.

const CARTELLA := "res://assets/Ninja Adventure - Asset Pack/Ninja Adventure - Asset Pack/Audio/"

## nome → [file dentro Audio/, volume in dB]
const TRACCE := {
	"esplorazione":       ["Musics/1 - Adventure Begin.ogg", -8.0],
	"combattimento":      ["Musics/17 - Fight.ogg", -6.0],
	"livello_completato": ["Jingles/Success3.wav", -2.0],
}

const RAGGIO_COMBATTIMENTO := 320.0    ## px: un nemico attivo più vicino di così = combattimento
const ATTESA_FINE_COMBATTIMENTO := 2.5 ## secondi di calma prima di tornare all'esplorazione
const DURATA_DISSOLVENZA := 1.0        ## secondi
const ATTENUAZIONE_DB := -12.0         ## quanto si abbassa la musica a menu / finestra aperti
const DURATA_ATTENUAZIONE := 0.3       ## secondi
const SILENZIO_DB := -40.0
const INTERVALLO_CONTROLLO := 0.25     ## ogni quanti secondi si ricontrolla la situazione

var _lettori: Array[AudioStreamPlayer] = []   ## due lettori: uno sfuma in uscita, l'altro in entrata
var _effetti: Array = [null, null]            ## dissolvenza in corso su ciascun lettore
var _attivo := 0                              ## indice del lettore che sta suonando la traccia corrente
var _traccia := ""                            ## traccia corrente ("" = silenzio)
var _posizioni := {}                          ## traccia → secondo a cui era arrivata
var _jingle: AudioStreamPlayer
var _completato := false                      ## dopo livello_completato() tace fino al cambio di scena
var _forzata := ""                            ## traccia imposta con forza()
var _motivi_attenuazione := {}                ## "menu", "finestra"... → true
var _scena: Node = null
var _tempo := 0.0
var _ultimo_combattimento := -999.0
var _prossimo_controllo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # continua anche a gioco in pausa (menu, finestre)
	for i in 2:
		var lettore := AudioStreamPlayer.new()
		lettore.bus = &"Musica"
		add_child(lettore)
		_lettori.append(lettore)
	_jingle = AudioStreamPlayer.new()
	_jingle.bus = &"Musica"
	add_child(_jingle)


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo < _prossimo_controllo:
		return
	_prossimo_controllo = _tempo + INTERVALLO_CONTROLLO
	var scena := get_tree().current_scene
	if scena != _scena:   # nuova scena (o scena ricaricata): si riparte da capo
		_scena = scena
		_completato = false
		_forzata = ""
		_ultimo_combattimento = -999.0
		if not _motivi_attenuazione.is_empty():
			_motivi_attenuazione.clear()
			_applica_volume(DURATA_ATTENUAZIONE)
	if _completato or get_tree().paused:
		return   # in pausa (menu, finestre) la traccia resta quella che c'era
	var giocatore := get_tree().get_first_node_in_group("player") as Node2D
	if giocatore == null:
		_suona("")
		return
	var fissa = scena.get("musica_fissa") if scena else null
	if _forzata != "":
		_suona(_forzata)
	elif fissa is String and fissa != "":
		_suona(fissa)
	else:
		if _in_combattimento(giocatore):
			_ultimo_combattimento = _tempo
		_suona("combattimento" if _tempo - _ultimo_combattimento < ATTESA_FINE_COMBATTIMENTO else "esplorazione")


## Impone una traccia fino al cambio di scena ("" = torna alla scelta automatica)
func forza(nome: String) -> void:
	_forzata = nome


## Abbassa (attiva = true) o riporta al normale la musica. `motivo` distingue chi la abbassa:
## la musica torna normale solo quando nessun motivo è più attivo.
func attenua(motivo: String, attiva: bool) -> void:
	var prima := _motivi_attenuazione.is_empty()
	if attiva:
		_motivi_attenuazione[motivo] = true
	else:
		_motivi_attenuazione.erase(motivo)
	if prima != _motivi_attenuazione.is_empty():
		_applica_volume(DURATA_ATTENUAZIONE)


## Fine del livello: la musica sfuma e parte il jingle. Restituisce la durata del jingle.
func livello_completato() -> float:
	_completato = true
	_suona("")
	var voce: Array = TRACCE["livello_completato"]
	_jingle.stream = load(CARTELLA + voce[0])
	_jingle.volume_db = voce[1]
	_jingle.play()
	return _jingle.stream.get_length()


## Combattimento: un nemico vivo, con il Behavior Tree acceso, vicino al giocatore
func _in_combattimento(giocatore: Node2D) -> bool:
	for nemico in get_tree().get_nodes_in_group("enemies"):
		if nemico.get("is_dead") or not nemico is Node2D:
			continue
		var bt = nemico.get("bt_player")
		if bt == null or not bt.active:
			continue
		if nemico.global_position.distance_to(giocatore.global_position) < RAGGIO_COMBATTIMENTO:
			return true
	return false


## Volume a cui deve stare la traccia corrente (con l'eventuale attenuazione)
func _volume_traccia() -> float:
	var volume: float = TRACCE[_traccia][1] if _traccia != "" else SILENZIO_DB
	return volume + (0.0 if _motivi_attenuazione.is_empty() else ATTENUAZIONE_DB)


func _applica_volume(durata: float) -> void:
	if _traccia != "" and _lettori[_attivo].playing:
		_sfuma(_attivo, _volume_traccia(), durata, false)


## Passa alla traccia `nome` con una dissolvenza ("" = silenzio)
func _suona(nome: String) -> void:
	if nome == _traccia:
		return
	var vecchio := _lettori[_attivo]
	if _traccia != "" and vecchio.playing:
		_posizioni[_traccia] = vecchio.get_playback_position()
		_sfuma(_attivo, SILENZIO_DB, DURATA_DISSOLVENZA, true)
	_traccia = nome
	if nome == "":
		return
	_attivo = 1 - _attivo
	var nuovo := _lettori[_attivo]
	var flusso: AudioStream = load(CARTELLA + TRACCE[nome][0])
	if "loop" in flusso:
		flusso.loop = true   # le musiche ripartono da sole
	nuovo.stream = flusso
	nuovo.volume_db = SILENZIO_DB
	nuovo.play(_posizioni.get(nome, 0.0))
	_sfuma(_attivo, _volume_traccia(), DURATA_DISSOLVENZA, false)


func _sfuma(indice: int, volume: float, durata: float, ferma_alla_fine: bool) -> void:
	if _effetti[indice]:
		_effetti[indice].kill()
	var lettore := _lettori[indice]
	var effetto := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	effetto.tween_property(lettore, "volume_db", volume, durata)
	if ferma_alla_fine:
		effetto.tween_callback(lettore.stop)
	_effetti[indice] = effetto
