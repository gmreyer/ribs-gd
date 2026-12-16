class_name OfferCard extends PanelContainer # MARKET-009

signal buy_pressed(original_record: OriginalRecord)

@export var placeholder_cover: Texture2D

var _original_record: OriginalRecord

@onready var _cover: TextureRect = $VBoxContainer/Cover
@onready var _title_label: Label = $VBoxContainer/TitleLabel
@onready var _popularity_label: Label = $VBoxContainer/PopularityLabel
@onready var _price_label: Label = $VBoxContainer/PriceLabel
@onready var _buy_button: Button = $VBoxContainer/BuyButton


func _ready() -> void:
	_buy_button.pressed.connect(_on_buy_pressed)


## Shows the original on the card; call it after the card is added to the tree.
func set_record(original_record: OriginalRecord) -> void:
	_original_record = original_record
	var cover: Texture2D = original_record.record_image()
	_cover.texture = cover if cover != null else placeholder_cover
	_title_label.text = original_record.record_title()
	_popularity_label.text = str(original_record.popularity)
	_price_label.text = str(original_record.price)
	refresh_affordability()


## Disables the buy button while the player cannot afford the original.
func refresh_affordability() -> void: # MARKET-004
	_buy_button.disabled = not BlackMarket.can_afford(_original_record)


func _on_buy_pressed() -> void:
	buy_pressed.emit(_original_record)
