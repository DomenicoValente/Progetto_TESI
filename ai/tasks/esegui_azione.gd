@tool
extends BTAction
## Fa eseguire al nemico una delle sue azioni (vedi personaggi/nemici/ninja_prova/nemico.gd).
## - Azioni continue (Attendi, Insegui, Indietreggia, Aggira): le avvia e
##   restituisce subito SUCCESS; il nemico continua a farle finché l'albero
##   non sceglie altro.
## - Azioni a durata (Attacca, Schiva, Lancia): le avvia e restituisce RUNNING
##   finché non sono finite, poi SUCCESS.

@export var azione: Nemico.Azione = Nemico.Azione.ATTENDI

var _avviata := false


func _generate_name() -> String:
	return "Esegui: " + str(Nemico.Azione.keys()[azione])


func _enter() -> void:
	_avviata = false


func _tick(_delta: float) -> Status:
	var nemico := agent as Nemico
	if nemico == null or nemico.is_dead:
		return FAILURE

	if not _avviata:
		if nemico.occupato:
			return RUNNING   # il nemico sta finendo un'altra azione: aspettiamo
		if not nemico.esegui(azione):
			return FAILURE   # es. attacco ancora in ricarica
		_avviata = true
		if not azione in Nemico.AZIONI_A_DURATA:
			return SUCCESS   # azione continua: avviata, il task ha finito

	# azione a durata: aspettiamo che il nemico la porti a termine
	return RUNNING if nemico.occupato else SUCCESS
