class_name ComandiBoss
## Tasti del controller e nomi delle azioni mostrati nel menu delle tattiche
## (menu_tattiche.gd). Quale tattica corrisponde a ogni tasto è scritto in
## tattiche_boss.gd, che usa i nomi dei tasti di questa tabella.

const A := Nemico.Azione

## Tasti del controller → nome usato in tattiche_boss.gd
const PULSANTI := {
	JOY_BUTTON_A: "croce", JOY_BUTTON_B: "cerchio", JOY_BUTTON_X: "quadrato", JOY_BUTTON_Y: "triangolo",
}

const ICONE := {
	"quadrato": IconeTasti.PS + "quadrato.png", "triangolo": IconeTasti.PS + "triangolo.png",
	"cerchio": IconeTasti.PS + "cerchio.png", "croce": "res://ui/comandi/immagini/tasto_croce.png",
}

const NOMI_AZIONI := {
	A.ATTACCA: "Attacco", A.SCHIVA: "Schivata", A.LANCIA: "Shuriken", A.VENTAGLIO: "Ventaglio",
	A.ASSALTO: "Assalto", A.KUNAI_ESPLOSIVO: "Kunai esplosivo", A.RAFFICA_KUNAI: "Raffica di kunai",
	A.SCATTO: "Scatto", A.VORTICE: "Vortice", A.CATENA_SCATTI: "Catena di scatti",
}
