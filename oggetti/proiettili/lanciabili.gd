class_name Lanciabili
## Regole di interazione tra oggetti lanciati da parti diverse (giocatore e nemici):
##  - shuriken e kunai (anche quelli del ventaglio e della raffica) che toccano un
##    lanciabile avversario lo fanno sparire, e spariscono anche loro;
##  - gli oggetti esplosivi (kunai esplosivo, bomba, dinamite, bomba di triboli)
##    toccati da un lanciabile avversario esplodono all'istante.
## Gli oggetti lanciati dalla stessa parte non si toccano tra loro.
## Ogni lanciabile sta nel gruppo GRUPPO e ha la proprietà `gruppo_bersaglio`
## ("enemies" se lo lancia il giocatore, "player" se lo lancia un nemico).

const GRUPPO := "lanciabili"


## Il lanciabile avversario a cui appartiene `area` (l'area stessa o il suo genitore),
## oppure null se l'area non è un lanciabile o è della stessa parte di `io`.
static func avversario(io: Node, area: Area2D) -> Node:
	var altro: Node = null
	if area.is_in_group(GRUPPO):
		altro = area
	elif area.get_parent() and area.get_parent().is_in_group(GRUPPO):
		altro = area.get_parent()
	if altro == null or altro == io:
		return null
	if altro.get("gruppo_bersaglio") == io.get("gruppo_bersaglio"):
		return null
	return altro
