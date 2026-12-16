extends Control

@onready var _film_list: FilmList = $FilmList
@onready var _body_part_option: OptionButton = $BodyPartOption
@onready var _add_random_button: Button = $AddRandomButton
@onready var _add_body_part_button: Button = $AddBodyPartButton


func _ready() -> void:
	for body_part: XrayFilm.BodyPart in XrayFilm.BodyPart.values():
		_body_part_option.add_item(XrayFilm.BodyPart.find_key(body_part).capitalize(), body_part)

	_add_random_button.pressed.connect(_on_add_random_pressed)
	_add_body_part_button.pressed.connect(_on_add_body_part_pressed)
	XrayFilms.film_added.connect(_on_stash_changed)
	XrayFilms.film_removed.connect(_on_stash_changed)
	_film_list.set_films(XrayFilms.film_stash)


func _on_add_random_pressed() -> void:
	XrayFilms.add_film(XrayFilms.random_body_part())


func _on_add_body_part_pressed() -> void:
	XrayFilms.add_film(_body_part_option.get_selected_id() as XrayFilm.BodyPart)


func _on_stash_changed(_film: XrayFilm) -> void:
	_film_list.set_films(XrayFilms.film_stash)
