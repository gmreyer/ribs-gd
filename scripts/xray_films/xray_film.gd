class_name XrayFilm extends Resource # XRAY-001

enum BodyPart {CHEST, HAND, FOOT, KNEE, SPINE, PELVIS, SKULL}
enum Rarity {COMMON, UNCOMMON, RARE}

@export var body_part: BodyPart
@export var image: Texture2D
