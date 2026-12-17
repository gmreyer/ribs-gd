class_name OriginalRecord extends Record # MARKET-007

@export var title: String = ""
@export var melody: AudioStream
@export var cover: Texture2D
@export_range(1, 5, 1) var popularity: int = 1
@export_range(0, 1000, 1) var price: int = 0


func record_title() -> String:
	return title


func record_image() -> Texture2D:
	return cover


func record_melody() -> AudioStream:
	return melody
