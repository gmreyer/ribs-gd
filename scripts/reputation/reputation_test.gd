class_name ReputationTest extends Node

const REQUIREMENT_NAMES: Array[String] = ["Форма", "Мелодия", "Качество", "Часть тела"]
const REQUIREMENT_TYPES: Array[RequirementWeightRow.RequirementType] = [
	RequirementWeightRow.RequirementType.RECORD_SHAPE,
	RequirementWeightRow.RequirementType.ORIGINAL_RECORD,
	RequirementWeightRow.RequirementType.QUALITY_RANGE,
	RequirementWeightRow.RequirementType.BODY_PART,
]

@onready var reputation_level_label: Label = $VBoxContainer/ReputationLevelTitle
@onready var reputation_level_value_label: Label = $VBoxContainer/ReputationLevelValueTitle

@onready var sell_shop_button: Button = $HBoxContainer/Control/VBoxContainer/Button2
@onready var randomize_sell_shop_params_button: Button = $HBoxContainer/Control/VBoxContainer/Button
@onready var sell_shop_popularity_slider: Slider = $HBoxContainer/Control/VBoxContainer/HSlider
@onready var sell_shop_popularity_label: Label = $HBoxContainer/Control/VBoxContainer/Label
@onready var sell_shop_body_part_slider: Slider = $HBoxContainer/Control/VBoxContainer/HSlider2
@onready var sell_shop_body_part_label: Label = $HBoxContainer/Control/VBoxContainer/Label2
@onready var sell_shop_quality_slider: Slider = $HBoxContainer/Control/VBoxContainer/HSlider3
@onready var sell_shop_quality_label: Label = $HBoxContainer/Control/VBoxContainer/Label3

@onready var sell_order_button: Button = $HBoxContainer/Control2/VBoxContainer/Button2
@onready var randomize_sell_order_params_button: Button = $HBoxContainer/Control2/VBoxContainer/Button
@onready var customer_tier_option: OptionButton = $HBoxContainer/Control2/VBoxContainer/CustomerTierOption
@onready var requirement_options: Array[OptionButton] = [
	$HBoxContainer/Control2/VBoxContainer/RequirementOption1,
	$HBoxContainer/Control2/VBoxContainer/RequirementOption2,
	$HBoxContainer/Control2/VBoxContainer/RequirementOption3,
	$HBoxContainer/Control2/VBoxContainer/RequirementOption4,
]

@onready var refuse_order_button: Button = $HBoxContainer/Control3/VBoxContainer/Button2
@onready var randomize_refuse_order_params_button: Button = $HBoxContainer/Control3/VBoxContainer/Button


func _ready() -> void:
	# REP-010: the player sees only the level name, without points or a progress bar.
	reputation_level_label.text = ReputationLevelRow.ReputationLevel.find_key(
		Reputation.reputation_level
	)
	reputation_level_value_label.text = str(Reputation.reputation)

	_setup_order_controls()
	_update_sale_labels()

	sell_shop_button.button_up.connect(_sell_shop)
	randomize_sell_shop_params_button.button_up.connect(_randomize_sale_shop_params)
	sell_order_button.button_up.connect(_sell_order)
	randomize_sell_order_params_button.button_up.connect(_randomize_order_params)
	refuse_order_button.button_up.connect(_refuse_order)
	randomize_refuse_order_params_button.button_up.connect(_randomize_order_params)

	sell_shop_quality_slider.value_changed.connect(_sell_shop_quality_slider_changed)
	sell_shop_body_part_slider.value_changed.connect(_sell_shop_body_part_slider_changed)
	sell_shop_popularity_slider.value_changed.connect(_sell_shop_popularity_slider_changed)

	Reputation.reputation_changed.connect(_on_reputation_changed)
	Reputation.reputation_level_changed.connect(_on_reputation_level_changed)


