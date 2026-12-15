class_name ComandiBoss
## Comandi (controller PS5) dei due boss quando li interpreta una persona.
##   "comandi": tasto → azione singola
##   "catene":  croce direzionale → azioni di fila
## Ricariche, velocità e schivata si regolano nei parametri di GuidaBoss.
## Il movimento è sulla levetta sinistra. La mira è automatica: ogni azione si dirige
## da sola verso il bersaglio, come quando decide il Behavior Tree.
## Per cambiare un comando basta modificare la tabella BOSS (la leggono sia la guida
## sia il menu che mostra i comandi).

const A := Nemico.Azione

## Schivata del giocatore (valori di giocatore.gd): stessa distanza e stessa durata.
## Usata dal boss guidato se schivata_come_giocatore è attiva in GuidaBoss.
## Se cambiano lì, vanno cambiati anche qui.
const SCHIVATA_GIOCATORE := {
	"velocita_schivata": 280.0,
	"velocita_animazione_schivata": 1.35,
}

const BOSS := {
	"katana": {
		"nome": "Maestro della katana",
		"scena": "res://personaggi/nemici/boss_katana/boss_katana.tscn",
		"allenamento": {"scatti_per_catena": 3},   # solo in allenamento: sempre tre scatti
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
		"allenamento": {},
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
	A.SCATTO: "Scatto", A.VORTICE: "Vortice", A.CATENA_SCATTI: "Catena di scatti",
	A.SCHIVA_INDIETRO: "Schivata indietro",
}


## Nomi corti per i riquadri dell'HUD (ui/hud_boss)
const NOMI_BREVI := {
	A.ATTACCA: "Attacco", A.SCHIVA: "Schivata", A.LANCIA: "Shuriken", A.VENTAGLIO: "Ventaglio",
	A.ASSALTO: "Assalto", A.KUNAI_ESPLOSIVO: "K. espl.", A.RAFFICA_KUNAI: "Raffica",
	A.SCATTO: "Scatto", A.VORTICE: "Vortice",
}


## Le azioni di un tasto: una sola, oppure quelle della catena. In modalità sessione la
## schivata è sempre SCHIVA, l'unica che conosce il Behavior Tree scritto a mano.
static func azioni(id: String, tasto: String, sessione: bool) -> Array:
	var dati: Dictionary = BOSS[id]
	var elenco: Array = dati["catene"][tasto].duplicate() if dati["catene"].has(tasto) else [dati["comandi"][tasto]]
	if sessione:
		elenco = elenco.map(func(azione): return A.SCHIVA if azione == A.SCHIVA_INDIETRO else azione)
	return elenco


## Testo da mostrare per un comando, es. "Scatto + Attacco"
static func descrizione(azioni: Array) -> String:
	return " + ".join(azioni.map(func(azione): return NOMI_AZIONI[azione]))
