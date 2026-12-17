class_name TatticheBoss
## Le scelte che si possono dare a un boss durante l'addestramento (Sagredo-Olivenza et al.
## 2019: il designer mette in pausa, guarda lo stato e sceglie). Due tipi:
##   TATTICHE: durano finché non se ne sceglie un'altra. Ognuna risponde a uno stile di gioco e
##             ha lo stesso nome e lo stesso tasto per i due boss, ma un comportamento diverso:
##             il Maestro della katana combatte corpo a corpo, il Maestro Ninja a distanza.
##   CATENE:   si eseguono una volta, poi il boss torna alla tattica di prima. Partono solo
##             se tutte le azioni sono pronte.
## Le azioni sono quelle dei boss congelati, con le loro ricariche. Gli "id" finiscono nei dati:
## non cambiarli dopo aver registrato (altrimenti cambia anche la versione in registratore.gd).
##
## Manopole di una tattica:
##   "regole"     → azioni in ordine di priorità, come un selettore di un Behavior Tree: si fa la
##                  prima possibile. [azione, distanza minima, distanza massima, condizione]
##   "distanza"   → distanza da tenere quando nessuna regola vale (0 = sempre addosso)
##   "schivata"   → probabilità di schivare un attacco da vicino (da 0 a 1)
##   "dopo_schivata" → azioni da fare subito dopo la schivata
##   "contro_lanci"  → azioni da provare quando sta arrivando un lanciabile
##   "pausa"      → secondi (minimo e massimo) tra un attacco e il successivo

const A := Nemico.Azione

## Condizioni delle regole: il segno tipico dello stile a cui la tattica risponde
## (i tempi sono in esecutore_tattiche.gd)
const GIOCATORE_SCOPERTO := "giocatore_scoperto"   ## ha appena finito una schivata o una parata
const GIOCATORE_PASSIVO := "giocatore_passivo"     ## non attacca e non lancia da un po'
const GIOCATORE_AGGRESSIVO := "giocatore_aggressivo"   ## ha attaccato da poco
const GIOCATORE_LANCIA := "giocatore_lancia"       ## ha lanciato qualcosa da poco

