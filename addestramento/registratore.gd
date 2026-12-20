class_name Registratore
extends Node
## Scrive i dati da cui imparare: lo stato e la scelta in corso, ogni INTERVALLO secondi di
## tempo di gioco (nel paper 100 ms). In pausa non registra.
##   <cartella>/partite/<partita>.csv → una riga per campione, più una riga con nuova_scelta = 1
##                                      nel momento di ogni scelta (stato visto da chi sceglie)
##                                      o con conferma = 1 se la pausa si chiude senza cambiare
##   <cartella>/elenco_partite.csv    → una riga per partita, con l'esito
## In entrambi c'è il codice anonimo del giocatore (G01, G02…), per collegare le partite al questionario.
## La cartella è fuori dal gioco: Documenti/ninja-game-dati/raccolta_1. Si cambia quando cambiano
## le colonne, le tattiche o le regole del gioco, così partite diverse non si mescolano.

const INTERVALLO := 0.1
const CARTELLA := "ninja-game-dati/raccolta_1"
## Finisce in elenco_partite.csv. Da aumentare quando cambiano le regole, le tattiche o le colonne.
const VERSIONE := 1

@export var attivo := true           ## false: si gioca senza registrare
static var codice_giocatore := ""    ## lo sceglie la schermata SceltaBoss; resta finché il gioco è aperto
var cartella := cartella_dati()

var _esecutore: EsecutoreTattiche
var _giocatore: Giocatore
var _stile: StileGiocatore
var _file: FileAccess
var _partita := ""
var _azioni: Array = []              ## azioni di cui si scrive la ricarica
var _tempo := 0.0
var _al_prossimo := 0.0
var _numero_scelte := 0
var _numero_conferme := 0
var _pozioni_iniziali := 0
# memoria: le ultime tattiche e le ultime azioni fatte
var _in_corso := "nessuna"
var _scelte: Array[String] = ["nessuna", "nessuna"]    ## [precedente, penultima] rispetto a quella in corso
var _da_scelta := 0.0
var _danni_fatti := 0.0               ## dal giocatore al boss da quando c'è la tattica in corso, in % della vita massima
var _danni_subiti := 0.0              ## dal giocatore, come sopra
var _ultima_vita_boss := 0
var _ultime_azioni: Array[String] = ["nessuna", "nessuna"]
var _da_azione := 99.0


## Documenti/<CARTELLA>
static func cartella_dati() -> String:
	return OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join(CARTELLA)


## Il codice dopo il più alto già registrato in elenco_partite.csv (G01 se non ce n'è nessuno)
static func prossimo_codice() -> String:
	var massimo := 0
	var elenco := FileAccess.open(cartella_dati().path_join("elenco_partite.csv"), FileAccess.READ)
	if elenco:
		var intestazione := elenco.get_csv_line()
		var colonna := intestazione.find("giocatore")
		while colonna >= 0 and not elenco.eof_reached():
			var riga := elenco.get_csv_line()
			if riga.size() > colonna and codice_valido(riga[colonna]):
				massimo = maxi(massimo, riga[colonna].substr(1).to_int())
	return "G%02d" % (massimo + 1)


static func codice_valido(codice: String) -> bool:
	return codice.length() >= 3 and codice.begins_with("G") and codice.substr(1).is_valid_int()


func _ready() -> void:
	process_physics_priority = -2    # registra prima che l'esecutore decida


