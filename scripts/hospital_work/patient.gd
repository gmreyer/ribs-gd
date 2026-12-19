class_name Patient extends Resource
@export var body_part: XrayFilm.BodyPart # prescription: film [body_part]
var fulfilled: bool = false # duty counted; set by hospital-work
var acted: bool = false # patient action slot used; set by hospital-work
var film_stolen: bool = false # film stolen; cannot be stolen again from this patient
