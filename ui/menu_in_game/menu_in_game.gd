extends Control
## Menu in game (pausa). Si apre con W / Esc / Options e mette in pausa il gioco.
## Come in ADNS, ogni "pagina" sta su un CanvasLayer della stessa scena:
##   menu_pausa    → colonna a sinistra (Arma, Leggeri, Pesanti, Opzioni) e,
##                   a destra, il contenuto della voce selezionata
##   suono_menu    → volumi (aperto da Opzioni → Suono)
##   comandi_menu  → tabella dei comandi (aperta da Opzioni → Comandi)
##
## Navigazione: frecce / croce direzionale / levetta per muoversi, Invio / Croce (A) per scegliere,
## Esc / Cerchio (B) per tornare indietro, W / Options per chiudere tutto.
## Il nodo lavora anche a gioco in pausa (process_mode = ALWAYS).

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"

const TITOLI := {"armi": "Armi", "leggero": "Lanciabili leggeri",
	"pesante": "Lanciabili pesanti", "opzioni": "Opzioni"}
const COLORE_IN_USO_SFONDO := Color(0.66, 0.42, 0.1)
const COLORE_NON_ATTIVO := Color(1, 1, 1, 0.45)

@onready var menu_pausa: CanvasLayer = $menu_pausa
@onready var suono_menu: CanvasLayer = $suono_menu
@onready var comandi_menu: CanvasLayer = $comandi_menu

@onready var categorie := {
	"armi": $menu_pausa/Pannello/Colonna/Arma,
	"leggero": $menu_pausa/Pannello/Colonna/Leggeri,
	"pesante": $menu_pausa/Pannello/Colonna/Pesanti,
	"opzioni": $menu_pausa/Pannello/Colonna/Opzioni,
}
@onready var liste := {
	"armi": $menu_pausa/Pannello/Contenuto/ListaArmi,
	"leggero": $menu_pausa/Pannello/Contenuto/ListaLeggeri,
	"pesante": $menu_pausa/Pannello/Contenuto/ListaPesanti,
	"opzioni": $menu_pausa/Pannello/Contenuto/ListaOpzioni,
}
@onready var titolo_sezione: Label = $menu_pausa/Pannello/Contenuto/TitoloSezione

@onready var slider_generale: HSlider = $suono_menu/Pannello/GridVolumi/SliderGenerale
@onready var slider_musica: HSlider = $suono_menu/Pannello/GridVolumi/SliderMusica
@onready var slider_effetti: HSlider = $suono_menu/Pannello/GridVolumi/SliderEffetti

var sezione := "armi"          ## voce della colonna di sinistra mostrata a destra
var _stile_in_uso: StyleBoxFlat
var _stile_attivo: StyleBox      ## voce della colonna di cui si sta guardando il contenuto


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nascondi_tutto()

	# stile della riga "in uso" (arma equipaggiata / lanciabile selezionato): sfondo ambra.
	# Il bordo dorato invece indica il pulsante selezionato in quel momento (focus).
	_stile_in_uso = (get_theme_stylebox("normal", "Button") as StyleBoxFlat).duplicate()
	_stile_in_uso.bg_color = COLORE_IN_USO_SFONDO
	_stile_attivo = get_theme_stylebox("pressed", "Button")

	_costruisci_righe_armi()
	_costruisci_righe_lanciabili(Inventario.LEGGERO)
	_costruisci_righe_lanciabili(Inventario.PESANTE)
	Inventario.lanciabile_cambiato.connect(func(_o): _aggiorna_righe())
	Inventario.quantita_cambiata.connect(func(_o): _aggiorna_righe())

	for nome in categorie:
		var pulsante: Button = categorie[nome]
		pulsante.focus_entered.connect(_mostra_sezione.bind(nome))
		pulsante.pressed.connect(_entra_nella_lista.bind(nome))
		_collega_lista(nome)
	_collega_in_cerchio(categorie.values())

	$menu_pausa/Pannello/Contenuto/ListaOpzioni/TornaAlTitolo.pressed.connect(_on_torna_al_titolo)
	$menu_pausa/Pannello/Contenuto/ListaOpzioni/Suono.pressed.connect(_apri_sottomenu.bind(suono_menu))
	$menu_pausa/Pannello/Contenuto/ListaOpzioni/Comandi.pressed.connect(_apri_sottomenu.bind(comandi_menu))
	$suono_menu/Pannello/Indietro.pressed.connect(_chiudi_sottomenu)
	$comandi_menu/Pannello/Indietro.pressed.connect(_chiudi_sottomenu)
	# sottomenu: dall'alto si torna in basso e viceversa (il focus non resta mai bloccato)
	var indietro_suono: Button = $suono_menu/Pannello/Indietro
	slider_generale.focus_neighbor_top = slider_generale.get_path_to(indietro_suono)
	indietro_suono.focus_neighbor_bottom = indietro_suono.get_path_to(slider_generale)
	var schema: SchemaComandi = $comandi_menu/Pannello/SchemaComandi
	var indietro_comandi: Button = $comandi_menu/Pannello/Indietro
	schema.collega(indietro_comandi, indietro_comandi)
	schema.modalita_cambiata.connect(func(scheda: Button):
		indietro_comandi.focus_neighbor_top = indietro_comandi.get_path_to(scheda)
		indietro_comandi.focus_neighbor_bottom = indietro_comandi.get_path_to(scheda))
	indietro_comandi.focus_neighbor_top = indietro_comandi.get_path_to(schema.scheda_attiva())
	indietro_comandi.focus_neighbor_bottom = indietro_comandi.get_path_to(schema.scheda_attiva())
	slider_generale.value_changed.connect(_imposta_volume.bind("Master"))
	slider_musica.value_changed.connect(_imposta_volume.bind("Musica"))
	slider_effetti.value_changed.connect(_imposta_volume.bind("Effetti"))

	# effetto sonoro quando cambia il pulsante selezionato (come nel menu principale)
	var coda: Array[Node] = [self]
	while coda.size() > 0:
		var nodo: Node = coda.pop_front()
		for figlio in nodo.get_children():
			if figlio is Button or figlio is HSlider:
				figlio.focus_entered.connect($switch_focus.play)
			coda.append(figlio)


