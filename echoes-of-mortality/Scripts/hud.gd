extends CanvasLayer

# ==========================================
# HUD SETTINGS
# ==========================================

@export var defeat_animation_duration: float = 0.6
@export var defeat_display_scale: float = 2.0

@export var ready_color: Color = Color(0.5, 1.0, 1.0)
@export var cooldown_color: Color = Color(0.7, 0.7, 0.8)


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var hud_panel: PanelContainer = $HUDPanel
@onready var health_label: Label = $HUDPanel/VBoxContainer/HealthLabel
@onready var health_bar: ProgressBar = $HUDPanel/VBoxContainer/HealthBar
@onready var impulse_label: Label = $HUDPanel/VBoxContainer/ImpulseLabel
@onready var reversal_label: Label = $HUDPanel/VBoxContainer/ReversalLabel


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

	# Allows the HUD to animate while the
	# rest of the game is paused.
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

	# Connect player signals.
	player.health_changed.connect(update_health)
	player.player_defeated.connect(start_defeat_display)

	# Initialize health.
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
	health_bar.max_value = maximum_health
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

	# Reduce remaining cooldown times.
	impulse_remaining = maxf(
		impulse_remaining - delta,
		0.0
	)

	reversal_remaining = maxf(
		reversal_remaining - delta,
		0.0
	)

	update_ability_labels()


func update_ability_labels() -> void:

	# IMPULSE
	if impulse_remaining <= 0:

		impulse_label.text = "IMPULSE [SPACE]: READY"
		impulse_label.add_theme_color_override(
			"font_color",
			ready_color
		)

	else:

		impulse_label.text = (
			"IMPULSE [SPACE]: " +
			str(snappedf(impulse_remaining, 0.1)) +
            "s"
		)

		impulse_label.add_theme_color_override(
			"font_color",
			cooldown_color
		)

	# REVERSAL
	if reversal_remaining <= 0:

		reversal_label.text = "REVERSAL [Q]: READY"
		reversal_label.add_theme_color_override(
			"font_color",
			ready_color
		)

	else:

		reversal_label.text = (
			"REVERSAL [Q]: " +
			str(snappedf(reversal_remaining, 0.1)) +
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

	impulse_remaining = maxf(duration, 0.0)
	update_ability_labels()


func start_reversal_cooldown(duration: float) -> void:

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

	# Update the health display.
	health_label.text = "HEALTH DEPLETED"

	health_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.3, 0.4)
	)

	# Ensure the health bar is empty.
	health_bar.value = 0

	# Calculate screen center.
	var viewport_size: Vector2 = (
		get_viewport().get_visible_rect().size
	)

	# Calculate the panel's target position.
	var target_position: Vector2 = (
		viewport_size / 2.0
		- hud_panel.size / 2.0
)

	# Scale around the panel's center.
	hud_panel.pivot_offset = hud_panel.size / 2.0

	# Create defeat animation.
	var tween: Tween = create_tween()

	tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	tween.set_parallel(true)

	# Move HUD to screen center.
	tween.tween_property(
		hud_panel,
		"position",
		target_position,
		defeat_animation_duration
	).set_trans(Tween.TRANS_SINE)

	# Enlarge HUD.
	tween.tween_property(
		hud_panel,
		"scale",
		Vector2.ONE * defeat_display_scale,
		defeat_animation_duration
	).set_trans(Tween.TRANS_SINE)
