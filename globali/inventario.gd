extends Node
## Inventario del giocatore (autoload "Inventario", sempre disponibile in ogni scena).
## Contiene le armi e gli oggetti lanciabili, e ricorda quali sono equipaggiati.
## Il menu in game li mostra; il giocatore legge da qui il danno dell'arma in uso.
##
## Per ora i dati sono fissi (scritti qui sotto). Più avanti le armi e gli oggetti
## si potranno raccogliere nei livelli e i valori potranno essere salvati.

signal arma_cambiata(arma: Dictionary)
signal lanciabile_cambiato(oggetto: Dictionary)
signal quantita_cambiata(oggetto: Dictionary)

const ITEMS := "res://assets/Ninja Adventure - Asset Pack/Ninja Adventure - Asset Pack/Items/"

## Armi (bilanciamento dallo schizzo):
##   Katana: più veloce, danno basso
##   Ascia:  meno veloce, danno alto
##   Lancia: veloce come la katana, danno più basso, portata elevata (la hitbox arriva più lontano)
## velocita_attacco moltiplica la velocità dell'animazione d'attacco (1 = originale).
## La forma della hitbox di ogni arma sta nello script del giocatore (HITBOX_ARMI).
var armi: Array[Dictionary] = [
	{"id": "katana", "nome": "Katana", "categoria": "Spade", "danno": 10, "velocita_attacco": 2.0,
		"icona": ITEMS + "WeaponCharacter/Katana/Sprite.png"},
	{"id": "ascia", "nome": "Ascia", "categoria": "Asce", "danno": 20, "velocita_attacco": 0.9,
		"icona": ITEMS + "WeaponCharacter/Axe/Sprite.png"},
	{"id": "lancia", "nome": "Lancia", "categoria": "Lance", "danno": 8, "velocita_attacco": 1.8,
		"icona": ITEMS + "WeaponCharacter/Lance/Sprite.png"},
]

## Armi da lancio, divise in due gruppi (schizzo), ognuno con il suo tasto e il suo
## oggetto selezionato:
##   LEGGERI (E / L1 / LB): si lanciano mentre ci si muove
##   PESANTI (A / L2 / LT): si lanciano da fermi, con un lancio un po' più lento
##
## Utilizzi e ricarica (schizzo "per ogni oggetto lanciabile"):
##   utilizzi = quanti lanci si possono fare prima di restare senza
##   ricarica = secondi per tornare al massimo quando gli utilizzi finiscono
##   ritardo  = secondi di attesa tra un lancio e il successivo:
##              0 = "a ripetizione", > 0 = "un ritardo tra l'uno e l'altro"
##              (questa informazione NON si mostra nel menu)
## velocita_lancio (facoltativo) = moltiplica la velocità dell'animazione di lancio
## icona = sprite nel menu; icona_hud (facoltativa) = sprite nella UI in alto a sinistra
## "attivo" = false: l'opzione c'è nel menu ma non si può ancora usare.
## "colore" (facoltativo) distingue oggetti con la stessa icona.
const LEGGERO := "leggero"
const PESANTE := "pesante"
const ICONE := "res://oggetti/icone/"
const RITARDO := 1.5     ## attesa tra un lancio e l'altro per gli oggetti "con ritardo"

var lanciabili := {
	LEGGERO: [
		{"id": "kunai", "nome": "Kunai", "utilizzi": 15, "ricarica": 10.0, "ritardo": 0.0,
			"icona": ITEMS + "Projectile/Kunai.png"},
		{"id": "shuriken", "nome": "Shuriken", "utilizzi": 15, "ricarica": 10.0, "ritardo": 0.0,
			"icona": ITEMS + "Projectile/Shuriken.png"},
		{"id": "kunai_esplosivo", "nome": "Kunai esplosivo", "utilizzi": 10, "ricarica": 15.0, "ritardo": 0.0,
			"velocita_lancio": 1.6, "icona": ITEMS + "Projectile/Kunai.png", "colore": Color(1.0, 0.55, 0.35)},
		{"id": "kunai_ventaglio", "nome": "Kunai a ventaglio", "utilizzi": 8, "ricarica": 15.0, "ritardo": 0.0,
			"velocita_lancio": 1.6, "icona": ITEMS + "Projectile/Kunai.png", "colore": Color(0.6, 0.85, 1.0),
			"icona_hud": ICONE + "kunai_ventaglio.png"},
	],
	PESANTE: [
		{"id": "bomba", "nome": "Bomba", "utilizzi": 7, "ricarica": 15.0, "ritardo": 0.0,
			"icona": ITEMS + "Projectile/Bomb.png"},
		{"id": "dinamite", "nome": "Dinamite", "utilizzi": 4, "ricarica": 15.0, "ritardo": 0.0,
			"icona": ITEMS + "Projectile/Dynamite.png"},
		{"id": "raffica_shuriken", "nome": "Raffica", "utilizzi": 3, "ricarica": 15.0, "ritardo": RITARDO,
			"icona": ITEMS + "Projectile/Shuriken.png", "colore": Color(0.6, 0.85, 1.0),
			"icona_hud": ICONE + "raffica_shuriken.png"},
		{"id": "bomba_triboli", "nome": "Bomba di triboli", "utilizzi": 5, "ricarica": 15.0, "ritardo": 0.0,
			"icona": ITEMS + "Projectile/Caltrop.png", "icona_hud": ICONE + "bomba_triboli.png"},
	],
}

