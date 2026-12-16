class_name FilmCard extends PanelContainer # XRAY-007

@export var rarity_colors: Dictionary[XrayFilm.Rarity, Color] = {}
@export var placeholder_image: Texture2D
## Size of the hover preview relative to the card image.
@export_range(1.0, 4.0, 0.1) var hover_scale: float = 2.5

var _film: XrayFilm

@onready var _image: TextureRect = $VBoxContainer/Image
@onready var _part_label: Label = $VBoxContainer/BodyPartLabel
@onready var _rarity_label: Label = $VBoxContainer/RarityLabel


## Shows the film on the card; call it after the card is added to the tree.
func set_film(film: XrayFilm) -> void:
	_film = film
	var rarity: XrayFilm.Rarity = XrayFilms.rarity_of(film.body_part)

	_image.texture = _film_image()
	_part_label.text = XrayFilm.BodyPart.find_key(film.body_part).capitalize()
	_rarity_label.text = XrayFilm.Rarity.find_key(rarity).capitalize()
	_rarity_label.modulate = rarity_colors.get(rarity, Color.WHITE)
	tooltip_text = _part_label.text


func _make_custom_tooltip(_for_text: String) -> Object:
	var preview := TextureRect.new()
	preview.texture = _film_image()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = _image.custom_minimum_size * hover_scale

	return preview


func _film_image() -> Texture2D:
	if _film.image == null:
		return placeholder_image

	return _film.image
