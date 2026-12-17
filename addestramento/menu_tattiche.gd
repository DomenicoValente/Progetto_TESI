extends Control
## Menu con cui una persona sceglie la tattica o la catena del boss. Mette il gioco in pausa
## totale, mostra lo stato e le scelte possibili, e riparte dopo un breve conto alla rovescia.
## Risponde solo al dispositivo di chi sceglie le tattiche (vedi chi_comanda.gd):
##   controller → R2 apre e annulla, il tasto accanto al nome sceglie
##   tastiera   → T apre e annulla, i numeri da 1 a 7 scelgono

const SPENTO := Color(0.7, 0.7, 0.7, 0.55)
const ORO := Color(1, 0.84, 0.35)
const PASSI_RIPRESA := 3             ## conto alla rovescia: 3, 2, 1
const DURATA_PASSO := 0.3            ## secondi per ogni passo

var comandi: ChiComanda
var esecutore: EsecutoreTattiche
var giocatore: Giocatore
var stile: StileGiocatore

var _grilletto_premuto := false
var _in_ripresa := false

@onready var finestra: CanvasLayer = $Finestra
@onready var pannello: Panel = $Finestra/Pannello
@onready var conto: Label = $Finestra/Conto
@onready var stato: Label = $Finestra/Pannello/Stato
@onready var elenco: GridContainer = $Finestra/Pannello/Elenco


func _ready() -> void:
	finestra.visible = false


func _input(event: InputEvent) -> void:
	if esecutore == null or not is_instance_valid(esecutore.boss):
		return
	if not comandi.del_boss(event):
		return
	var apre: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT:
		var premuto: bool = event.axis_value > 0.5
		apre = premuto and not _grilletto_premuto
		_grilletto_premuto = premuto
	if not finestra.visible:
		if apre and not get_tree().paused and not esecutore.boss.is_dead and not giocatore.is_dead:
			apri()
			get_viewport().set_input_as_handled()
		return
	if _in_ripresa:
		return
	if apre:
		if esecutore.tattica != "":   # la prima scelta della partita è obbligatoria
			_riprendi()
	else:
		var scelte: Dictionary = TatticheBoss.BOSS[esecutore.id_boss]["scelte"]
		var tasto := ""
		if event is InputEventJoypadButton and event.pressed:
			tasto = ComandiBoss.PULSANTI.get(event.button_index, "")
		elif event is InputEventKey and event.pressed and not event.echo:
			var numero: int = event.physical_keycode - KEY_1
			if numero >= 0 and numero < scelte.size():
				tasto = scelte.keys()[numero]
		if scelte.has(tasto):
			_scegli(scelte[tasto]["id"])
	get_viewport().set_input_as_handled()


func apri() -> void:
	get_tree().paused = true
	Musica.attenua("tattiche", true)
	_in_ripresa = false
	pannello.visible = true
	conto.visible = false
	_aggiorna()
	finestra.visible = true


func _scegli(id: String) -> void:
	if esecutore.tattica == "" and TatticheBoss.e_catena(esecutore.id_boss, id):
		return   # serve prima una tattica, a cui tornare dopo la catena
	if esecutore.scegli(id):
		_riprendi()


func _riprendi() -> void:
	_in_ripresa = true
	pannello.visible = false
	conto.visible = true
	for passo in range(PASSI_RIPRESA, 0, -1):
		conto.text = str(passo)
		await get_tree().create_timer(DURATA_PASSO, true, false, true).timeout
	finestra.visible = false
	_in_ripresa = false
	Musica.attenua("tattiche", false)
	get_tree().paused = false


