extends Control
## Schermata di game over: si apre quando il giocatore muore nel tutorial e nei livelli 1 e 2
## (la apre LivelloBase.game_over). Mette in pausa il gioco e propone:
##   Riprova          → ricomincia il livello (o il tutorial) da capo
##   Menu principale  → torna al titolo
## Nell'addestramento non c'è: lì la partita ricomincia da sola.

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"

@onready var finestra: CanvasLayer = $Finestra
@onready var riprova: Button = $Finestra/Pannello/Colonna/Riprova


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	finestra.visible = false
	riprova.pressed.connect(_esci.bind(""))
	$Finestra/Pannello/Colonna/MenuPrincipale.pressed.connect(_esci.bind(MENU_PRINCIPALE))
	UtilitaMenu.collega_suono_focus(self, $switch_focus)


func apri() -> void:
	finestra.visible = true
	get_tree().paused = true
	Musica.attenua("menu", true)
	riprova.grab_focus.call_deferred()


func aperto() -> bool:
	return finestra.visible


## `scena` vuota = ricomincia la scena attuale
func _esci(scena: String) -> void:
	get_tree().paused = false
	Musica.attenua("menu", false)
	if scena == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(scena)
