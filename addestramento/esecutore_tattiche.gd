class_name EsecutoreTattiche
extends Node
## Porta a termine la tattica data a un boss. È il piccolo "albero" intorno
## alla scelta da imparare, e non cambia tra persona e TBT. Quando il boss è libero prova, in ordine:
##   1. risposta dopo una schivata, se ce n'è una in corso → azione successiva
##   2. reazioni  → schiva un attacco da vicino; se non può schivare punisce lo spam e indietreggia
##                  appena colpito (se la tattica lo prevede);
##                  risponde a un lanciabile in arrivo
##   3. tattica   → la prima regola possibile (non durante la pausa tra due attacchi)
##   4. movimento → tiene la distanza voluta dalla tattica
## Una tattica può avere una fase difensiva ("difensiva"): l'esecutore passa da una fase all'altra
## dopo un tempo a caso ("alterna"), quindi a intervalli irregolari.
## Chi decide chiama solo scegli(id): adesso una persona (menu_tattiche.gd), poi il TBT.
## Il boss usa esegui(), come con il suo Behavior Tree, quindi con le stesse regole.

signal scelta_fatta(id: String)      ## emesso PRIMA di applicare la scelta: lo stato è quello visto da chi ha deciso
signal scelta_confermata()           ## chi decide ha guardato lo stato e ha lasciato la tattica com'è

const A := Nemico.Azione
## Azioni per spostarsi: non fanno partire la pausa tra gli attacchi e non la aspettano
const SPOSTAMENTI := [A.SCHIVA, A.SCATTO, A.CATENA_SCATTI]
const PORTATA_ATTACCO := 22.0        ## dopo una schivata attacca solo se il giocatore è così vicino
const TEMPO_SCOPERTO := 0.5          ## secondi dopo una schivata o una parata in cui il giocatore è scoperto
const TEMPO_PASSIVO := 2.0           ## secondi senza attacchi né lanci per la condizione GIOCATORE_PASSIVO
const TEMPO_AGGRESSIVO := 2.0        ## secondi dall'ultimo attacco per la condizione GIOCATORE_AGGRESSIVO
const TEMPO_LANCIO := 3.0            ## secondi dall'ultimo lancio per la condizione GIOCATORE_LANCIA
const TOLLERANZA := 12.0             ## pixel di scarto ammessi dalla distanza da tenere
const DISTANZA_ADDOSSO := 20.0       ## con distanza 0: più vicino di così gira intorno invece di inseguire
const DISTANZA_SPAM := 30.0          ## come la schivata del BT del Maestro Ninja: attaccato da così vicino
const TEMPO_COLPITO := 0.4           ## secondi dopo un colpo subito in cui indietreggia (come nel BT del Maestro Ninja)

var boss: Nemico
var id_boss := ""                    ## "katana" o "ninja" (chiavi di TatticheBoss.BOSS)
var tattica := ""                    ## id della tattica attiva ("" = nessuna: il boss aspetta)
var arena := Rect2()                 ## la stanza, in pixel (per i dati: distanza dal muro)

var _sequenza: Array = []            ## azioni ancora da fare dopo una schivata
var _pausa := 0.0                    ## secondi prima del prossimo attacco
var _difesa := false                 ## il giocatore sta schivando o parando
var _scoperto := 0.0                 ## secondi in cui resta scoperto
var _da_attacco := 99.0              ## secondi dall'ultimo attacco del giocatore
var _da_lancio := 99.0               ## secondi dall'ultimo lancio del giocatore
var _attacco_visto := false          ## per ogni attacco del giocatore si decide una volta sola se schivare
var _vuole_schivare := false
var _difensiva := false              ## fase difensiva della tattica (se ne ha una)
var _tempo_fase := 0.0               ## secondi prima di cambiare fase


func _ready() -> void:
	process_physics_priority = -1    # decide prima che il boss si muova


## Prende il posto del Behavior Tree di `nuovo_boss`, che resta spento
func prendi(nuovo_boss: Nemico, id: String, stanza: Rect2) -> void:
	boss = nuovo_boss
	id_boss = id
	arena = stanza
	tattica = ""
	_sequenza = []
	if boss.bt_player:
		boss.bt_player.active = false
	boss.azione_interrotta.connect(_on_azione_interrotta)
	boss.azione_terminata.connect(_on_azione_terminata)
	var giocatore: Giocatore = get_tree().get_first_node_in_group("player")
	giocatore.azione_iniziata.connect(_on_azione_giocatore)


## Nuova scelta. Vale da quando il boss finisce l'azione che sta facendo.
func scegli(id: String) -> void:
	scelta_fatta.emit(id)
	_sequenza = []
	tattica = id
	_pausa = 0.0
	_difensiva = false
	_tempo_fase = _durata_fase(TatticheBoss.scelta(id_boss, id))


## Pausa aperta e chiusa senza cambiare: il boss continua come prima, ma anche questa è una decisione
func conferma() -> void:
	scelta_confermata.emit()


## Pixel dal boss al muro più vicino
func distanza_muro() -> float:
	var p := boss.global_position
	return minf(minf(p.x - arena.position.x, arena.end.x - p.x), minf(p.y - arena.position.y, arena.end.y - p.y))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(boss) or boss.is_dead or tattica == "":
		return
	var dati := _dati_attivi(delta)
	_pausa = maxf(0.0, _pausa - delta)
	_da_attacco += delta
	_da_lancio += delta
	_osserva_attacco(dati)
	_osserva_difesa(delta)
	if boss.occupato or _continua_sequenza() or _reagisci(dati) or _attacca(dati):
		return
	_muovi(dati["distanza"])