func _aggiorna() -> void:
	var boss := esecutore.boss
	var id_boss := esecutore.id_boss
	$Finestra/Pannello/Titolo.text = TatticheBoss.BOSS[id_boss]["nome"]
	var attuale: String = TatticheBoss.scelta(id_boss, esecutore.in_corso()).get("nome", "nessuna")
	var d := stile.dati()
	var righe := ["Adesso: " + attuale,
		"Distanza: %d" % roundi(boss.distanza_bersaglio()),
		"Vita del boss: %d%%" % roundi(100.0 * boss.current_health / boss.max_health),
		"Vita del giocatore: %d%%" % roundi(100.0 * giocatore.vita / giocatore.vita_max), "",
		"Giocatore, ultimi %d secondi" % roundi(StileGiocatore.FINESTRA),
		"Attacchi: %d" % d["attacchi"],
		"Lanci: %d" % d["lanci"],
		"Schivate: %d" % d["schivate"],
		"Parate: %d" % d["parate"],
		"Distanza media: %d" % roundi(d["distanza_media"]),
		"Danni fatti: %d%%" % roundi(d["danni_fatti"]),
		"Danni subiti: %d%%" % roundi(d["danni_subiti"]), "",
		"In ricarica"]
	for azione in TatticheBoss.azioni_usate(id_boss):
		if boss.attesa(azione) > 0.0:
			righe.append("%s: %s" % [ComandiBoss.NOMI_AZIONI[azione], _secondi(boss.attesa(azione))])
	if righe[-1] == "In ricarica":
		righe[-1] = "Tutte le azioni sono pronte"
	stato.text = "\n".join(righe)
	for figlio in elenco.get_children():
		elenco.remove_child(figlio)
		figlio.queue_free()
	var da_tastiera := comandi.boss == ChiComanda.TASTIERA
	$Finestra/Pannello/Aiuto.text = "" if esecutore.tattica == "" else ("T" if da_tastiera else "R2") + ": continua senza cambiare"
	var scelte: Dictionary = TatticheBoss.BOSS[id_boss]["scelte"]
	for tasto in scelte:
		_aggiungi_riga(tasto, scelte.keys().find(tasto) + 1, scelte[tasto])


func _aggiungi_riga(tasto: String, numero: int, voce: Dictionary) -> void:
	var catena: bool = voce.has("catena")
	var attesa := esecutore.attesa(voce["id"])
	var possibile := attesa <= 0.0 and not (catena and esecutore.tattica == "")
	var nota: String = voce.get("nota", "")
	if catena:
		nota = ComandiBoss.descrizione(voce["catena"]) if attesa <= 0.0 else "pronta tra " + _secondi(attesa)
	var icona := _icona_tasto(tasto, numero)
	elenco.add_child(icona)
	var testi := VBoxContainer.new()
	testi.add_theme_constant_override("separation", 0)
	elenco.add_child(testi)
	for riga in [[voce["nome"], 18, ORO if catena else Color.WHITE], [nota, 9, Color(0.8, 0.8, 0.85)]]:
		var etichetta := Label.new()
		etichetta.text = riga[0]
		etichetta.add_theme_font_size_override("font_size", riga[1])
		etichetta.add_theme_color_override("font_color", riga[2])
		testi.add_child(etichetta)
	icona.modulate = Color.WHITE if possibile else SPENTO
	testi.modulate = icona.modulate


## Il tasto da premere: il numero se si sceglie da tastiera, altrimenti l'icona del controller
func _icona_tasto(tasto: String, numero: int) -> Control:
	if comandi.boss == ChiComanda.TASTIERA:
		var cifra := Label.new()
		cifra.text = str(numero)
		cifra.custom_minimum_size = Vector2(16, 0)
		cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cifra.add_theme_font_size_override("font_size", 18)
		cifra.add_theme_color_override("font_color", ORO)
		return cifra
	var icona := TextureRect.new()
	icona.texture = load(ComandiBoss.ICONE[tasto])
	icona.custom_minimum_size = Vector2(16, 16)
	icona.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icona.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return icona


func _secondi(attesa: float) -> String:
	return "pronta" if attesa <= 0.0 else ("%.1f s" % attesa).replace(".", ",")
