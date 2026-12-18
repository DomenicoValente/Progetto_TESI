class_name UtilitaMenu
## Funzioni comuni al menu principale e al menu in game: volumi e suono del focus.
## I bus audio ("Master", "Musica", "Effetti") sono definiti in default_bus_layout.tres.

const MENU_PRINCIPALE := "res://ui/menu_principale/menu_principale.tscn"
const ORO := Color(1, 0.84, 0.35)    ## colore dei titoli e dei tasti nei menu


## Volume di un bus, da 0 a 1 (come gli slider)
static func volume(nome_bus: String) -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(nome_bus)))


static func imposta_volume(nome_bus: String, valore: float) -> void:
	var bus := AudioServer.get_bus_index(nome_bus)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(valore, 0.0001)))
	AudioServer.set_bus_mute(bus, valore <= 0.0)


## Fa suonare `suono` quando il focus passa su un pulsante dentro `radice`
## (con `anche_slider` pure sugli slider)
static func collega_suono_focus(radice: Node, suono: AudioStreamPlayer, anche_slider := false) -> void:
	for figlio in radice.get_children():
		if figlio is Button or (anche_slider and figlio is HSlider):
			figlio.focus_entered.connect(suono.play)
		collega_suono_focus(figlio, suono, anche_slider)
