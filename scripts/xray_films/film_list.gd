class_name FilmList extends ScrollContainer # XRAY-007

const FILM_CARD_SCENE: PackedScene = preload("res://scenes/xray_films/film_card.tscn")

@onready var _grid: GridContainer = $Grid


func set_films(films: Array[XrayFilm]) -> void:
	for film_card: Node in _grid.get_children():
		film_card.queue_free()

	for film: XrayFilm in films:
		var film_card := FILM_CARD_SCENE.instantiate() as FilmCard
		_grid.add_child(film_card)
		film_card.set_film(film)
