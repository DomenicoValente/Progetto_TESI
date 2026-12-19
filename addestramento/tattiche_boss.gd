class_name TatticheBoss
## Le quattro tattiche che si possono dare a un boss durante l'addestramento (Sagredo-Olivenza
## et al. 2019: il designer mette in pausa, guarda lo stato e sceglie). Una tattica dura finché
## non se ne sceglie un'altra. Ognuna risponde a uno stile di gioco e ha lo stesso
## nome e lo stesso tasto per i due boss, ma un comportamento diverso: il Maestro della katana
## preferisce il corpo a corpo, il Maestro Ninja la distanza.
## Le quattro tattiche devono essere NETTAMENTE diverse tra loro, perché chi gioca senta il
## cambio di IA: una tattica non usa tutte le azioni, solo quelle del suo carattere.
##   Attacca       → il giocatore è passivo: stagli addosso e attacca con tutto quello che hai
##   Contrattacca  → il giocatore spamma attacchi: punisci lo spam, attacca solo quando sei
##                   sicuro di colpire (dopo una tua schivata o quando lui è scoperto)
##   Evita i colpi → il giocatore spamma lanciabili: evitali, attacca con prudenza
##   Imprevedibile → il giocatore è bilanciato e prudente: a volte aggressivo, a volte
##                   difensivo, a intervalli irregolari, per spezzargli il ritmo
## Le azioni sono quelle dei boss congelati, con le loro ricariche. Gli "id" finiscono nei dati:
## non cambiarli dopo aver registrato.
##
## Manopole di una tattica:
##   "regole"     → azioni in ordine di priorità, come un selettore di un Behavior Tree: si fa la
##                  prima possibile. [azione, distanza minima, distanza massima, condizione]
##   "distanza"   → distanza da tenere quando nessuna regola vale (0 = sempre addosso)
##   "schivata"   → probabilità di schivare un attacco da vicino (da 0 a 1)
##   "dopo_schivata" → azioni da fare subito dopo la schivata
##   "contro_lanci"  → azioni da provare quando sta arrivando un lanciabile
##   "indietreggia_se_colpito" → appena colpito si allontana (come il BT del Maestro Ninja)
##   "punisce_spam" → azioni da provare quando è attaccato da vicino e non può schivare
##                    (il ninja come il suo BT: assalto o fendente; la katana vortice o fendente,
##                    mentre il suo BT risponde con scatto + fendente o assalto)
##   "pausa"      → secondi (minimo e massimo) tra un attacco e il successivo
##   "difensiva"  → (facoltativo) manopole che cambiano quando la tattica è in fase difensiva;
##   "alterna"    → secondi (minimo e massimo) di ogni fase: a caso, quindi a intervalli irregolari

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
				# resta appena fuori portata, schiva quasi tutto e risponde solo a colpo sicuro
				"regole": [[A.ATTACCA, 0, 22, GIOCATORE_SCOPERTO], [A.SCATTO, 25, 70, GIOCATORE_SCOPERTO]],
				"distanza": 40.0, "schivata": 0.9, "dopo_schivata": [A.SCATTO, A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.0],
				"punisce_spam": [A.VORTICE, A.ATTACCA]},
			"triangolo": {"id": "attacca", "nome": "Attacca",
				# sempre addosso, senza pause, con tutto il repertorio
				"regole": [[A.ATTACCA, 0, 22], [A.VORTICE, 0, 60], [A.ASSALTO, 40, 90], [A.CATENA_SCATTI, 35, 170], [A.SCATTO, 25, 160], [A.LANCIA, 160, 9999]],
				"distanza": 0.0, "schivata": 0.1, "dopo_schivata": [A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"cerchio": {"id": "evita_colpi", "nome": "Evita i colpi",
				# si avvicina con capriole quando il giocatore lancia; colpisce solo da molto vicino, con calma
				"regole": [[A.CATENA_SCATTI, 35, 170, GIOCATORE_LANCIA], [A.ATTACCA, 0, 17]],
				"distanza": 0.0, "schivata": 0.8, "dopo_schivata": [A.SCATTO], "contro_lanci": [A.SCATTO, A.SCHIVA], "pausa": [0.4, 0.6]},
			"croce": {"id": "imprevedibile", "nome": "Imprevedibile",
				# fase aggressiva: si butta dentro con scatti, fendenti e vortice
				"regole": [[A.CATENA_SCATTI, 20, 170], [A.SCATTO, 20, 120], [A.ATTACCA, 0, 22], [A.VORTICE, 0, 40]],
				"distanza": 0.0, "schivata": 0.5, "dopo_schivata": [A.SCATTO, A.ATTACCA], "contro_lanci": [], "pausa": [0.0, 0.2],
				# fase difensiva: si stacca, lancia lo shuriken e rientra solo se il giocatore si scopre
				"difensiva": {"regole": [[A.SCATTO, 20, 120, GIOCATORE_SCOPERTO], [A.ATTACCA, 0, 22, GIOCATORE_SCOPERTO], [A.LANCIA, 60, 9999]],
					"distanza": 80.0, "schivata": 0.9, "contro_lanci": [A.SCHIVA], "indietreggia_se_colpito": true},
				"alterna": [1.0, 3.5]},
		},
	},
	"ninja": {
		"nome": "Maestro Ninja",
		"scena": "res://personaggi/nemici/boss_ninja/boss_ninja.tscn",
		"distanza_schivata": 30.0,
		"scelte": {
			"quadrato": {"id": "contrattacca", "nome": "Contrattacca",
				# media distanza, schiva sempre, punisce lo spam; attacca solo quando il giocatore è scoperto
				"regole": [[A.ASSALTO, 33, 100, GIOCATORE_SCOPERTO], [A.VENTAGLIO, 20, 120, GIOCATORE_SCOPERTO], [A.LANCIA, 25, 140, GIOCATORE_SCOPERTO]],
				"distanza": 90.0, "schivata": 1.0, "dopo_schivata": [A.VENTAGLIO], "contro_lanci": [], "pausa": [0.0, 0.0],
				"indietreggia_se_colpito": true, "punisce_spam": [A.ASSALTO, A.ATTACCA]},
			"triangolo": {"id": "attacca", "nome": "Attacca",
				# addosso, e da lì usa tutto: lame a bruciapelo, raffica, carica, fendente
				"regole": [[A.ATTACCA, 0, 22], [A.RAFFICA_KUNAI, 0, 140], [A.VENTAGLIO, 0, 130], [A.ASSALTO, 33, 100], [A.KUNAI_ESPLOSIVO, 40, 120], [A.LANCIA, 0, 140]],
				"distanza": 0.0, "schivata": 0.3, "dopo_schivata": [A.LANCIA], "contro_lanci": [], "pausa": [0.0, 0.0]},
			"cerchio": {"id": "evita_colpi", "nome": "Evita i colpi",
				# lontano, schiva i lanciabili, risponde con calma; niente corpo a corpo, ma ogni tanto
				# (quando lo shuriken è in ricarica) l'assalto, per non essere prevedibile
				"regole": [[A.LANCIA, 35, 150], [A.VENTAGLIO, 35, 130, GIOCATORE_SCOPERTO], [A.RAFFICA_KUNAI, 35, 150, GIOCATORE_SCOPERTO], [A.ASSALTO, 40, 110]],
				"distanza": 110.0, "schivata": 1.0, "dopo_schivata": [A.LANCIA], "contro_lanci": [A.SCHIVA, A.VENTAGLIO], "pausa": [0.4, 0.8],
				"indietreggia_se_colpito": true},
			"croce": {"id": "imprevedibile", "nome": "Imprevedibile",
				# fase aggressiva: vicino, raffica, ventaglio, carica e fendente
				"regole": [[A.ATTACCA, 0, 22], [A.RAFFICA_KUNAI, 25, 140], [A.VENTAGLIO, 0, 130], [A.ASSALTO, 33, 100]],
				"distanza": 30.0, "schivata": 0.4, "dopo_schivata": [A.VENTAGLIO], "contro_lanci": [], "pausa": [0.0, 0.0],
				# fase difensiva: lontano, trappole e shuriken
				"difensiva": {"regole": [[A.KUNAI_ESPLOSIVO, 45, 120], [A.LANCIA, 35, 150]],
					"distanza": 110.0, "schivata": 1.0, "contro_lanci": [A.SCHIVA], "indietreggia_se_colpito": true},
				"alterna": [1.0, 3.5]},
		},
	},
}


static func scelta(id_boss: String, id: String) -> Dictionary:
	for voce in BOSS[id_boss]["scelte"].values():
		if voce["id"] == id:
			return voce
	return {}


## Le azioni a durata che il boss usa nelle sue tattiche (per registrarne le ricariche)
static func azioni_usate(id_boss: String) -> Array:
	var usate := [A.SCHIVA]
	for voce in BOSS[id_boss]["scelte"].values():
		for fase in [voce, voce.get("difensiva", {})]:
			for azione in fase.get("dopo_schivata", []) + fase.get("contro_lanci", []) + fase.get("punisce_spam", []) \
					+ fase.get("regole", []).map(func(regola): return regola[0]):
				if not azione in usate:
					usate.append(azione)
	usate.sort()
	return usate
