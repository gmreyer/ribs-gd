extends Node

## Emitted after a film is added to the stash.
signal film_added(film: XrayFilm)
## Emitted after a film is taken out of the stash.
signal film_removed(film: XrayFilm)

const DATA: XrayFilmsData = preload("res://data/xray_films.tres")

## Copy of the films in the stash; change it only through add_film and take_film.
var film_stash: Array[XrayFilm]:
	get:
		return _film_stash.duplicate()

var _film_stash: Array[XrayFilm] = [] # XRAY-004
var _decks: Dictionary[XrayFilm.BodyPart, Array] = { }
var _body_parts: Dictionary[XrayFilm.BodyPart, BodyPartRow] = { }
var _rarities: Dictionary[XrayFilm.Rarity, RarityRow] = { }
var _fallback_rarity_row: RarityRow
var _prescription_weight_total: float = 0.0


func _ready() -> void:
	for body_part_row: BodyPartRow in DATA.body_parts:
		if _body_parts.has(body_part_row.body_part):
			push_error(
				"%s has 2 or more instances in body parts data table"
				% XrayFilm.BodyPart.find_key(body_part_row.body_part)
			)
		if body_part_row.images.is_empty():
			push_error(
				"%s has no images in body parts data table"
				% XrayFilm.BodyPart.find_key(body_part_row.body_part)
			)
		_body_parts[body_part_row.body_part] = body_part_row

	for rarity_row: RarityRow in DATA.rarities:
		if _rarities.has(rarity_row.rarity):
			push_error(
				"%s has 2 or more instances in rarities data table"
				% XrayFilm.Rarity.find_key(rarity_row.rarity)
			)
		_rarities[rarity_row.rarity] = rarity_row

	for body_part: XrayFilm.BodyPart in XrayFilm.BodyPart.values():
		if not _body_parts.has(body_part):
			push_error(
				"%s is not presented in body parts data table"
				% XrayFilm.BodyPart.find_key(body_part)
			)
		_decks[body_part] = []

	for rarity: XrayFilm.Rarity in XrayFilm.Rarity.values():
		if not _rarities.has(rarity):
			push_error(
				"%s is not presented in rarities data table" % XrayFilm.Rarity.find_key(rarity)
			)

	_fallback_rarity_row = RarityRow.new()
	_fallback_rarity_row.rarity = XrayFilm.Rarity.COMMON
	_fallback_rarity_row.prescription_weight = 1.0
	_fallback_rarity_row.suspicion_mult = 1.0
	_fallback_rarity_row.value_mult = 1.0

	for body_part: XrayFilm.BodyPart in XrayFilm.BodyPart.values():
		_prescription_weight_total += prescription_weight(body_part)


## Creates a film of the body part with the next image from its deck, adds it to the stash and returns it.
func add_film(body_part: XrayFilm.BodyPart) -> XrayFilm: # XRAY-001, XRAY-003
	if _decks[body_part].is_empty():
		if _body_parts.has(body_part):
			_decks[body_part] = _body_parts[body_part].images.duplicate()
			_decks[body_part].shuffle()
		else:
			push_error("no body part row found for %s" % XrayFilm.BodyPart.find_key(body_part))

	var body_part_image: Texture2D = _decks[body_part].pop_back()
	if body_part_image == null:
		push_error("no image found for %s" % XrayFilm.BodyPart.find_key(body_part))

	var new_film := XrayFilm.new()
	new_film.body_part = body_part
	new_film.image = body_part_image

	_film_stash.append(new_film)
	film_added.emit(new_film)

	return new_film


## Removes the film from the stash; returns false if the film is not in the stash.
func take_film(film: XrayFilm) -> bool: # XRAY-005
	if not _film_stash.has(film):
		return false

	_film_stash.erase(film)
	film_removed.emit(film)

	return true


## Returns a body part picked at random, weighted by prescription_weight.
func random_body_part() -> XrayFilm.BodyPart: # XRAY-006
	if _prescription_weight_total <= 0.0:
		push_warning("body parts prescription weights are empty")
		return XrayFilm.BodyPart.values().pick_random()

	var roll := randf() * _prescription_weight_total
	for body_part: XrayFilm.BodyPart in XrayFilm.BodyPart.values():
		roll -= prescription_weight(body_part)
		if roll <= 0.0:
			return body_part

	return XrayFilm.BodyPart.values()[-1]


func rarity_of(body_part: XrayFilm.BodyPart) -> XrayFilm.Rarity: # XRAY-002
	if not _body_parts.has(body_part):
		return _fallback_rarity_row.rarity

	return _body_parts[body_part].rarity


func prescription_weight(body_part: XrayFilm.BodyPart) -> float: # XRAY-006
	return _rarity_row(body_part).prescription_weight


func suspicion_mult(body_part: XrayFilm.BodyPart) -> float: # XRAY-006
	return _rarity_row(body_part).suspicion_mult


func value_mult(body_part: XrayFilm.BodyPart) -> float: # XRAY-006
	return _rarity_row(body_part).value_mult


func _rarity_row(body_part: XrayFilm.BodyPart) -> RarityRow:
	if not _body_parts.has(body_part) or not _rarities.has(_body_parts[body_part].rarity):
		return _fallback_rarity_row

	return _rarities[_body_parts[body_part].rarity]
