extends Control
## Schermata di game over: si apre quando il giocatore muore nel tutorial e nei livelli 1 e 2
## (la apre LivelloBase.game_over). Mette in pausa il gioco e propone:
##   Riprova          → ricomincia il livello (o il tutorial) da capo
##   Menu principale  → torna al titolo
## Nell'addestramento la stessa schermata fa da "fine prova": titolo con chi ha vinto,
## "Riprova" (stesso boss, da capo), "Torna all'addestramento" (scelta del boss) e
## "Torna al menu principale".

const ROSSO := Color(0.95, 0.35, 0.3)
const ORO := UtilitaMenu.ORO

const MENU_PRINCIPALE := UtilitaMenu.MENU_PRINCIPALE

@onready var finestra: CanvasLayer = $Finestra
@onready var riprova: Button = $Finestra/Pannello/Colonna/Riprova
@onready var titolo: Label = $Finestra/Pannello/Titolo
var _al_riprova := Callable()   ## cosa fa Riprova; vuoto = ricomincia la scena attuale


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	finestra.visible = false
	riprova.pressed.connect(_esci.bind(""))
	$Finestra/Pannello/Colonna/MenuPrincipale.pressed.connect(_esci.bind(MENU_PRINCIPALE))
	UtilitaMenu.collega_suono_focus(self, $switch_focus)


## Senza argomenti è il game over. `al_riprova` sostituisce il riavvio della scena.
func apri(testo_titolo := "Hai perso", testo_riprova := "Riprova", colore := ROSSO, al_riprova := Callable()) -> void:
	titolo.text = testo_titolo
	titolo.add_theme_color_override("font_color", colore)
	riprova.text = testo_riprova
	_al_riprova = al_riprova
	finestra.visible = true
	get_tree().paused = true
	Musica.attenua("menu", true)
	riprova.grab_focus.call_deferred()


func aperto() -> bool:
	return finestra.visible


## Aggiunge "Torna all'addestramento" sotto Riprova (solo nell'addestramento)
func aggiungi_torna_addestramento(azione: Callable) -> void:
	var colonna: VBoxContainer = $Finestra/Pannello/Colonna
	var pulsante := Button.new()
	pulsante.text = "Torna all'addestramento"
	colonna.add_child(pulsante)
	colonna.move_child(pulsante, 1)
	pulsante.focus_entered.connect($switch_focus.play)
	pulsante.pressed.connect(func(): _riprendi(); azione.call())
	colonna.get_node("MenuPrincipale").text = "Torna al menu principale"
	colonna.offset_left = 40.0      # più larga per i testi più lunghi
	colonna.offset_right = 280.0
	$Finestra/Pannello.offset_bottom += 40.0


func _riprendi() -> void:
	get_tree().paused = false
	Musica.attenua("menu", false)


## `scena` vuota = ricomincia la scena attuale
func _esci(scena: String) -> void:
	_riprendi()
	if scena == "" and _al_riprova.is_valid():
		_al_riprova.call()
	elif scena == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(scena)