func aperto() -> bool:
	return menu_pausa.visible


# =====================================================================
#  APERTURA, CHIUSURA E "INDIETRO"
# =====================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not aperto():
		if get_tree().paused:
			return   # il gioco è già in pausa per altro (es. una finestra del tutorial)
		if event.is_action_pressed("menu"):
			apri()
			get_viewport().set_input_as_handled()
		return
	# Esc è sia "ui_cancel" sia "menu": dentro al menu vale come "indietro"
	if event.is_action_pressed("ui_cancel"):
		_indietro()
	elif event.is_action_pressed("menu"):
		chiudi()
	else:
		return
	get_viewport().set_input_as_handled()


func apri() -> void:
	menu_pausa.visible = true
	get_tree().paused = true
	Musica.attenua("menu", true)   # a menu aperto la musica si abbassa
	_aggiorna_righe()
	categorie["armi"].grab_focus()
	_mostra_sezione("armi")


func chiudi() -> void:
	_nascondi_tutto()
	get_tree().paused = false
	Musica.attenua("menu", false)


## Un passo indietro: sottomenu → lista → colonna → chiude il menu
func _indietro() -> void:
	if suono_menu.visible or comandi_menu.visible:
		_chiudi_sottomenu()
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus and liste[sezione].is_ancestor_of(focus):
		categorie[sezione].grab_focus()
	else:
		chiudi()


func _nascondi_tutto() -> void:
	menu_pausa.visible = false
	suono_menu.visible = false
	comandi_menu.visible = false


# =====================================================================
#  COLONNA DI SINISTRA E CONTENUTO A DESTRA
# =====================================================================

func _mostra_sezione(nome: String) -> void:
	sezione = nome
	titolo_sezione.text = TITOLI[nome]
	for n in liste:
		liste[n].visible = (n == nome)
		if n == nome:
			categorie[n].add_theme_stylebox_override("normal", _stile_attivo)
		else:
			categorie[n].remove_theme_stylebox_override("normal")


## Dalla colonna si entra nella lista: sulla riga "in uso" per armi e lanciabili
func _entra_nella_lista(nome: String) -> void:
	_mostra_sezione(nome)
	var righe: Array[Node] = liste[nome].get_children()
	var indice := 0
	if nome == "armi":
		indice = Inventario.indice_arma
	elif nome == Inventario.LEGGERO or nome == Inventario.PESANTE:
		indice = Inventario.selezionato[nome]
	(righe[indice] as Control).grab_focus()


## Collegamenti del focus: freccia a destra dalla colonna entra nella lista,
## freccia a sinistra dalla lista torna alla colonna, su/giù girano in cerchio.
func _collega_lista(nome: String) -> void:
	var pulsante: Button = categorie[nome]
	var righe: Array[Node] = liste[nome].get_children()
	pulsante.focus_neighbor_right = pulsante.get_path_to(righe[0])
	for riga in righe:
		riga.focus_neighbor_left = riga.get_path_to(pulsante)
		riga.focus_neighbor_right = NodePath(".")
	_collega_in_cerchio(righe)


func _collega_in_cerchio(nodi: Array) -> void:
	var primo: Control = nodi[0]
	var ultimo: Control = nodi[-1]
	primo.focus_neighbor_top = primo.get_path_to(ultimo)
	ultimo.focus_neighbor_bottom = ultimo.get_path_to(primo)


# =====================================================================
#  RIGHE DI ARMI E LANCIABILI
# =====================================================================
# Ogni riga è un pulsante con dentro icona e testi (come nello schizzo):
#   armi:       icona | nome | categoria | danno
#   lanciabili: icona | nome | utilizzi | tempo di ricarica (le opzioni non attive sono sbiadite)
# Premere su una riga equipaggia l'arma / seleziona l'oggetto (sfondo ambra).

