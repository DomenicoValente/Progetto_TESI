extends Control
## Menu principale. Come in ADNS, ogni "pagina" del menu sta su un CanvasLayer
## della stessa scena e viene mostrata o nascosta:
##   CanvasLayer    → pagina principale (Gioca, Opzioni, Esci dal gioco)
##   gioca_MM       → scelta del livello (Tutorial, Livello 1, Livello 2)
##   options_MM     → opzioni, con i pulsanti in alto (Comandi, Suono, Indietro)
##   comandi_menu   → pannello dei comandi (sopra le opzioni)
##   suono_menu     → pannello dei volumi (sopra le opzioni)
## Esc / Cerchio (ui_cancel) torna sempre alla pagina precedente; dentro Comandi o Suono
## riporta prima al pulsante in alto.

const LIVELLI := {
	"tutorial": "res://livelli/tutorial.tscn",
	"livello_1": "res://livelli/livello_1.tscn",
	"livello_2": "res://livelli/livello_2.tscn",
}

@onready var menu_principale: VBoxContainer = $CanvasLayer/VboxMM
@onready var gioca_mm: CanvasLayer = $gioca_MM
@onready var options_mm: CanvasLayer = $options_MM
@onready var comandi_menu: CanvasLayer = $comandi_menu
@onready var suono_menu: CanvasLayer = $suono_menu


func _ready() -> void:
	gioca_mm.visible = false
	options_mm.visible = false
	comandi_menu.visible = false
	suono_menu.visible = false
	$CanvasLayer/VboxMM/Gioca.grab_focus()
	Inventario.ricarica_tutto()   # si torna al menu (livello finito o "torna al menu"): lanciabili pieni
	$musica_menu.play()
	$musica_menu.finished.connect($musica_menu.play)   # la musica riparte in loop
	_imposta_slider_volume()
	# collegamenti del focus tra la riga in alto delle opzioni (Comandi, Suono, Indietro) e i
	# sottomenu: stanno su CanvasLayer diversi, quindi Godot non li trova da solo
	var schema: SchemaComandi = $comandi_menu/Panel/SchemaComandi
	schema.collega($options_MM/Panel/HBoxContainer/Comandi, null)       # dalle schede, su → Comandi
	schema.modalita_cambiata.connect(func(_scheda): _collega_riga_opzioni())
	var primo_slider: HSlider = $suono_menu/Panel/GridVolumi/SliderGenerale
	primo_slider.focus_neighbor_top = primo_slider.get_path_to($options_MM/Panel/HBoxContainer/Suono)
	# effetto sonoro del menu, come in ADNS: un suono quando cambia il pulsante selezionato
	var coda: Array[Node] = [self]
	while coda.size() > 0:
		var nodo: Node = coda.pop_front()
		for figlio in nodo.get_children():
			if figlio is Button:
				figlio.focus_entered.connect($switch_focus.play)
			coda.append(figlio)


## Esc riporta indietro di una pagina
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if options_mm.visible:
		# dentro Comandi o Suono: si torna al pulsante in alto; altrimenti si esce dalle opzioni
		var focus := get_viewport().gui_get_focus_owner()
		if focus and comandi_menu.is_ancestor_of(focus):
			comandi_menu.visible = false
			_collega_riga_opzioni()
			$options_MM/Panel/HBoxContainer/Comandi.grab_focus()
		elif focus and suono_menu.is_ancestor_of(focus):
			suono_menu.visible = false
			_collega_riga_opzioni()
			$options_MM/Panel/HBoxContainer/Suono.grab_focus()
		else:
			_on_indietro_opzioni_pressed()
	elif gioca_mm.visible:
		_on_indietro_gioca_pressed()
	get_viewport().set_input_as_handled()


# ---------------------------------- PAGINA PRINCIPALE ----------------------------------

func _on_gioca_pressed() -> void:
	menu_principale.visible = false   # i pulsanti sotto non devono poter prendere il focus
	gioca_mm.visible = true
	$gioca_MM/Panel/VBoxLivelli/Tutorial.grab_focus()


func _on_opzioni_pressed() -> void:
	menu_principale.visible = false
	options_mm.visible = true
	$options_MM/Panel/HBoxContainer/Comandi.grab_focus()


func _on_esci_pressed() -> void:
	get_tree().quit()


# ---------------------------------- SCELTA DEL LIVELLO ----------------------------------

func _on_tutorial_pressed() -> void:
	_avvia_livello("tutorial")

func _on_livello_1_pressed() -> void:
	_avvia_livello("livello_1")

func _on_livello_2_pressed() -> void:
	_avvia_livello("livello_2")


func _avvia_livello(nome: String) -> void:
	get_tree().change_scene_to_file(LIVELLI[nome])


func _on_indietro_gioca_pressed() -> void:
	gioca_mm.visible = false
	menu_principale.visible = true
	$CanvasLayer/VboxMM/Gioca.grab_focus()


# ---------------------------------- OPZIONI ----------------------------------

func _on_comandi_pressed() -> void:
	suono_menu.visible = false
	comandi_menu.visible = true
	_collega_riga_opzioni()


func _on_suono_pressed() -> void:
	comandi_menu.visible = false
	suono_menu.visible = true
	_collega_riga_opzioni()
	$suono_menu/Panel/GridVolumi/SliderGenerale.grab_focus()


func _on_indietro_opzioni_pressed() -> void:
	comandi_menu.visible = false
	suono_menu.visible = false
	options_mm.visible = false
	menu_principale.visible = true
	$CanvasLayer/VboxMM/Opzioni.grab_focus()


# ---------------------------------- VOLUMI ----------------------------------
# Gli slider vanno da 0 a 1 e regolano i bus audio "Master", "Musica" ed "Effetti"
# (definiti in default_bus_layout.tres). Per ora i valori non vengono salvati.

func _imposta_slider_volume() -> void:
	$suono_menu/Panel/GridVolumi/SliderGenerale.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	$suono_menu/Panel/GridVolumi/SliderMusica.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")))
	$suono_menu/Panel/GridVolumi/SliderEffetti.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effetti")))


func _imposta_volume(nome_bus: String, valore: float) -> void:
	var bus := AudioServer.get_bus_index(nome_bus)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(valore, 0.0001)))
	AudioServer.set_bus_mute(bus, valore <= 0.0)

func _on_slider_generale_value_changed(valore: float) -> void:
	_imposta_volume("Master", valore)

func _on_slider_musica_value_changed(valore: float) -> void:
	_imposta_volume("Musica", valore)

func _on_slider_effetti_value_changed(valore: float) -> void:
	_imposta_volume("Effetti", valore)


## Freccia giù dalla riga Comandi / Suono / Indietro: va nel sottomenu aperto
## (la scheda mostrata dei comandi oppure il primo volume); se non ce n'è nessuno, resta lì.
func _collega_riga_opzioni() -> void:
	var sotto: Control = null
	if comandi_menu.visible:
		sotto = $comandi_menu/Panel/SchemaComandi.scheda_attiva()
	elif suono_menu.visible:
		sotto = $suono_menu/Panel/GridVolumi/SliderGenerale
	for pulsante in $options_MM/Panel/HBoxContainer.get_children():
		pulsante.focus_neighbor_bottom = pulsante.get_path_to(sotto) if sotto else NodePath("")
