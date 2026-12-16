extends Control

@export_range(1, 1000, 1) var money_step: int = 100

@onready var _record_collection_list: ItemList = $RecordCollectionList
@onready var _open_event_button: Button = $OpenEventButton
@onready var _close_event_button: Button = $CloseEventButton
@onready var _add_money_button: Button = $AddMoneyButton


func _ready() -> void:
	_open_event_button.pressed.connect(BlackMarket.open_market_event)
	_close_event_button.pressed.connect(BlackMarket.close_market_event)
	_add_money_button.pressed.connect(_on_add_money_pressed)
	BlackMarket.record_bought.connect(_show_record_collection.unbind(1))
	_show_record_collection()


func _on_add_money_pressed() -> void:
	BlackMarket.add_money(money_step)


func _show_record_collection() -> void:
	_record_collection_list.clear()
	for original_record: OriginalRecord in BlackMarket.record_collection:
		_record_collection_list.add_item(original_record.record_title(), original_record.record_image())