const BOSS := {
	"katana": {
		"nome": "Maestro della katana",
		"scena": "res://personaggi/nemici/boss_katana/boss_katana.tscn",
		"distanza_schivata": 24.0,   # un attacco si schiva solo da più vicino di così
		"scelte": {
			"quadrato": {"id": "anti_attacco", "nome": "Anti-attacco", "nota": "risponde ai colpi con vortice e assalto",
				"regole": [[A.VORTICE, 0, 80, GIOCATORE_AGGRESSIVO], [A.ATTACCA, 0, 17], [A.CATENA_SCATTI, 35, 170, GIOCATORE_AGGRESSIVO], [A.SCATTO, 25, 160, GIOCATORE_AGGRESSIVO], [A.ASSALTO, 40, 90, GIOCATORE_AGGRESSIVO]],
				"distanza": 0.0, "schivata": 0.2, "dopo_schivata": [A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"triangolo": {"id": "anti_attesa", "nome": "Anti-attesa", "nota": "pressione continua se aspetti",
				"regole": [[A.ATTACCA, 0, 17], [A.CATENA_SCATTI, 35, 170, GIOCATORE_PASSIVO], [A.SCATTO, 25, 160, GIOCATORE_PASSIVO], [A.VORTICE, 17, 40, GIOCATORE_PASSIVO], [A.ASSALTO, 60, 90, GIOCATORE_PASSIVO]],
				"distanza": 0.0, "schivata": 0.1, "dopo_schivata": [A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"cerchio": {"id": "anti_lanci", "nome": "Anti-lanci", "nota": "attraversa i lanci e ti sta addosso",
				"regole": [[A.ATTACCA, 0, 17], [A.SCATTO, 25, 170, GIOCATORE_LANCIA], [A.CATENA_SCATTI, 35, 170, GIOCATORE_LANCIA]],
				"distanza": 0.0, "schivata": 0.8, "dopo_schivata": [A.SCATTO], "contro_lanci": [A.SCATTO, A.SCHIVA], "pausa": [0.3, 0.3]},
			"croce": {"id": "anti_difesa", "nome": "Anti-difesa", "nota": "colpisce dopo schivate e parate",
				"regole": [[A.CATENA_SCATTI, 20, 170, GIOCATORE_SCOPERTO], [A.SCATTO, 20, 120, GIOCATORE_SCOPERTO], [A.ATTACCA, 0, 17]],
				"distanza": 0.0, "schivata": 0.8, "dopo_schivata": [A.SCATTO, A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.2]},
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
			"quadrato": {"id": "anti_attacco", "nome": "Anti-attacco", "nota": "scappa e copre la fuga con i lanci",
				"regole": [[A.ASSALTO, 0, 100], [A.SCHIVA, 0, 35], [A.VENTAGLIO, 20, 120], [A.LANCIA, 25, 140]],
				"distanza": 100.0, "schivata": 1.0, "dopo_schivata": [A.VENTAGLIO], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"triangolo": {"id": "anti_attesa", "nome": "Anti-attesa", "nota": "raffica, esplosivi e assalto se aspetti",
				"regole": [[A.RAFFICA_KUNAI, 35, 140, GIOCATORE_PASSIVO], [A.KUNAI_ESPLOSIVO, 40, 120, GIOCATORE_PASSIVO], [A.ASSALTO, 40, 90, GIOCATORE_PASSIVO], [A.VENTAGLIO, 40, 110], [A.LANCIA, 40, 140]],
				"distanza": 75.0, "schivata": 0.3, "dopo_schivata": [A.LANCIA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"cerchio": {"id": "anti_lanci", "nome": "Anti-lanci", "nota": "i suoi lanci distruggono i tuoi",
				"regole": [[A.RAFFICA_KUNAI, 35, 150, GIOCATORE_LANCIA], [A.VENTAGLIO, 35, 130], [A.LANCIA, 35, 150]],
				"distanza": 100.0, "schivata": 1.0, "dopo_schivata": [A.LANCIA], "contro_lanci": [A.SCHIVA, A.LANCIA, A.VENTAGLIO], "pausa": [0.0, 0.0]},
			"croce": {"id": "anti_difesa", "nome": "Anti-difesa", "nota": "lancia dopo schivate e parate",
				"regole": [[A.RAFFICA_KUNAI, 30, 140, GIOCATORE_SCOPERTO], [A.VENTAGLIO, 30, 110, GIOCATORE_SCOPERTO], [A.KUNAI_ESPLOSIVO, 45, 115, GIOCATORE_SCOPERTO], [A.LANCIA, 30, 140]],
				"distanza": 55.0, "schivata": 0.5, "dopo_schivata": [A.VENTAGLIO], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"su": {"id": "catena_trappola", "nome": "Fuga con trappola", "catena": [A.SCHIVA, A.KUNAI_ESPLOSIVO, A.VENTAGLIO]},
			"destra": {"id": "catena_pioggia", "nome": "Pioggia e carica", "catena": [A.LANCIA, A.VENTAGLIO, A.ASSALTO]},
			"giu": {"id": "catena_lame", "nome": "Muro di lame", "catena": [A.VENTAGLIO, A.LANCIA, A.KUNAI_ESPLOSIVO]},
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
	var usate := [A.SCHIVA]
	for voce in BOSS[id_boss]["scelte"].values():
		for azione in voce.get("catena", []) + voce.get("dopo_schivata", []) + voce.get("contro_lanci", []) \
				+ voce.get("regole", []).map(func(regola): return regola[0]):
			if not azione in usate:
				usate.append(azione)
	usate.sort()
	return usate
