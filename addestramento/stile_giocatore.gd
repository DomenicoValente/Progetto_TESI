class_name StileGiocatore
extends Node
## Come sta giocando l'avversario: conta quello che ha fatto negli ultimi FINESTRA secondi di
## gioco. Serve a chi sceglie la tattica (persona o TBT), che così vede gli stessi dati.

const FINESTRA := 10.0               ## secondi
const PASSO := 0.1                   ## ogni quanto si misura la distanza
const ATTACCHI := ["attack", "attacco_caricato"]
const LANCI := ["lancia_leggero", "lancia_pesante"]

var fermo_da := 0.0                  ## secondi da cui il giocatore non si muove e non agisce

var _boss: Nemico
var _giocatore: Giocatore
var _tempo := 0.0
var _al_prossimo := 0.0
var _vita_boss := 0
var _eventi: Array = []              ## [tempo, tipo, valore], dal più vecchio


func _ready() -> void:
	process_physics_priority = -3    # prima del registratore e dell'esecutore


func osserva(boss: Nemico, giocatore: Giocatore) -> void:
	_boss = boss
	_giocatore = giocatore
	_vita_boss = boss.current_health
	giocatore.azione_iniziata.connect(_on_azione_iniziata)
	giocatore.danno_subito.connect(func(quantita): _aggiungi("danni_subiti", 100.0 * quantita / giocatore.vita_max))


## {"attacchi", "lanci", "schivate", "parate"} = quanti; "distanza_media" in pixel;
## "danni_fatti" e "danni_subiti" dal giocatore, in % della vita massima di chi li riceve
func dati() -> Dictionary:
	var d := {"attacchi": 0, "lanci": 0, "schivate": 0, "parate": 0, "distanza_media": 0.0, "danni_fatti": 0.0, "danni_subiti": 0.0}
	var misure := 0
	for evento in _eventi:
		d[evento[1]] += evento[2]
		if evento[1] == "distanza_media":
			misure += 1
	if misure > 0:
		d["distanza_media"] /= misure
	elif is_instance_valid(_boss):
		d["distanza_media"] = _boss.distanza_bersaglio()
	return d


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_boss) or not is_instance_valid(_giocatore):
		return
	_tempo += delta
	fermo_da = fermo_da + delta if _giocatore.velocity.length() < 1.0 and not _giocatore.occupato else 0.0
	if _boss.current_health < _vita_boss:
		_aggiungi("danni_fatti", 100.0 * (_vita_boss - _boss.current_health) / _boss.max_health)
	_vita_boss = _boss.current_health
	_al_prossimo -= delta
	if _al_prossimo <= 0.0:
		_al_prossimo += PASSO
		if is_finite(_boss.distanza_bersaglio()):   # all'inizio il boss non ha ancora visto il giocatore
			_aggiungi("distanza_media", _boss.distanza_bersaglio())
	while not _eventi.is_empty() and _eventi[0][0] < _tempo - FINESTRA:
		_eventi.pop_front()


func _on_azione_iniziata(comando: String) -> void:
	if comando in ATTACCHI:
		_aggiungi("attacchi", 1)
	elif comando in LANCI:
		_aggiungi("lanci", 1)
	else:
		_aggiungi({"schivata": "schivate", "parata": "parate"}[comando], 1)


func _aggiungi(tipo: String, valore: float) -> void:
	_eventi.append([_tempo, tipo, valore])
