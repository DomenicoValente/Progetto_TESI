extends Control
class_name SchemaComandi
## Schermata dei comandi: immagine del controller (PlayStation o Xbox) con una linea
## da ogni tasto all'azione che esegue, più la scheda "Tastiera" (tabella provvisoria).
## Usata sia nel menu principale (Opzioni → Comandi) sia nel menu in game.
##
## Le immagini stanno in ui/comandi/immagini/ e sono disegnate a scala 1 (176 x 100 px);
## qui vengono ingrandite x2. Le posizioni dei tasti (ANCORE) sono in pixel dell'immagine.
## Se cambi la mappatura in Progetto → Impostazioni → Mappa input, aggiorna anche VOCI.

signal modalita_cambiata(pulsante: Button)   ## nuova scheda mostrata (per i collegamenti del focus)

const SCALA := 2
const DIM_IMMAGINE := Vector2(176, 100)
const IMMAGINI := {
	"ps": preload("res://ui/comandi/immagini/controller_ps.png"),
	"xbox": preload("res://ui/comandi/immagini/controller_xbox.png"),
}

## Centro di ogni tasto sull'immagine (scala 1). Xbox ha levetta sinistra e croce direzionale invertite.
const ANCORE := {
	"ps": {"L2": Vector2(36, 7), "L1": Vector2(36, 19), "R2": Vector2(140, 7), "R1": Vector2(140, 19),
		"opzioni": Vector2(114, 34), "nord": Vector2(140, 35), "ovest": Vector2(124, 50),
		"est": Vector2(156, 50), "sud": Vector2(140, 65), "dpad": Vector2(36, 46), "levetta_sx": Vector2(62, 62)},
	"xbox": {"L2": Vector2(36, 7), "L1": Vector2(36, 19), "R2": Vector2(140, 7), "R1": Vector2(140, 19),
		"opzioni": Vector2(114, 34), "nord": Vector2(140, 35), "ovest": Vector2(124, 50),
		"est": Vector2(156, 50), "sud": Vector2(140, 65), "dpad": Vector2(62, 62), "levetta_sx": Vector2(36, 46)},
}

## azione mostrata, tasto (chiave di ANCORE), dove va l'etichetta:
##   "sx" / "dx" = colonna a sinistra / a destra, alla stessa altezza del tasto
##   "dx_sotto"  = la linea scende sotto il tasto e poi va nella colonna di destra
##   "sopra"     = sopra il controller
const VOCI := [
	["Lanciabile pesante", "L2", "sx"],
	["Lanciabile leggero", "L1", "sx"],
	["Pozione (cura)", "dpad", "sx"],
	["Movimento", "levetta_sx", "sx"],
	["Schivata", "R2", "dx"],
	["Parata", "R1", "dx"],
	["Attacco caricato", "nord", "dx"],
	["Indietro (menu)", "est", "dx"],
	["Interagisci / OK", "sud", "dx"],
	["Attacco", "ovest", "dx_sotto"],
	["Menu di pausa", "opzioni", "sopra"],
]
const Y_SOTTO := 88.0             ## altezza (scala 1) a cui passa la linea "dx_sotto"
const RAGGIO_TASTO := 8.0         ## la linea parte dal bordo del tasto, non dal centro
const COLORE_LINEA := Color(1, 0.84, 0.35)
const COLORE_TESTO := Color(1, 0.95, 0.85)
const DIM_TESTO := 9
const ALTEZZA_SCHEDE := 18.0
const SPAZIO_SOPRA := 24.0        ## spazio per l'etichetta "sopra"

var modalita := "ps"              ## "ps", "xbox" o "tastiera"
var _origine := Vector2.ZERO      ## angolo in alto a sinistra dell'immagine ingrandita
var _linee: Array = []            ## segmenti da disegnare: [punto_a, punto_b]
var _punti: Array = []            ## pallini sui tasti
var _etichette: Array[Label] = []

var _immagine: TextureRect
var _linee_sopra: Control          ## disegna le linee SOPRA l'immagine del controller
var _tabella: TabellaComandi
var _schede: Dictionary = {}


