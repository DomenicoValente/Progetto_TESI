extends CanvasLayer
## HUD del boss guidato da una persona: un riquadro per ogni comando (tasto + nome).
## Il riquadro si spegne e mostra i secondi che mancano finché il comando è in ricarica;
## per una catena finché non sono pronte tutte le sue azioni. È la stessa informazione
## che il Behavior Tree legge nelle variabili puo_* del blackboard.

const COLORE_AZIONE := Color.WHITE
const COLORE_CATENA := Color(1, 0.84, 0.35)
const SPENTO := Color(0.7, 0.7, 0.7, 0.6)

var guida: GuidaBoss
var _celle := {}   ## tasto → {"icona", "nome", "tempo"}

@onready var riga: HBoxContainer = $Riga


## Crea i riquadri del boss comandato da `nuova_guida`
func mostra(nuova_guida: GuidaBoss) -> void:
	guida = nuova_guida
	_celle = {}
	for figlio in riga.get_children():
		riga.remove_child(figlio)
		figlio.queue_free()
	var dati: Dictionary = ComandiBoss.BOSS[guida.id_boss]
	for tasto in dati["comandi"]:
		_aggiungi(tasto, ComandiBoss.NOMI_BREVI[dati["comandi"][tasto]], COLORE_AZIONE)
	for tasto in dati["catene"]:
		_aggiungi(tasto, "Catena %d" % (_celle.size() - dati["comandi"].size() + 1), COLORE_CATENA)


func _process(_delta: float) -> void:
	if guida == null or not is_instance_valid(guida.boss):
		return
	for tasto in _celle:
		var attesa := guida.attesa(tasto)
		var cella: Dictionary = _celle[tasto]
		cella["icona"].modulate = SPENTO if attesa > 0.0 else Color.WHITE
		cella["nome"].modulate = SPENTO if attesa > 0.0 else Color.WHITE
		cella["tempo"].text = ("%.1f" % attesa).replace(".", ",") if attesa > 0.0 else ""


func _aggiungi(tasto: String, nome: String, colore: Color) -> void:
	var pannello := PanelContainer.new()
	pannello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pannello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(pannello)
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 0)
	pannello.add_child(colonna)
	var icona := TextureRect.new()
	icona.texture = load(ComandiBoss.ICONE[tasto])
	icona.custom_minimum_size = Vector2(16, 16)
	icona.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icona.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	colonna.add_child(icona)
	_celle[tasto] = {"icona": icona, "nome": _etichetta(colonna, nome, colore), "tempo": _etichetta(colonna, "", COLORE_CATENA)}


func _etichetta(colonna: Control, testo: String, colore: Color) -> Label:
	var etichetta := Label.new()
	etichetta.text = testo
	etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etichetta.add_theme_font_size_override("font_size", 9)
	etichetta.add_theme_color_override("font_color", colore)
	colonna.add_child(etichetta)
	return etichetta
