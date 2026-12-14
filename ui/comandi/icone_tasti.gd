class_name IconeTasti
## Icone dei tasti per azione e per dispositivo (tastiera, PlayStation, Xbox).
## Stessa mappatura della schermata dei comandi (SchemaComandi / TabellaComandi):
## se cambi un tasto in Progetto → Impostazioni → Mappa input, aggiorna anche qui.
##
## Uso:
##   IconeTasti.modalita()               → "tastiera", "ps" o "xbox" (dispositivo in uso)
##   IconeTasti.icona("interagisci")     → Texture2D del tasto (la prima, se sono più d'una)
##   IconeTasti.sostituisci(testo)       → testo BBCode con le icone al posto dei segnaposto
## Segnaposto per i testi (es. ui/tutorial/pagine_tutorial.gd):
##   {movimento} {attacco} {attacco_caricato} {schivata} {parata} {lancio_leggero}
##   {lancio_pesante} {cura} {interagisci} {indietro} {menu}

const INPUT := "res://assets/Ninja Adventure - Asset Pack/Ninja Adventure - Asset Pack/Ui/Input/"
const TASTIERA := INPUT + "Keyboard/"
const PAD := INPUT + "Gamepad/"
const PS := "res://ui/comandi/immagini/tasti_ps/"

## azione → elenco di immagini (più immagini = mostrate una dopo l'altra)
const TASTI := {
	"tastiera": {
		"movimento": [TASTIERA + "KeyUp.png", TASTIERA + "KeyLeft.png", TASTIERA + "KeyDown.png", TASTIERA + "KeyRight.png"],
		"attacco": [TASTIERA + "KeyD.png"],
		"attacco_caricato": [TASTIERA + "KeyS.png"],
		"schivata": [TASTIERA + "KeySpace.png"],
		"parata": [TASTIERA + "KeyQ.png"],
		"lancio_leggero": [TASTIERA + "KeyE.png"],
		"lancio_pesante": [TASTIERA + "KeyA.png"],
		"cura": [TASTIERA + "KeyF.png"],
		"interagisci": [TASTIERA + "KeyEnter.png"],
		"indietro": [TASTIERA + "KeyEscape.png"],
		"menu": [TASTIERA + "KeyW.png"],
	},
	"ps": {
		"movimento": [PAD + "JoystickLeft.png"],
		"attacco": [PS + "quadrato.png"],
		"attacco_caricato": [PS + "triangolo.png"],
		"schivata": [PS + "R2.png"],
		"parata": [PS + "R1.png"],
		"lancio_leggero": [PS + "L1.png"],
		"lancio_pesante": [PS + "L2.png"],
		"cura": [PAD + "DPadDown.png"],
		"interagisci": ["res://ui/comandi/immagini/tasto_croce.png"],
		"indietro": [PS + "cerchio.png"],
		"menu": [PAD + "Start.png"],
	},
	"xbox": {
		"movimento": [PAD + "JoystickLeft.png"],
		"attacco": [PAD + "ButtonX/Idle.png"],
		"attacco_caricato": [PAD + "ButtonY/ButtonY.png"],
		"schivata": [PAD + "ButtonRT.png"],
		"parata": [PAD + "ButtonRB.png"],
		"lancio_leggero": [PAD + "ButtonLB.png"],
		"lancio_pesante": [PAD + "ButtonLT.png"],
		"cura": [PAD + "DPadDown.png"],
		"interagisci": [PAD + "ButtonA/Idle.png"],
		"indietro": [PAD + "ButtonB/Idle.png"],
		"menu": [PAD + "Start.png"],
	},
}


## Dispositivo in uso: controller Xbox, PlayStation (o altro controller) oppure tastiera
static func modalita() -> String:
	var joypad := Input.get_connected_joypads()
	if joypad.is_empty():
		return "tastiera"
	var nome := Input.get_joy_name(joypad[0]).to_lower()
	return "xbox" if ("xbox" in nome or "xinput" in nome) else "ps"


## Prima immagine del tasto dell'azione, per il dispositivo in uso
static func icona(azione: String) -> Texture2D:
	return load(TASTI[modalita()][azione][0])


## Sostituisce i segnaposto {azione} con le icone (BBCode [img]) del dispositivo in uso
static func sostituisci(testo: String) -> String:
	var tasti: Dictionary = TASTI[modalita()]
	for azione in tasti:
		var immagini := ""
		for percorso in tasti[azione]:
			immagini += "[img=center]%s[/img]" % percorso
		testo = testo.replace("{%s}" % azione, immagini)
	return testo
