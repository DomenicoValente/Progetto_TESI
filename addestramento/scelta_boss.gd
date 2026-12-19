extends Control
## Prima schermata dell'addestramento: chi combatte e chi sceglie le tattiche (controller o
## tastiera), quale boss, menu principale. Si apre all'inizio e poi, durante la partita, con
## C (tastiera) oppure con Start / Options del controller di chi sceglie le tattiche.
## Codice giocatore: anonimo (G01, G02…), non si mostra e finisce nei file delle partite.
## All'avvio del gioco si prende il successivo a quelli già registrati; poi resta lo stesso
## (un giocatore fa più partite).

signal boss_scelto(id: String)

const MENU_PRINCIPALE := UtilitaMenu.MENU_PRINCIPALE

var comandi: ChiComanda
var annullabile := false             ## true a partita iniziata: si può chiudere e riprenderla

@onready var finestra: CanvasLayer = $Finestra
@onready var colonna: VBoxContainer = $Finestra/Pannello/Colonna


func _ready() -> void:
	finestra.visible = false
	for id in ["katana", "ninja"]:
		var pulsante: Button = colonna.get_node(id.capitalize())
		pulsante.text = TatticheBoss.BOSS[id]["nome"]
		pulsante.pressed.connect(_scegli.bind(id))
	colonna.get_node("Combatte").pressed.connect(func(): comandi.cambia_giocatore())
	colonna.get_node("Tattiche").pressed.connect(func(): comandi.cambia_boss())
	colonna.get_node("TornaAlMenu").pressed.connect(_torna_al_menu)
	UtilitaMenu.collega_suono_focus(self, $switch_focus)


func _unhandled_input(event: InputEvent) -> void:
	var tasto_giusto: bool = (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START) \
			or (event is InputEventKey and event.physical_keycode == KEY_C)
	var apre: bool = tasto_giusto and event.is_pressed() and not event.is_echo() and comandi.del_boss(event)
	if not finestra.visible:
		if not apre or get_tree().paused:
			return
		annullabile = true
		apri()
	elif annullabile and (apre or event.is_action_pressed("ui_cancel")):
		_chiudi()
	else:
		return
	get_viewport().set_input_as_handled()


func apri() -> void:
	finestra.visible = true
	get_tree().paused = true
	Musica.attenua("menu", true)
	if not comandi.cambiati.is_connected(_mostra_comandi):
		comandi.cambiati.connect(_mostra_comandi)
	_mostra_comandi()
	if Registratore.codice_giocatore == "":
		Registratore.codice_giocatore = Registratore.prossimo_codice()
	colonna.get_node("Katana").grab_focus()


func _mostra_comandi() -> void:
	var combatte: Button = colonna.get_node("Combatte")
	var tattiche: Button = colonna.get_node("Tattiche")
	combatte.text = comandi.nome(comandi.giocatore) + ": Giocatore"
	tattiche.text = comandi.nome(comandi.boss) + ": Tattiche"
	combatte.disabled = not comandi.si_puo_cambiare()
	tattiche.disabled = not comandi.due_controller()


func _chiudi() -> void:
	finestra.visible = false
	get_tree().paused = false
	Musica.attenua("menu", false)


func _scegli(id: String) -> void:
	_chiudi()
	boss_scelto.emit(id)


func _torna_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_PRINCIPALE)
