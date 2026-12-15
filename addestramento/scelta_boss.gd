extends Control
## Prima schermata dell'addestramento: quale boss, chi usa quale controller, menu principale.
## Si apre all'inizio e poi con Options del controller del boss.

signal boss_scelto(id: String)

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"

var controller: ControllerSeparati
var annullabile := false             ## true a partita iniziata: Options o Cerchio la riprendono

@onready var finestra: CanvasLayer = $Finestra
@onready var colonna: VBoxContainer = $Finestra/Pannello/Colonna


func _ready() -> void:
	finestra.visible = false
	for id in ["katana", "ninja"]:
		var pulsante: Button = colonna.get_node(id.capitalize())
		pulsante.text = TatticheBoss.BOSS[id]["nome"]
		pulsante.pressed.connect(_scegli.bind(id))
	colonna.get_node("Scambia").pressed.connect(func(): controller.scambia())
	colonna.get_node("TornaAlMenu").pressed.connect(_torna_al_menu)
	UtilitaMenu.collega_suono_focus(self, $switch_focus)


func _unhandled_input(event: InputEvent) -> void:
	var options: bool = controller != null and controller.del_boss(event) and event is InputEventJoypadButton \
			and event.pressed and event.button_index == JOY_BUTTON_START
	if not finestra.visible:
		if not options or get_tree().paused:
			return
		annullabile = true
		apri()
	elif annullabile and (options or event.is_action_pressed("ui_cancel")):
		_chiudi()
	else:
		return
	get_viewport().set_input_as_handled()


func apri() -> void:
	finestra.visible = true
	get_tree().paused = true
	Musica.attenua("menu", true)
	if not controller.cambiati.is_connected(_mostra_controller):
		controller.cambiati.connect(_mostra_controller)
	_mostra_controller()
	colonna.get_node("Katana").grab_focus()


func _mostra_controller() -> void:
	$Finestra/Pannello/Controller.text = controller.descrizione()
	colonna.get_node("Scambia").disabled = controller.giocatore == ControllerSeparati.NESSUNO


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
