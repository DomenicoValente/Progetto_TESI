extends Control
## Menu in game del livello 3 (diverso da quello normale): sceglie quale boss interpretare
## oppure torna al menu principale. A destra mostra i comandi del boss selezionato,
## letti da ComandiBoss. Si apre con Options / W / Esc e mette in pausa il gioco;
## Cerchio / Esc lo chiude, ma solo se un boss è già stato scelto.

signal boss_scelto(id: String)   ## "katana" o "ninja" (chiavi di ComandiBoss.BOSS)

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"
const COLORE_CATENA := Color(1, 0.84, 0.35)

var sessione := false   ## i comandi mostrati sono quelli della modalità sessione (vedi GuidaBoss)

var _scelto := ""

@onready var finestra: CanvasLayer = $Finestra
@onready var pulsanti := {
	"katana": $Finestra/Pannello/Colonna/Katana,
	"ninja": $Finestra/Pannello/Colonna/Ninja,
}
@onready var elenco: GridContainer = $Finestra/Pannello/Elenco


func _ready() -> void:
	finestra.visible = false
	for id in pulsanti:
		pulsanti[id].text = ComandiBoss.BOSS[id]["nome"]
		pulsanti[id].focus_entered.connect(_mostra_comandi.bind(id))
		pulsanti[id].pressed.connect(_scegli.bind(id))
	$Finestra/Pannello/Colonna/TornaAlMenu.pressed.connect(_torna_al_menu)
	UtilitaMenu.collega_suono_focus(self, $switch_focus)


func _unhandled_input(event: InputEvent) -> void:
	if not finestra.visible:
		if not event.is_action_pressed("menu") or get_tree().paused:
			return
		apri()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		if _scelto != "":
			chiudi()
	else:
		return
	get_viewport().set_input_as_handled()


func apri() -> void:
	finestra.visible = true
	get_tree().paused = true
	Musica.attenua("menu", true)
	pulsanti[_scelto if _scelto != "" else "katana"].grab_focus()


func chiudi() -> void:
	finestra.visible = false
	get_tree().paused = false
	Musica.attenua("menu", false)


func _scegli(id: String) -> void:
	_scelto = id
	chiudi()
	boss_scelto.emit(id)


func _torna_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_PRINCIPALE)


func _mostra_comandi(id: String) -> void:
	var dati: Dictionary = ComandiBoss.BOSS[id]
	for figlio in elenco.get_children():
		elenco.remove_child(figlio)
		figlio.queue_free()
	_aggiungi_riga(load(IconeTasti.PAD + "JoystickLeft.png"), "Movimento", Color.WHITE)
	for tasto in dati["comandi"]:
		_aggiungi_riga(load(ComandiBoss.ICONE[tasto]), ComandiBoss.descrizione(ComandiBoss.azioni(id, tasto, sessione)), Color.WHITE)
	for tasto in dati["catene"]:
		_aggiungi_riga(load(ComandiBoss.ICONE[tasto]), ComandiBoss.descrizione(ComandiBoss.azioni(id, tasto, sessione)), COLORE_CATENA)


func _aggiungi_riga(immagine: Texture2D, testo: String, colore: Color) -> void:
	var icona := TextureRect.new()
	icona.texture = immagine
	icona.custom_minimum_size = Vector2(16, 16)
	icona.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icona.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elenco.add_child(icona)
	var etichetta := Label.new()
	etichetta.text = testo
	etichetta.add_theme_font_size_override("font_size", 9)
	etichetta.add_theme_color_override("font_color", colore)
	elenco.add_child(etichetta)
