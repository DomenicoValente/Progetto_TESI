class_name LivelloBase
extends Node2D
## Parti comuni a tutti i livelli con un boss (tutorial, livello 1, livello 2):
## limiti della telecamera, barra della vita del boss, musica, ripartenza e game over.
## Il livello deve avere i nodi Giocatore (con Camera2D) e BarraBoss/Vita, e nel suo
## _ready() deve chiamare prepara_livello().

## Musica: sempre la traccia di combattimento (letta dall'autoload Musica)
var musica_fissa := "combattimento"
var boss: Nemico
var _game_over: Control   ## la schermata, creata quando il giocatore muore

@onready var giocatore: Giocatore = $Giocatore
@onready var barra_boss: CanvasLayer = $BarraBoss
@onready var vita_boss: ProgressBar = $BarraBoss/Vita


## `limiti`: la zona in pixel che la telecamera può mostrare
func prepara_livello(boss_del_livello: Nemico, limiti: Rect2i) -> void:
	boss = boss_del_livello
	vita_boss.max_value = boss.max_health
	var cam: Camera2D = giocatore.get_node("Camera2D")
	cam.limit_left = limiti.position.x
	cam.limit_top = limiti.position.y
	cam.limit_right = limiti.end.x
	cam.limit_bottom = limiti.end.y


func _process(_delta: float) -> void:
	if barra_boss.visible:
		vita_boss.value = boss.current_health


## Ricomincia il livello da capo dopo `attesa` secondi
func ricomincia(attesa: float) -> void:
	await get_tree().create_timer(attesa).timeout
	if _game_over == null:   # se nel frattempo è morto il giocatore, decide la schermata di game over
		get_tree().reload_current_scene()


## Il giocatore è morto: dopo `attesa` secondi (l'animazione della morte) si apre il game over
func game_over(attesa: float) -> void:
	_game_over = load("res://ui/game_over/game_over.tscn").instantiate()
	add_child(_game_over)
	await get_tree().create_timer(attesa).timeout
	_game_over.apri()
