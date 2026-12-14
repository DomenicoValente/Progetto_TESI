extends Control
## Riquadro della UI per un gruppo di lanciabili (leggeri o pesanti), come nello schizzo:
##   [ icona dell'oggetto selezionato ] [ timer di ricarica ]
##                     [utilizzi rimasti]
## Il timer compare solo quando l'oggetto non si può lanciare (ricarica o ritardo);
## mentre si ricarica l'icona è sbiadita.

@export_enum("leggero", "pesante") var tipo := "leggero"

@onready var icona: TextureRect = $Riquadro/Icona
@onready var utilizzi: Label = $Utilizzi/Testo
@onready var timer: Control = $Timer
@onready var testo_timer: Label = $Timer/Testo

var _icona_attuale := ""


func _ready() -> void:
	_process(0.0)   # subito aggiornato, anche se il gioco parte in pausa (finestra del tutorial)


func _process(_delta: float) -> void:
	var oggetto: Dictionary = Inventario.lanciabile_selezionato(tipo)
	# nella UI si usa l'icona "da HUD" se c'è (es. 3 kunai impilati), altrimenti quella del menu
	var percorso: String = oggetto.get("icona_hud", oggetto["icona"])
	if percorso != _icona_attuale:
		_icona_attuale = percorso
		icona.texture = load(percorso)
	var colore: Color = Color.WHITE if oggetto.has("icona_hud") else oggetto.get("colore", Color.WHITE)
	var attesa := Inventario.tempo_attesa(oggetto)
	var scarico: bool = not Inventario.MUNIZIONI_INFINITE and oggetto["rimasti"] <= 0
	icona.modulate = Color(colore, 0.35) if scarico else colore
	utilizzi.text = "inf" if Inventario.MUNIZIONI_INFINITE else str(oggetto["rimasti"])
	timer.visible = attesa > 0.0
	if timer.visible:
		testo_timer.text = ("%.1f s" % attesa).replace(".", ",")   # 1,5 s
