extends Area2D
## Tribolo (sparso dalla bomba di triboli). Vola per un attimo dal punto dell'esplosione
## alla sua `destinazione`, poi resta a terra: il primo nemico che ci mette piede
## subisce danno e il tribolo sparisce.
## Nella scena non ci possono essere più di MAX_IN_SCENA triboli: quando se ne
## aggiungono altri, spariscono i più vecchi.

const MAX_IN_SCENA := 10
const GRUPPO := "triboli"

static var _contatore := 0       ## ordine di comparsa, per sapere quali sono i più vecchi

var destinazione := Vector2.ZERO
var danno := 6
var gruppo_bersaglio := "enemies"

@export var durata_volo := 0.18


func _ready() -> void:
	add_to_group(GRUPPO)
	_contatore += 1
	set_meta("ordine", _contatore)
	monitoring = false           # finché vola non fa danno
	body_entered.connect(_on_body_entered)
	var volo := create_tween()
	volo.tween_property(self, "global_position", destinazione, durata_volo) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	volo.tween_callback(func(): monitoring = true)
	_limita_triboli()


## Se nella scena ci sono più di MAX_IN_SCENA triboli, elimina i più vecchi
func _limita_triboli() -> void:
	var presenti: Array[Node] = []
	for nodo in get_tree().get_nodes_in_group(GRUPPO):
		if not nodo.is_queued_for_deletion():
			presenti.append(nodo)
	presenti.sort_custom(func(a, b): return a.get_meta("ordine") < b.get_meta("ordine"))
	while presenti.size() > MAX_IN_SCENA:
		presenti.pop_front().queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(gruppo_bersaglio):
		if body.has_method("take_damage"):
			body.take_damage(danno)
		# stordisce solo i nemici che hanno la regola accesa (durata_stordimento_tribolo > 0)
		if body.has_method("stordisci") and "durata_stordimento_tribolo" in body:
			body.stordisci(body.durata_stordimento_tribolo, global_position)
		Suoni.riproduci("tribolo")
		queue_free()
