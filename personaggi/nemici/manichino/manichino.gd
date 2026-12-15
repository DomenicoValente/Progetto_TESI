extends StaticBody2D
## Manichino da allenamento (prima stanza del tutorial).
## Non si muove e non attacca: ha solo l'animazione "colpito" (oscilla e lampeggia)
## e l'animazione "morte" (la testa salta via e il sacco cade a terra).
## Sta nel gruppo "enemies", quindi lo colpiscono armi, lanciabili e bombe come un
## nemico normale; quando muore emette `morto` (il tutorial apre il cancello).

signal morto

@export var max_health := 150
@export var vita_infinita := false     ## true: mostra il danno di ogni colpo ma non muore mai (livello 3)
@export var gruppo := "enemies"        ## "player": fa da bersaglio a un boss (livello 3)

var current_health: int
var is_dead := false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_bar: ProgressBar = $HealthBar


func _ready() -> void:
	remove_from_group("enemies")   # gruppo scritto nella scena
	add_to_group(gruppo)
	health_bar.visible = not vita_infinita
	current_health = max_health
	health_bar.max_value = max_health
	health_bar.value = current_health
	anim.animation_finished.connect(_on_animation_finished)
	anim.play("fermo")


## Il manichino è sempre "attivo": il tutorial lo chiama come per gli altri nemici
func attiva() -> void:
	pass


func take_damage(amount: int, _da_posizione: Vector2 = Vector2.INF) -> void:
	if is_dead:
		return
	if vita_infinita:
		ScrittaVolante.mostra(self, "-%d" % amount, Color(1, 0.25, 0.2))
	else:
		current_health = clampi(current_health - amount, 0, max_health)
	health_bar.value = current_health
	if current_health <= 0:
		_muori()
		return
	Suoni.riproduci("nemico_colpito")
	anim.play("colpito")
	anim.frame = 0
	# lampo bianco
	anim.modulate = Color(1.8, 1.8, 1.8)
	create_tween().tween_property(anim, "modulate", Color.WHITE, 0.12)


func _muori() -> void:
	is_dead = true
	health_bar.visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	anim.modulate = Color.WHITE
	Suoni.riproduci("nemico_morto")
	anim.play("morte")
	morto.emit()


func _on_animation_finished() -> void:
	if anim.animation == &"colpito":
		anim.play("fermo")
