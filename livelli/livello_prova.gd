extends Node2D
## Livelli 1 e 2 (per ora): combattimento di prova contro un boss, in una stanza
## aperta di 40 x 40 tile da 16 px. Il boss parte subito.
##   Livello 1 → Maestro Ninja (boss del tutorial, albero ai/trees/boss_ninja.tres)
##   Livello 2 → Maestro della katana (albero ai/trees/boss_katana.tres)
## Quando il giocatore o il boss muore, il combattimento ricomincia da capo
## (se vince il giocatore, prima suona il jingle di livello completato).
## Muri visibili in alto e ai lati; in basso c'è solo un muro invisibile.
## W / Esc / Options aprono il menu in game (nodo MenuInGame), che mette in pausa.

const LATO_STANZA := 640   ## in pixel
const ATTESA_RIPARTENZA := 2.0   ## secondi prima di ricominciare

## Musica: stanza del boss → sempre la traccia di combattimento (letta dall'autoload Musica)
var musica_fissa := "combattimento"

@onready var boss: Nemico = get_tree().get_first_node_in_group("enemies")   ## il boss del livello
@onready var barra_boss: CanvasLayer = $BarraBoss
@onready var vita_boss: ProgressBar = $BarraBoss/Vita


func _ready() -> void:
	# la telecamera non deve mostrare cosa c'è fuori dalla stanza
	var cam: Camera2D = $Giocatore/Camera2D
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = LATO_STANZA
	cam.limit_bottom = LATO_STANZA
	vita_boss.max_value = boss.max_health
	boss.morto.connect(_on_boss_sconfitto)
	$Giocatore.morto.connect(_ricomincia)


func _process(_delta: float) -> void:
	vita_boss.value = boss.current_health


## Boss sconfitto: jingle di livello completato, poi il combattimento ricomincia
func _on_boss_sconfitto() -> void:
	Inventario.ricarica_tutto()   # livello completato: lanciabili di nuovo pieni
	var durata := Musica.livello_completato()
	_ricomincia(maxf(ATTESA_RIPARTENZA, durata + 0.5))


func _ricomincia(attesa: float = ATTESA_RIPARTENZA) -> void:
	await get_tree().create_timer(attesa).timeout
	get_tree().reload_current_scene()
