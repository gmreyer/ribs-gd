# SUSP-014: строка уровня подозрительности с порогом.
class_name SuspicionLevelRow extends Resource
enum SuspicionLevel {
	CALM,
	WHISPERS,
	WATCHED,
	DANGER,
}
@export var suspicion_level: SuspicionLevel
@export var threshold: int
