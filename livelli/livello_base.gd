class_name LivelloBase
extends Node2D
## Parti comuni a tutti i livelli con un boss (tutorial, livello 1, livello 2):
## limiti della telecamera, barra della vita del boss, musica e ripartenza.
## Il livello deve avere i nodi Giocatore (con Camera2D) e BarraBoss/Vita, e nel suo
## _ready() deve chiamare prepara_livello().

## Musica: sempre la traccia di combattimento (letta dall'autoload Musica)
var musica_fissa := "combattimento"
var boss: Nemico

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
	get_tree().reload_current_scene()
