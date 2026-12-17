extends LivelloBase
## Addestramento di un boss (metodo di Sagredo-Olivenza et al. 2019, con due persone):
## una combatte, l'altra ogni tanto mette in pausa e sceglie la tattica del boss.
##   ChiComanda         → chi usa controller e tastiera
##   SceltaBoss         → quale boss e chi usa quale dispositivo
##   MenuTattiche       → pausa, stato e scelta
##   EsecutoreTattiche  → fa eseguire la scelta al boss
##   StileGiocatore     → conta cosa ha fatto il giocatore negli ultimi 10 secondi
##   Registratore       → scrive i dati da cui si impara
## Ogni partita comincia con la tattica predefinita (TatticheBoss.PREDEFINITA); quando uno
## dei due muore si ricomincia con lo stesso boss.

const LIMITI_TELECAMERA := Rect2i(0, 0, 640, 640)   ## la stanza, in pixel
const PARTENZA_BOSS := Vector2(320, 440)
const ATTESA_RIPARTENZA := 2.0       ## secondi prima di ricominciare

static var _prossimo_boss := ""      ## boss della partita che ricomincia ("" = si sceglie)

var _finita := false

@onready var comandi: ChiComanda = $ChiComanda
@onready var esecutore: EsecutoreTattiche = $EsecutoreTattiche


func _ready() -> void:
	barra_boss.visible = false
	$SceltaBoss.comandi = comandi
	$SceltaBoss.boss_scelto.connect(_ricomincia_con)
	$MenuTattiche.comandi = comandi
	$MenuTattiche.giocatore = giocatore
	if _prossimo_boss == "":
		$SceltaBoss.apri()
	else:
		_inizia(_prossimo_boss)
		_prossimo_boss = ""


func _ricomincia_con(id: String) -> void:
	_prossimo_boss = id
	get_tree().reload_current_scene()


func _inizia(id: String) -> void:
	Inventario.ricarica_tutto()      # ogni partita parte dalle stesse condizioni
	var dati: Dictionary = TatticheBoss.BOSS[id]
	var nuovo: Nemico = load(dati["scena"]).instantiate()
	nuovo.attivo_all_inizio = false  # il Behavior Tree resta spento
	nuovo.mostra_debug = false
	nuovo.position = PARTENZA_BOSS
	add_child(nuovo)
	prepara_livello(nuovo, LIMITI_TELECAMERA)
	$BarraBoss/Nome.text = dati["nome"].to_upper()
	barra_boss.visible = true
	esecutore.prendi(boss, id, LIMITI_TELECAMERA)
	$MenuTattiche.esecutore = esecutore
	$StileGiocatore.osserva(boss, giocatore)
	$MenuTattiche.stile = $StileGiocatore
	$Registratore.inizia(esecutore, giocatore, $StileGiocatore)
	boss.morto.connect(_fine_partita.bind(id, "vince_giocatore"))
	giocatore.morto.connect(_fine_partita.bind(id, "vince_boss"))
	for i in 2:
		await get_tree().physics_frame   # così il boss conosce già la distanza dal giocatore
	esecutore.scegli(TatticheBoss.PREDEFINITA, true)
	$MenuTattiche.parti()


func _fine_partita(id: String, esito: String) -> void:
	if _finita:
		return   # sono morti tutti e due insieme
	_finita = true
	$Registratore.finisci(esito)
	await get_tree().create_timer(ATTESA_RIPARTENZA).timeout
	_ricomincia_con(id)
