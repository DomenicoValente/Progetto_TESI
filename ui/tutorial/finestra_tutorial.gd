extends CanvasLayer
## Finestra del tutorial: mette in pausa il gioco e mostra una o più pagine
## (titolo, descrizione a sinistra, screenshot a destra).
## I testi stanno in ui/tutorial/pagine_tutorial.gd.
## Invio / Croce = pagina successiva (o chiude), Esc / Cerchio = chiude subito.

signal chiusa

@export var trasparenza := 0.82   ## opacità del pannello (stesso colore del menu)

var _pagine: Array = []
var _indice := 0

@onready var pannello: Panel = $Pannello
@onready var titolo: Label = $Pannello/Titolo
@onready var testo: RichTextLabel = $Pannello/Testo   ## BBCode: le icone dei tasti sono [img]
@onready var cornice: Panel = $Pannello/Cornice
@onready var immagine: TextureRect = $Pannello/Cornice/Immagine
@onready var contatore: Label = $Pannello/Contatore
@onready var pulsante: Button = $Pannello/Continua


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	# stesso stile del pannello del menu, ma semitrasparente
	var stile := (pannello.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	stile.bg_color.a = trasparenza
	pannello.add_theme_stylebox_override("panel", stile)
	pulsante.pressed.connect(_avanti)


## Apre la finestra con le pagine indicate (vedi PagineTutorial.FINESTRE)
func mostra(pagine: Array) -> void:
	_pagine = pagine
	_indice = 0
	visible = true
	get_tree().paused = true
	Musica.attenua("finestra", true)   # la musica resta quella di prima, ma più bassa
	_aggiorna()
	pulsante.grab_focus()
	Suoni.riproduci("finestra_tutorial")


func aperta() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_chiudi()


func _avanti() -> void:
	_indice += 1
	if _indice >= _pagine.size():
		_chiudi()
	else:
		_aggiorna()


func _chiudi() -> void:
	visible = false
	Musica.attenua("finestra", false)
	# un frame di attesa: il tasto premuto per chiudere non deve arrivare al giocatore
	await get_tree().process_frame
	get_tree().paused = false
	chiusa.emit()


func _aggiorna() -> void:
	var pagina: Dictionary = _pagine[_indice]
	titolo.text = pagina["titolo"]
	testo.text = IconeTasti.sostituisci(pagina["testo"])   # {attacco} → icona del tasto
	var percorso: String = pagina.get("immagine", "")
	cornice.visible = percorso != "" and ResourceLoader.exists(percorso)
	if cornice.visible:
		immagine.texture = load(percorso)
	# senza immagine il testo usa tutta la larghezza
	testo.offset_right = 290.0 if cornice.visible else 544.0
	contatore.visible = _pagine.size() > 1
	contatore.text = "%d / %d" % [_indice + 1, _pagine.size()]
	pulsante.text = "Avanti" if _indice < _pagine.size() - 1 else "Ok"
