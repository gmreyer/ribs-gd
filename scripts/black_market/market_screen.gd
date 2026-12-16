class_name MarketScreen extends Control # MARKET-003, MARKET-009

const OFFER_CARD_SCENE: PackedScene = preload("res://scenes/black_market/offer_card.tscn")

@onready var _money_label: Label = $MoneyLabel
@onready var _offer_row: HBoxContainer = $OfferRow
@onready var _nothing_to_offer: Control = $NothingToOffer


func _ready() -> void:
	BlackMarket.market_event_opened.connect(_show_market_offers.unbind(1))
	BlackMarket.market_event_closed.connect(_show_market_offers)
	BlackMarket.record_bought.connect(_show_market_offers.unbind(1))
	BlackMarket.money_changed.connect(_on_money_changed)
	_on_money_changed(BlackMarket.money)
	_show_market_offers()


func _show_market_offers() -> void:
	for offer_card: Node in _offer_row.get_children():
		offer_card.queue_free()

	var market_offers: Array[OriginalRecord] = BlackMarket.market_offers
	for original_record: OriginalRecord in market_offers:
		var offer_card := OFFER_CARD_SCENE.instantiate() as OfferCard
		_offer_row.add_child(offer_card)
		offer_card.set_record(original_record)
		offer_card.buy_pressed.connect(BlackMarket.buy_record)

	_nothing_to_offer.visible = BlackMarket.is_market_event_open and market_offers.is_empty() # MARKET-003


func _on_money_changed(money: int) -> void: # MARKET-004
	_money_label.text = str(money)
	for offer_card: Node in _offer_row.get_children():
		if offer_card is OfferCard and not offer_card.is_queued_for_deletion():
			offer_card.refresh_affordability()