## FASE DI TEST: true = gli oggetti lanciabili non si consumano mai (utilizzi e ricarica
## vengono ignorati). false = valgono utilizzi, ricarica e ritardo qui sopra.
const MUNIZIONI_INFINITE := false

var indice_arma := 0
var selezionato := {LEGGERO: 0, PESANTE: 0}   ## indice dell'oggetto scelto in ciascun gruppo


func _ready() -> void:
	# stato di ogni oggetto: utilizzi rimasti e tempi d'attesa in corso
	for tipo in lanciabili:
		for oggetto in lanciabili[tipo]:
			oggetto["rimasti"] = oggetto["utilizzi"]
			oggetto["tempo_ricarica"] = 0.0
			oggetto["tempo_ritardo"] = 0.0


## Tutti gli oggetti si ricaricano in sottofondo, anche quelli non selezionati.
## (L'autoload si ferma quando il gioco è in pausa, quindi a menu aperto i tempi non scorrono.)
func _process(delta: float) -> void:
	for tipo in lanciabili:
		for oggetto in lanciabili[tipo]:
			if oggetto["tempo_ritardo"] > 0.0:
				oggetto["tempo_ritardo"] = maxf(0.0, oggetto["tempo_ritardo"] - delta)
			if oggetto["tempo_ricarica"] > 0.0:
				oggetto["tempo_ricarica"] -= delta
				if oggetto["tempo_ricarica"] <= 0.0:
					oggetto["tempo_ricarica"] = 0.0
					oggetto["rimasti"] = oggetto["utilizzi"]   # ricaricato: di nuovo al massimo
					Suoni.riproduci("ricarica_pronta")
					quantita_cambiata.emit(oggetto)


func arma_equipaggiata() -> Dictionary:
	return armi[indice_arma]


func lanciabile_selezionato(tipo: String) -> Dictionary:
	return lanciabili[tipo][selezionato[tipo]]


func equipaggia_arma(indice: int) -> void:
	if indice == indice_arma or indice < 0 or indice >= armi.size():
		return
	indice_arma = indice
	arma_cambiata.emit(armi[indice])


func seleziona_lanciabile(tipo: String, indice: int) -> void:
	var elenco: Array = lanciabili[tipo]
	if indice == selezionato[tipo] or indice < 0 or indice >= elenco.size():
		return
	if not elenco[indice].get("attivo", true):
		return   # opzione non ancora disponibile
	selezionato[tipo] = indice
	lanciabile_cambiato.emit(elenco[indice])


## Secondi da aspettare prima di poter lanciare di nuovo l'oggetto (0 = pronto).
## È il più lungo tra la ricarica (utilizzi finiti) e il ritardo tra due lanci.
func tempo_attesa(oggetto: Dictionary) -> float:
	if MUNIZIONI_INFINITE:
		return 0.0
	return maxf(oggetto["tempo_ricarica"], oggetto["tempo_ritardo"])


## Riporta tutti i lanciabili al massimo e azzera ricariche e ritardi (es. riposo al letto).
## Restituisce true se almeno un oggetto non era già pieno.
func ricarica_tutto() -> bool:
	var cambiato := false
	for tipo in lanciabili:
		for oggetto in lanciabili[tipo]:
			if oggetto["rimasti"] < oggetto["utilizzi"] or oggetto["tempo_ricarica"] > 0.0 or oggetto["tempo_ritardo"] > 0.0:
				cambiato = true
			oggetto["rimasti"] = oggetto["utilizzi"]
			oggetto["tempo_ricarica"] = 0.0
			oggetto["tempo_ritardo"] = 0.0
			quantita_cambiata.emit(oggetto)
	return cambiato


## Usa un utilizzo dell'oggetto selezionato nel gruppo `tipo`.
## Restituisce false se non si può lanciare (utilizzi finiti o ritardo in corso).
func consuma_lanciabile(tipo: String) -> bool:
	if MUNIZIONI_INFINITE:
		return true
	var oggetto := lanciabile_selezionato(tipo)
	if oggetto["rimasti"] <= 0 or tempo_attesa(oggetto) > 0.0:
		return false
	oggetto["rimasti"] -= 1
	oggetto["tempo_ritardo"] = oggetto["ritardo"]
	if oggetto["rimasti"] == 0:
		oggetto["tempo_ricarica"] = oggetto["ricarica"]   # finiti: parte la ricarica
	quantita_cambiata.emit(oggetto)
	return true
