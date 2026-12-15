class_name EsecutoreTattiche
extends Node
## Porta a termine la scelta (tattica o catena) data a un boss. È il piccolo "albero" intorno
## alla scelta da imparare, e non cambia tra persona e TBT:
##   1. catena in corso → azione successiva
##   2. reazione        → schiva se il giocatore attacca da vicino
##   3. tattica         → la prima regola possibile
## Chi decide chiama solo scegli(id): adesso una persona (menu_tattiche.gd), poi il TBT.
## Il boss usa esegui(), come con il suo Behavior Tree, quindi con le stesse regole.

signal scelta_fatta(id: String)      ## emesso PRIMA di applicare la scelta: lo stato è quello visto da chi ha deciso

var boss: Nemico
var id_boss := ""                    ## "katana" o "ninja" (chiavi di TatticheBoss.BOSS)
var tattica := ""                    ## id della tattica attiva ("" = nessuna: il boss aspetta)
var catena := ""                     ## id della catena in corso ("" = nessuna)

var _azioni_catena: Array = []       ## azioni ancora da fare
var _catena_partita := false


func _ready() -> void:
	process_physics_priority = -1    # decide prima che il boss si muova


## Prende il posto del Behavior Tree di `nuovo_boss`, che resta spento
func prendi(nuovo_boss: Nemico, id: String) -> void:
	boss = nuovo_boss
	id_boss = id
	tattica = ""
	_fine_catena()
	if boss.bt_player:
		boss.bt_player.active = false
	boss.azione_interrotta.connect(func(_azione): if _catena_partita: _fine_catena())


## Quello che il boss sta facendo adesso: la catena in corso, altrimenti la tattica
func in_corso() -> String:
	return catena if catena != "" else tattica


## Nuova scelta. Vale da quando il boss finisce l'azione che sta facendo.
func scegli(id: String) -> bool:
	if attesa(id) > 0.0:
		return false
	scelta_fatta.emit(id)
	_fine_catena()
	if TatticheBoss.e_catena(id_boss, id):
		catena = id
		_azioni_catena = TatticheBoss.scelta(id_boss, id)["catena"].duplicate()
	else:
		tattica = id
	return true


## Secondi prima di poter fare una scelta (0 = subito): una catena aspetta tutte le sue azioni
func attesa(id: String) -> float:
	var massima := 0.0
	for azione in TatticheBoss.scelta(id_boss, id).get("catena", []):
		massima = maxf(massima, boss.attesa(azione))
	return massima


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(boss) or boss.is_dead or boss.occupato:
		return
	if catena != "":
		if not _azioni_catena.is_empty() and boss.esegui(_azioni_catena.pop_front()):
			_catena_partita = true
			return
		_fine_catena()
	var distanza := boss.distanza_bersaglio()
	if _giocatore_attacca() and distanza < TatticheBoss.BOSS[id_boss]["distanza_schivata"] and boss.esegui(Nemico.Azione.SCHIVA):
		return
	for regola in TatticheBoss.scelta(id_boss, tattica).get("regole", []):
		if distanza >= regola[1] and distanza <= regola[2] and _vale(regola) and boss.esegui(regola[0]):
			return
	if tattica == "":
		boss.esegui(Nemico.Azione.ATTENDI)


func _vale(regola: Array) -> bool:
	if regola.size() < 4:
		return true
	if regola[3] == TatticheBoss.FASE_2:
		return boss.current_health <= boss.max_health * 0.5
	return _giocatore_attacca()


func _giocatore_attacca() -> bool:
	return is_instance_valid(boss.bersaglio) and boss.bersaglio.get("in_attacco") == true


func _fine_catena() -> void:
	catena = ""
	_azioni_catena = []
	_catena_partita = false
