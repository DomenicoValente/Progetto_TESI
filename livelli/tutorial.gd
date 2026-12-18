extends LivelloBase
## Tutorial: un ingresso, la stanza del manichino, quattro stanze in fila collegate
## da corridoi, poi una stanza di riposo e l'arena del boss.
##   Ingresso             → il giocatore parte da qui
##   Allenamento          → un manichino fermo da colpire; la finestra "Azioni di base"
##                          si apre entrando qui
##   1. Azioni base       → combattimento libero contro un ninja con le sole azioni di base
##   2. Devia proiettili  → ninja giallo: azioni di base + lancio di shuriken
##   3. Schiva raffiche   → ninja blu:    azioni di base + raffiche di kunai
##   4. Para speciale     → ninja rosso:  azioni di base + assalto (attacco rosso)
##   Riposo               → un letto ripristina vita e pozioni
##   Arena del boss       → il cancello si chiude alle spalle (nessuna finestra); sconfitto il boss
##                          si apre il cancello verso la stanza finale
##   Stanza finale        → il giocatore raccoglie la bandierina e la alza al cielo
##                          (tasto interagisci): jingle di livello completato e ritorno al menu
## La prima volta che il giocatore entra in una stanza con una finestra il gioco va in
## pausa e si apre la spiegazione (testi in ui/tutorial/pagine_tutorial.gd); alla chiusura
## si attiva il nemico della stanza (parte il suo Behavior Tree). Senza finestra ("")
## il nemico si attiva appena il giocatore entra.
## Musica: nel tutorial suona sempre la traccia di combattimento (musica_fissa).
## Ogni stanza ha un cancello che si apre quando i suoi nemici sono sconfitti.
## La vita non si ricarica da sola: ci si cura con le pozioni o col letto.
## La prima volta che la vita scende sotto la metà si apre la finestra sulla cura.
## Se il giocatore muore si apre la schermata di game over (Riprova ricomincia il tutorial).

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"
const LIMITI_TELECAMERA := Rect2i(-320, 16, 1632, 880)   ## tutta la mappa, in pixel
const ATTESA_RIPARTENZA := 1.5   ## secondi prima del game over quando il giocatore muore
const SOGLIA_CURA := 0.5         ## sotto questa frazione di vita si apre la finestra sulla cura
const ATTESA_DOPO_BANDIERA := 1.5   ## secondi dopo il jingle prima di tornare al menu

## Stanze di combattimento in ordine: area, nemici, cancello d'uscita e finestra del tutorial
const STANZE := [
	{"area": "Stanze/Allenamento", "nemici": ["Nemici/Manichino"], "cancello": "Cancelli/Cancello0", "finestra": "azioni_base"},
	{"area": "Stanze/AzioniBase", "nemici": ["Nemici/NinjaVerde"], "cancello": "Cancelli/Cancello1", "finestra": ""},
	{"area": "Stanze/DeviaProiettili", "nemici": ["Nemici/NinjaGiallo"], "cancello": "Cancelli/Cancello2", "finestra": "devia_proiettili"},
	{"area": "Stanze/SchivaRaffiche", "nemici": ["Nemici/NinjaBlu"], "cancello": "Cancelli/Cancello3", "finestra": "schiva_raffiche"},
	{"area": "Stanze/ParaSpeciale", "nemici": ["Nemici/NinjaRosso"], "cancello": "Cancelli/Cancello4", "finestra": "para_speciale"},
]

var _stanze_viste: Array[bool] = []
var _stanze_finite: Array[bool] = []
var _riposo_visto := false
var _arena_vista := false
var _cura_vista := false

@onready var finestra = $FinestraTutorial
@onready var cancello_arena: StaticBody2D = $Cancelli/CancelloArena
@onready var cancello_finale: StaticBody2D = $Cancelli/CancelloFinale


