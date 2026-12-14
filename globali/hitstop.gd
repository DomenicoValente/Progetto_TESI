extends Node
## Hitstop (autoload "Hitstop"): quando un colpo va a segno il gioco rallenta
## quasi fino a fermarsi per una frazione di secondo, così il colpo "si sente".
## Uso nel codice:  Hitstop.ferma(Hitstop.COLPO)
## Le durate sono in secondi reali (non rallentati).

const SCALA_TEMPO := 0.05        ## velocità del gioco durante l'hitstop (0 = fermo, 1 = normale)

const COLPO := 0.06              ## colpo di katana o lancia su un nemico
const COLPO_PESANTE := 0.09      ## colpo d'ascia
const COLPO_CARICATO := 0.05     ## ogni colpo dell'attacco caricato (sono tanti, quindi più breve)
const GIOCATORE_COLPITO := 0.08  ## il giocatore subisce un colpo
const PARATA := 0.15             ## parata riuscita

var _fine_ms := 0                ## quando deve finire l'hitstop in corso
var _ultimo := 0                 ## numero dell'ultimo hitstop avviato


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func ferma(durata: float) -> void:
	var fine := Time.get_ticks_msec() + int(durata * 1000.0)
	if fine <= _fine_ms:
		return                   # c'è già un hitstop più lungo in corso
	_fine_ms = fine
	_ultimo += 1
	var questo := _ultimo
	Engine.time_scale = SCALA_TEMPO
	# timer che ignora il rallentamento (ultimo argomento) e la pausa
	await get_tree().create_timer(durata, true, false, true).timeout
	if questo == _ultimo:        # nessun hitstop più lungo è partito nel frattempo
		Engine.time_scale = 1.0
		_fine_ms = 0
