extends Control
## Menu con cui una persona sceglie la tattica del boss. Mette il gioco in pausa
## totale, mostra lo stato e le scelte possibili, e riparte dopo un breve conto alla rovescia.
## Risponde solo al dispositivo di chi sceglie le tattiche (vedi chi_comanda.gd):
##   controller → R2 apre e annulla, il tasto accanto al nome sceglie
##   tastiera   → T apre e annulla, i numeri da 1 a 4 scelgono

const CHIARO := Color(0.8, 0.8, 0.85)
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
@onready var numeri: GridContainer = $Finestra/Pannello/Numeri
@onready var ricariche: Label = $Finestra/Pannello/Ricariche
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
	esecutore.scegli(id)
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
	stato.text = "\n".join([
		"Tattica: " + TatticheBoss.scelta(id_boss, esecutore.tattica).get("nome", "nessuna"),
		"Vita del boss: %d%%" % roundi(100.0 * boss.current_health / boss.max_health),
		"Vita del giocatore: %d%%" % roundi(100.0 * giocatore.vita / giocatore.vita_max)])
	$Finestra/Pannello/TitoloStile.text = "Giocatore, ultimi %d secondi" % roundi(StileGiocatore.FINESTRA)
	_svuota(numeri)
	var d := stile.dati()
	for voce in [["attacchi", d["attacchi"], ""], ["lanci", d["lanci"], ""],
			["schivate", d["schivate"], ""], ["parate", d["parate"], ""],
			["danni fatti", d["danni_fatti"], "%"], ["danni subiti", d["danni_subiti"], "%"],
			["dist. media", d["distanza_media"], ""], ["dist. ora", boss.distanza_bersaglio(), ""]]:
		_aggiungi_numero(voce[0], "%d%s" % [roundi(voce[1]), voce[2]])
	var righe := ["In ricarica"]
	for azione in TatticheBoss.azioni_usate(id_boss):
		if boss.attesa(azione) > 0.0:
			righe.append("%s: %s" % [ComandiBoss.NOMI_AZIONI[azione], ("%.1f s" % boss.attesa(azione)).replace(".", ",")])
	ricariche.text = "\n".join(righe) if righe.size() > 1 else "Tutte le azioni sono pronte"
	_svuota(elenco)
	var da_tastiera := comandi.boss == ChiComanda.TASTIERA
	$Finestra/Pannello/Aiuto.text = "" if esecutore.tattica == "" else ("T" if da_tastiera else "R2") + ": continua senza cambiare"
	var scelte: Dictionary = TatticheBoss.BOSS[id_boss]["scelte"]
	for tasto in scelte:
		_aggiungi_tattica(tasto, scelte.keys().find(tasto) + 1, scelte[tasto])


func _svuota(contenitore: Container) -> void:
	for figlio in contenitore.get_children():
		contenitore.remove_child(figlio)
		figlio.queue_free()


## Un dato sullo stile del giocatore: il numero in grande e il suo nome accanto
func _aggiungi_numero(nome: String, valore: String) -> void:
	var riga := HBoxContainer.new()
	riga.custom_minimum_size = Vector2(98, 0)
	riga.add_child(_etichetta(valore, 18, Color.WHITE))
	riga.add_child(_etichetta(nome, 9, CHIARO))
	numeri.add_child(riga)


## Una tattica: tasto, nome, quando usarla, cosa fa il boss e i suoi parametri
func _aggiungi_tattica(tasto: String, numero: int, voce: Dictionary) -> void:
	elenco.add_child(_icona_tasto(tasto, numero))
	var testi := VBoxContainer.new()
	testi.add_theme_constant_override("separation", 0)
	testi.add_child(_etichetta(voce["nome"], 18, Color.WHITE))
	testi.add_child(_etichetta("Se " + TatticheBoss.QUANDO[voce["id"]], 9, ORO))
	testi.add_child(_etichetta("Il boss " + voce["nota"], 9, CHIARO))
	testi.add_child(_etichetta(_parametri(voce), 9, CHIARO))
	elenco.add_child(testi)


## I parametri fissi della tattica (tattiche_boss.gd), in breve
func _parametri(voce: Dictionary) -> String:
	var distanza := "addosso" if voce["distanza"] <= 0.0 else "%d" % roundi(voce["distanza"])
	var pausa: Array = voce["pausa"]
	var attesa := "no" if pausa[1] <= 0.0 else ("%.1f s" % pausa[1]).replace(".", ",")
	if pausa[0] < pausa[1]:
		attesa = "0-" + attesa
	return "Distanza: %s   Schiva: %d%%   Pausa: %s" % [distanza, roundi(100.0 * voce["schivata"]), attesa]


func _etichetta(testo: String, grandezza: int, colore: Color) -> Label:
	var etichetta := Label.new()
	etichetta.text = testo
	etichetta.add_theme_font_size_override("font_size", grandezza)
	etichetta.add_theme_color_override("font_color", colore)
	return etichetta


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
