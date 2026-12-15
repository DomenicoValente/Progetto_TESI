extends Node2D
## Livello 3: una persona interpreta un boss con il controller (prima parte di T1/T2).
## Nella stanza c'è solo un manichino con vita infinita che fa da bersaglio: sta nel
## gruppo "player", quindi mira e colpi del boss funzionano come contro il giocatore.
## Il boss si sceglie nel menu dedicato (ui/menu_boss), aperto all'inizio e poi con
## Options. I comandi stanno in personaggi/nemici/guida/comandi_boss.gd; le ricariche
## delle catene sono parametri del nodo GuidaBoss.

const PARTENZA_BOSS := Vector2(320, 360)
const ATTESA_RIPARTENZA := 1.5   ## secondi prima che il boss ritorni, se muore (es. per la sua stessa esplosione)

var musica_fissa := "combattimento"   ## letta dall'autoload Musica
var boss: Nemico

@onready var guida: GuidaBoss = $GuidaBoss
@onready var telecamera: Camera2D = $Telecamera


func _ready() -> void:
	$MenuBoss.boss_scelto.connect(_interpreta)
	$MenuBoss.apri()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(boss):
		telecamera.position = boss.position


## Mette in campo il boss scelto (al posto di quello di prima) e ne dà i comandi alla persona
func _interpreta(id: String) -> void:
	if is_instance_valid(boss):
		boss.queue_free()
	for lanciabile in get_tree().get_nodes_in_group(Lanciabili.GRUPPO):
		lanciabile.queue_free()
	var dati: Dictionary = ComandiBoss.BOSS[id]
	boss = load(dati["scena"]).instantiate()
	for parametro in dati["parametri"]:
		boss.set(parametro, dati["parametri"][parametro])
	boss.attivo_all_inizio = false   # il Behavior Tree resta spento
	boss.position = PARTENZA_BOSS
	add_child(boss)
	boss.morto.connect(_on_boss_morto.bind(boss, id))
	guida.guida(boss, id)


func _on_boss_morto(caduto: Nemico, id: String) -> void:
	await get_tree().create_timer(ATTESA_RIPARTENZA, false).timeout
	if is_instance_valid(caduto) and caduto == boss:   # nel frattempo può averne scelto un altro
		_interpreta(id)
