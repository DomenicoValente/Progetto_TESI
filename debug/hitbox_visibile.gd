extends Node2D
class_name HitboxVisibile
## Strumento di debug: disegna le forme di collisione del nodo genitore, così da
## vederle mentre si gioca. Funziona con:
##   - Area2D (hitbox delle armi, proiettili, esplosioni): rossa quando può fare danno
##   - corpi (giocatore, nemici): il corpo che può essere colpito, di un altro colore;
##     se la sua hitbox è spenta (collision_layer = 0, es. durante la schivata) non si vede
## Per nasconderle tutte basta mettere ATTIVE = false qui sotto.

const ATTIVE := false

@export var colore := Color(1.0, 0.15, 0.15, 0.45)
@export var mostra_spenta := false   ## mostra il contorno anche quando la hitbox è spenta


func _ready() -> void:
	z_index = 50
	visible = ATTIVE


func _process(_delta: float) -> void:
	if ATTIVE:
		queue_redraw()


func _draw() -> void:
	var genitore := get_parent() as CollisionObject2D
	if genitore == null:
		return
	var area := genitore as Area2D
	if area == null and genitore.collision_layer == 0:
		return   # corpo con la hitbox spenta (es. giocatore durante la schivata)
	var invulnerabile: bool = genitore.get("in_schivata") == true
	for figlio in genitore.get_children():
		var forma := figlio as CollisionShape2D
		if forma == null or forma.shape == null:
			continue
		var accesa := not forma.disabled and (area == null or area.monitoring)
		if not accesa and not mostra_spenta:
			continue
		var pieno := accesa and not invulnerabile
		var c := colore if pieno else Color(colore, 0.35)
		var bordo := Color(c, 1.0)
		draw_set_transform(forma.position - position, forma.rotation)
		var s := forma.shape
		if s is CircleShape2D:
			if pieno:
				draw_circle(Vector2.ZERO, s.radius, c)
			draw_arc(Vector2.ZERO, s.radius, 0.0, TAU, 24, bordo, 1.0)
		elif s is RectangleShape2D:
			var rett := Rect2(-s.size / 2.0, s.size)
			if pieno:
				draw_rect(rett, c)
			draw_rect(rett, bordo, false, 1.0)
		elif s is ConvexPolygonShape2D:
			if pieno:
				draw_colored_polygon(s.points, c)
			var chiuso: PackedVector2Array = s.points.duplicate()
			chiuso.append(s.points[0])
			draw_polyline(chiuso, bordo, 1.0)
		elif s is CapsuleShape2D:
			var r: float = s.radius
			var meta: float = maxf(0.0, s.height / 2.0 - r)
			if pieno:
				draw_rect(Rect2(-r, -meta, 2.0 * r, 2.0 * meta), c)
				draw_circle(Vector2(0, -meta), r, c)
				draw_circle(Vector2(0, meta), r, c)
			draw_arc(Vector2(0, -meta), r, PI, TAU, 12, bordo, 1.0)
			draw_arc(Vector2(0, meta), r, 0.0, PI, 12, bordo, 1.0)
			draw_line(Vector2(-r, -meta), Vector2(-r, meta), bordo, 1.0)
			draw_line(Vector2(r, -meta), Vector2(r, meta), bordo, 1.0)
