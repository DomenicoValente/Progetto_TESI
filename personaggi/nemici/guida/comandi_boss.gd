class_name ComandiBoss
## Comandi (controller PS5) dei due boss quando li interpreta una persona.
##   "comandi": tasto → azione singola
##   "catene":  croce direzionale → azioni di fila
## Non ci sono ricariche, né per le azioni né per le catene.
## Il movimento è sulla levetta sinistra. La mira è automatica: ogni azione si dirige
## da sola verso il bersaglio, come quando decide il Behavior Tree.
## Per cambiare un comando basta modificare la tabella BOSS (la leggono sia la guida
## sia il menu che mostra i comandi).

const A := Nemico.Azione

## Parametri di nemico.gd che cambiano quando il boss è guidato (valgono per tutti e due).
## Sono i valori della schivata del giocatore (giocatore.gd): stessa distanza e stessa durata.
## Se cambiano lì, vanno cambiati anche qui.
const PARAMETRI_COMUNI := {
	"velocita_schivata": 280.0,
	"velocita_animazione_schivata": 1.35,
}

const BOSS := {
	"katana": {
		"nome": "Maestro della katana",
		"scena": "res://personaggi/nemici/boss_katana/boss_katana.tscn",
		"parametri": {"scatti_per_catena": 3},   # catena 2: sempre tre scatti di fila
		"comandi": {
			"L2": A.LANCIA,
			"R2": A.SCHIVA,
			"triangolo": A.VORTICE,
			"quadrato": A.ATTACCA,
			"cerchio": A.ASSALTO,
			"croce": A.SCATTO,
		},
		"catene": {
			"su": [A.SCATTO, A.ATTACCA],
			"destra": [A.CATENA_SCATTI],
			"sinistra": [A.LANCIA, A.SCHIVA_INDIETRO, A.ASSALTO],
			"giu": [A.LANCIA, A.SCHIVA_INDIETRO, A.VORTICE],
		},
	},
	"ninja": {
		"nome": "Maestro Ninja",
		"scena": "res://personaggi/nemici/boss_ninja/boss_ninja.tscn",
		"parametri": {},
		"comandi": {
			"L2": A.LANCIA,
			"L1": A.VENTAGLIO,
			"R2": A.SCHIVA,
			"triangolo": A.RAFFICA_KUNAI,
			"quadrato": A.ATTACCA,
			"cerchio": A.ASSALTO,
			"croce": A.KUNAI_ESPLOSIVO,
		},
		"catene": {
			"su": [A.SCHIVA_INDIETRO, A.KUNAI_ESPLOSIVO, A.VENTAGLIO],
			"destra": [A.LANCIA, A.VENTAGLIO, A.ASSALTO],
			"sinistra": [A.RAFFICA_KUNAI, A.VENTAGLIO, A.ASSALTO],
			"giu": [A.SCHIVA_INDIETRO, A.ASSALTO],
		},
	},
}

## Tasti del controller → nome usato nella tabella
const PULSANTI := {
	JOY_BUTTON_A: "croce", JOY_BUTTON_B: "cerchio", JOY_BUTTON_X: "quadrato", JOY_BUTTON_Y: "triangolo",
	JOY_BUTTON_LEFT_SHOULDER: "L1",
	JOY_BUTTON_DPAD_UP: "su", JOY_BUTTON_DPAD_RIGHT: "destra",
	JOY_BUTTON_DPAD_LEFT: "sinistra", JOY_BUTTON_DPAD_DOWN: "giu",
}
## L2 e R2 sono analogici: valgono come premuti oltre metà corsa
const GRILLETTI := {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}

const ICONE := {
	"L1": IconeTasti.PS + "L1.png", "L2": IconeTasti.PS + "L2.png", "R2": IconeTasti.PS + "R2.png",
	"quadrato": IconeTasti.PS + "quadrato.png", "triangolo": IconeTasti.PS + "triangolo.png",
	"cerchio": IconeTasti.PS + "cerchio.png", "croce": "res://ui/comandi/immagini/tasto_croce.png",
	"su": IconeTasti.PAD + "DPadUp.png", "destra": IconeTasti.PAD + "DPadRight.png",
	"sinistra": IconeTasti.PAD + "DPadLeft.png", "giu": IconeTasti.PAD + "DPadDown.png",
}

const NOMI_AZIONI := {
	A.ATTACCA: "Attacco", A.SCHIVA: "Schivata", A.LANCIA: "Shuriken", A.VENTAGLIO: "Ventaglio",
	A.ASSALTO: "Assalto", A.KUNAI_ESPLOSIVO: "Kunai esplosivo", A.RAFFICA_KUNAI: "Raffica di kunai",
	A.SCATTO: "Scatto", A.VORTICE: "Vortice", A.CATENA_SCATTI: "Catena di 3 scatti",
	A.SCHIVA_INDIETRO: "Schivata indietro",
}


## Testo da mostrare per un comando, es. "Scatto + Attacco"
static func descrizione(azioni: Array) -> String:
	return " + ".join(azioni.map(func(azione): return NOMI_AZIONI[azione]))
