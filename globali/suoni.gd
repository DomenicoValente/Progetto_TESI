extends Node
## Effetti sonori (autoload "Suoni"). Tutti i suoni del gioco sono elencati qui:
## per cambiarne uno basta cambiare il file nella tabella SUONI (o il volume).
## Uso nel codice:  Suoni.riproduci("attacco_katana")
## I suoni passano dal bus "Effetti" (volume regolabile in Opzioni → Suono).

const CARTELLA := "res://assets/Ninja Adventure - Asset Pack/Ninja Adventure - Asset Pack/Audio/Sounds/"

## nome → [file dentro Audio/Sounds, volume in dB]
const SUONI := {
	# --- giocatore: armi
	"attacco_katana":    ["Whoosh & Slash/Slash.wav", -4.0],
	"attacco_ascia":     ["Whoosh & Slash/Slash2.wav", -3.0],
	"attacco_lancia":    ["Whoosh & Slash/Whoosh.wav", 0.0],
	"carica":            ["Magic & Skill/Fx.wav", -6.0],          # attacco caricato: il ninja trema
	"scatto_caricato":   ["Whoosh & Slash/Whoosh2.wav", -3.0],    # partenza dello scatto
	"rotazione":         ["Whoosh & Slash/Slash5.wav", -6.0],     # ogni giro / affondo dello scatto
	# --- giocatore: difesa e danni
	"schivata":          ["Jump & Bounce/Jump2.wav", -6.0],
	"parata":            ["Jump & Bounce/Bounce.wav", -4.0],      # tasto parata premuto
	"parata_riuscita":   ["Whoosh & Slash/Sword2.wav", -2.0],     # clang: parata andata a segno
	"giocatore_colpito": ["Hit & Impact/Hit5.wav", -3.0],
	"giocatore_morto":   ["Hit & Impact/Hit2.wav", 0.0],
	"vita_ripristinata": ["Magic & Skill/Heal.wav", -4.0],
	"pozione":           ["Magic & Skill/Heal2.wav", -3.0],       # cura con la pozione
	# --- lanciabili
	"lancio_leggero":    ["Whoosh & Slash/Launch.wav", 2.0],
	"lancio_pesante":    ["Jump & Bounce/Jump3.wav", -5.0],
	"scontro_lanciabili":["Hit & Impact/Impact4.wav", -4.0],      # kunai / shuriken che si annullano
	"esplosione":        ["Elemental/Explosion.wav", -5.0],       # kunai esplosivo e bomba
	"esplosione_grande": ["Elemental/Explosion4.wav", -4.0],      # dinamite
	"scoppio_triboli":   ["Jump & Bounce/Bounce2.wav", -6.0],     # bomba di triboli (senza danno)
	"tribolo":           ["Hit & Impact/Hit7.wav", -9.0],         # un nemico pesta un tribolo
	"ricarica_pronta":   ["Bonus/Coin3.wav", -4.0],               # un lanciabile si è ricaricato
	# --- nemici
	"nemico_attacco":    ["Whoosh & Slash/Slash3.wav", -6.0],
	"nemico_colpito":    ["Hit & Impact/Hit3.wav", -2.0],
	"nemico_morto":      ["Hit & Impact/Hit8.wav", -2.0],
	"allarme_assalto":   ["Alert/Alert2.wav", -4.0],              # compare il "!" dell'attacco rosso
	"assalto_carica":    ["Whoosh & Slash/Slash4.wav", -2.0],     # lo scatto dell'attacco rosso
	# --- livello e interfaccia
	"cancello_aperto":   ["Bonus/Bonus2.wav", -2.0],
	"finestra_tutorial": ["Menu/Menu5.wav", -4.0],
}

const VOCI := 16                 ## suoni che possono suonare insieme
const VARIAZIONE_TONO := 0.06    ## piccola variazione casuale del tono, per non sentire sempre lo stesso suono

var _lettori: Array[AudioStreamPlayer] = []
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOCI:
		var lettore := AudioStreamPlayer.new()
		lettore.bus = &"Effetti"
		add_child(lettore)
		_lettori.append(lettore)


func riproduci(nome: String) -> void:
	if not SUONI.has(nome):
		push_warning("Suono sconosciuto: " + nome)
		return
	var voce: Array = SUONI[nome]
	if not _cache.has(nome):
		_cache[nome] = load(CARTELLA + voce[0])
	var lettore := _lettore_libero()
	lettore.stream = _cache[nome]
	lettore.volume_db = voce[1]
	lettore.pitch_scale = 1.0 + randf_range(-VARIAZIONE_TONO, VARIAZIONE_TONO)
	lettore.play()


func _lettore_libero() -> AudioStreamPlayer:
	for lettore in _lettori:
		if not lettore.playing:
			return lettore
	# tutti occupati: riuso quello che sta suonando da più tempo
	var piu_vecchio := _lettori[0]
	for lettore in _lettori:
		if lettore.get_playback_position() > piu_vecchio.get_playback_position():
			piu_vecchio = lettore
	return piu_vecchio
