class_name PagineTutorial
## ============================================================================
##  TESTI DELLE FINESTRE DEL TUTORIAL  —  modificali liberamente qui.
## ============================================================================
## Ogni finestra è un elenco di pagine; ogni pagina ha:
##   "titolo"   → riga in alto
##   "testo"    → descrizione a sinistra (va a capo da sola; "\n" = nuova riga).
##                Accanto alle azioni si può mettere l'icona del tasto con un segnaposto:
##                {movimento} {attacco} {attacco_caricato} {schivata} {parata} {lancio_leggero}
##                {lancio_pesante} {cura} {interagisci} {indietro} {menu}
##                (tastiera, PlayStation o Xbox a seconda del dispositivo: vedi ui/comandi/icone_tasti.gd)
##   "immagine" → screenshot a destra (240 x 176 px), oppure "" per nessuna immagine
## Le finestre si aprono la prima volta che il giocatore entra nella stanza;
## "cura" la prima volta che la vita scende sotto la metà
## (il gioco va in pausa; si chiudono con Invio / Croce).

const IMMAGINI := "res://ui/tutorial/immagini/"

const FINESTRE := {
	# stanza del manichino (prima del primo combattimento)
	"azioni_base": [
		{
			"titolo": "Azioni di base",
			"testo": "MUOVITI {movimento} ed ATTACCA {attacco}.\n\nQuando il nemico attacca, SCHIVA {schivata}: durante la schivata sei invulnerabile.\n\neffettua un ATTACCO CARICATO {attacco_caricato} quando il nemico è scoperto.\n\n",
			"immagine": IMMAGINI + "schivata.png",
		},
	],
	# stanza 2: ninja giallo che lancia shuriken
	"devia_proiettili": [
		{
			"titolo": "Devia i proiettili",
			"testo": "è possibile LANCIARE {lancio_leggero} {lancio_pesante} oggetti come shuriken, kunai e bombe.\n\nPuoi utilizzare alcuni dei tuoi lanciabili per DEVIARE {lancio_leggero} quelli nemici.\n\nAlcuni esplodono allistante, occhio a non saltare per aria:)",
			"immagine": IMMAGINI + "scontro_lanciabili.png",
		},
	],
	# stanza 3: ninja blu che lancia raffiche di kunai
	"schiva_raffiche": [
		{
			"titolo": "Schiva le raffiche",
			"testo": "alcuni nemici lanciano RAFFICHE di lanciabili:\n\nSchivare {schivata} le raffiche è più facile che deviarle",
			"immagine": IMMAGINI + "schivata_raffica.png",
		},
	],
	# stanza 4: ninja rosso con l'attacco speciale (due pagine)
	"para_speciale": [
		{
			"titolo": "Attacco speciale",
			"testo": "Alcune nemici possiedono degli ATTACCHI SPECIALI. questi sono molto a volte difficili da schivare.\n\n",
			"immagine": IMMAGINI + "attacco_rosso.png",
		},
		{
			"titolo": "Contrattacca",
			"testo": "Effettua una PARATA SPECIALE {parata} col gisuto tempismo per contrastare questi tipi di attacchi.",
			"immagine": IMMAGINI + "punizione.png",
		},
	],
	# prima volta sotto metà vita, in qualsiasi stanza
	"cura": [
		{
			"titolo": "Cura",
			"testo": "Hai perso più di metà della vita: usa una POZIONE {cura} per curarti.\n\nOgni pozione recupera metà della vita totale. Puoi usarla in qualsiasi momento, anche mentre attacchi o schivi.\n\nLe pozioni sono limitate: non sprecarle.",
			"immagine": "",
		},
	],
	# stanza di riposo (prima del boss)
	"riposo": [
		{
			"titolo": "Stanza sicura",
			"testo": "in queste stanze puoi RIPOSARE {interagisci}.\n\nUsa il letto per recuperare tutta la vita, tutte le pozioni e tutti gli oggetti da lancio.",
			"immagine": "",
		},
	],
}