func _ready() -> void:
	# schede in alto
	var riga := HBoxContainer.new()
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	riga.add_theme_constant_override("separation", 6)
	riga.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	riga.offset_bottom = ALTEZZA_SCHEDE
	add_child(riga)
	var gruppo := ButtonGroup.new()
	for coppia in [["ps", "PlayStation"], ["xbox", "Xbox"], ["tastiera", "Tastiera"]]:
		var b := Button.new()
		b.text = coppia[1]
		b.toggle_mode = true
		b.button_group = gruppo
		b.add_theme_font_size_override("font_size", DIM_TESTO)
		b.custom_minimum_size = Vector2(70, ALTEZZA_SCHEDE)
		b.pressed.connect(mostra.bind(coppia[0]))
		b.focus_entered.connect(mostra.bind(coppia[0]))   # basta selezionare la scheda per cambiarla
		riga.add_child(b)
		_schede[coppia[0]] = b

	_immagine = TextureRect.new()
	_immagine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_immagine.stretch_mode = TextureRect.STRETCH_SCALE
	_immagine.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_immagine.size = DIM_IMMAGINE * SCALA
	add_child(_immagine)
	_linee_sopra = Control.new()
	_linee_sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linee_sopra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_linee_sopra.draw.connect(_disegna_linee)
	add_child(_linee_sopra)

	for voce in VOCI:
		var e := Label.new()
		e.text = voce[0]
		e.add_theme_font_size_override("font_size", DIM_TESTO)
		e.add_theme_color_override("font_color", COLORE_TESTO)
		add_child(e)
		_etichette.append(e)

	_tabella = TabellaComandi.new()
	_tabella.dimensione_testo = DIM_TESTO
	add_child(_tabella)

	resized.connect(_disponi)
	# se è collegato un controller Xbox si parte dalla scheda Xbox
	var tipo := "ps"
	for id in Input.get_connected_joypads():
		var nome := Input.get_joy_name(id).to_lower()
		if "xbox" in nome or "xinput" in nome:
			tipo = "xbox"
			break
	mostra(tipo)


func mostra(tipo: String) -> void:
	var cambiata: bool = tipo != modalita or not _schede[tipo].button_pressed
	modalita = tipo
	_schede[tipo].button_pressed = true
	if cambiata:
		modalita_cambiata.emit(_schede[tipo])
	var controller := tipo != "tastiera"
	_immagine.visible = controller
	_linee_sopra.visible = controller
	for e in _etichette:
		e.visible = controller
	_tabella.visible = not controller
	if controller:
		_immagine.texture = IMMAGINI[tipo]
	_disponi()


## Pulsante della scheda mostrata (per dare il focus alla schermata dei comandi)
func scheda_attiva() -> Button:
	return _schede[modalita]


## Collega il focus delle schede ai pulsanti che stanno fuori dalla schermata:
## freccia su dalle schede → `sopra`, freccia giù → `sotto` (null = nessun collegamento)
func collega(sopra: Control, sotto: Control) -> void:
	for b in _schede.values():
		if sopra:
			b.focus_neighbor_top = b.get_path_to(sopra)
		if sotto:
			b.focus_neighbor_bottom = b.get_path_to(sotto)


## Calcola posizioni di immagine, etichette e linee in base alla dimensione del nodo
func _disponi() -> void:
	_linee.clear()
	_punti.clear()
	_origine = Vector2(floorf((size.x - DIM_IMMAGINE.x * SCALA) / 2.0), ALTEZZA_SCHEDE + SPAZIO_SOPRA)
	_immagine.position = _origine
	_tabella.position = Vector2(floorf((size.x - _tabella.get_combined_minimum_size().x) / 2.0), ALTEZZA_SCHEDE + 12)
	if modalita == "tastiera":
		_linee_sopra.queue_redraw()
		return
	var ancore: Dictionary = ANCORE[modalita]
	var x_sinistra := _origine.x - 6.0
	var x_destra := _origine.x + DIM_IMMAGINE.x * SCALA + 6.0
	for i in VOCI.size():
		var voce: Array = VOCI[i]
		var e := _etichette[i]
		var dim := e.get_combined_minimum_size()
		var centro: Vector2 = _origine + ancore[voce[1]] * SCALA
		match voce[2]:
			"sx":
				var a := centro - Vector2(RAGGIO_TASTO * SCALA, 0)
				_linee.append([a, Vector2(x_sinistra + 2, a.y)])
				e.position = Vector2(x_sinistra - dim.x - 2, a.y - dim.y / 2.0)
			"dx":
				var a := centro + Vector2(RAGGIO_TASTO * SCALA, 0)
				_linee.append([a, Vector2(x_destra - 2, a.y)])
				e.position = Vector2(x_destra + 2, a.y - dim.y / 2.0)
			"dx_sotto":
				var a := centro + Vector2(0, RAGGIO_TASTO * SCALA)
				var y := _origine.y + Y_SOTTO * SCALA
				_linee.append([a, Vector2(a.x, y)])
				_linee.append([Vector2(a.x, y), Vector2(x_destra - 2, y)])
				e.position = Vector2(x_destra + 2, y - dim.y / 2.0)
			"sopra":
				var a := centro - Vector2(0, 4 * SCALA)
				var y := _origine.y - 6.0
				_linee.append([a, Vector2(a.x, y)])
				e.position = Vector2(a.x - dim.x / 2.0, y - dim.y)
		_punti.append(_linee[_linee.size() - (2 if voce[2] == "dx_sotto" else 1)][0])
	_linee_sopra.queue_redraw()


func _disegna_linee() -> void:
	# segmenti orizzontali o verticali spessi 2 px (come un pixel dell'immagine ingrandita)
	for s in _linee:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x), absf(b.y - a.y)))
		r = r.grow(1.0)
		_linee_sopra.draw_rect(r, COLORE_LINEA)
	for p in _punti:
		_linee_sopra.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), COLORE_LINEA)
