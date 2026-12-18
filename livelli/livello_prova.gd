extends LivelloBase
## Livelli 1 e 2 (per ora): combattimento di prova contro un boss, in una stanza
## aperta di 40 x 40 tile da 16 px. Il boss parte subito.
##   Livello 1 → Maestro Ninja (boss del tutorial, albero ai/trees/boss_ninja.tres)
##   Livello 2 → Maestro della katana (albero ai/trees/boss_katana.tres)
## Se vince il giocatore suona il jingle di livello completato e il combattimento ricomincia
## da capo; se muore il giocatore si apre la schermata di game over.
## Muri visibili in alto e ai lati; in basso c'è solo un muro invisibile.
## W / Esc / Options aprono il menu in game (nodo MenuInGame), che mette in pausa.

const LIMITI_TELECAMERA := Rect2i(0, 0, 640, 640)   ## la stanza, in pixel: non si vede cosa c'è fuori
const ATTESA_RIPARTENZA := 2.0   ## secondi prima di ricominciare (o del game over)


func _ready() -> void:
	prepara_livello(get_tree().get_first_node_in_group("enemies"), LIMITI_TELECAMERA)
	boss.morto.connect(_on_boss_sconfitto)
	giocatore.morto.connect(game_over.bind(ATTESA_RIPARTENZA))


## Boss sconfitto: jingle di livello completato, poi il combattimento ricomincia
func _on_boss_sconfitto() -> void:
	Inventario.ricarica_tutto()   # livello completato: lanciabili di nuovo pieni
	var durata := Musica.livello_completato()
	ricomincia(maxf(ATTESA_RIPARTENZA, durata + 0.5))
