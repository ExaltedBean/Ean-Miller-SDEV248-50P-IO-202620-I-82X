extends StaticBody2D

# ==========================================
# SIGNALS
# ==========================================

signal plate_activated
signal plate_deactivated

# ==========================================
# SETTINGS
# ==========================================

@export var stays_activated: bool = false

# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $CrateDetectionArea

# ==========================================
# INTERNAL VARIABLES
# ==========================================

var is_activated: bool = false

# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)

	sprite.play("unpressed")

	# Detect crates already overlapping when the level loads.
	call_deferred("check_for_crates")


# ==========================================
# CRATE DETECTION
# ==========================================

func is_crate(body: Node2D) -> bool:
	return body.is_in_group("crates")


func _on_body_entered(body: Node2D) -> void:
	if is_crate(body):
		activate_plate()


func _on_body_exited(body: Node2D) -> void:
	if is_crate(body):
		check_for_crates.call_deferred()


# ==========================================
# ACTIVATION
# ==========================================

func activate_plate() -> void:
	if is_activated:
		return

	is_activated = true
	sprite.play("pressed")

	plate_activated.emit()


func deactivate_plate() -> void:
	if not is_activated or stays_activated:
		return

	is_activated = false
	sprite.play("unpressed")

	plate_deactivated.emit()


# ==========================================
# CHECK FOR REMAINING CRATES
# ==========================================

func check_for_crates() -> void:
	if stays_activated and is_activated:
		return

	for body in detection_area.get_overlapping_bodies():
		if is_crate(body):
			activate_plate()
			return

	deactivate_plate()