func _costruisci_righe_armi() -> void:
	for i in Inventario.armi.size():
		var arma: Dictionary = Inventario.armi[i]
		var riga := _nuova_riga(arma["icona"], arma.get("colore", Color.WHITE), [
			[arma["nome"], 130, HORIZONTAL_ALIGNMENT_LEFT],
			[arma["categoria"], 100, HORIZONTAL_ALIGNMENT_LEFT],
			["Danno %d" % arma["danno"], 0, HORIZONTAL_ALIGNMENT_RIGHT],
		])
		riga.pressed.connect(Inventario.equipaggia_arma.bind(i))
		liste["armi"].add_child(riga)
	Inventario.arma_cambiata.connect(func(_a): _aggiorna_righe())


## tipo = Inventario.LEGGERO o Inventario.PESANTE (le liste hanno lo stesso nome)
func _costruisci_righe_lanciabili(tipo: String) -> void:
	var elenco: Array = Inventario.lanciabili[tipo]
	for i in elenco.size():
		var oggetto: Dictionary = elenco[i]
		# come nello schizzo: utilizzi e tempo di ricarica (il "ritardo" non si mostra)
		var riga := _nuova_riga(oggetto["icona"], oggetto.get("colore", Color.WHITE), [
			[oggetto["nome"], 190, HORIZONTAL_ALIGNMENT_LEFT],
			["", 70, HORIZONTAL_ALIGNMENT_RIGHT],   # utilizzi, scritti in _aggiorna_righe
			["%d s" % int(oggetto["ricarica"]), 0, HORIZONTAL_ALIGNMENT_RIGHT],
		])
		riga.pressed.connect(Inventario.seleziona_lanciabile.bind(tipo, i))
		if not oggetto.get("attivo", true):
			riga.get_child(0).modulate = COLORE_NON_ATTIVO   # opzione presente ma non ancora utilizzabile
		liste[tipo].add_child(riga)


func _nuova_riga(percorso_icona: String, colore_icona: Color, colonne: Array) -> Button:
	var riga := Button.new()
	riga.custom_minimum_size = Vector2(0, 24)
	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 10
	hbox.offset_right = -10
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(hbox)

	var icona := TextureRect.new()
	icona.texture = load(percorso_icona)
	icona.modulate = colore_icona
	icona.custom_minimum_size = Vector2(16, 16)
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(icona)

	for colonna in colonne:
		var testo := Label.new()
		testo.text = colonna[0]
		testo.custom_minimum_size.x = colonna[1]
		testo.horizontal_alignment = colonna[2]
		testo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if colonna[1] == 0:
			testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(testo)
	return riga


## Sfondo ambra sulla riga in uso e quantità aggiornate
func _aggiorna_righe() -> void:
	var righe_armi: Array[Node] = liste["armi"].get_children()
	for i in righe_armi.size():
		_evidenzia(righe_armi[i], i == Inventario.indice_arma)
	for tipo in [Inventario.LEGGERO, Inventario.PESANTE]:
		var righe: Array[Node] = liste[tipo].get_children()
		for i in righe.size():
			var oggetto: Dictionary = Inventario.lanciabili[tipo][i]
			var etichette := righe[i].get_child(0).get_children()
			var utilizzi := "inf" if Inventario.MUNIZIONI_INFINITE else "%dx" % oggetto["utilizzi"]
			(etichette[2] as Label).text = utilizzi if oggetto.get("attivo", true) else "--"
			_evidenzia(righe[i], i == Inventario.selezionato[tipo])


func _evidenzia(riga: Button, in_uso: bool) -> void:
	if in_uso:
		riga.add_theme_stylebox_override("normal", _stile_in_uso)
	else:
		riga.remove_theme_stylebox_override("normal")


# =====================================================================
#  OPZIONI: torna al titolo, suono, comandi
# =====================================================================

func _on_torna_al_titolo() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_PRINCIPALE)


func _apri_sottomenu(sottomenu: CanvasLayer) -> void:
	sottomenu.visible = true
	if sottomenu == suono_menu:
		slider_generale.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(0)))
		slider_musica.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))))
		slider_effetti.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effetti"))))
		slider_generale.grab_focus()
	else:
		$comandi_menu/Pannello/Indietro.grab_focus()


func _chiudi_sottomenu() -> void:
	var da_selezionare := "Suono" if suono_menu.visible else "Comandi"
	suono_menu.visible = false
	comandi_menu.visible = false
	liste["opzioni"].get_node(da_selezionare).grab_focus()


func _imposta_volume(valore: float, nome_bus: String) -> void:
	var bus := AudioServer.get_bus_index(nome_bus)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(valore, 0.0001)))
	AudioServer.set_bus_mute(bus, valore <= 0.0)