func _ready() -> void:
	prepara_livello($Nemici/BossNinja, LIMITI_TELECAMERA)

	for i in STANZE.size():
		_stanze_viste.append(false)
		_stanze_finite.append(false)
		var area: Area2D = get_node(STANZE[i]["area"])
		area.body_entered.connect(_on_entra_in_stanza.bind(i))
		for percorso in STANZE[i]["nemici"]:
			get_node(percorso).morto.connect(_controlla_stanza.bind(i))
	$Stanze/Riposo.body_entered.connect(_on_entra_nel_riposo)
	$Stanze/ArenaBoss.body_entered.connect(_on_entra_nell_arena)
	boss.morto.connect(_on_boss_sconfitto)
	$Bandiera.alzata.connect(_on_bandiera_alzata)
	giocatore.vita_cambiata.connect(_on_vita_cambiata)
	giocatore.morto.connect(game_over.bind(ATTESA_RIPARTENZA))

	# il cancello dell'arena è aperto finché il giocatore non entra
	cancello_arena.get_node("CollisionShape2D").disabled = true
	cancello_arena.visible = false
	barra_boss.visible = false


## Prima volta nella stanza: finestra del tutorial (in pausa), poi si attiva il nemico
func _on_entra_in_stanza(corpo: Node2D, indice: int) -> void:
	if corpo != giocatore or _stanze_viste[indice]:
		return
	_stanze_viste[indice] = true
	if STANZE[indice]["finestra"] != "":
		finestra.mostra(PagineTutorial.FINESTRE[STANZE[indice]["finestra"]])
		await finestra.chiusa
	for percorso in STANZE[indice]["nemici"]:
		get_node(percorso).attiva()   # parte il Behavior Tree del nemico


## Chiamata quando muore un nemico: se nella stanza non ne restano, il cancello si apre
func _controlla_stanza(indice: int) -> void:
	for percorso in STANZE[indice]["nemici"]:
		if not get_node(percorso).is_dead:
			return
	_stanze_finite[indice] = true
	_apri_cancello(get_node(STANZE[indice]["cancello"]))
	Suoni.riproduci("cancello_aperto")


func _apri_cancello(cancello: StaticBody2D) -> void:
	cancello.get_node("CollisionShape2D").set_deferred("disabled", true)
	var dissolvenza := create_tween()
	dissolvenza.tween_property(cancello, "modulate:a", 0.0, 0.5)
	dissolvenza.tween_callback(cancello.queue_free)


## Prima volta sotto metà vita: spiega come curarsi
func _on_vita_cambiata(vita: int, vita_max: int) -> void:
	if _cura_vista or vita <= 0 or vita >= vita_max * SOGLIA_CURA or finestra.aperta():
		return
	_cura_vista = true
	finestra.mostra(PagineTutorial.FINESTRE["cura"])


## Stanza di riposo: la prima volta spiega a cosa serve il letto
func _on_entra_nel_riposo(corpo: Node2D) -> void:
	if corpo != giocatore or _riposo_visto:
		return
	_riposo_visto = true
	finestra.mostra(PagineTutorial.FINESTRE["riposo"])


## Arena del boss: il cancello si chiude alle spalle e parte subito il combattimento
func _on_entra_nell_arena(corpo: Node2D) -> void:
	if corpo != giocatore or _arena_vista:
		return
	_arena_vista = true
	cancello_arena.get_node("CollisionShape2D").set_deferred("disabled", false)
	cancello_arena.modulate.a = 0.0
	cancello_arena.visible = true
	create_tween().tween_property(cancello_arena, "modulate:a", 1.0, 0.3)
	Suoni.riproduci("allarme_assalto")
	await get_tree().create_timer(0.6).timeout   # il tempo di sentire il cancello chiudersi
	barra_boss.visible = true
	boss.attiva()


## Boss sconfitto: si apre il cancello verso la stanza della bandierina
func _on_boss_sconfitto() -> void:
	barra_boss.visible = false
	await get_tree().create_timer(1.2).timeout   # il tempo di vedere il boss cadere
	_apri_cancello(cancello_finale)
	Suoni.riproduci("cancello_aperto")


## Bandierina alzata: jingle di livello completato, dissolvenza e ritorno al menu
func _on_bandiera_alzata() -> void:
	Inventario.ricarica_tutto()   # livello completato: lanciabili di nuovo pieni
	var durata := Musica.livello_completato()
	await get_tree().create_timer(durata + ATTESA_DOPO_BANDIERA).timeout
	var schermo := CanvasLayer.new()
	schermo.layer = 100
	var nero := ColorRect.new()
	nero.color = Color(0, 0, 0, 0)
	nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	schermo.add_child(nero)
	add_child(schermo)
	var dissolvenza := create_tween()
	dissolvenza.tween_property(nero, "color:a", 1.0, 0.8)
	await dissolvenza.finished
	get_tree().change_scene_to_file(MENU_PRINCIPALE)
