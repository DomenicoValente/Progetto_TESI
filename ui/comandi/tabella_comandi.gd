extends GridContainer
class_name TabellaComandi
## Tabella dei comandi da TASTIERA (Azione | Tastiera), mostrata nella scheda "Tastiera"
## della schermata dei comandi (SchemaComandi). La mappatura della tastiera è provvisoria.
## Per cambiare un comando basta modificare l'elenco qui sotto (e la mappa degli input
## in Progetto → Impostazioni → Mappa input).

## azione, tastiera, già implementata?
const COMANDI := [
	["Movimento", "Frecce", true],
	["Attacco", "D", true],
	["Attacco caricato", "S", true],
	["Lanciabile leggero", "E", true],
	["Lanciabile pesante", "A", true],
	["Schivata", "Spazio", true],
	["Parata", "Q", true],
	["Pozione (cura)", "F", true],
	["Menu di pausa", "W / Esc", true],
	["Interagisci / OK", "Invio", true],
	["Indietro (menu)", "Esc", true],
]

const COLORE_TITOLI := Color(1, 0.84, 0.35)
@export var dimensione_testo := 18   ## 9 nella schermata dei comandi (SchemaComandi)
const COLORE_NON_ATTIVO := Color(0.6, 0.58, 0.55)


func _ready() -> void:
	columns = 2
	add_theme_constant_override("h_separation", 24)
	add_theme_constant_override("v_separation", 4)
	for titolo in ["Azione", "Tastiera"]:
		_aggiungi(titolo, COLORE_TITOLI)
	for riga in COMANDI:
		var colore: Color = Color(1, 0.95, 0.85) if riga[2] else COLORE_NON_ATTIVO
		_aggiungi(riga[0] + ("" if riga[2] else " *"), colore)
		_aggiungi(riga[1], colore)
	_aggiungi("Mappatura provvisoria", COLORE_NON_ATTIVO, 9)
	_aggiungi("", COLORE_NON_ATTIVO)


func _aggiungi(testo: String, colore: Color, dimensione := 0) -> void:
	if dimensione == 0:
		dimensione = dimensione_testo
	var etichetta := Label.new()
	etichetta.text = testo
	etichetta.add_theme_color_override("font_color", colore)
	etichetta.add_theme_font_size_override("font_size", dimensione)
	add_child(etichetta)
