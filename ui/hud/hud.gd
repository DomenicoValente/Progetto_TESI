extends CanvasLayer
## UI del giocatore (schizzo "UI giocatore"), in alto a sinistra:
##   [barra della vita]
##   [lanciabile leggero] [timer]
##   [lanciabile pesante] [timer]
## e in basso a sinistra la pozione di cura con le pozioni rimaste.
## In più mostra il danno subito: un numero rosso sopra il giocatore.
## Trova da sola il giocatore (gruppo "player").

const NUMERO_DANNO := preload("res://ui/hud/numero_danno.gd")

@onready var barra_vita: ProgressBar = $Vita/Barra

var giocatore: Node2D


func _ready() -> void:
	# il giocatore potrebbe non essere ancora pronto: lo cerco al frame dopo
	await get_tree().process_frame
	giocatore = get_tree().get_first_node_in_group("player")
	if giocatore == null:
		return
	barra_vita.max_value = giocatore.vita_max
	barra_vita.value = giocatore.vita
	giocatore.vita_cambiata.connect(_on_vita_cambiata)
	giocatore.danno_subito.connect(_on_danno_subito)
	giocatore.pozioni_cambiate.connect(_on_pozioni_cambiate)
	_on_pozioni_cambiate(giocatore.pozioni)


func _on_vita_cambiata(vita: int, vita_max: int) -> void:
	barra_vita.max_value = vita_max
	barra_vita.value = vita


func _on_pozioni_cambiate(rimaste: int) -> void:
	$Pozione/Utilizzi/Testo.text = str(rimaste)
	$Pozione/Riquadro/Icona.modulate.a = 1.0 if rimaste > 0 else 0.35   # finite: icona sbiadita


func _on_danno_subito(quantita: int) -> void:
	var numero := Node2D.new()
	numero.set_script(NUMERO_DANNO)
	numero.quantita = quantita
	numero.position = giocatore.global_position
	giocatore.get_parent().add_child(numero)