func _setup_order_controls() -> void:
	for level: ReputationLevelRow.ReputationLevel in ReputationLevelRow.ReputationLevel.values():
		customer_tier_option.add_item(ReputationLevelRow.ReputationLevel.find_key(level), level)
	customer_tier_option.select(1)

	for i in range(requirement_options.size()):
		var option: OptionButton = requirement_options[i]
		option.add_item("%s: нет" % REQUIREMENT_NAMES[i], 0)
		option.add_item("%s: выполнено" % REQUIREMENT_NAMES[i], 1)
		option.add_item("%s: не выполнено" % REQUIREMENT_NAMES[i], 2)
		option.select(0)
	requirement_options[0].select(1)


func _on_reputation_changed(delta: int, reputation: int) -> void:
	print("reputation_changed delta=", delta, " reputation=", reputation)
	reputation_level_value_label.text = str(reputation)


func _on_reputation_level_changed(reputation_level: ReputationLevelRow.ReputationLevel) -> void:
	# REP-010: update only the visible level name.
	reputation_level_label.text = ReputationLevelRow.ReputationLevel.find_key(reputation_level)


func _sell_shop() -> void:
	var copy_quality: int = roundi(sell_shop_quality_slider.value)
	var body_part: int = roundi(sell_shop_body_part_slider.value)
	var popularity: int = roundi(sell_shop_popularity_slider.value)
	print(
		"sell_shop copy_quality=",
		copy_quality,
		" body_part=",
		body_part,
		" popularity=",
		popularity,
	)
	var delta: int = Reputation.apply_sale(popularity, body_part as XrayFilm.BodyPart, copy_quality)
	print("sell_shop applied_delta=", delta)


func _randomize_sale_shop_params() -> void:
	sell_shop_popularity_slider.value = randi_range(1, 5)
	sell_shop_body_part_slider.value = randi_range(0, 6)
	sell_shop_quality_slider.value = randi_range(1, 5)
	_update_sale_labels()


func _sell_order() -> void:
	var requirements: Array[RequirementWeightRow.RequirementType] = []
	var fulfilled: Array[bool] = []
	for i in range(requirement_options.size()):
		var state: int = requirement_options[i].get_selected_id()
		if state == 0:
			continue
		requirements.append(REQUIREMENT_TYPES[i])
		fulfilled.append(state == 1)

	var customer_tier: ReputationLevelRow.ReputationLevel = (
		customer_tier_option.get_selected_id() as ReputationLevelRow.ReputationLevel
	)
	var delta: int = Reputation.apply_order(customer_tier, requirements, fulfilled)
	print(
		"sell_order tier=",
		customer_tier,
		" requirements=",
		requirements.size(),
		" fulfilled=",
		fulfilled.count(true),
		" applied_delta=",
		delta,
	)


func _randomize_order_params() -> void:
	customer_tier_option.select(randi() % customer_tier_option.item_count)
	for option: OptionButton in requirement_options:
		option.select(randi() % 3)
	var has_present: bool = false
	for option: OptionButton in requirement_options:
		if option.get_selected_id() != 0:
			has_present = true
			break
	if not has_present:
		requirement_options[0].select(1)


func _refuse_order() -> void:
	var requirements: Array[RequirementWeightRow.RequirementType] = []
	for i in range(requirement_options.size()):
		if requirement_options[i].get_selected_id() != 0:
			requirements.append(REQUIREMENT_TYPES[i])
	var delta: int = Reputation.apply_refusal(requirements)
	print("refuse_order requirements=", requirements.size(), " applied_delta=", delta)


func _update_sale_labels() -> void:
	_sell_shop_quality_slider_changed(sell_shop_quality_slider.value)
	_sell_shop_body_part_slider_changed(sell_shop_body_part_slider.value)
	_sell_shop_popularity_slider_changed(sell_shop_popularity_slider.value)


func _sell_shop_quality_slider_changed(value: float) -> void:
	sell_shop_quality_label.text = "Качество копии: %d" % roundi(value)


func _sell_shop_body_part_slider_changed(value: float) -> void:
	sell_shop_body_part_label.text = (
		"Часть тела: %s (%d)" % [XrayFilm.BodyPart.find_key(roundi(value)), roundi(value)]
	)


func _sell_shop_popularity_slider_changed(value: float) -> void:
	sell_shop_popularity_label.text = "Популярность: %d" % roundi(value)
