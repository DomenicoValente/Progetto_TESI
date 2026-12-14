extends Node2D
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
## Ogni stanza ha un cancello che si apre quando i suoi nemici sono sconfitti;
## a quel punto la vita del giocatore torna al massimo.
## Se il giocatore muore, il tutorial ricomincia.

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"
const LIMITI_TELECAMERA := Rect2i(-320, 16, 1632, 880)   ## tutta la mappa, in pixel
const ATTESA_DOPO_BANDIERA := 1.5   ## secondi dopo il jingle prima di tornare al menu

## Stanze di combattimento in ordine: area, nemici, cancello d'uscita e finestra del tutorial
const STANZE := [
	{"area": "Stanze/Allenamento", "nemici": ["Nemici/Manichino"], "cancello": "Cancelli/Cancello0", "finestra": "azioni_base"},
	{"area": "Stanze/AzioniBase", "nemici": ["Nemici/NinjaVerde"], "cancello": "Cancelli/Cancello1", "finestra": ""},
	{"area": "Stanze/DeviaProiettili", "nemici": ["Nemici/NinjaGiallo"], "cancello": "Cancelli/Cancello2", "finestra": "devia_proiettili"},
	{"area": "Stanze/SchivaRaffiche", "nemici": ["Nemici/NinjaBlu"], "cancello": "Cancelli/Cancello3", "finestra": "schiva_raffiche"},
	{"area": "Stanze/ParaSpeciale", "nemici": ["Nemici/NinjaRosso"], "cancello": "Cancelli/Cancello4", "finestra": "para_speciale"},
]

## Musica: nel tutorial solo la traccia di combattimento (letta dall'autoload Musica)
var musica_fissa := "combattimento"

var _stanze_viste: Array[bool] = []
var _stanze_finite: Array[bool] = []
var _riposo_visto := false
var _arena_vista := false

@onready var giocatore: Giocatore = $Giocatore
@onready var finestra = $FinestraTutorial
@onready var boss: Nemico = $Nemici/BossNinja
@onready var cancello_arena: StaticBody2D = $Cancelli/CancelloArena
@onready var cancello_finale: StaticBody2D = $Cancelli/CancelloFinale
@onready var barra_boss: CanvasLayer = $BarraBoss
@onready var vita_boss: ProgressBar = $BarraBoss/Vita


func _ready() -> void:
	var cam: Camera2D = giocatore.get_node("Camera2D")
	cam.limit_left = LIMITI_TELECAMERA.position.x
	cam.limit_top = LIMITI_TELECAMERA.position.y
	cam.limit_right = LIMITI_TELECAMERA.end.x
	cam.limit_bottom = LIMITI_TELECAMERA.end.y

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
	giocatore.morto.connect(_on_giocatore_morto)

	# il cancello dell'arena è aperto finché il giocatore non entra
	cancello_arena.get_node("CollisionShape2D").disabled = true
	cancello_arena.visible = false
	vita_boss.max_value = boss.max_health
	barra_boss.visible = false


func _process(_delta: float) -> void:
	if barra_boss.visible:
		vita_boss.value = boss.current_health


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
## e il giocatore recupera tutta la vita
func _controlla_stanza(indice: int) -> void:
	for percorso in STANZE[indice]["nemici"]:
		if not get_node(percorso).is_dead:
			return
	_stanze_finite[indice] = true
	_apri_cancello(get_node(STANZE[indice]["cancello"]))
	giocatore.heal(giocatore.vita_max)
	Suoni.riproduci("cancello_aperto")
	Suoni.riproduci("vita_ripristinata")


func _apri_cancello(cancello: StaticBody2D) -> void:
	cancello.get_node("CollisionShape2D").set_deferred("disabled", true)
	var dissolvenza := create_tween()
	dissolvenza.tween_property(cancello, "modulate:a", 0.0, 0.5)
	dissolvenza.tween_callback(cancello.queue_free)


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


func _on_giocatore_morto() -> void:
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()
