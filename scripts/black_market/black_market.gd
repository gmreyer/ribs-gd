extends Node

signal money_changed(money: int)
signal record_bought(original_record: OriginalRecord) # MARKET-004
signal market_event_opened(market_offers: Array[OriginalRecord]) # MARKET-002, MARKET-003
signal market_event_closed # MARKET-005

const DATA: BlackMarketData = preload("res://data/black_market.tres")

var money: int:
	get: return _money
var record_collection: Array[OriginalRecord]:
	get: return _record_collection.duplicate()
var market_offers: Array[OriginalRecord]:
	get: return _market_offers.duplicate()
var is_market_event_open: bool:
	get: return _is_market_event_open

var _money: int = 0 # MARKET-008
var _record_collection: Array[OriginalRecord] = [] # MARKET-006
var _market_offers: Array[OriginalRecord] = []
var _is_market_event_open: bool = false


func _ready() -> void: # MARKET-001
	_validate_data()

	_money = DATA.starting_money
	if DATA.starting_record != null:
		_record_collection.append(DATA.starting_record)


## Offers random originals that are not in the collection; returns false if an event is already open.
func open_market_event() -> bool: # MARKET-002, MARKET-003
	if _is_market_event_open:
		return false

	var unbought_records: Array[OriginalRecord] = []
	for original_record: OriginalRecord in DATA.original_records:
		if not _record_collection.has(original_record):
			unbought_records.append(original_record)
	unbought_records.shuffle()

	var offer_count := randi_range(DATA.offer_count_min, maxi(DATA.offer_count_min, DATA.offer_count_max))
	unbought_records.resize(mini(offer_count, unbought_records.size()))
	_market_offers = unbought_records
	_is_market_event_open = true
	market_event_opened.emit(market_offers)

	return true


## Ends the event; unbought offers stay in the pool. Returns false if no event is open.
func close_market_event() -> bool: # MARKET-005
	if not _is_market_event_open:
		return false

	_market_offers.clear()
	_is_market_event_open = false
	market_event_closed.emit()

	return true


## Spends the price and moves the original to the collection; returns false if it is not on offer or money is short.
func buy_record(original_record: OriginalRecord) -> bool: # MARKET-004, MARKET-006
	if not _market_offers.has(original_record) or not can_afford(original_record):
		return false

	_market_offers.erase(original_record)
	_record_collection.append(original_record)
	_money -= original_record.price
	money_changed.emit(_money)
	record_bought.emit(original_record)

	return true


func can_afford(original_record: OriginalRecord) -> bool: # MARKET-004
	return original_record.price <= _money


## Adds earnings; returns false for a negative amount.
func add_money(amount: int) -> bool: # MARKET-008
	if amount < 0:
		return false

	_money += amount
	money_changed.emit(_money)

	return true


func _validate_data() -> void:
	var checked_records: Array[OriginalRecord] = []
	for original_record: OriginalRecord in DATA.original_records:
		if checked_records.has(original_record):
			push_error("%s has 2 or more instances in original records data table" % original_record.title)
		checked_records.append(original_record)

		var melody_length: float = original_record.melody.get_length() if original_record.melody != null else 0.0
		if melody_length < DATA.melody_length_min_sec or melody_length > DATA.melody_length_max_sec:
			push_warning("%s melody is %.1f sec, outside melody length limits in black market data table" % [original_record.title, melody_length])

	if DATA.offer_count_min > DATA.offer_count_max:
		push_error("offer count min is above offer count max in black market data table")

	if DATA.starting_record == null:
		push_error("no starting record in black market data table")
	elif not DATA.original_records.has(DATA.starting_record):
		push_error("%s starting record is not in original records data table" % DATA.starting_record.title)
