class_name TatticheBoss
## Le scelte che si possono dare a un boss durante l'addestramento (Sagredo-Olivenza et al.
## 2019: il designer mette in pausa, guarda lo stato e sceglie). Due tipi:
##   TATTICHE: durano finché non se ne sceglie un'altra. Ognuna è un elenco di regole in
##             ordine di priorità, come un selettore di un Behavior Tree: si fa la prima
##             azione possibile. [azione, distanza minima, distanza massima, condizione]
##   CATENE:   si eseguono una volta, poi il boss torna alla tattica di prima. Partono solo
##             se tutte le azioni sono pronte.
## Le azioni sono quelle dei boss congelati, con le loro ricariche, e le distanze partono da
## quelle dei loro alberi. Gli "id" finiscono nei dati: non cambiarli dopo aver registrato.

const A := Nemico.Azione

## Condizioni delle regole
const FASE_2 := "fase_2"                        ## vita del boss al 50% o meno (come nel BT a mano)
const GIOCATORE_ATTACCA := "giocatore_attacca"

const BOSS := {
	"katana": {
		"nome": "Maestro della katana",
		"scena": "res://personaggi/nemici/boss_katana/boss_katana.tscn",
		"distanza_schivata": 24.0,   # reazione: schiva se il giocatore attacca da più vicino di così
		"scelte": {
			"quadrato": {"id": "addosso", "nome": "Stai addosso", "nota": "insegue, scatta e colpisce", "regole": [
				[A.ATTACCA, 0, 17], [A.AGGIRA, 0, 20], [A.SCATTO, 35, 160], [A.LANCIA, 160, INF], [A.INSEGUI, 0, INF]]},
			"triangolo": {"id": "attacchi_rossi", "nome": "Attacchi rossi", "nota": "vortice e assalto appena pronti", "regole": [
				[A.VORTICE, 20, 80], [A.ASSALTO, 33, 90], [A.ATTACCA, 0, 17], [A.INDIETREGGIA, 0, 35], [A.INSEGUI, 75, INF], [A.AGGIRA, 0, INF]]},
			"cerchio": {"id": "contrattacco", "nome": "Aspetta e colpisci", "nota": "gira al largo, scatta se attacchi", "regole": [
				[A.ATTACCA, 0, 17], [A.SCATTO, 24, 110, GIOCATORE_ATTACCA], [A.INDIETREGGIA, 0, 35], [A.INSEGUI, 70, INF], [A.AGGIRA, 0, INF]]},
			"croce": {"id": "distanza", "nome": "Tieni le distanze", "nota": "arretra e lancia shuriken", "regole": [
				[A.LANCIA, 35, 200], [A.INDIETREGGIA, 0, 80], [A.INSEGUI, 140, INF], [A.AGGIRA, 0, INF]]},
			"su": {"id": "catena_affondo", "nome": "Affondo", "catena": [A.SCATTO, A.ATTACCA]},
			"destra": {"id": "catena_tempesta", "nome": "Tempesta", "catena": [A.CATENA_SCATTI, A.VORTICE]},
			"giu": {"id": "catena_carica", "nome": "Carica e affondo", "catena": [A.ASSALTO, A.SCATTO, A.ATTACCA]},
		},
	},
	"ninja": {
		"nome": "Maestro Ninja",
		"scena": "res://personaggi/nemici/boss_ninja/boss_ninja.tscn",
		"distanza_schivata": 30.0,
		"scelte": {
			"quadrato": {"id": "addosso", "nome": "Corpo a corpo", "nota": "insegue e colpisce", "regole": [
				[A.ATTACCA, 0, 17], [A.AGGIRA, 0, 22], [A.INSEGUI, 0, INF]]},
			"triangolo": {"id": "attacchi_rossi", "nome": "Attacco rosso", "nota": "assalto appena pronto", "regole": [
				[A.ASSALTO, 33, 87], [A.ATTACCA, 0, 17], [A.INDIETREGGIA, 0, 40], [A.INSEGUI, 80, INF], [A.AGGIRA, 0, INF]]},
			"cerchio": {"id": "tiro", "nome": "Tiro a distanza", "nota": "lanci; raffica sotto metà vita", "regole": [
				[A.RAFFICA_KUNAI, 35, 140, FASE_2], [A.KUNAI_ESPLOSIVO, 47, 113], [A.VENTAGLIO, 50, 107], [A.LANCIA, 40, 140],
				[A.INDIETREGGIA, 0, 55], [A.INSEGUI, 110, INF], [A.AGGIRA, 0, INF]]},
			"croce": {"id": "distanza", "nome": "Tieni le distanze", "nota": "arretra senza attaccare", "regole": [
				[A.INDIETREGGIA, 0, 100], [A.INSEGUI, 150, INF], [A.AGGIRA, 0, INF]]},
			"su": {"id": "catena_trappola", "nome": "Fuga con trappola", "catena": [A.SCHIVA, A.KUNAI_ESPLOSIVO, A.VENTAGLIO]},
			"destra": {"id": "catena_pioggia", "nome": "Pioggia e carica", "catena": [A.LANCIA, A.VENTAGLIO, A.ASSALTO]},
			"giu": {"id": "catena_sparisci", "nome": "Colpisci e sparisci", "catena": [A.ATTACCA, A.SCHIVA, A.LANCIA]},
		},
	},
}


## I dati di una scelta a partire dal suo id ({} se non esiste)
static func scelta(id_boss: String, id: String) -> Dictionary:
	for voce in BOSS[id_boss]["scelte"].values():
		if voce["id"] == id:
			return voce
	return {}


static func e_catena(id_boss: String, id: String) -> bool:
	return scelta(id_boss, id).has("catena")


## Le azioni a durata che il boss usa nelle sue scelte (per mostrarne e registrarne le ricariche)
static func azioni_usate(id_boss: String) -> Array:
	var usate := []
	for voce in BOSS[id_boss]["scelte"].values():
		for azione in voce.get("catena", []) + voce.get("regole", []).map(func(regola): return regola[0]):
			if azione in Nemico.AZIONI_A_DURATA and not azione in usate:
				usate.append(azione)
	if not A.SCHIVA in usate:
		usate.append(A.SCHIVA)
	usate.sort()
	return usate
