class_name ComandiBoss
## Tasti del controller per il menu delle tattiche (menu_tattiche.gd). Quale tattica
## corrisponde a ogni tasto è scritto in tattiche_boss.gd, che usa questi nomi dei tasti.

## Aprono il menu: il pad centrale (touchpad) dei controller PlayStation. Gli altri controller
## non ce l'hanno, quindi vale anche il tasto piccolo a sinistra (Create, Select o View)
const APRONO := [JOY_BUTTON_TOUCHPAD, JOY_BUTTON_BACK]

## Tasti del controller → nome usato in tattiche_boss.gd
const PULSANTI := {
	JOY_BUTTON_A: "croce", JOY_BUTTON_B: "cerchio", JOY_BUTTON_X: "quadrato", JOY_BUTTON_Y: "triangolo",
}

const ICONE := {
	"quadrato": IconeTasti.PS + "quadrato.png", "triangolo": IconeTasti.PS + "triangolo.png",
	"cerchio": IconeTasti.PS + "cerchio.png", "croce": "res://ui/comandi/immagini/tasto_croce.png",
}