func inizia(esecutore: EsecutoreTattiche, giocatore: Giocatore, stile: StileGiocatore) -> void:
	if not attivo:
		return
	_esecutore = esecutore
	_giocatore = giocatore
	_stile = stile
	_azioni = TatticheBoss.azioni_usate(esecutore.id_boss)
	_partita = "%s_%s" % [Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"), esecutore.id_boss]
	_pozioni_iniziali = giocatore.pozioni
	_ultima_vita_boss = esecutore.boss.current_health
	giocatore.danno_subito.connect(func(quantita): _danni_subiti += 100.0 * quantita / giocatore.vita_max)
	esecutore.scelta_fatta.connect(_on_scelta_fatta)
	esecutore.scelta_confermata.connect(_on_scelta_confermata)
	esecutore.boss.azione_terminata.connect(_on_azione_finita)


## Da chiamare a fine partita. esito: "vince_boss", "vince_giocatore" o "interrotta"
func finisci(esito: String) -> void:
	if _file == null:
		return
	_file.close()
	_file = null
	var percorso := cartella.path_join("elenco_partite.csv")
	var nuovo := not FileAccess.file_exists(percorso)
	var elenco := FileAccess.open(percorso, FileAccess.WRITE if nuovo else FileAccess.READ_WRITE)
	if elenco == null:
		push_error("Addestramento: non riesco a scrivere " + percorso)
		return
	elenco.seek_end()
	if nuovo:
		elenco.store_csv_line(["partita", "boss", "giocatore", "durata", "esito", "scelte", "vita_boss", "vita_giocatore",
			"conferme", "cure_usate", "versione"])
	elenco.store_csv_line([_partita, _esecutore.id_boss, codice_giocatore, _num(_tempo), esito, str(_numero_scelte), _num(_vita_boss()), _num(_vita_giocatore()),
			str(_numero_conferme), str(_cure_usate()), str(VERSIONE)])


func _exit_tree() -> void:
	finisci("interrotta")


func _physics_process(delta: float) -> void:
	if _file == null:
		return
	_tempo += delta
	_da_scelta += delta
	_da_azione = minf(_da_azione + delta, 99.0)
	_al_prossimo -= delta
	if _al_prossimo <= 0.0:
		_al_prossimo += INTERVALLO
		_scrivi(_esecutore.tattica, false)


func _on_scelta_fatta(id: String) -> void:
	if _file == null and not _apri():
		return
	_numero_scelte += 1
	_scrivi(id, true)


func _on_scelta_confermata() -> void:
	if _file == null:
		return
	_numero_conferme += 1
	_scrivi(_esecutore.tattica, false, true)


func _on_azione_finita(azione: Nemico.Azione) -> void:
	_ultime_azioni = [Nemico.Azione.keys()[azione], _ultime_azioni[0]]
	_da_azione = 0.0


## Il file nasce con la prima scelta, così le partite mai cominciate non lasciano niente
func _apri() -> bool:
	if _tempo > 0.0:
		return false   # partita già finita
	DirAccess.make_dir_recursive_absolute(cartella.path_join("partite"))
	_file = FileAccess.open(cartella.path_join("partite").path_join(_partita + ".csv"), FileAccess.WRITE)
	if _file == null:
		push_error("Addestramento: non riesco a scrivere in " + cartella)
		return false
	var colonne := ["partita", "boss", "giocatore", "tempo", "scelta", "nuova_scelta", "dist_giocatore", "dist_muro",
		"vita_boss", "vita_giocatore", "giocatore_attacca", "giocatore_schiva", "giocatore_para",
		"giocatore_lancia", "tempo_da_colpo", "boss_occupato", "giocatore_fermo_da"]
	# ultimi 10 secondi (vedi stile_giocatore.gd)
	for dato in _stile.dati():
		colonne.append("stile_" + dato)
	for azione in _azioni:
		colonne.append("ricarica_" + Nemico.Azione.keys()[azione].to_lower())
	colonne.append_array(["scelta_precedente", "penultima_scelta", "tempo_da_scelta",
		"ultima_azione", "penultima_azione", "tempo_da_ultima_azione",
		"conferma", "tattica_in_corso", "danni_fatti_da_scelta", "danni_subiti_da_scelta", "cure_usate"])
	_file.store_csv_line(colonne)
	return true


func _scrivi(scelta: String, nuova: bool, conferma := false) -> void:
	var cambiata := scelta != _in_corso
	var tattica_in_corso := _in_corso    # prima della scelta
	_conta_danni_boss()
	if cambiata:
		_scelte = [_in_corso, _scelte[0]]
		_in_corso = scelta
	var boss := _esecutore.boss
	var riga := [_partita, _esecutore.id_boss, codice_giocatore, _num(_tempo), scelta, _bit(nuova),
		_num(boss.distanza_bersaglio()), _num(_esecutore.distanza_muro()), _num(_vita_boss()), _num(_vita_giocatore()),
		_bit(_giocatore.in_attacco), _bit(_giocatore.in_schivata), _bit(_giocatore.in_parata),
		_bit(_giocatore.in_lancio_leggero), _num(boss.percepito(&"tempo_da_colpo", 99.0)), _bit(boss.occupato), _num(_stile.fermo_da)]
	for valore in _stile.dati().values():
		riga.append(_num(valore))
	for azione in _azioni:
		riga.append(_num(boss.attesa(azione)))
	riga.append_array([_scelte[0], _scelte[1], _num(_da_scelta), _ultime_azioni[0], _ultime_azioni[1], _num(_da_azione),
		_bit(conferma), tattica_in_corso, _num(_danni_fatti), _num(_danni_subiti), str(_cure_usate())])
	_file.store_csv_line(riga)
	_file.flush()                    # se il gioco si chiude male i dati restano
	if cambiata:
		_da_scelta = 0.0             # da qui contano il tempo e i danni della nuova scelta
		_danni_fatti = 0.0
		_danni_subiti = 0.0


## La vita del boss scende soltanto: quanto è scesa dall'ultimo controllo sono i danni fatti
func _conta_danni_boss() -> void:
	var boss := _esecutore.boss
	_danni_fatti += 100.0 * (_ultima_vita_boss - boss.current_health) / boss.max_health
	_ultima_vita_boss = boss.current_health


func _cure_usate() -> int:
	return _pozioni_iniziali - _giocatore.pozioni


func _vita_boss() -> float:
	return maxf(0.0, float(_esecutore.boss.current_health) / _esecutore.boss.max_health)


func _vita_giocatore() -> float:
	return maxf(0.0, float(_giocatore.vita) / _giocatore.vita_max)


func _num(valore: float) -> String:
	return "%.3f" % valore


func _bit(valore: bool) -> String:
	return "1" if valore else "0"