## Manopole della tattica nella fase attuale; se la tattica alterna le fasi, cambia quando è ora
func _dati_attivi(delta: float) -> Dictionary:
	var dati := TatticheBoss.scelta(id_boss, tattica)
	if not dati.has("difensiva"):
		return dati
	_tempo_fase -= delta
	if _tempo_fase <= 0.0:
		_difensiva = not _difensiva
		_tempo_fase = _durata_fase(dati)
	if not _difensiva:
		return dati
	var fase := dati.duplicate()
	fase.merge(dati["difensiva"], true)
	return fase


func _durata_fase(dati: Dictionary) -> float:
	var alterna: Array = dati.get("alterna", [0.0, 0.0])
	return randf_range(alterna[0], alterna[1])


## Appena il giocatore attacca si decide se schivare: la probabilità vale per l'attacco intero
func _osserva_attacco(dati: Dictionary) -> void:
	var attacca: bool = is_instance_valid(boss.bersaglio) and boss.bersaglio.get("in_attacco") == true
	if attacca and not _attacco_visto:
		_vuole_schivare = randf() < dati["schivata"]
	elif not attacca:
		_vuole_schivare = false
	_attacco_visto = attacca


## Finita una schivata o una parata, il giocatore per un attimo non può rifarla
func _osserva_difesa(delta: float) -> void:
	var difesa: bool = is_instance_valid(boss.bersaglio) and (boss.bersaglio.get("in_schivata") == true or boss.bersaglio.get("in_parata") == true)
	_scoperto = TEMPO_SCOPERTO if _difesa and not difesa else maxf(0.0, _scoperto - delta)
	_difesa = difesa


func _continua_sequenza() -> bool:
	while not _sequenza.is_empty():
		var azione: Nemico.Azione = _sequenza.pop_front()
		if azione == A.ATTACCA and boss.distanza_bersaglio() > PORTATA_ATTACCO:
			break   # il giocatore non è più a portata
		if not boss.esegui(azione):
			break
		return true
	_sequenza = []
	return false


func _reagisci(dati: Dictionary) -> bool:
	if _vuole_schivare and boss.distanza_bersaglio() < TatticheBoss.BOSS[id_boss]["distanza_schivata"] and boss.esegui(A.SCHIVA):
		_sequenza = dati["dopo_schivata"].duplicate()
		return true
	if _risponde_allo_spam(dati.get("punisce_spam", [])):
		return true
	if dati.get("indietreggia_se_colpito", false) and boss.percepito(&"tempo_da_colpo", 99.0) < TEMPO_COLPITO:
		return boss.esegui(A.INDIETREGGIA)
	if dati["contro_lanci"].is_empty() or not boss.lancio_in_arrivo():
		return false
	for azione in dati["contro_lanci"]:
		if boss.esegui(azione):
			return true
	return false


## Il giocatore attacca da vicino e la schivata è in ricarica: prova le azioni date, in ordine
## (il fendente solo se il giocatore è a portata)
func _risponde_allo_spam(azioni: Array) -> bool:
	if azioni.is_empty() or not boss.percepito(&"giocatore_attacca", false) or boss.percepito(&"puo_schivare", true):
		return false
	var distanza := boss.distanza_bersaglio()
	if distanza >= DISTANZA_SPAM:
		return false
	for azione in azioni:
		if (azione != A.ATTACCA or distanza < PORTATA_ATTACCO) and boss.esegui(azione):
			return true
	return false


func _attacca(dati: Dictionary) -> bool:
	var distanza := boss.distanza_bersaglio()
	for regola in dati["regole"]:
		if _pausa > 0.0 and not regola[0] in SPOSTAMENTI:
			continue
		if distanza >= regola[1] and distanza <= regola[2] and _vale(regola) and boss.esegui(regola[0]):
			return true
	return false


func _vale(regola: Array) -> bool:
	if regola.size() < 4:
		return true
	match regola[3]:
		TatticheBoss.GIOCATORE_SCOPERTO: return _scoperto > 0.0
		TatticheBoss.GIOCATORE_PASSIVO: return minf(_da_attacco, _da_lancio) > TEMPO_PASSIVO
		TatticheBoss.GIOCATORE_AGGRESSIVO: return _da_attacco < TEMPO_AGGRESSIVO
		TatticheBoss.GIOCATORE_LANCIA: return _da_lancio < TEMPO_LANCIO
	return false


func _muovi(distanza_voluta: float) -> void:
	var distanza := boss.distanza_bersaglio()
	if distanza_voluta <= 0.0:
		boss.esegui(A.INSEGUI if distanza > DISTANZA_ADDOSSO else A.AGGIRA)
	elif distanza > distanza_voluta + TOLLERANZA:
		boss.esegui(A.INSEGUI)
	elif distanza < distanza_voluta - TOLLERANZA:
		boss.esegui(A.INDIETREGGIA)
	else:
		boss.esegui(A.AGGIRA)


func _on_azione_giocatore(comando: String) -> void:
	if comando in StileGiocatore.ATTACCHI:
		_da_attacco = 0.0
	elif comando in StileGiocatore.LANCI:
		_da_lancio = 0.0


func _on_azione_terminata(azione: Nemico.Azione) -> void:
	if tattica != "" and not azione in SPOSTAMENTI:
		var pausa: Array = _dati_attivi(0.0)["pausa"]
		_pausa = randf_range(pausa[0], pausa[1])


func _on_azione_interrotta(_azione: Nemico.Azione) -> void:
	_sequenza = []
