extends CanvasLayer

# ==========================================
# HUD SETTINGS
# ==========================================

@export var defeat_animation_duration: float = 0.6
@export var defeat_display_scale: float = 2.0

@export var ready_color: Color = Color(0.5, 1.0, 1.0)
@export var cooldown_color: Color = Color(0.7, 0.7, 0.8)
@export var defeated_color: Color = Color(1.0, 0.3, 0.4)


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var hud_panel: PanelContainer = $HUDPanel

@onready var health_label: Label = (
	$HUDPanel/VBoxContainer/HealthLabel
)

@onready var health_bar: ProgressBar = (
	$HUDPanel/VBoxContainer/HealthBar
)

@onready var impulse_label: Label = (
	$HUDPanel/VBoxContainer/ImpulseLabel
)

@onready var reversal_label: Label = (
	$HUDPanel/VBoxContainer/ReversalLabel
)


# ==========================================
# PLAYER REFERENCE
# ==========================================

var player: CharacterBody2D = null
var defeat_started: bool = false

var impulse_remaining: float = 0.0
var reversal_remaining: float = 0.0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	# Keep HUD active while the world is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Find the Mortality Keeper.
	player = get_tree().get_first_node_in_group(
		"player"
	) as CharacterBody2D

	if player == null:
		push_warning(
			"HUD could not find MortalityKeeper."
		)
		return

	# Connect health and defeat signals.
	player.health_changed.connect(update_health)

	player.player_defeated.connect(
		start_defeat_display
	)

	# Connect ability cooldown signals.
	player.impulse_cooldown_started.connect(
		start_impulse_cooldown
	)

	player.reversal_cooldown_started.connect(
		start_reversal_cooldown
	)

	# Initialize health display.
	update_health(
		player.current_health,
		player.maximum_health
	)

	# Initialize ability displays.
	update_ability_labels()


# ==========================================
# HEALTH DISPLAY
# ==========================================

func update_health(
	current_health: int,
	maximum_health: int
) -> void:

	health_bar.min_value = 0
	health_bar.max_value = maxf(maximum_health, 1)
	health_bar.value = current_health

	health_label.text = (
		"HEALTH: " +
		str(current_health) +
		" / " +
		str(maximum_health)
	)


# ==========================================
# COOLDOWN DISPLAY
# ==========================================

func _process(delta: float) -> void:

	if defeat_started:
		return

	# Count down Impulse cooldown.
	impulse_remaining = maxf(
		impulse_remaining - delta,
		0.0
	)

	# Count down Reversal cooldown.
	reversal_remaining = maxf(
		reversal_remaining - delta,
		0.0
	)

	update_ability_labels()


func update_ability_labels() -> void:

	# --------------------------------------
	# IMPULSE
	# --------------------------------------

	if impulse_remaining <= 0.0:

		impulse_label.text = "IMPULSE [SPACE]: READY"

		impulse_label.add_theme_color_override(
			"font_color",
			ready_color
		)

	else:

		impulse_label.text = (
			"IMPULSE [SPACE]: " +
			"%.1f" % impulse_remaining +
			"s"
		)

		impulse_label.add_theme_color_override(
			"font_color",
			cooldown_color
		)

	# --------------------------------------
	# REVERSAL
	# --------------------------------------

	if reversal_remaining <= 0.0:

		reversal_label.text = "REVERSAL [Q]: READY"

		reversal_label.add_theme_color_override(
			"font_color",
			ready_color
		)

	else:

		reversal_label.text = (
			"REVERSAL [Q]: " +
			"%.1f" % reversal_remaining +
			"s"
		)

		reversal_label.add_theme_color_override(
			"font_color",
			cooldown_color
		)


# ==========================================
# ABILITY COOLDOWN FUNCTIONS
# ==========================================

func start_impulse_cooldown(duration: float) -> void:

	if defeat_started:
		return

	impulse_remaining = maxf(duration, 0.0)

	update_ability_labels()


func start_reversal_cooldown(duration: float) -> void:

	if defeat_started:
		return

	reversal_remaining = maxf(duration, 0.0)

	update_ability_labels()


# ==========================================
# DEFEAT HUD ANIMATION
# ==========================================

func start_defeat_display() -> void:

	if defeat_started:
		return

	defeat_started = true

	# Hide ability indicators.
	impulse_label.hide()
	reversal_label.hide()

	# Update health display.
	health_label.text = "HEALTH DEPLETED"

	health_label.add_theme_color_override(
		"font_color",
		defeated_color
	)

	# Empty the health bar.
	health_bar.value = 0

	# Wait for the panel layout to update
	# after hiding the cooldown labels.
	await get_tree().process_frame

	if not is_inside_tree():
		return

	# Determine the viewport center.
	var viewport_size: Vector2 = (
		get_viewport().get_visible_rect().size
	)

	# Set the pivot to the panel's center.
	hud_panel.pivot_offset = hud_panel.size / 2.0

	# Calculate the centered position.
	var target_position: Vector2 = (
		viewport_size / 2.0
		- hud_panel.size / 2.0
	)

	# Create the defeat animation.
	var tween: Tween = create_tween()

	tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	tween.set_parallel(true)

	# Move the panel to screen center.
	tween.tween_property(
		hud_panel,
		"position",
		target_position,
		defeat_animation_duration
	).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)

	# Enlarge the health display.
	tween.tween_property(
		hud_panel,
		"scale",
		Vector2.ONE * defeat_display_scale,
		defeat_animation_duration
	).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)
