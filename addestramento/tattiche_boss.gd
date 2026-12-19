class_name TatticheBoss
## Le quattro tattiche che si possono dare a un boss durante l'addestramento (Sagredo-Olivenza
## et al. 2019: il designer mette in pausa, guarda lo stato e sceglie). Una tattica dura finché
## non se ne sceglie un'altra. Ognuna risponde a uno stile di gioco e ha lo stesso
## nome e lo stesso tasto per i due boss, ma un comportamento diverso: il Maestro della katana
## preferisce il corpo a corpo, il Maestro Ninja la distanza. Ognuno però può usare tutte le
## sue azioni, come il suo Behavior Tree: quelle dell'altro tipo stanno in fondo, come ripiego.
##   Contrattacca  → il giocatore spamma attacchi
##   Attacca       → il giocatore è passivo
##   Evita i colpi → il giocatore spamma lanciabili
##   Imprevedibile → il giocatore è prudente: aspetta gli attacchi rossi o schiva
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
##   "indietreggia_se_colpito" → appena colpito si allontana (come il BT del Maestro Ninja)
##   "punisce_spam" → attaccato da vicino senza poter schivare: assalto se pronto, altrimenti fendente
##                    (come il BT del Maestro Ninja)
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
			"quadrato": {"id": "contrattacca", "nome": "Contrattacca",
				"regole": [[A.VORTICE, 0, 80, GIOCATORE_AGGRESSIVO], [A.ATTACCA, 0, 17], [A.CATENA_SCATTI, 35, 170, GIOCATORE_AGGRESSIVO], [A.SCATTO, 25, 160, GIOCATORE_AGGRESSIVO], [A.ASSALTO, 40, 90, GIOCATORE_AGGRESSIVO], [A.LANCIA, 160, 9999]],
				"distanza": 0.0, "schivata": 0.2, "dopo_schivata": [A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"triangolo": {"id": "attacca", "nome": "Attacca",
				"regole": [[A.ATTACCA, 0, 17], [A.CATENA_SCATTI, 35, 170, GIOCATORE_PASSIVO], [A.SCATTO, 25, 160, GIOCATORE_PASSIVO], [A.VORTICE, 17, 40, GIOCATORE_PASSIVO], [A.ASSALTO, 60, 90, GIOCATORE_PASSIVO], [A.LANCIA, 160, 9999]],
				"distanza": 0.0, "schivata": 0.1, "dopo_schivata": [A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"cerchio": {"id": "evita_colpi", "nome": "Evita i colpi",
				"regole": [[A.ATTACCA, 0, 17], [A.SCATTO, 25, 170, GIOCATORE_LANCIA], [A.CATENA_SCATTI, 35, 170, GIOCATORE_LANCIA], [A.LANCIA, 160, 9999]],
				"distanza": 0.0, "schivata": 0.8, "dopo_schivata": [A.SCATTO], "contro_lanci": [A.SCATTO, A.SCHIVA], "pausa": [0.3, 0.3]},
			"croce": {"id": "imprevedibile", "nome": "Imprevedibile",
				"regole": [[A.CATENA_SCATTI, 20, 170, GIOCATORE_SCOPERTO], [A.SCATTO, 20, 120, GIOCATORE_SCOPERTO], [A.ATTACCA, 0, 17], [A.LANCIA, 160, 9999]],
				"distanza": 0.0, "schivata": 0.8, "dopo_schivata": [A.SCATTO, A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.2]},
		},
	},
	"ninja": {
		"nome": "Maestro Ninja",
		"scena": "res://personaggi/nemici/boss_ninja/boss_ninja.tscn",
		"distanza_schivata": 30.0,
		"scelte": {
			"quadrato": {"id": "contrattacca", "nome": "Contrattacca",
				"regole": [[A.ASSALTO, 33, 100], [A.RAFFICA_KUNAI, 35, 140, GIOCATORE_AGGRESSIVO], [A.KUNAI_ESPLOSIVO, 40, 120, GIOCATORE_AGGRESSIVO], [A.SCHIVA, 0, 35], [A.VENTAGLIO, 20, 120], [A.LANCIA, 25, 140], [A.ATTACCA, 0, 17]],
				"distanza": 100.0, "schivata": 1.0, "dopo_schivata": [A.VENTAGLIO], "contro_lanci": [], "pausa": [0.0, 0.0], "indietreggia_se_colpito": true,
				"punisce_spam": true},
			"triangolo": {"id": "attacca", "nome": "Attacca",
				"regole": [[A.RAFFICA_KUNAI, 35, 140, GIOCATORE_PASSIVO], [A.KUNAI_ESPLOSIVO, 40, 120, GIOCATORE_PASSIVO], [A.ASSALTO, 40, 90, GIOCATORE_PASSIVO], [A.VENTAGLIO, 40, 110], [A.LANCIA, 40, 140], [A.ATTACCA, 0, 17]],
				"distanza": 75.0, "schivata": 0.3, "dopo_schivata": [A.LANCIA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"cerchio": {"id": "evita_colpi", "nome": "Evita i colpi",
				"regole": [[A.RAFFICA_KUNAI, 35, 150, GIOCATORE_LANCIA], [A.VENTAGLIO, 35, 130], [A.LANCIA, 35, 150], [A.ATTACCA, 0, 17]],
				"distanza": 100.0, "schivata": 1.0, "dopo_schivata": [A.LANCIA], "contro_lanci": [A.SCHIVA, A.LANCIA, A.VENTAGLIO], "pausa": [0.0, 0.0], "indietreggia_se_colpito": true},
			"croce": {"id": "imprevedibile", "nome": "Imprevedibile",
				"regole": [[A.RAFFICA_KUNAI, 30, 140, GIOCATORE_SCOPERTO], [A.VENTAGLIO, 30, 110, GIOCATORE_SCOPERTO], [A.KUNAI_ESPLOSIVO, 45, 115, GIOCATORE_SCOPERTO], [A.LANCIA, 30, 140, GIOCATORE_SCOPERTO], [A.ATTACCA, 0, 17]],
				"distanza": 0.0, "schivata": 0.5, "dopo_schivata": [A.VENTAGLIO], "contro_lanci": [], "pausa": [0.0, 0.0], "indietreggia_se_colpito": true},
		},
	},
}


## I dati di una tattica a partire dal suo id ({} se non esiste)
static func scelta(id_boss: String, id: String) -> Dictionary:
	for voce in BOSS[id_boss]["scelte"].values():
		if voce["id"] == id:
			return voce
	return {}


## Le azioni a durata che il boss usa nelle sue tattiche (per registrarne le ricariche)
static func azioni_usate(id_boss: String) -> Array:
	var usate := [A.SCHIVA]
	for voce in BOSS[id_boss]["scelte"].values():
		for azione in voce["dopo_schivata"] + voce["contro_lanci"] + voce["regole"].map(func(regola): return regola[0]):
			if not azione in usate:
				usate.append(azione)
	usate.sort()
	return usate
