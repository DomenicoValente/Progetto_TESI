class_name Direzioni
## Le quattro direzioni degli sprite ("down", "up", "left", "right"), usate da
## giocatore e nemici per scegliere le animazioni e orientare le hitbox.

## ordine delle direzioni quando un personaggio gira su sé stesso (senso antiorario)
const GIRO := ["right", "up", "left", "down"]

const VETTORI := {
	"down": Vector2.DOWN, "up": Vector2.UP,
	"left": Vector2.LEFT, "right": Vector2.RIGHT,
}


## La direzione più vicina a un vettore qualsiasi
static func da_vettore(v: Vector2) -> String:
	if abs(v.x) > abs(v.y):
		return "right" if v.x > 0 else "left"
	return "down" if v.y > 0 else "up"


static func in_vettore(direzione: String) -> Vector2:
	return VETTORI.get(direzione, Vector2.DOWN)
